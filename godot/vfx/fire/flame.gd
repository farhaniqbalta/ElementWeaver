extends Node3D
## The approved Fire 14/15 flame system (lab fire-15-sunforge-abilities/stage.gd, its particle
## core), shared by every Fire move in the game: billowing flame "puffs" drawn as additive
## tongues into an offscreen density buffer that composite.gdshader colours with one fire ramp,
## smoke from dying flames, embers, fireballs, burning marks, and a fire light that follows the
## flame mass. Units are metres (about 30 px per metre). The driver steps it with game time
## once per game tick (step(1/60); the lab's emission counts are per 60 Hz frame); step(0) holds it.
## Changed from the stage: casts keep their own frame (the stage's caster sat at the origin
## facing +X); fireballs leave no mark (the game's fields draw marks); the unused rolling ring
## head, the stage's world, body, poses and timeline are dropped (moves live in fire_fx.gd).

const MAX_FLAME := 3000
# Live field hazards (Rampart, Inferno front, burning patches) keep MAX_FLAME puffs of their own
# and may use this much room past MAX_FLAME, so a saturating decorative emitter (a held Dragon's
# Breath) never starves a hazard's fire; alone, either kind is capped exactly as before.
const HAZARD_RESERVE := 1200
const MAX_SMOKE := 320
const MAX_EMBER := 900
const SCORCH := preload("res://vfx/fire/scorch.gdshader") # loading it at the first mark stalled ~8 ms
const FLAME_LAYER := 4 # render layer bit of the flame tongues (the Water storm's cloud uses 2)

@export var intensity := 1.0          ## puff emission density
@export var heat_tint := 1.0          ## 1 gold core, lower is a redder, cooler fire
@export var reach := 1.0              ## scales F01 plume and F03 convergence distance
@export var sweep_width := 1.0        ## scales F02 outward roll
@export var ball_speed := 15.0        ## m/s a fireball leaves the hand at
@export var ball_drag := 1.2          ## how quickly a fireball slows (reach is about speed / drag)
@export var ball_dip := 1.5           ## slight extra downward pull, so the straight shot bends a little into the ground
@export var ball_size := 1.0          ## scales every fireball
@export var fused_size := 1.9         ## size of the F03 fused fireball relative to a single one
@export var mark_size := 1.0          ## scales every mark
@export var curl_lift := 16.0         ## upward accel (m/s²) that curls the F02 flame ends up as they slow
@export var curl_rise := 1.4          ## metres the F02 crest climbs at the end of its roll
@export var crest_spin := 9.0         ## rad/s the F02 crest starts rolling outward at
@export var crest_reach := 3.2        ## how far (m) the F02 crest travels out from the foot arc

var rng := RandomNumberGenerator.new()
var flames: Array = []   # dicts: p v drag s0 s1 asp life age heat seed roll op buoy (+ crest: frame a ph0; lift; round)
var smokes: Array = []
var embers: Array = []
var balls: Array = []    # dicts: frame p v size age life (+ twin: merge point, ahead; follow: world point; done)
var marks: Array = []    # dicts: p r age node mat life rate (+ quiet)
var fire_light: OmniLight3D
var cam: Camera3D
var flame_cam: Camera3D
var sv: SubViewport
var layer: CanvasLayer # the composite, drawn only while there is fire
var last_bloom := Vector3.ZERO # where the last fireball ended (world)
var _mm_flame: MultiMesh
var _mm_smoke: MultiMesh
var _mm_ember: MultiMesh


func bind(camera: Camera3D) -> void:
	cam = camera
	rng.seed = 15
	fire_light = OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.55, 0.2)
	fire_light.omni_range = 9.0
	fire_light.omni_attenuation = 1.4
	fire_light.light_energy = 0.0
	add_child(fire_light)
	_mm_smoke = _mm("res://vfx/fire/smoke.gdshader", MAX_SMOKE, 0)
	_mm_flame = _mm("res://vfx/fire/flame.gdshader", MAX_FLAME + HAZARD_RESERVE, 2)
	_build_flame_buffer()
	_mm_ember = _mm("res://vfx/fire/ember.gdshader", MAX_EMBER, 3)


## One game tick: dt seconds of simulation (1/60; 0 holds everything), then the draw.
func step(dt: float) -> void:
	if dt > 0.0:
		_simulate(dt)
	draw()


## One game tick of simulation, without drawing (the driver draws once per frame).
func simulate(dt: float) -> void:
	_simulate(dt)


var draws := 0 # frames drawn
var dropped := 0 # decorative puffs refused at MAX_FLAME (diagnostics)
var dropped_hazard := 0 # hazard puffs refused because the shared pool was full: starved (diagnostics)
var hazard_live := 0 # live hazard puffs
var guests := 0 # tongue sets other effects draw into this buffer this frame (the ranged blasts)
var spell_guests := 0 # M6.5d: spell effects drawing tongues into this buffer (set by the spells' driver)


## Uploads the particles and keeps the density buffer in step with the scene camera; once per frame.
func draw() -> void:
	draws += 1
	_upload()
	var on := not (flames.is_empty() and smokes.is_empty()) or guests > 0 or spell_guests > 0
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	layer.visible = on
	sv.size = get_viewport().get_visible_rect().size
	flame_cam.global_transform = cam.global_transform
	flame_cam.projection = cam.projection
	flame_cam.size = cam.size
	flame_cam.fov = cam.fov
	flame_cam.near = cam.near
	flame_cam.far = cam.far


func live() -> bool:
	return not (flames.is_empty() and smokes.is_empty() and embers.is_empty() and balls.is_empty() and marks.is_empty())


func clear() -> void:
	flames.clear()
	hazard_live = 0
	smokes.clear()
	embers.clear()
	balls.clear()
	for m in marks:
		(m.node as Node).queue_free()
	marks.clear()
	fire_light.light_energy = 0.0
	_upload()


func _mm(shader_path: String, count: int, priority: int) -> MultiMesh:
	var mat := ShaderMaterial.new()
	mat.render_priority = priority
	mat.shader = load(shader_path)
	var quad := QuadMesh.new()
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = count
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-2000, -5, -2000), Vector3(4000, 20, 4000)) # the whole arena, in metres
	mi.layers = FLAME_LAYER if shader_path.ends_with("/flame.gdshader") else 1
	add_child(mi)
	return mm


## Offscreen flame density buffer seen by a camera that mirrors the main one, coloured by composite.gdshader.
func _build_flame_buffer() -> void:
	sv = SubViewport.new()
	sv.size = get_viewport().get_visible_rect().size
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	flame_cam = Camera3D.new()
	flame_cam.cull_mask = FLAME_LAYER
	flame_cam.environment = Environment.new()
	sv.add_child(flame_cam)
	cam.cull_mask &= ~FLAME_LAYER
	layer = CanvasLayer.new()
	add_child(layer)
	var rect := TextureRect.new()
	rect.texture = sv.get_texture()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://vfx/fire/composite.gdshader")
	rect.material = mat
	layer.add_child(rect)


## Aim point on the floor straight ahead of p, in its frame.
func ground_target(p: Vector3, ahead: float) -> Vector3:
	return Vector3(p.x + ahead * reach, 0.0, p.z)


## A fireball in a cast's frame: p and v frame-local.
func launch(frame: Transform3D, p: Vector3, v: Vector3, size: float) -> Dictionary:
	var b := {"frame": frame, "p": p, "v": v, "size": size * ball_size, "age": 0.0, "life": 0.5}
	balls.append(b)
	return b


## Release flash at the hand: a tight, short, hot bloom (world).
func muzzle(p: Vector3, size: float) -> void:
	fire_light.light_energy += 2.5 * size
	for i in int(10 * size):
		var d := Vector3(rng.randf_range(0.2, 1.0), rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6)).normalized()
		puff(p, d * rng.randf_range(1.0, 3.0), 6.0, 0.2, 0.55 * size, 1.0, rng.randf_range(0.12, 0.2), 1.0, 1.0, 0.3, 0.0)


## One of everything the system draws, for the warm-up at start: flames, smoke, an ember and a
## burning mark (smoke and embers otherwise appear only once flames die or a front ends).
func warm(p: Vector3) -> void:
	muzzle(p, 1.0)
	smokes.append({"p": p, "v": Vector3.UP, "life": 1.4, "age": 0.0, "s": 0.5, "seed": 0.5})
	ember(p, Vector3.UP, 1.0)
	mark(p, 1.0, 1.0)


## Fireballs: a dense hot head made of short-lived puffs that lag behind it, so the tail tapers by itself.
## Twin balls fuse at their meeting point; a fused ball may follow a game projectile (follow, done);
## every ball blooms into a soft burst of flame and embers when spent.
func _update_balls(dt: float) -> void:
	for i in range(balls.size() - 1, -1, -1):
		if i >= balls.size():
			continue
		var b: Dictionary = balls[i]
		var fr: Transform3D = b.frame
		b.age += dt
		var sz: float = b.size
		if b.has("follow"):
			var to: Vector3 = fr.affine_inverse() * (b.follow as Vector3)
			var np: Vector3 = (b.p as Vector3).lerp(to, 1.0 - exp(-14.0 * dt))
			b.v = (np - b.p) / dt
			b.p = np
		else:
			b.v *= exp(-ball_drag * dt)
			b.v.y -= ball_dip * dt
			b.p += b.v * dt
		if b.has("twin") and b.p.x >= (b.twin as Vector3).x - 0.05:
			# fuse once: the first twin to arrive becomes the big ball, the other is absorbed
			for j in range(balls.size() - 1, -1, -1):
				if balls[j] != b and balls[j].has("twin") and balls[j].frame == fr:
					balls.remove_at(j)
			b.erase("twin")
			b.p = Vector3(b.p.x, b.p.y, 0.0)
			b.v = (ground_target(b.p, b.ahead) - b.p).normalized() * ball_speed * 0.95 * reach
			b.size = ball_size * fused_size
			b.age = 0.0
			b.life = 0.55
			muzzle(fr * (b.p as Vector3), 1.4)
			sz = b.size
		var speed: float = b.v.length()
		var spent: bool = b.get("done", false) or b.age >= 1.2 if b.has("follow") else (b.age >= b.life or speed < 2.0 or b.p.y < 0.35)
		if spent:
			last_bloom = fr * (b.p as Vector3)
			bloom(last_bloom, fr.basis * (b.v as Vector3), sz)
			balls.erase(b)
			continue
		var wp: Vector3 = fr * (b.p as Vector3)
		var wv: Vector3 = fr.basis * (b.v as Vector3)
		# head: dense, hot, a little bigger as it travels; puffs lag behind and die fast, forming the tail
		var grow := 1.0 + 0.35 * minf(b.age / b.life, 1.0)
		for k in int(round(8 * intensity * sz)):
			var off := Vector3(rng.randf(), rng.randf(), rng.randf()) * 2.0 - Vector3.ONE
			var cp := puff(wp + off * 0.15 * sz, wv * rng.randf_range(0.92, 1.0) + off * 0.6 * sz, ball_drag, 0.7 * sz * grow,
				0.9 * sz * grow, 1.0, rng.randf_range(0.14, 0.22), 1.0, 1.0, 0.1, 0.0)
			if not cp.is_empty():
				cp["round"] = true  # the ball stays round; only the tail stretches with speed
		for k in int(round(4 * intensity * sz)):
			var off := Vector3(rng.randf(), rng.randf(), rng.randf()) * 2.0 - Vector3.ONE
			puff(wp + off * 0.25 * sz, wv * rng.randf_range(0.25, 0.55) + off * 1.0 * sz, 5.0, 0.5 * sz * grow,
				0.8 * sz * grow, 1.0, rng.randf_range(0.25, 0.4), 0.9, 0.9, 0.12, 0.8)


## Persistent burning mark: a charred, ember-cracked patch with low flames that keep licking up, then burn down.
## The driver may move m.p and shorten m.life.
func mark(p: Vector3, sz: float, life: float, rate := 1.0) -> Dictionary:
	var r := 1.1 * sz * mark_size
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(r * 2.0, r * 2.0)
	var mat := ShaderMaterial.new()
	mat.shader = SCORCH
	mat.set_shader_parameter("life", life)
	mat.set_shader_parameter("seed", rng.randf() * 50.0)
	q.material = mat
	mi.mesh = q
	mi.position = p + Vector3(0, 0.02, 0)
	add_child(mi)
	var m := {"p": p, "r": r, "age": 0.0, "node": mi, "mat": mat, "life": life, "rate": rate}
	marks.append(m)
	return m


func _update_marks(dt: float) -> void:
	for i in range(marks.size() - 1, -1, -1):
		var m: Dictionary = marks[i]
		m.age += dt
		(m.mat as ShaderMaterial).set_shader_parameter("age", m.age)
		(m.mat as ShaderMaterial).set_shader_parameter("life", m.life)
		(m.node as Node3D).position = (m.p as Vector3) + Vector3(0, 0.02, 0)
		if m.age >= m.life:
			(m.node as Node).queue_free()
			marks.remove_at(i)
			continue
		# lingering flames: dense at first, thinning as the mark cools
		var rate: float = 4.0 * m.rate * (1.0 - smoothstep(0.0, m.life * 0.9, m.age)) * m.r
		if m.get("quiet", 0.0) > 0.0:  # F05: the source holds its breath before the flashover
			m.quiet -= dt
			rate *= 0.15
		var n := int(rate) + (1 if rng.randf() < fmod(rate, 1.0) else 0)
		for j in n:
			var a := rng.randf() * TAU
			var d: float = sqrt(rng.randf()) * m.r * 0.7
			puff((m.p as Vector3) + Vector3(cos(a) * d, 0.15, sin(a) * d), Vector3(0, rng.randf_range(0.5, 1.2), 0), 1.5, 0.25,
				rng.randf_range(0.7, 1.1) * (1.0 - 0.4 * d / m.r), 1.0, rng.randf_range(0.4, 0.7), 0.9, 1.0, 0.05, 2.5, true)


## End of a fireball: it slows into a soft round bloom that cools, rises and sheds embers (world).
func bloom(p: Vector3, v: Vector3, sz: float) -> void:
	fire_light.light_energy += 2.0 * sz
	for i in int(round(22 * sz * intensity)):
		var d := Vector3(rng.randf_range(-0.4, 1.0), rng.randf_range(-0.3, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		puff(p + d * 0.2 * sz, v * 0.35 + d * rng.randf_range(1.5, 3.5) * sz, 3.0, 0.6 * sz, rng.randf_range(1.2, 1.7) * sz,
			1.0, rng.randf_range(0.45, 0.75), 0.85, 0.85, 0.5, 1.6)
	for i in int(25 * sz):
		var d2 := Vector3(rng.randf_range(-0.3, 1.0), rng.randf_range(0.2, 1.2), rng.randf_range(-1, 1)).normalized()
		ember(p, d2 * rng.randf_range(2, 6) * sz, rng.randf_range(0.5, 1.3))


## Spawn one billow (world). buoy: upward accel.
func puff(p: Vector3, v: Vector3, drag: float, s0: float, s1: float, asp: float, life: float,
		heat: float, op: float, ember_chance: float, buoy := 1.4, hazard := false) -> Dictionary:
	if hazard and hazard_live >= MAX_FLAME:
		return {} # a hazard's own cap, as before the reserve
	if flames.size() >= MAX_FLAME + (HAZARD_RESERVE if hazard else 0):
		if hazard:
			dropped_hazard += 1
		else:
			dropped += 1
		return {}
	var f := {"p": p, "v": v, "drag": drag, "s0": s0, "s1": s1, "asp": asp, "life": life, "age": 0.0,
		"heat": heat, "seed": rng.randf(), "roll": rng.randf(), "op": op, "buoy": buoy}
	if hazard:
		f.hz = true
		hazard_live += 1
	flames.append(f)
	if rng.randf() < ember_chance:
		ember(p, v * 0.7 + Vector3(0, rng.randf_range(0.5, 2.0), rng.randf_range(-1, 1)), rng.randf_range(0.5, 1.3))
	return f


## F02 crest puff: one tongue of the rolling tube along the sweep's outer edge, at angle a around
## the cast's origin, in the cast's frame.
func crest_puff(frame: Transform3D, a: float, ph0: float) -> Dictionary:
	var f := puff(frame.origin, Vector3.ZERO, 0.0, 0.45, rng.randf_range(1.2, 1.6), 1.0, rng.randf_range(0.75, 1.0), 1.0, 1.0, 0.2, 0.0)
	if not f.is_empty():
		f["crest"] = true
		f["frame"] = frame
		f["a"] = a
		f["ph0"] = ph0
		f.p = frame * _crest_pos(f, 0.0)
	return f


## F02 crest: a rolling tube of flame along the sweep's outer edge, moving outward from the caster.
## The top moves outward and the outer side down, so it breaks outward like a wave crest.
func _crest_pos(f: Dictionary, age: float) -> Vector3:
	var tt := age + 0.02
	var R := 0.95 + crest_reach * sweep_width * (1.0 - exp(-3.5 * tt))
	var r := 0.25 + 0.4 * (1.0 - exp(-3.0 * tt))
	var h := 0.6 + 0.2 * (1.0 - exp(-2.0 * tt)) + curl_rise * pow(smoothstep(0.2, 0.9, tt), 1.5)
	var ph: float = f.ph0 - crest_spin * (1.0 - exp(-2.2 * tt)) / 2.2
	var rad := Vector3(cos(f.a), 0, sin(f.a))
	return rad * (R + r * cos(ph)) + Vector3(0, h + r * sin(ph), 0)


func ember(p: Vector3, v: Vector3, life: float) -> void:
	if embers.size() < MAX_EMBER:
		embers.append({"p": p, "v": v, "life": life, "age": 0.0, "seed": rng.randf()})


func _simulate(dt: float) -> void:
	_update_balls(dt)
	_update_marks(dt)
	var sum := Vector3.ZERO
	var w := 0.0
	for i in range(flames.size() - 1, -1, -1):
		var f: Dictionary = flames[i]
		f.age += dt
		if f.age >= f.life:
			if rng.randf() < 0.15 and smokes.size() < MAX_SMOKE:
				smokes.append({"p": f.p + Vector3(0, 0.3, 0), "v": f.v * 0.2 + Vector3(0, 0.7, 0), "life": 1.4, "age": 0.0,
					"s": f.s1 * 0.9, "seed": rng.randf()})
			if f.has("hz"):
				hazard_live -= 1
			flames.remove_at(i)
			continue
		if f.has("crest"):
			var np: Vector3 = (f.frame as Transform3D) * _crest_pos(f, f.age)
			f.v = (np - f.p) / maxf(dt, 1e-4)
			f.p = np
		else:
			f.v *= exp(-f.drag * dt)
			f.v.y += f.buoy * dt
			if f.has("lift"):
				# F02 tips: once a lobe has spent its outward speed it rises hard, so the flame end curls up
				f.v.y += f.lift * smoothstep(0.06, 0.3, f.age) * dt
			f.p += f.v * dt
		f.p.y = maxf(f.p.y, 0.25)
		var lw: float = f.op * (1.0 - f.age / f.life) * f.heat
		sum += f.p * lw
		w += lw
	for i in range(smokes.size() - 1, -1, -1):
		var s: Dictionary = smokes[i]
		s.age += dt
		if s.age >= s.life:
			smokes.remove_at(i)
			continue
		s.p += s.v * dt
	for i in range(embers.size() - 1, -1, -1):
		var e: Dictionary = embers[i]
		e.age += dt
		if e.age >= e.life:
			embers.remove_at(i)
			continue
		e.v *= exp(-1.8 * dt)
		e.v.y += 1.2 * dt
		e.v.x += sin(e.age * 9.0 + e.seed * 40.0) * 2.0 * dt
		e.p += e.v * dt
	# ground illumination follows the weighted flame centroid; brightness from the live fire mass
	var target := clampf(w * 0.09, 0.0, 6.0)
	fire_light.light_energy = lerpf(fire_light.light_energy, target, 1.0 - exp(-10.0 * dt))
	if w > 0.01:
		fire_light.position = sum / w + Vector3(0, 0.5, 0)


func _upload() -> void:
	# no depth sort: the tongues are additive and write no depth, so order cannot change the image;
	# they are depth-tested only against the pawn and cover stand-ins (depth_stand_ins.gd)
	var n := flames.size()
	_mm_flame.visible_instance_count = n
	for i in n:
		var f: Dictionary = flames[i]
		var u: float = f.age / f.life
		var s: float = lerpf(f.s0, f.s1, 1.0 - pow(1.0 - minf(u * 1.6, 1.0), 2.0))
		var vel: Vector3 = f.v
		# tongues stream along their motion; as they slow they turn up and lick like free flame
		var dir := (vel + Vector3((f.seed - 0.5) * 0.6, 0.7, 0)).normalized()
		var length: float = s * f.asp * (1.0 + clampf(vel.length() * 0.12, 0.0, 0.25 if f.has("round") else 1.4))
		var side := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
		var xf := Transform3D(Basis(dir * length, side * s * 0.85, dir.cross(side)), f.p)
		var op: float = f.op * minf(f.age * 25.0, 1.0)
		var heat: float = f.heat * heat_tint * (1.0 - 0.6 * u)
		var cd := Color(u, heat, f.seed, f.roll)
		_mm_flame.set_instance_transform(i, xf)
		_mm_flame.set_instance_color(i, Color(1, 1, 1, op))
		_mm_flame.set_instance_custom_data(i, cd)
	_mm_smoke.visible_instance_count = smokes.size()
	for i in smokes.size():
		var s: Dictionary = smokes[i]
		var u: float = s.age / s.life
		var sc: float = s.s * (1.0 + 0.6 * u)
		_mm_smoke.set_instance_transform(i, Transform3D(Basis(Vector3.UP * sc * 1.3, Vector3.RIGHT * sc, Vector3.BACK), s.p))
		_mm_smoke.set_instance_color(i, Color(1, 1, 1, sin(PI * u) * 0.8))
		_mm_smoke.set_instance_custom_data(i, Color(0.35 + 0.6 * u, 0.3, s.seed, s.seed))
	_mm_ember.visible_instance_count = embers.size()
	for i in embers.size():
		var e: Dictionary = embers[i]
		var u: float = e.age / e.life
		var flick := 0.6 + 0.4 * sin(e.age * 30.0 + e.seed * 50.0)
		_mm_ember.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.07), e.p))
		_mm_ember.set_instance_color(i, Color(1, 1, 1, (1.0 - u) * flick))
		_mm_ember.set_instance_custom_data(i, Color(0, 1.0 - u, 0, 0))

