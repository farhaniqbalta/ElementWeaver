extends "res://vfx/spells/spell_effect.gd"
## M6.5d · Fire Meteor: Fire 23 · Fire Meteor from the lab (lab/spikes/fire-23-meteor/meteor_fx.gd at 8101e31, approved),
## look B (solar plasma), ported beat for beat; everything below the game section is the lab's code, unchanged except
## where marked "game:".
## game: the effect tick is the cast's own tick until its field spawns (the action's windup, 34), then 34 + the field's
## age: the field's burst (the game's damage) lands at 200, the lab's BOOM. This node stands where the cast began,
## turned toward the aim; CENTRE (where it strikes) is the field's position once it spawns, long before the fireball
## appears (70). The lab's stage parts the effect needs are here too: the flame tongues go into the game's flame
## buffer (flame.gd, Fire 14's composite, as the ranged fire blasts do), the scorch on the ground layer under the
## actors, its full-screen pass (post.gdshader: the burning sky, the darkening, the impact frames, the flash, the
## ring) on main's spell screen layer. Left out (non-goals): the lab's crowd (enemy(): shrinking back, flung out),
## its light (the game's world is not lit by the overlay), the camera rising to watch (rise(): the game's camera only
## zooms) and the caster's poses (body() is kept for palms(): where the cast's fire burns; it stops with the action).
## Smoke and embers use the game's copies of Fire 14's shaders (the lab's differ only by a clock uniform).
## 1 unit = the lab's metre = 64 game px.
## The lab's timeline:
## Fire 23 · Fire Meteor, the pure fire variant of Earth 22 · Meteor the owner asked for (2026-12-18): "I want you to
## make a pure fire meteor varian of it". No rock: the caster calls a ball of living fire down out of the sky onto the
## middle of the enemy crowd. Earth 22's timing, cameras, sky, freeze and enemies are kept.
##   cast (0-70): a stomp that flares fire round the feet, then both palms rise to the sky and catch fire; the sky
##       starts to burn red;
##   descent (70-200): a fireball, a white-hot heart in a rolling mantle of flame, falls at a steep slant out of the
##       burning sky, slow at first and ever faster, shedding a long trail of fire, smoke and sparks. Its light swells
##       on the crowd below; the enemies shrink back; the world darkens; the ground trembles; the camera rises to
##       watch it come. At the end the caster drives both palms down;
##   impact (200): it bursts; everything freezes (HOLD ticks, applied by warp()) on impact frames and a hot flash;
##   blast (200 on): a white-hot burst, a dome of fire, a ring of fire racing out over the floor through the crowd, a
##       column of fire rolling up into a mushroom cap, a refraction ring, a wall of smoke, blobs of fire flung out in
##       arcs that land and burn, and the enemies flung out onto their backs;
##   aftermath: the scorch burns at its heart and in fires scattered over the ground where the ring passed, the ground
##       smoulders, smoke rises, sparks drift up.
## Look: Earth 22's fire looks the owner accepted, B (Fire 18 C solar plasma, the default) and C (Fire 19 sunfire):
## tongues summed in an offscreen buffer and coloured by one ramp, with Fire 14's smoke and embers. Every flame, ember
## and puff is planned up front and placed by formula, so sample(t) can draw any tick (60 per second). Frame: +X toward
## the crowd, origin at the caster's feet, 1 unit = 1 m = 100 px.

const HERE := "res://vfx/spells/fire/" # game: the shaders Fire 23 and 24 share
var CENTRE := Vector3(4.6, 0.0, 0.0) # where it strikes, in the middle of the crowd (game: the field, from its spawn)
const SIZE := 1.3 # m, the fireball's radius
const FROM := Vector3(-4.5, 11.0, -4.5) # where it comes from, from CENTRE
const STOMP := 10.0
const RAISE := 34.0 # palms up
const BURN := 30.0 # the sky starts to burn
const APPEAR := 70.0 # the fireball starts its fall, high in the burning sky
const BOOM := 200.0 # the impact (effect ticks)
const HOLD := 8.0 # clip ticks frozen at the impact
const AFTER := 200.0
const BOWL := 1.0 # m, the white-hot heart of the scorch
const SCAR := 4.2 # m, the scorched ground
const WAVE := 5.5 # m, how far the ring of fire runs out over the floor
const BLAST := 3.6 # m: enemies inside this are flung out
const FLING := 10.0 # m/s at the blast's edge
const MID := 0.4 # m, an enemy's middle above its feet
const LIE := 0.13
const G := 9.8
const MAX_FLAME := 3200
const MAX_SMOKE := 420
const MAX_EMBER := 1400
const GUARD := [0.0, 0.0, Vector3(0.2, 0.4, 0.2), Vector3(0.2, 0.42, -0.2), 1.0] # twist, lean, right palm, left palm, squash

## The flame texture: the two Earth 22 looks the owner accepted ("Both is good"). Each is a per-tongue density shader
## drawn into the same buffer; the composite that colours it is picked by the stage (composite()).
const LOOKS := [
	{"name": "B · solar plasma (Fire 18 C)", "flame": "flame_plasma.gdshader", "plasma_tex": "res://vfx/spells/fire/plasma.png"},
] # game: look B only (the owner's default); its composite is the game's flame buffer's

@export var fire_look := 0 ## an index into LOOKS
var eye: Camera3D
var body_keys: Array = []
var _rng := RandomNumberGenerator.new()
var _blobs: Array[Dictionary] = []
var _flames: Array[Dictionary] = []
var _smokes: Array[Dictionary] = []
var _walls: Array[Dictionary] = []
var _embers: Array[Dictionary] = []
var _mm_flame: MultiMesh
var _mm_smoke: MultiMesh
var _mm_wall: MultiMesh
var _mm_ember: MultiMesh
var _crater: ShaderMaterial
var _glow: ShaderMaterial
var _shaders: Array[ShaderMaterial] = [] # every material with a clock


func _ready() -> void:
	_rng.seed = 2301
	ground = true # game: the scorch is on the floor
	flamed = true # game: the tongues go into the game's flame buffer
	_build_body()
	_build_ground()
	_mm_smoke = _mm("res://vfx/fire/smoke.gdshader", MAX_SMOKE, 1, {"tint": Vector3(0.09, 0.065, 0.06), "strength": 0.5})
	_mm_wall = _mm("res://vfx/fire/smoke.gdshader", MAX_SMOKE, 1, {"tint": Vector3(0.2, 0.14, 0.12), "strength": 0.42})
	var look: Dictionary = LOOKS[fire_look]
	var textures := {}
	for key in ["noise_tex", "plasma_tex"]:
		if look.has(key):
			textures[key] = load(look[key])
	_mm_flame = _mm(look.flame, MAX_FLAME, FLAME_LAYER, textures) # game: the flame buffer's layer
	_mm_ember = _mm("res://vfx/fire/ember.gdshader", MAX_EMBER, 1, {})
	# game: planned at the first update (the cast) and when the field spawns (CENTRE); the light is left out

# ---------------------------------------------------------------- game: driven by the cast and the field

const GROUND := preload("res://vfx/water/layers.gd").GROUND
const FLAME_LAYER := 4 # flame.gd: drawn by the flame buffer's camera
const MAX_SHAKE_PX := 14.0 # feedback.gd max_shake_px: its offset is trauma² times this
const SHAKE_PX := 0.67 * 1.2 * 64.0 # the lab shake's typical offset per unit of amplitude, in game px
const CAST := 34.0 # the action's windup: its field spawns then
const CAST_END := 55.0 # the action's end: the caster is free (the palms' fire stops)

var _ground_nodes: Array[MeshInstance3D] = []
var _placed := false
var _planned := false
var _boom_raw := -1.0
var _t := -1.0
var _big := true
var _cancelled := false
var _post: ShaderMaterial


func update(s: Dictionary) -> void:
	_big = s.big
	freeze = 0.0
	if eye == null:
		eye = get_viewport().get_camera_3d()
	var field: Dictionary = s.field
	if _cancelled or (field.is_empty() and s.action != "fire_meteor"):
		visible = false
		return
	visible = true
	if not _placed:
		_placed = true
		position = at(s.caster)
		var to: Vector2 = s.aim_point - s.caster
		basis = Basis(Vector3.UP, atan2(-to.y, to.x) if to.length() > 1.0 else 0.0)
		_plan_cast()
		_post = screen_pass(load(HERE + "post.gdshader"))
	var t := minf(float(s.t), CAST - 0.01) if field.is_empty() else CAST + float(field.age)
	if not field.is_empty() and not _planned:
		_planned = true
		CENTRE = to_local(at(field.pos))
		CENTRE.y = 0.0
		for node in _ground_nodes:
			node.position = CENTRE + Vector3.UP * node.position.y
		_plan_fire()
	if t >= BOOM and _boom_raw < 0.0:
		_boom_raw = s.raw
		if _big:
			freeze = HOLD
	_t = t
	# raw: the lab's clip ticks, which run on through the freeze (none without Big hits)
	var raw := t
	if t >= BOOM:
		raw = BOOM + (float(s.raw) - _boom_raw) if _big else t + HOLD
	sample(t)
	screen.zoom = zoom(t) if _big else 1.0
	shake = sqrt(_amp(t, raw) * SHAKE_PX / MAX_SHAKE_PX)
	_draw_post(t, raw)


func cancel() -> void:
	_cancelled = true
	visible = false
	for cover in _passes:
		cover.visible = false


func finished() -> bool:
	return _cancelled or _t >= finish()


# The lab stage's _draw_post (game: on main's spell screen layer; the impact frames and the flash are Big hits).
func _draw_post(t: float, raw: float) -> void:
	if _post == null:
		return
	var frame: Vector2 = _passes[0].get_viewport_rect().size
	var c := to_global(CENTRE)
	var one := unit(c)
	var state: Dictionary = post(t, raw)
	if not _big:
		state.impact = 0.0
		state.flash = 0.0
	_post.set_shader_parameter("centre", uv(c))
	_post.set_shader_parameter("aspect", frame.x / frame.y)
	_post.set_shader_parameter("clock", t / 60.0)
	for key: String in state:
		var value: float = state[key]
		_post.set_shader_parameter(key, value * one if key in ["ring", "shimmer_r"] else value)


func finish() -> float:
	return BOOM + AFTER


func warp(raw: float) -> float:
	if raw < BOOM:
		return raw
	if raw < BOOM + HOLD:
		return BOOM
	return raw - HOLD


func unwarp(t: float) -> float:
	return t if t <= BOOM else t + HOLD


func phase(t: float) -> String:
	if t < APPEAR:
		return "cast"
	if t < BOOM:
		return "descent"
	if t < BOOM + 60.0:
		return "impact"
	return "aftermath"


## 0 to 1 over the fall.
func fall(t: float) -> float:
	return clampf((t - APPEAR) / (BOOM - APPEAR), 0.0, 1.0)


## The fireball's centre at tick t: down its slant, ever faster; it bursts at the impact, low over the ground.
func meteor_at(t: float) -> Vector3:
	var rest := CENTRE + Vector3.UP * SIZE * 0.55
	if t >= BOOM:
		return rest
	return rest + FROM * (1.0 - pow(fall(t), 1.7))


## m/s
func meteor_velocity(t: float) -> Vector3:
	if t >= BOOM or t < APPEAR:
		return Vector3.ZERO
	return -FROM * 1.7 * pow(maxf(fall(t), 0.001), 0.7) / (BOOM - APPEAR) * 60.0


## game: the lab's shake(t, raw) amplitude; the camera's trauma is set from it, the jitter is feedback's.
func _amp(t: float, raw: float) -> float:
	var amp := 0.004 + 0.04 * pow(fall(t), 2.5)
	if t < STOMP + 12.0 and t >= STOMP:
		amp = maxf(amp, 0.03 * exp(-(t - STOMP) / 4.0))
	var a := t - BOOM
	if a >= 0.0:
		amp = 0.09 if raw < BOOM + HOLD else 0.3 * exp(-a / 12.0) + 0.012 * exp(-a / 80.0)
	return amp


## The camera's size over its rest size: pulling back to take in the sky as the fireball comes, kicked at the impact.
func zoom(t: float) -> float:
	var z := 1.0 + 0.16 * smoothstep(BURN, APPEAR + 60.0, t)
	var a := t - BOOM
	if a >= 0.0:
		z = lerpf(1.16, 1.06, smoothstep(0.0, 90.0, a)) - 0.08 * exp(-a / 7.0)
	return z


## How far (units, up the frame) the camera rises to watch the fireball come; it comes back down with it, then rises
## a little to take in the mushroom cap.
func rise(t: float) -> float:
	return 1.3 * smoothstep(APPEAR - 10.0, APPEAR + 50.0, t) * (1.0 - smoothstep(BOOM - 50.0, BOOM - 4.0, t)) + 0.5 * smoothstep(BOOM, BOOM + 60.0, t)


func windiness(t: float) -> float:
	var a := t - BOOM
	return exp(-a / 30.0) if a >= 0.0 else 0.3 * fall(t)


## What post.gdshader draws at effect tick t (raw: clip ticks, for the impact frames inside the freeze). ring is in
## metres at the impact; the stage turns it into screen units.
func post(t: float, raw: float) -> Dictionary:
	var out := {"dark": 0.55 * smoothstep(BURN, BOOM - 20.0, t), "sky": 0.9 * smoothstep(BURN, APPEAR + 40.0, t),
			"ring": 0.0, "ring_amp": 0.0, "split": 0.0, "flash": 0.0, "impact": 0.0, "shimmer": 0.0, "shimmer_r": 2.4}
	var a := t - BOOM
	if a < 0.0:
		return out
	var f := raw - BOOM
	if f < HOLD:
		out.impact = 1.0 if f < 2.0 or (f >= 4.0 and f < 6.0) else 0.0
		out.flash = 0.0 if f < 6.0 else 0.85
		out.split = 0.02
		return out
	out.dark = lerpf(0.5, 0.15, smoothstep(0.0, 120.0, a))
	out.sky = lerpf(0.9, 0.4, smoothstep(0.0, 120.0, a))
	out.flash = 0.9 * exp(-a / 6.0)
	out.ring = 0.4 + 7.5 * (1.0 - exp(-a / 12.0))
	out.ring_amp = 0.06 * exp(-a / 14.0)
	out.split = 0.015 * exp(-a / 10.0)
	out.shimmer = 0.008 * smoothstep(0.0, 10.0, a) * (1.0 - 0.5 * smoothstep(60.0, AFTER, a))
	return out


# game: the lab's crowd (Earth 22's _place_enemies, enemy()) is left out: the core moves the enemies.


# ---------------------------------------------------------------- blobs of fire flung out at the impact

func _build_blobs() -> void:
	for i in range(16):
		var a := TAU * (i + _rng.randf_range(-0.35, 0.35)) / 16.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		var v := dir * _rng.randf_range(4.5, 9.5) + Vector3.UP * _rng.randf_range(4.0, 8.0)
		var from := CENTRE + Vector3.UP * 0.7 + dir * 0.6
		var land := (v.y + sqrt(v.y * v.y + 2.0 * G * (from.y - 0.15))) / G
		_blobs.append({"from": from, "v": v, "land": land, "size": _rng.randf_range(0.24, 0.4), "born": BOOM + _rng.randf_range(0.0, 3.0),
				"burn": _rng.randf_range(90.0, 170.0)})


## Where blob b is `age` seconds after it is thrown, and how fast it moves.
func _blob_at(b: Dictionary, age: float) -> Array:
	var go := minf(age, float(b.land))
	var v0: Vector3 = b.v
	var p: Vector3 = b.from + v0 * go + Vector3.DOWN * 0.5 * G * go * go
	p.y = maxf(p.y, 0.15)
	return [p, v0 + Vector3.DOWN * G * go if age < float(b.land) else Vector3.ZERO]


# ---------------------------------------------------------------- fire, smoke, embers (planned up front)

## A flame tongue: born at tick `born` at p0 with velocity v0 (m/s), slowed by drag, lifted by buoy (m/s²).
func _flame(born: float, p0: Vector3, v0: Vector3, drag: float, buoy: float, life: float, s0: float, s1: float, heat: float,
		op := 1.0) -> void:
	_flames.append({"born": born, "p0": p0, "v0": v0, "k": drag, "b": buoy, "life": life, "s0": s0, "s1": s1, "heat": heat, "op": op,
			"seed": _rng.randf(), "roll": _rng.randf()})


func _ember(born: float, p0: Vector3, v0: Vector3, life: float) -> void:
	_embers.append({"born": born, "p0": p0, "v0": v0, "life": life, "seed": _rng.randf()})


func _puff(list: Array[Dictionary], born: float, p0: Vector3, v0: Vector3, k: float, b: float, life: float, s: float) -> void:
	list.append({"born": born, "p0": p0, "v0": v0, "k": k, "b": b, "life": life, "s": s, "seed": _rng.randf()})


func _unit() -> Vector3:
	return Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()


## game: the fireball, the blast and the burning, once CENTRE is known (the cast's fire is planned at the cast).
func _plan_fire() -> void:
	_build_blobs()
	_plan_fireball()
	_plan_blast()
	_plan_burning()


## The stomp flares fire round the feet; the raised palms catch fire and burn hotter as the fireball comes.
func _plan_cast() -> void:
	for i in range(26):
		var a := _rng.randf() * TAU
		var out := Vector3(cos(a), 0.0, sin(a))
		_flame(STOMP + _rng.randf_range(0.0, 2.0), out * 0.22 + Vector3.UP * 0.08, out * _rng.randf_range(1.5, 3.2) + Vector3.UP * 0.6, 4.0, 1.5,
				_rng.randf_range(0.28, 0.42), 0.1, _rng.randf_range(0.22, 0.34), 0.9)
	for ti in range(int(RAISE) - 8, int(CAST_END)): # game: while the cast holds the caster (the lab's: to the impact)
		var t := float(ti)
		var pose := body(t)
		var hot := 1.0 + 0.7 * fall(t)
		for i in range(4):
			var palm: Vector3 = pose[2 + i % 2] + Vector3(0, 0.04, 0)
			_flame(t + _rng.randf(), palm + _unit() * 0.03, Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(1.0, 1.8), _rng.randf_range(-0.2, 0.2)),
					2.0, 2.0, _rng.randf_range(0.24, 0.36), 0.08, _rng.randf_range(0.2, 0.3) * hot, 1.0)


## The fireball: a white-hot heart of big short-lived tongues that move with it, a mantle of tongues rolling off all
## round it, and a long trail streaming off its back, cooling to red; smoke and sparks shed behind.
func _plan_fireball() -> void:
	var fwd := -FROM.normalized()
	for ti in range(int(APPEAR), int(BOOM)):
		var t := float(ti)
		var at := meteor_at(t)
		var vel := meteor_velocity(t)
		var grow := lerpf(0.75, 1.0, smoothstep(APPEAR, APPEAR + 40.0, t))
		var r := SIZE * grow
		# the heart: overlapping tongues carried with the ball, so the summed fire burns white-hot
		for j in range(9):
			var p := at + _unit() * r * 0.35 * _rng.randf()
			_flame(t + _rng.randf(), p, vel, 0.15, 0.0, _rng.randf_range(0.14, 0.22), r * 0.85, r * 1.15, 1.0)
		# the mantle: born on the surface all round, rolling outward and sideways, left behind as it falls
		for j in range(14):
			var dir := _unit()
			var roll := dir.cross(fwd)
			_flame(t + _rng.randf(), at + dir * r * 0.75, vel * _rng.randf_range(0.55, 0.8) + dir * _rng.randf_range(1.5, 3.0) + roll * 1.5,
					2.4, 1.0, _rng.randf_range(0.28, 0.45), r * 0.4, r * _rng.randf_range(0.8, 1.1), _rng.randf_range(0.85, 1.0))
		# the trail: streaming off its back, growing and cooling
		for j in range(5):
			_flame(t + _rng.randf(), at - fwd * r * 0.6 + _unit() * r * 0.3, vel * _rng.randf_range(0.25, 0.5) + _unit() * 0.6, 2.0, 1.2,
					_rng.randf_range(0.45, 0.75), r * 0.5, r * _rng.randf_range(0.8, 1.2), _rng.randf_range(0.55, 0.75))
		if ti % 2 == 0:
			_puff(_smokes, t, at - fwd * r * 1.1, vel * 0.25 + Vector3.UP * 0.6, 1.5, 0.6, _rng.randf_range(1.4, 2.2), r * _rng.randf_range(1.0, 1.6))
		for j in range(5):
			var d := _unit()
			_ember(t + _rng.randf(), at + d * r, vel * 0.6 + d * _rng.randf_range(1.0, 4.5), _rng.randf_range(0.5, 1.2))


## The impact: a white-hot burst, a dome of fire, a ring of fire racing out over the floor, a column rolling up into a
## mushroom cap, the blobs flung out, a wall of smoke and a fountain of sparks.
func _plan_blast() -> void:
	var low := CENTRE + Vector3.UP * 0.5
	# the burst: huge white-hot tongues for the first instant
	for i in range(60):
		var dir := _unit()
		dir.y = absf(dir.y)
		_flame(BOOM + _rng.randf_range(0.0, 2.0), low + dir * 0.5, dir * _rng.randf_range(3.0, 7.0), 3.0, 1.0, _rng.randf_range(0.22, 0.35), 1.4,
				_rng.randf_range(2.4, 3.2), 1.0)
	# the dome bursting out low over the ground
	for i in range(340):
		var dir := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.05, 0.9), _rng.randf_range(-1, 1)).normalized()
		_flame(BOOM + _rng.randf_range(0.0, 3.0), low + dir * 0.6, dir * _rng.randf_range(7.0, 15.0), 3.4, 2.0, _rng.randf_range(0.45, 0.85), 0.7,
				_rng.randf_range(1.6, 2.5), 1.0)
	# the ring of fire racing out over the floor: tongues lit along its front as it runs, licking up
	for ai in range(0, 54):
		var a := float(ai)
		var r := BOWL * 0.6 + WAVE * (1.0 - exp(-a / 13.0))
		var speed := WAVE / 13.0 * exp(-a / 13.0) * 60.0
		var u := a / 54.0
		var count := int(lerpf(24.0, 8.0, u))
		var turn := _rng.randf() * TAU
		for j in range(count):
			var ang := turn + TAU * (j + _rng.randf_range(-0.3, 0.3)) / count
			var out := Vector3(cos(ang), 0.0, sin(ang))
			_flame(BOOM + a + _rng.randf(), CENTRE + out * r + Vector3.UP * 0.2, out * speed * 0.45 + Vector3.UP * _rng.randf_range(2.0, 4.0), 3.0, 2.0,
					_rng.randf_range(0.3, 0.45), 0.5, _rng.randf_range(1.3, 1.8) * lerpf(1.0, 0.6, u), lerpf(1.0, 0.8, u))
	# fire skimming out over the floor ahead of the ring
	for i in range(100):
		var ang := _rng.randf() * TAU
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		_flame(BOOM + _rng.randf_range(0.0, 4.0), CENTRE + dir * 0.9 + Vector3.UP * 0.35, dir * _rng.randf_range(9.0, 15.0), 4.0, 0.5,
				_rng.randf_range(0.4, 0.7), 0.5, _rng.randf_range(1.1, 1.6), 0.9)
	# the column rolling up out of the scorch
	for i in range(220):
		var r := sqrt(_rng.randf()) * 0.8
		var ang := _rng.randf() * TAU
		_flame(BOOM + 2.0 + 34.0 * pow(_rng.randf(), 1.5), CENTRE + Vector3(cos(ang) * r, 0.6, sin(ang) * r),
				Vector3(cos(ang) * r * 2.0, _rng.randf_range(7.0, 12.0), sin(ang) * r * 2.0), 1.6, 3.0, _rng.randf_range(0.8, 1.2), 0.8,
				_rng.randf_range(1.8, 2.6), 0.9)
	# the mushroom cap: fire rolling outward at the top of the column
	for i in range(170):
		var ang := _rng.randf() * TAU
		var out := Vector3(cos(ang), 0.0, sin(ang))
		_flame(BOOM + 16.0 + 34.0 * _rng.randf(), CENTRE + Vector3.UP * _rng.randf_range(3.4, 4.4) + out * _rng.randf_range(0.0, 0.8),
				out * _rng.randf_range(2.5, 4.5) + Vector3.UP * _rng.randf_range(0.5, 1.5), 1.2, 0.8, _rng.randf_range(0.8, 1.2), 1.0,
				_rng.randf_range(1.6, 2.4), _rng.randf_range(0.65, 0.85))
	# the blobs: a hot head and a streaming tail while they fly
	for b in _blobs:
		var size: float = b.size
		var land: float = b.land
		for k in range(int(land * 60.0) + 1):
			var age := k / 60.0
			var pv := _blob_at(b, age)
			var p: Vector3 = pv[0]
			var v: Vector3 = pv[1]
			_flame(float(b.born) + k, p, v * 0.9, 0.4, 0.0, 0.12, size * 1.3, size * 1.7, 1.0)
			_flame(float(b.born) + k, p, v * 0.2 + _unit() * 0.5, 3.0, 1.5, _rng.randf_range(0.3, 0.45), size * 0.9, size * 1.6, 0.85)
		var down := _blob_at(b, land)[0] as Vector3
		for i in range(10):
			var dir := _unit()
			dir.y = absf(dir.y) * 0.6
			_ember(float(b.born) + land * 60.0, down + Vector3.UP * 0.1, dir * _rng.randf_range(2.0, 5.0), _rng.randf_range(0.4, 0.9))
	# the wall of smoke rolling out behind the ring of fire
	for i in range(150):
		var ang := TAU * (i + _rng.randf()) / 150.0
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		_puff(_walls, BOOM + _rng.randf_range(3.0, 9.0), CENTRE + dir * BOWL * 1.2 + Vector3.UP * 0.4,
				dir * _rng.randf_range(8.0, 13.0) + Vector3.UP * _rng.randf_range(0.8, 2.5), 2.6, 0.9, _rng.randf_range(1.2, 1.9), _rng.randf_range(0.9, 1.5))
	# sparks: a fountain at the impact
	for i in range(420):
		var dir := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.2, 1.2), _rng.randf_range(-1, 1)).normalized()
		_ember(BOOM + _rng.randf_range(0.0, 4.0), CENTRE + Vector3.UP * 0.6, dir * _rng.randf_range(4.0, 15.0), _rng.randf_range(0.8, 2.0))


## The aftermath: the heart of the scorch burning on; fires scattered over the ground, lit as the ring passes, where the
## blobs land; smoke rising and sparks drifting up. Everything dies down.
func _plan_burning() -> void:
	for ti in range(int(BOOM) + 16, int(BOOM + AFTER)):
		var t := float(ti)
		var calm := 1.0 - smoothstep(BOOM + 16.0, BOOM + AFTER, t)
		var n := int(2.0 + 4.0 * calm) if _rng.randf() < 0.5 + 0.5 * calm else 0
		for j in range(n):
			var ang := _rng.randf() * TAU
			var r := sqrt(_rng.randf()) * BOWL * 1.3
			_flame(t, CENTRE + Vector3(cos(ang) * r, 0.25, sin(ang) * r), Vector3(0, _rng.randf_range(0.8, 1.8), 0), 1.5, 0.6,
					_rng.randf_range(0.5, 0.85), 0.35, _rng.randf_range(0.7, 1.2) * (1.0 - 0.35 * r / BOWL), lerpf(0.6, 0.95, calm))
	var spots: Array = []
	for i in range(34):
		var ang := _rng.randf() * TAU
		var r := lerpf(BOWL * 1.3, SCAR * 1.1, sqrt(_rng.randf()))
		var lit := BOOM - 13.0 * log(maxf(1.0 - (r - BOWL * 0.6) / WAVE, 0.05)) + _rng.randf_range(0.0, 4.0) # as the ring passes
		spots.append([CENTRE + Vector3(cos(ang) * r, 0.0, sin(ang) * r), lit, _rng.randf_range(70.0, AFTER - 10.0), _rng.randf_range(0.7, 1.2)])
	for b in _blobs:
		spots.append([_blob_at(b, float(b.land))[0] * Vector3(1, 0, 1), float(b.born) + float(b.land) * 60.0, float(b.burn), float(b.size) * 3.2])
	for spot: Array in spots:
		var at: Vector3 = spot[0]
		var lit: float = spot[1]
		var last: float = spot[2]
		var big: float = spot[3]
		for ti in range(int(lit), int(minf(lit + last, BOOM + AFTER))):
			var u := (ti - lit) / last
			if _rng.randf() > 0.6 * (1.0 - u) + 0.12:
				continue
			_flame(float(ti), at + Vector3(_rng.randf_range(-0.15, 0.15), 0.12, _rng.randf_range(-0.15, 0.15)),
					Vector3(_rng.randf_range(-0.15, 0.15), _rng.randf_range(0.6, 1.3), _rng.randf_range(-0.15, 0.15)), 1.5, 0.6,
					_rng.randf_range(0.4, 0.7), 0.15, _rng.randf_range(0.45, 0.7) * big * (1.0 - 0.6 * u), lerpf(0.95, 0.6, u))
	# smoke rising from the scorch
	for i in range(170):
		var ang := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * BOWL * 1.4
		_puff(_smokes, BOOM + 12.0 + (AFTER - 40.0) * pow(_rng.randf(), 1.3), CENTRE + Vector3(cos(ang) * r, 0.8, sin(ang) * r),
				Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(1.2, 2.4), _rng.randf_range(-0.3, 0.3)), 0.8, 0.4, _rng.randf_range(1.6, 2.6),
				_rng.randf_range(1.0, 1.8))
	# sparks drifting up off the burning ground
	for i in range(380):
		var ang := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * SCAR
		_ember(BOOM + 16.0 + (AFTER - 30.0) * _rng.randf(), CENTRE + Vector3(cos(ang) * r, 0.3, sin(ang) * r),
				Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(0.8, 2.0), _rng.randf_range(-0.4, 0.4)), _rng.randf_range(0.8, 1.6))


## Where a planned puff is `age` seconds after its birth, and how fast it moves: velocity slowed by drag k, buoyancy b.
static func _drift(p0: Vector3, v0: Vector3, k: float, b: float, age: float) -> Array:
	var e := exp(-k * age)
	var p := p0 + v0 * (1.0 - e) / k + Vector3.UP * b / k * (age - (1.0 - e) / k)
	var v := v0 * e + Vector3.UP * b / k * (1.0 - e)
	return [p, v]


func _draw_fire(t: float) -> void:
	var n := 0
	for f in _flames:
		var age: float = (t - float(f.born)) / 60.0
		var life: float = f.life
		if age < 0.0 or age >= life or n >= MAX_FLAME:
			continue
		var pv := _drift(f.p0, f.v0, f.k, f.b, age)
		var p: Vector3 = pv[0]
		var vel: Vector3 = pv[1]
		p.y = maxf(p.y, 0.1)
		var u := age / life
		var s: float = lerpf(f.s0, f.s1, 1.0 - pow(1.0 - minf(u * 1.6, 1.0), 2.0))
		# Fire 14's tongue placement (_upload): stretched along the motion, turning up to lick as they slow
		var dir := (vel + Vector3((float(f.seed) - 0.5) * 0.6, 0.7, 0)).normalized()
		var length := s * (1.0 + clampf(vel.length() * 0.12, 0.0, 1.4))
		var side := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
		_mm_flame.set_instance_transform(n, Transform3D(Basis(dir * length, side * s * 0.85, dir.cross(side)), p))
		_mm_flame.set_instance_color(n, Color(1, 1, 1, float(f.op) * minf(age * 25.0, 1.0)))
		_mm_flame.set_instance_custom_data(n, Color(u, float(f.heat) * (1.0 - 0.6 * u), f.seed, f.roll))
		n += 1
	_mm_flame.visible_instance_count = n if flame != null else 0 # game: no flame buffer (Fire VFX off), no tongues
	for pair: Array in [[_smokes, _mm_smoke], [_walls, _mm_wall]]:
		var list: Array[Dictionary] = pair[0]
		var mm: MultiMesh = pair[1]
		var m := 0
		for s in list:
			var age: float = (t - float(s.born)) / 60.0
			var life: float = s.life
			if age < 0.0 or age >= life or m >= MAX_SMOKE:
				continue
			var p: Vector3 = _drift(s.p0, s.v0, s.k, s.b, age)[0]
			p.y = maxf(p.y, 0.2)
			var u := age / life
			var sc: float = float(s.s) * (1.0 + 0.9 * u)
			mm.set_instance_transform(m, Transform3D(Basis(Vector3.UP * sc * 1.3, Vector3.RIGHT * sc, Vector3.BACK), p))
			mm.set_instance_color(m, Color(1, 1, 1, sin(PI * u) * 0.8))
			mm.set_instance_custom_data(m, Color(0.35 + 0.6 * u, 0.3, s.seed, s.seed))
			m += 1
		mm.visible_instance_count = m
	var e := 0
	for em in _embers:
		var age: float = (t - float(em.born)) / 60.0
		var life: float = em.life
		if age < 0.0 or age >= life or e >= MAX_EMBER:
			continue
		var p: Vector3 = _drift(em.p0, em.v0, 1.8, 1.2, age)[0]
		p.x += sin(age * 9.0 + float(em.seed) * 40.0) * 0.08
		p.y = maxf(p.y, 0.05)
		var u := age / life
		var flick := 0.6 + 0.4 * sin(age * 30.0 + float(em.seed) * 50.0)
		_mm_ember.set_instance_transform(e, Transform3D(Basis.from_scale(Vector3.ONE * 0.08), p))
		_mm_ember.set_instance_color(e, Color(1, 1, 1, (1.0 - u) * flick))
		_mm_ember.set_instance_custom_data(e, Color(0, 1.0 - u, 0, 0))
		e += 1
	_mm_ember.visible_instance_count = e


func _mm(shader: String, count: int, layer: int, params: Dictionary) -> MultiMesh:
	var mat := ShaderMaterial.new()
	mat.shader = load(shader if shader.begins_with("res://") else HERE + shader)
	for k: String in params:
		mat.set_shader_parameter(k, params[k])
	_shaders.append(mat)
	var quad := QuadMesh.new()
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = count
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 40, 40))
	node.layers = layer
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mm


# ---------------------------------------------------------------- ground and light

func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(14.0, 14.0)
	for which in ["crater", "glow"]:
		var m := ShaderMaterial.new()
		m.shader = load(HERE + which + ".gdshader")
		m.render_priority = -8 if which == "crater" else -7
		m.set_shader_parameter("bowl", BOWL)
		m.set_shader_parameter("seed", 5.3)
		m.set_shader_parameter("scar", SCAR)
		if which == "crater":
			_crater = m
		else:
			m.set_shader_parameter("cracks", 0.55)
			_glow = m
		_shaders.append(m)
		var node := MeshInstance3D.new()
		node.mesh = plane
		node.material_override = m
		node.position = CENTRE + Vector3.UP * (0.012 if which == "crater" else 0.016)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.layers = GROUND # game: on the floor, under the actors
		_ground_nodes.append(node)
		add_child(node)


func _draw_ground(t: float) -> void:
	var a := t - BOOM
	var k := fall(t)
	var height := meteor_at(t).y
	# the falling fireball's light: brighter and tighter as it nears
	_glow.set_shader_parameter("light", (0.1 + 1.3 * k * k) if a < 0.0 and t >= APPEAR - 20.0 else 0.0)
	_glow.set_shader_parameter("light_r", clampf(0.8 + height * 0.2, 1.0, 4.5))
	var over := meteor_at(t) - CENTRE
	_glow.set_shader_parameter("light_at", Vector2(over.x, over.z) * 0.35)
	var heat := 0.0 if a < 0.0 else lerpf(1.0, 0.35, smoothstep(10.0, AFTER, a)) * smoothstep(0.0, 2.0, a)
	_glow.set_shader_parameter("heat", heat)
	_glow.set_shader_parameter("reach", 0.0 if a < 0.0 else BOWL + 3.4 * (1.0 - exp(-a / 8.0)))
	_glow.set_shader_parameter("smoulder", 0.0 if a < 0.0 else smoothstep(4.0, 30.0, a) * lerpf(1.0, 0.45, smoothstep(30.0, AFTER, a)))
	_crater.set_shader_parameter("open", smoothstep(0.0, 6.0, a) if a >= 0.0 else 0.0)
	# game: the lab's light is left out (see the header)


# ---------------------------------------------------------------- sample

func sample(t: float) -> void:
	for m in _shaders:
		m.set_shader_parameter("clock", t / 60.0)
	_draw_fire(t)
	_draw_ground(t)


func _hash(key: int, salt: int) -> float:
	return fposmod(sin(key * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


# ---------------------------------------------------------------- the caster (Earth 22's keys)

func _keyed(table: Array, t: float) -> Array:
	var i := 0
	while i < table.size() - 2 and t >= table[i + 1][0]:
		i += 1
	var u := clampf((t - table[i][0]) / (table[i + 1][0] - table[i][0]), 0.0, 1.0)
	var k: Array = [table[maxi(i - 1, 0)], table[i], table[i + 1], table[mini(i + 2, table.size() - 1)]]
	var out := []
	for field in range(1, table[0].size()):
		if k[1][field] is Vector3:
			out.append((k[1][field] as Vector3).cubic_interpolate(k[2][field], k[0][field], k[3][field], u))
		else:
			out.append(cubic_interpolate(k[1][field], k[2][field], k[0][field], k[3][field], u))
	return out


## The caster at tick t: [torso twist, forward lean (radians), right palm, left palm, squash].
func body(t: float) -> Array:
	var out := _keyed(body_keys, clampf(t, 0.0, body_keys[-1][0]))
	var strain := smoothstep(RAISE, BOOM - 20.0, t) * (1.0 if t < BOOM - 8.0 else 0.0)
	var jitter := Vector3(sin(t * 2.3), sin(t * 3.1 + 1.0), sin(t * 2.7 + 2.0)) * 0.007 * strain
	out[2] += jitter
	out[3] -= jitter
	return out


## Key poses (Hung Gar, Earth 22's): a stomp into a horse stance, both palms raised to the sky to call the fire down,
## held trembling while it falls, then both palms driven down as it strikes.
func _build_body() -> void:
	body_keys = [[0.0] + GUARD,
		[5.0, 0.0, 0.05, Vector3(0.18, 0.36, 0.24), Vector3(0.18, 0.37, -0.24), 1.02], # gather
		[STOMP, 0.0, 0.12, Vector3(0.16, 0.26, 0.3), Vector3(0.16, 0.27, -0.3), 0.86], # stomp
		[RAISE, 0.0, -0.18, Vector3(0.12, 0.98, 0.24), Vector3(0.12, 0.98, -0.24), 1.07], # palms to the sky
		[BOOM - 30.0, 0.0, -0.22, Vector3(0.08, 1.02, 0.2), Vector3(0.08, 1.02, -0.2), 1.06],
		[BOOM - 12.0, 0.0, -0.26, Vector3(0.02, 1.06, 0.18), Vector3(0.02, 1.06, -0.18), 1.08], # drawn back
		[BOOM - 2.0, 0.0, 0.32, Vector3(0.42, 0.3, 0.2), Vector3(0.42, 0.31, -0.2), 0.88], # driven down
		[BOOM + 30.0, 0.0, 0.22, Vector3(0.38, 0.3, 0.22), Vector3(0.38, 0.31, -0.22), 0.9],
		[BOOM + 100.0] + GUARD]
