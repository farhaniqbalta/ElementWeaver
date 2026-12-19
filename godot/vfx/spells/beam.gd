extends "res://vfx/spells/spell_effect.gd"
## M6.5d · Pressure Beam: Water 23 · Pressure Beam from the lab (lab/spikes/water-23-pressure-beam/beam_fx.gd at b45d250
## on claude/brave-einstein-dm88aq, approved), ported beat for beat; everything below the game section is the lab's
## code, unchanged except where marked "game:".
## game: the effect tick is the cast's own tick until its line field spawns (the action's windup, 92: FIRE, the
## ignition), then 92 + the field's age: the cut's bursts run with the beam, the line's eruption bursts (the game's
## damage) from 188, the lab's BOOM. While it charges this node stands on the caster, turned toward the aim; at the
## ignition it is fixed where the line is (the field's position, back along the line by the pack's offset), so the
## cut, the fuse and the eruption stay put when the caster moves (the spec's call). The trail floor is on the ground
## layer under the actors; the full-screen pass (post.gdshader: dimming, speed lines, colour split, flash, impact
## frames) on main's spell screen layer. Left out (non-goals): the lab's crowd (enemy(): sliced, marked, launched,
## shoved), its three lamps (the game's world is not lit by the overlay) and the caster's poses (body() is kept as the
## lab's). The water skin is Water 22's, already in the game (vfx/spells/sphere/), and the mist's wisp is Water
## Sphere's and Void's shared one (the same texture but for its noise seed).
## 1 unit = the lab's metre = 64 game px.
## The lab's timeline:
## Water 23 · Pressure Beam, the owner's compressed water beam (2026-12-18): "user cast a concentrated water in form of
## thin laser like water from top of the user; the laser will beamed from above user to ground and transverse away from
## user; the impact effect is delayed, but after sometimes, it will create a massive water impact splash that deals
## damage to surrounding following the beam trails".
##   charge (0-92): both palms rise over the head. Drops lift off the ground all round the caster and are pulled into a
##       ball of water over the head, which swells, then is crushed down small and trembling while rings of water spin
##       round it ever faster. The world dims, speed lines close in on it and the camera rumbles and creeps in;
##   ignition (92): the beam stabs from the ball to the ground just in front of the caster. Hitstop with a flash and a
##       camera kick (no impact frames: the owner kept those for the detonation);
##   cut (92-128): a needle-thin beam (white-hot core, aqua halo, a twisted water sheath, pressure rings racing down it)
##       is slashed out along the ground in a straight line, away from the caster, in 0.6 s. Where it hits, a rooster tail of spray, mist and a glowing
##       groove cut into the floor. Enemies on the line are sliced: a flinch and a cyan mark;
##   delay (128-188): the beam drops and the ball is spent. Silence: the camera stills and creeps in, the world drains,
##       the groove lights from the caster out to its end like a fuse, boils and swells, marked enemies shiver. The
##       caster raises a fist;
##   detonation (188): the fist comes down. Freeze on impact frames (inverted, real, inverted, white), then the whole
##       line erupts from the caster outward in CASCADE ticks: a towering wall of water with a flared crown, geysers
##       bursting higher out of it, two waves rolling out either side, heavy spray and mist. Everyone within HIT of the
##       line is launched, tumbling, and lands on the back; those farther out are shoved by the side waves. Huge camera
##       shake with aftershocks as the eruption runs, speed lines, a flash, colour split;
##   aftermath (to 358): the wall and geysers collapse into rain, a wet sheet lies along the line and dries.
## Look: the approved Water 08 skin (water.gdshader, copied unchanged via Water 22), meshes rebuilt every tick; the beam's
## light is beam.gdshader; the floor is trail_floor.gdshader; the frame effects are post.gdshader (stage).
## Deterministic: sample(t) draws effect tick t (60 per second); warp() turns clip ticks into effect ticks with the two
## freezes. Frame: +X down the aim, origin at the caster's feet, metres.

const HERE := "res://vfx/spells/beam/"
const ORB := Vector3(0.02, 1.48, 0.0) # the ball's centre, over the caster's head
const GATHER := 8.0 # drops start lifting
const SWELL_END := 58.0 # the ball is at its biggest; then it is crushed down
const REACH := 5.0 # ticks the beam takes to stab down to the ground
const FIRE := 92.0 # the beam hits the ground (effect ticks)
const SWEEP := 36.0 # ticks of cutting (0.6 s)
const OFF := FIRE + SWEEP # the beam drops
const DROP := 8.0 # ticks it takes to fall away
const FUSE_FROM := OFF + 14.0 # the groove starts lighting up from the caster outward
const BOOM := OFF + 60.0 # the detonation, 1 s after the beam drops
const CASCADE := 28.0 # ticks the eruption takes to run from the near end of the line to the far end
const HOLD_FIRE := 5.0 # clip ticks frozen at the ignition
const HOLD_BOOM := 12.0 # clip ticks frozen at the detonation
const AFTER := 170.0
const BALL := 0.34 # m, the ball's radius at its biggest
const TIGHT := 0.12 # m, crushed
const WALL := 2.7 # m, the eruption wall's height
const WIDE := 0.5 # m, its half width
const GEYSER := 4.6 # m
const HIT := 1.7 # m from the line: launched by the eruption
const SHOVE := 3.6 # m from the line: shoved by the side waves
const SLICE := 0.55 # m from the line: cut by the beam
const MID := 0.4 # m, an enemy's middle above its feet
const LIE := 0.13
const G := 12.0
const TRAIL := 40 # trail points for the floor
const LINE := 9.6 # m, the cut's length
const COLS := 90 # eruption wall columns
const MIST := Color("#cfeef6")
const GEYSERS := [0.08, 0.25, 0.42, 0.58, 0.75, 0.92]

var eye: Camera3D # the camera (sprites face it)
var body_keys: Array = []
var _skin := ShaderMaterial.new() # orb, beam sheath, rings, geysers, drops
var _wall_skin := ShaderMaterial.new() # eruption wall and side waves (eroded as they lay down)
var _light := ShaderMaterial.new()
var _water := ArrayMesh.new()
var _wall := ArrayMesh.new()
var _beam := ArrayMesh.new()
var _floor := ShaderMaterial.new()
var _drops := MultiMesh.new()
var _plan: Array[Dictionary] = [] # ballistic drops
var _charge: Array[Vector4] = [] # charge drops: cycle, offset, size, seed
var _puffs: Array[Sprite3D] = []
var _glows: Array[MeshInstance3D] = []
var _used := [0, 0]
var _w := Mesh3.new() # buffers for _water
var _ww := Mesh3.new() # for _wall
var _bw := Mesh3.new() # for _beam


## A mesh being built: vertices, normals, UVs, colours, indices.
class Mesh3:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()

	## A grid: rows of points (each row the same length), one colour per point; normals from the neighbours.
	func grid(rows: Array, colors: Array) -> void:
		var nr := rows.size()
		if nr < 2:
			return
		var nc: int = rows[0].size()
		var base := v.size()
		for r in range(nr):
			var row: PackedVector3Array = rows[r]
			var prev: PackedVector3Array = rows[maxi(r - 1, 0)]
			var next: PackedVector3Array = rows[mini(r + 1, nr - 1)]
			for k in range(nc):
				var du := next[k] - prev[k]
				var dv := row[mini(k + 1, nc - 1)] - row[maxi(k - 1, 0)]
				var nn := du.cross(dv)
				v.append(row[k])
				n.append(nn.normalized() if nn.length_squared() > 1e-12 else Vector3.UP)
				uv.append(Vector2(float(r) / (nr - 1), float(k) / (nc - 1)))
				c.append(colors[r][k])
		for r in range(nr - 1):
			for k in range(nc - 1):
				var a := base + r * nc + k
				i.append_array([a, a + nc, a + 1, a + 1, a + nc, a + nc + 1])

	func flush(mesh: ArrayMesh) -> void:
		mesh.clear_surfaces()
		if not i.is_empty():
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = v
			arrays[Mesh.ARRAY_NORMAL] = n
			arrays[Mesh.ARRAY_TEX_UV] = uv
			arrays[Mesh.ARRAY_COLOR] = c
			arrays[Mesh.ARRAY_INDEX] = i
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		v.clear()
		n.clear()
		uv.clear()
		c.clear()
		i.clear()


func _ready() -> void:
	_skin.shader = load("res://vfx/spells/sphere/water.gdshader") # game: Water 22's skin, already in the game
	_skin.set_shader_parameter("churn", 0.03)
	_wall_skin.shader = _skin.shader
	_wall_skin.set_shader_parameter("churn", 0.06)
	_light.shader = load(HERE + "beam.gdshader")
	_light.render_priority = 3
	_add_mesh(_water, _skin)
	_add_mesh(_wall, _wall_skin)
	_add_mesh(_beam, _light)
	_floor.shader = load(HERE + "trail_floor.gdshader")
	_floor.render_priority = -3
	var plane := PlaneMesh.new()
	plane.size = Vector2(16.0, 12.0)
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = plane
	floor_node.material_override = _floor
	floor_node.position = Vector3(4.6, 0.006, 0.0)
	floor_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_node.layers = GROUND # game: on the floor, under the actors
	floor_node.visible = false # game: until the line is fixed (its trail points are the world's: _fix_line)
	_floor_node = floor_node
	add_child(floor_node)
	ground = true
	_plan_drops()
	_build_pools()
	_build_body()


func _add_mesh(mesh: ArrayMesh, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.custom_aabb = AABB(Vector3(-4, -1, -8), Vector3(18, 9, 16))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

# ---------------------------------------------------------------- game: driven by the cast and the field

const VOID := preload("res://vfx/spells/void.gd")
const GROUND := preload("res://vfx/water/layers.gd").GROUND
const MAX_SHAKE_PX := 14.0 # feedback.gd max_shake_px: its offset is trauma² times this
const SHAKE_PX := 0.67 * 1.2 * 64.0 # the lab shake's typical offset per unit of amplitude, in game px
const OFFSET := 307.0 / 64.0 # the pack's line offset (pressure_beam's outputs): the field's centre, m down the aim

var _floor_node: MeshInstance3D
var _fixed := false
var _fire_raw := -1.0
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
	if _cancelled or (field.is_empty() and s.action != "pressure_beam"):
		visible = false
		return
	visible = true
	if _post == null:
		_post = screen_pass(load(HERE + "post.gdshader"))
	if field.is_empty():
		position = at(s.caster) # the ball over the caster's head, turned toward the aim, until the ignition
		var to: Vector2 = s.aim_point - s.caster
		if to.length() > 1.0:
			basis = Basis(Vector3.UP, atan2(-to.y, to.x))
	elif not _fixed:
		_fix_line(at(field.pos), at(s.caster))
	var t := minf(float(s.t), FIRE - 0.01) if field.is_empty() else FIRE + float(field.age)
	if t >= FIRE and _fire_raw < 0.0:
		_fire_raw = s.raw
		if _big:
			freeze = HOLD_FIRE
	if t >= BOOM and _boom_raw < 0.0:
		_boom_raw = s.raw
		if _big:
			freeze = HOLD_BOOM
	_t = t
	# raw: the lab's clip ticks, which run on through the two freezes (none without Big hits)
	var raw := t
	if t >= BOOM:
		raw = BOOM + HOLD_FIRE + (float(s.raw) - _boom_raw) if _big else t + HOLD_FIRE + HOLD_BOOM
	elif t >= FIRE:
		raw = FIRE + (float(s.raw) - _fire_raw) if _big else t + HOLD_FIRE
	sample(t)
	screen.zoom = zoom(t) if _big else 1.0
	shake = sqrt(_amp(t, raw) * SHAKE_PX / MAX_SHAKE_PX)
	_draw_post(t, raw)


## The line is fixed at the ignition: down from the caster through the field's centre, starting where the caster
## stood; the floor's trail goes to the shader in world metres (it reads world positions).
func _fix_line(centre: Vector3, caster: Vector3) -> void:
	_fixed = true
	var dir := centre - caster
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else basis.x
	basis = Basis(Vector3.UP, atan2(-dir.z, dir.x))
	position = centre - dir * OFFSET
	var points := PackedVector2Array()
	for k in range(TRAIL):
		var p := to_global(trail(float(k) / (TRAIL - 1)))
		points.append(Vector2(p.x, p.z))
	_floor.set_shader_parameter("trail", points)
	_floor_node.visible = true


func cancel() -> void:
	_cancelled = true
	visible = false
	for cover in _passes:
		cover.visible = false


func finished() -> bool:
	return _cancelled or _t >= finish()


# The lab stage's post pass (game: on main's spell screen layer; the impact frames and the flash are Big hits).
func _draw_post(t: float, raw: float) -> void:
	if _post == null:
		return
	var frame: Vector2 = _passes[0].get_viewport_rect().size
	var state: Dictionary = post(t, raw)
	if not _big:
		state.impact = 0.0
		state.flash = 0.0
	_post.set_shader_parameter("centre", uv(to_global(focus(t))))
	_post.set_shader_parameter("aspect", frame.x / frame.y)
	for key: String in state:
		_post.set_shader_parameter(key, state[key])


func finish() -> float:
	return BOOM + AFTER


## Clip ticks to effect ticks: the effect holds at the ignition for HOLD_FIRE and at the detonation for HOLD_BOOM.
func warp(raw: float) -> float:
	if raw < FIRE:
		return raw
	if raw < FIRE + HOLD_FIRE:
		return FIRE
	var r := raw - HOLD_FIRE
	if r < BOOM:
		return r
	if r < BOOM + HOLD_BOOM:
		return BOOM
	return r - HOLD_BOOM


func unwarp(t: float) -> float:
	if t <= FIRE:
		return t
	if t <= BOOM:
		return t + HOLD_FIRE
	return t + HOLD_FIRE + HOLD_BOOM


func phase(t: float) -> String:
	if t < SWELL_END:
		return "charge"
	if t < FIRE:
		return "compress"
	if t < OFF:
		return "cut"
	if t < BOOM:
		return "delay"
	if t < BOOM + CASCADE + 30.0:
		return "detonation"
	return "aftermath"


# ---------------------------------------------------------------- the line

## The trail at u (0 at the first contact, just in front of the caster, 1 at the end of the cut), on the floor: a
## straight line away from the caster, LINE metres long.
func trail(u: float) -> Vector3:
	return Vector3(0.9 + LINE * u, 0.0, 0.0)


## The trail's direction at u (unit, on the floor) and the side (unit, across it, to the left of the aim).
func along(u: float) -> Vector3:
	return (trail(minf(u + 0.01, 1.0)) - trail(maxf(u - 0.01, 0.0))).normalized()


func across(u: float) -> Vector3:
	return along(u).cross(Vector3.UP).normalized() * -1.0


## Where along the trail the beam is at tick t: a fast, nearly even slash, easing a little at each end.
func contact_u(t: float) -> float:
	var k := clampf((t - FIRE) / SWEEP, 0.0, 1.0)
	return lerpf(k, k * k * (3.0 - 2.0 * k), 0.25)


## When the beam passes u.
func cut_at(u: float) -> float:
	var lo := 0.0
	var hi := 1.0
	for n in range(24):
		var m := (lo + hi) * 0.5
		if contact_u(FIRE + SWEEP * m) < u:
			lo = m
		else:
			hi = m
	return FIRE + SWEEP * (lo + hi) * 0.5


## When the line erupts at u.
func erupt_at(u: float) -> float:
	return BOOM + CASCADE * u


## How lit the groove is at u while the fuse runs (0 to 1).
func fuse(t: float) -> float:
	return smoothstep(FUSE_FROM, BOOM - 4.0, t) * 1.08 if t < BOOM else 0.0


# ---------------------------------------------------------------- the ball

func orb_radius(t: float) -> float:
	if t < GATHER or t > OFF + DROP:
		return 0.0
	if t < SWELL_END:
		return BALL * pow(smoothstep(GATHER, SWELL_END, t), 0.7)
	if t < FIRE:
		var k := smoothstep(SWELL_END, FIRE - 4.0, t)
		return lerpf(BALL, TIGHT, k) * (1.0 + 0.06 * k * sin(t * 2.7))
	if t < OFF:
		return TIGHT * (1.0 + 0.08 * sin(t * 1.9) + 0.06 * exp(-(t - FIRE) / 5.0))
	return TIGHT * (1.0 - smoothstep(OFF, OFF + DROP, t))


func orb_at(t: float) -> Vector3:
	var tremble := smoothstep(SWELL_END, FIRE, t) if t < OFF else 0.0
	return ORB + Vector3(sin(t * 3.1), sin(t * 2.3 + 1.0), sin(t * 2.7 + 2.0)) * 0.012 * tremble + Vector3(0, 0.02 * sin(t * 0.1), 0)


## The beam's ends at tick t [top, bottom], or [] when there is no beam. It stabs down in REACH ticks, then its top
## falls down it in DROP ticks at the end.
func beam_ends(t: float) -> Array:
	if t < FIRE - REACH or t > OFF + DROP:
		return []
	var top := orb_at(t) + Vector3(0.0, -orb_radius(t) * 0.6, 0.0)
	var ground := trail(contact_u(t))
	if t < FIRE:
		return [top, top.lerp(ground, smoothstep(FIRE - REACH, FIRE, t))]
	if t > OFF:
		var top2 := orb_at(OFF) + Vector3(0.0, -TIGHT * 0.6, 0.0)
		return [top2.lerp(ground, smoothstep(OFF, OFF + DROP, t)), ground]
	return [top, ground]


# ---------------------------------------------------------------- camera and frame

## Camera shake (units, in the camera's plane); raw clip ticks drive the jitter so it shakes through the freezes too.
## game: the lab's shake(t, raw) amplitude; the camera's trauma is set from it, the jitter is feedback's.
func _amp(t: float, raw: float) -> float:
	var amp := 0.003 + 0.02 * smoothstep(GATHER, FIRE, t) + 0.02 * smoothstep(SWELL_END, FIRE, t)
	if t >= FIRE:
		amp = 0.13 * exp(-(t - FIRE) / 6.0) + 0.022 * (1.0 - smoothstep(OFF, OFF + 12.0, t)) + 0.002
		if raw < FIRE + HOLD_FIRE:
			amp = 0.09
	if t >= OFF:
		amp += 0.035 * smoothstep(BOOM - 26.0, BOOM, t)
	if t >= BOOM:
		var a := t - BOOM
		amp = 0.3 * exp(-a / 12.0) + 0.07 * exp(-pow(a - CASCADE * 0.6, 2.0) / 60.0) + 0.004
		if raw < BOOM + HOLD_FIRE + HOLD_BOOM:
			amp = 0.18
	return amp


## The camera's size over its rest size: in while it charges, kicked out at the ignition, creeping in through the
## delay, punched in at the detonation and kicked out past rest.
func zoom(t: float) -> float:
	if t < FIRE:
		return 1.0 - 0.09 * smoothstep(GATHER, FIRE, t)
	if t < OFF:
		var a := t - FIRE
		return lerpf(0.91, 1.0, smoothstep(0.0, 40.0, a)) + 0.1 * exp(-a / 5.0)
	if t < BOOM:
		return 1.0 - 0.12 * smoothstep(OFF, BOOM, t)
	var a := t - BOOM
	return 1.06 - 0.06 * smoothstep(20.0, 120.0, a) - 0.2 * exp(-a / 4.0)


## Where the speed lines and colour split centre (world).
func focus(t: float) -> Vector3:
	if t < FIRE:
		return orb_at(t)
	if t < OFF:
		return trail(contact_u(t))
	if t < BOOM:
		return trail(0.5)
	return trail(0.3) + Vector3.UP * 0.8


## What post.gdshader draws over the frame at effect tick t (raw: clip ticks, for the impact frames in the freezes).
func post(t: float, raw: float) -> Dictionary:
	var out := {"dark": 0.0, "tint": 0.0, "lines": 0.0, "clear": 0.22, "seed": floorf(raw / 3.0), "split": 0.0,
			"flash": 0.0, "impact": 0.0, "vignette": 0.25}
	if t < FIRE:
		var k := smoothstep(SWELL_END, FIRE, t)
		out.dark = 0.3 * k
		out.lines = 0.4 * smoothstep(FIRE - 24.0, FIRE, t)
		out.clear = lerpf(0.3, 0.12, k)
		out.vignette = 0.25 + 0.3 * k
		out.split = 0.005 * k
		return out
	var f := raw - FIRE
	if f < HOLD_FIRE:
		out.flash = 0.35 + 0.1 * f
		out.lines = 0.8
		out.split = 0.02
		return out
	if t < OFF:
		var a := t - FIRE
		out.flash = 0.55 * exp(-a / 3.0)
		out.split = 0.016 * exp(-a / 8.0) + 0.003
		out.tint = 0.22
		out.lines = 0.55 * exp(-a / 10.0)
		out.clear = 0.16
		return out
	if t < BOOM:
		var k := smoothstep(OFF, BOOM, t)
		out.dark = 0.55 * k
		out.vignette = 0.25 + 0.45 * k
		out.tint = 0.22 * (1.0 - k)
		out.lines = 0.45 * smoothstep(BOOM - 20.0, BOOM, t)
		out.clear = 0.36
		out.split = 0.006 * k
		return out
	var g := raw - (BOOM + HOLD_FIRE)
	if g < HOLD_BOOM:
		# impact frames: inverted, real, inverted, white, inverted, white
		out.impact = 1.0 if g < 3.0 or (g >= 5.0 and g < 7.0) or (g >= 9.0 and g < 10.0) else 0.0
		out.flash = 0.85 if (g >= 7.0 and g < 9.0) or g >= 10.0 else 0.0
		out.dark = 0.3
		out.lines = 1.0
		out.split = 0.03
		out.clear = 0.1
		return out
	var a := t - BOOM
	out.flash = 0.8 * exp(-a / 5.0)
	out.split = 0.025 * exp(-a / 10.0)
	out.lines = 0.9 * exp(-a / 14.0)
	out.clear = 0.1 + 0.2 * smoothstep(0.0, 20.0, a)
	out.vignette = 0.25
	return out


# game: the lab's crowd (_place_enemies, enemy()) is left out: the core moves the enemies.


# ---------------------------------------------------------------- the eruption

## The side wave's distance from the line, ae ticks after its section erupts.
func wave_reach(ae: float) -> float:
	return 0.35 + 2.9 * (1.0 - exp(-ae / 16.0))


func _wave_time(dist: float) -> float:
	var k := clampf((dist - 0.35) / 2.9, 0.0, 0.98)
	return -16.0 * log(1.0 - k)


## A smooth, uneven height along the line (0.75 to 1.25).
func _swell(u: float) -> float:
	return 1.0 + 0.14 * sin(u * 23.0 + 0.4) + 0.08 * sin(u * 51.0 + 1.3) + 0.04 * sin(u * 97.0)


## The wall's top torn into tongues: sharp peaks, shallow notches between them, flickering; lower toward the ends.
func _tongue(u: float, t: float) -> float:
	var crest := 1.0 - 0.5 * pow(absf(sin(u * PI * 11.0 + 0.7 + 0.4 * sin(u * 13.0))), 0.7)
	var ends := 0.45 + 0.55 * smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.93, u)
	return crest * ends * (1.0 + 0.06 * sin(t * 0.35 + u * 47.0))


## The wall's height and half width at u, ae ticks after its section erupts (before: the groove's bulge).
func wall_size(u: float, t: float) -> Vector2:
	var ae := t - erupt_at(u)
	if t < BOOM:
		var lit := smoothstep(u + 0.04, u - 0.04, fuse(t))
		return Vector2((0.05 + 0.04 * sin(t * 0.8 + u * 30.0)) * lit, 0.09 * lit)
	if ae < 0.0:
		return Vector2(0.09, 0.09)
	var h := WALL * _swell(u) * (1.0 - exp(-ae / 4.5)) * (1.0 + 0.12 * exp(-pow(ae - 9.0, 2.0) / 20.0))
	h *= 1.0 - pow(smoothstep(20.0, 74.0, ae), 0.8)
	var w := 0.1 + WIDE * (1.0 - exp(-ae / 7.0)) + 0.7 * smoothstep(24.0, 74.0, ae)
	return Vector2(h, w)


# a geyser's height ae ticks after it bursts
func _geyser_height(index: int, ae: float) -> float:
	if ae < 0.0:
		return 0.0
	var top := GEYSER * (0.85 + 0.3 * _hash(index, 7))
	if ae < 20.0:
		return top * (1.0 - exp(-ae / 5.5)) / (1.0 - exp(-20.0 / 5.5))
	return top * (1.0 - smoothstep(20.0, 64.0, ae))


func _draw_wall(t: float) -> void:
	if t < FUSE_FROM or t > BOOM + CASCADE + 120.0:
		return
	# half profile, foot to top: (share of the half width, share of the height); the crown flares out near the top
	var half := [Vector2(0.62, 0.0), Vector2(0.46, 0.24), Vector2(0.42, 0.52), Vector2(0.55, 0.78), Vector2(0.52, 0.92),
			Vector2(0.28, 0.99), Vector2(0.1, 1.02), Vector2(0.0, 1.03)]
	var rows: Array = []
	var colors: Array = []
	for col in range(COLS):
		var u := float(col) / (COLS - 1)
		var size := wall_size(u, t)
		if t >= BOOM:
			size.x *= _tongue(u, t)
		var base := trail(u)
		var side := across(u)
		var row := PackedVector3Array()
		var tint := PackedColorArray()
		for s in [-1.0, 1.0]:
			for q in range(half.size()):
				var k: int = q if s < 0.0 else half.size() - 1 - q
				if s > 0.0 and k == half.size() - 1:
					continue # the top point is shared
				var p: Vector2 = half[k]
				var torn := 1.0 + 0.12 * sin(u * 61.0 + t * 0.21 + k) * p.y
				var h := size.x * p.y * torn
				row.append(base + side * (s * size.y * p.x * (1.0 + 0.1 * sin(u * 37.0 + t * 0.15))) + Vector3.UP * h)
				var foam := smoothstep(0.7, 1.0, p.y) * 0.85 + 0.25 * (1.0 - smoothstep(0.0, 0.2, p.y))
				tint.append(Color(foam, 0.45 * p.y + 0.15, 0.3, 1.0))
		rows.append(row)
		colors.append(tint)
	_ww.grid(rows, colors)
	if t >= BOOM:
		_draw_side_waves(t)


# two waves rolling out from the line, one each side, leaning outward with a foam lip
func _draw_side_waves(t: float) -> void:
	var prof := [Vector2(-0.55, 0.0), Vector2(-0.3, 0.35), Vector2(-0.08, 0.78), Vector2(0.1, 1.0), Vector2(0.3, 0.9),
			Vector2(0.4, 0.62), Vector2(0.34, 0.4)]
	for s in [-1.0, 1.0]:
		var rows: Array = []
		var colors: Array = []
		for col in range(48):
			var u := float(col) / 47.0
			var ae := t - erupt_at(u)
			var torn := 0.7 + 0.3 * sin(u * 37.0 + s * 2.0) * sin(u * 11.0 + 1.0)
			var h := 0.62 * smoothstep(0.0, 8.0, ae) * (1.0 - smoothstep(22.0, 64.0, ae)) * torn * smoothstep(0.0, 0.06, u) * smoothstep(1.0, 0.92, u)
			var d := wave_reach(maxf(ae, 0.0))
			var base := trail(u)
			var side: Vector3 = across(u) * s
			var row := PackedVector3Array()
			var tint := PackedColorArray()
			for p: Vector2 in prof:
				row.append(base + side * (d + p.x * (0.4 + 0.6 * h)) + Vector3.UP * (h * p.y))
				tint.append(Color(smoothstep(0.7, 1.0, p.y) + 0.2, 0.5 * p.y, 0.4, 1.0))
			rows.append(row)
			colors.append(tint)
		_ww.grid(rows, colors)


func _draw_geysers(t: float) -> void:
	if t < BOOM:
		return
	for index in range(GEYSERS.size()):
		var u: float = GEYSERS[index] + 0.03 * (_hash(index, 3) - 0.5)
		var ae := t - erupt_at(u) - 3.0
		var h := _geyser_height(index, ae)
		if h < 0.05:
			continue
		var base := trail(u) + across(u) * 0.12 * (_hash(index, 5) - 0.5)
		var thin := 1.0 - 0.5 * smoothstep(20.0, 64.0, ae)
		var path := PackedVector3Array()
		var radii := PackedFloat32Array()
		var foam := PackedFloat32Array()
		for k in range(12):
			var s := k / 11.0
			var sway := Vector3(sin(s * 4.0 + t * 0.2 + index), 0.0, cos(s * 3.0 + t * 0.17 + index)) * 0.05 * s
			path.append(base + Vector3.UP * (h * s) + sway)
			radii.append(lerpf(0.32, 0.02, pow(s, 1.6)) * thin * (1.0 + 0.12 * sin(s * 9.0 - t * 0.5)))
			foam.append(0.2 + 0.75 * smoothstep(0.55, 1.0, s))
		_tube(_w, path, radii, foam, 10, 0.3)


# ---------------------------------------------------------------- the ball, beam and rings

func _draw_orb(t: float) -> void:
	var r := orb_radius(t)
	if r < 0.004:
		return
	var c := orb_at(t)
	_sphere(_w, c, r, 0.35 + 0.4 * smoothstep(SWELL_END, FIRE, t), t)
	# rings of water spinning round the ball, tighter and faster as it is crushed
	var on := smoothstep(GATHER + 16.0, GATHER + 36.0, t) * (1.0 - smoothstep(OFF, OFF + DROP, t))
	if on <= 0.01:
		return
	var spin := t * (0.12 + 0.2 * smoothstep(SWELL_END, FIRE, t))
	for k in range(3):
		var tilt := Basis(Vector3(1, 0, 0), 0.5 + k * 1.05).rotated(Vector3.UP, k * 2.1 + spin * (0.3 + 0.2 * k))
		var radius := r * (1.7 + 0.25 * k) + 0.05
		var path := PackedVector3Array()
		var radii := PackedFloat32Array()
		var foam := PackedFloat32Array()
		for q in range(33):
			var a := TAU * q / 32.0 + spin * (1.6 + 0.4 * k) * (1.0 if k % 2 == 0 else -1.0)
			path.append(c + tilt * Vector3(cos(a), 0.0, sin(a)) * radius)
			var taper := 0.5 + 0.5 * sin(TAU * q / 32.0 * 2.0 + t * 0.3)
			radii.append((0.008 + 0.012 * taper) * on)
			foam.append(0.55)
		_tube(_w, path, radii, foam, 6, 1.0)


func _draw_beam(t: float) -> void:
	var ends := beam_ends(t)
	if ends.is_empty():
		return
	var top: Vector3 = ends[0]
	var bottom: Vector3 = ends[1]
	var axis := bottom - top
	var length := axis.length()
	if length < 0.02:
		return
	var dir := axis / length
	var side := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
	var up2 := side.cross(dir)
	var strength := smoothstep(FIRE - REACH, FIRE - REACH + 2.0, t) * (1.0 + 0.6 * exp(-maxf(t - FIRE, 0.0) / 6.0))
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var glow := PackedFloat32Array()
	var foam := PackedFloat32Array()
	for k in range(24):
		var s := k / 23.0
		var wob := (side * sin(s * 17.0 + t * 1.3) + up2 * cos(s * 13.0 + t * 1.1)) * 0.006
		path.append(top + axis * s + wob)
		radii.append(0.013 * (1.0 + 0.15 * sin(s * 40.0 - t * 1.7)) * (0.85 + 0.3 * s))
		glow.append(0.075 * (0.8 + 0.5 * s))
		foam.append(0.2)
	_tube(_w, path, radii, foam, 8, 1.0)
	_tube(_bw, path, glow, foam, 14, 1.0, strength)
	# two strands of water twisting round it
	for strand in range(2):
		var hx := PackedVector3Array()
		var hr := PackedFloat32Array()
		var hf := PackedFloat32Array()
		for k in range(60):
			var s := k / 59.0
			var a := s * length * 7.0 - t * 0.55 + PI * strand
			var r := 0.034 + 0.008 * sin(s * 11.0 + t * 0.4)
			hx.append(top + axis * s + (side * cos(a) + up2 * sin(a)) * r)
			hr.append(0.0055 * minf(1.0, minf(s * 8.0, (1.0 - s) * 8.0) + 0.2))
			hf.append(0.5)
		_tube(_w, hx, hr, hf, 5, 1.0)
	# pressure rings racing down it
	if t >= FIRE and t < OFF:
		var age := fmod(t - FIRE, 8.0)
		for wave in range(2):
			var s := (age + wave * 8.0) / 16.0
			var ring_c := top + axis * s
			var rr := 0.04 + 0.04 * s
			var path2 := PackedVector3Array()
			var radii2 := PackedFloat32Array()
			var foam2 := PackedFloat32Array()
			for q in range(25):
				var a := TAU * q / 24.0
				path2.append(ring_c + (side * cos(a) + up2 * sin(a)) * rr)
				radii2.append(0.006 * (1.0 - s * 0.6))
				foam2.append(0.95)
			_tube(_w, path2, radii2, foam2, 5, 1.0)


# ---------------------------------------------------------------- drops

## Every drop that flies, planned once: [origin, velocity m/s, spawn tick, size]: the rooster tail where the beam hits,
## bubbles thrown up by the fuse, the eruption's spray and the geysers' rain.
func _plan_drops() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2302
	_plan.clear()
	for j in range(220): # the rooster tail: thrown back and out from where the beam hits
		var s := FIRE + SWEEP * float(j) / 220.0 + rng.randf() * 0.2
		var u := contact_u(s)
		var v := -along(u) * rng.randf_range(0.6, 2.8) + across(u) * rng.randf_range(-2.4, 2.4) + Vector3.UP * rng.randf_range(2.0, 4.8)
		_plan.append({"at": trail(u) + Vector3.UP * 0.03, "v": v, "s": s, "size": rng.randf_range(0.018, 0.05)})
	for j in range(90): # bubbles bursting from the lit groove
		var u := rng.randf()
		var s := lerpf(FUSE_FROM, BOOM - 4.0, u / 1.08) + rng.randf_range(0.0, 40.0)
		if s > BOOM - 2.0:
			continue
		var v := across(u) * rng.randf_range(-0.4, 0.4) + Vector3.UP * rng.randf_range(0.8, 1.7)
		_plan.append({"at": trail(u), "v": v, "s": s, "size": rng.randf_range(0.015, 0.03)})
	for j in range(380): # the eruption's spray, up and out from the whole line
		var u := rng.randf()
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var v := across(u) * side * rng.randf_range(0.6, 3.6) + Vector3.UP * rng.randf_range(3.0, 7.8) + along(u) * rng.randf_range(-0.6, 0.6)
		var at := trail(u) + across(u) * side * rng.randf_range(0.0, 0.3)
		_plan.append({"at": at, "v": v, "s": erupt_at(u) + rng.randf_range(0.0, 12.0), "size": rng.randf_range(0.025, 0.075)})
	for index in range(GEYSERS.size()): # rain off the geysers' tops as they peak and fall
		var u: float = GEYSERS[index] + 0.03 * (_hash(index, 3) - 0.5)
		for j in range(26):
			var ae := rng.randf_range(16.0, 40.0)
			var top := trail(u) + Vector3.UP * _geyser_height(index, ae)
			var a := rng.randf() * TAU
			var v := Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.4, 1.8) + Vector3.UP * rng.randf_range(-0.2, 1.6)
			_plan.append({"at": top, "v": v, "s": erupt_at(u) + 3.0 + ae, "size": rng.randf_range(0.03, 0.065)})
	for j in range(60): # the charge: cycle, offset, size, seed
		var cycle := rng.randf_range(26.0, 40.0)
		_charge.append(Vector4(cycle, rng.randf_range(0.0, cycle), rng.randf_range(0.03, 0.075), rng.randf_range(1.0, 99.0)))
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	_drops.mesh = _bead()
	_drops.instance_count = _plan.size() + _charge.size()
	var node := MultiMeshInstance3D.new()
	node.multimesh = _drops
	node.material_override = _skin
	node.custom_aabb = AABB(Vector3(-4, -1, -8), Vector3(18, 12, 16))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _draw_drops(t: float) -> void:
	var hidden := Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -20, 0))
	var n := 0
	for d in _plan:
		var s := (t - float(d["s"])) / 60.0
		var xf := hidden
		if s >= 0.0 and s < 2.5:
			var v: Vector3 = d["v"]
			var p: Vector3 = d["at"] + v * s
			p.y -= 0.5 * G * s * s
			if p.y > -0.02:
				var vel := v - Vector3.UP * G * s
				xf = _stretched(p, vel, d["size"])
		_drops.set_instance_transform(n, xf)
		n += 1
	# the charge: drops lift off the ground all round the caster and are pulled ever faster into the ball
	var on := t >= GATHER and t < FIRE - 6.0
	for k in range(_charge.size()):
		var c := _charge[k]
		var xf := hidden
		if on:
			var trip := floorf((t + c.y) / c.x)
			var u := fmod(t + c.y, c.x) / c.x
			var start := trip * c.x - c.y
			if start >= GATHER - c.x * 0.5 and start + c.x < FIRE - 4.0:
				var a := _hash(int(trip) * 31 + k, 1) * TAU
				var r := 0.6 + 1.6 * _hash(int(trip) * 31 + k, 2)
				var from := Vector3(cos(a) * r, 0.0, sin(a) * r)
				var to := orb_at(t)
				var mid := from.lerp(to, 0.5) + Vector3.UP * 0.3 + (from - to).cross(Vector3.UP).normalized() * 0.4 * (_hash(k, 3) - 0.5)
				var e := pow(u, 1.8)
				var p := from.lerp(mid, e).lerp(mid.lerp(to, e), e)
				var vel := (mid.lerp(to, e) - from.lerp(mid, e)) * (1.0 + 4.0 * u)
				var size := c.z * (1.0 - 0.6 * u) * smoothstep(0.0, 0.08, u)
				xf = _stretched(p, vel, size)
		_drops.set_instance_transform(n, xf)
		n += 1


func _stretched(p: Vector3, vel: Vector3, size: float) -> Transform3D:
	var speed := vel.length()
	if speed < 0.01:
		return Transform3D(Basis.from_scale(Vector3.ONE * size), p)
	var y := vel / speed
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	var stretch := 1.0 + minf(speed * 0.18, 1.6)
	return Transform3D(Basis(x * size / sqrt(stretch), y * size * stretch, z * size / sqrt(stretch)), p)


# ---------------------------------------------------------------- mist, glows, lights

func _draw_mist(t: float) -> void:
	# mist billowing where the beam hits, trailing behind it
	if t >= FIRE:
		for j in range(48):
			var s := FIRE + SWEEP * j / 48.0
			var a := t - s
			if s > OFF or a < 0.0 or a > 48.0:
				continue
			var u := contact_u(s)
			var k := a / 48.0
			var drift := -along(u) * 0.3 * k + across(u) * 0.25 * (_hash(j, 1) - 0.5) + Vector3.UP * (0.15 + 0.7 * k)
			_puff(trail(u) + drift, 0.007 + 0.012 * k, 0.55 * (1.0 - k) * smoothstep(0.0, 4.0, a), MIST, _hash(j, 2) * TAU + a * 0.02)
	# steam off the lit groove while the fuse runs
	if t >= FUSE_FROM and t < BOOM:
		var lit := fuse(t)
		for j in range(36):
			var u := float(j) / 35.0
			if u > lit:
				break
			var a := fmod(t * 0.7 + _hash(j, 3) * 40.0, 40.0) / 40.0
			_puff(trail(u) + Vector3.UP * (0.05 + 0.5 * a), 0.004 + 0.006 * a, 0.35 * sin(PI * a), MIST, _hash(j, 4) * TAU)
	# the eruption's mist: billows along the line that rise and spread
	if t >= BOOM:
		for j in range(56):
			var u := float(j) / 55.0
			var a := t - erupt_at(u) - 4.0 * _hash(j, 5)
			if a < 0.0 or a > 110.0:
				continue
			var k := a / 110.0
			var side := across(u) * (_hash(j, 6) - 0.5) * 2.0 * (0.5 + 2.2 * k)
			_puff(trail(u) + side + Vector3.UP * (0.4 + 1.6 * sqrt(k) * (0.5 + _hash(j, 7))), 0.014 + 0.03 * sqrt(k),
					0.6 * (1.0 - k) * smoothstep(0.0, 6.0, a), MIST, _hash(j, 8) * TAU + a * 0.01)


func _lights(t: float) -> void:
	var r := orb_radius(t)
	if r > 0.0:
		_glow(orb_at(t), 0.3 + 2.2 * r + 0.3 * smoothstep(SWELL_END, FIRE, t), 0.45 + 0.4 * smoothstep(SWELL_END, FIRE, t))
	var ends := beam_ends(t)
	if not ends.is_empty():
		_glow(ends[1] + Vector3.UP * 0.06, 0.42 + 0.35 * exp(-maxf(t - FIRE, 0.0) / 5.0), 0.85)
	if t >= BOOM:
		var a := t - BOOM
		for k in range(6):
			var u := (k + 0.5) / 6.0
			var ae := t - erupt_at(u)
			if ae >= 0.0:
				_glow(trail(u) + Vector3.UP * 1.0, 1.4 + 1.2 * (1.0 - exp(-ae / 4.0)), 0.75 * exp(-ae / 7.0))
	# game: the lab's three lamps are left out (see the header)


func _draw_floor(t: float) -> void:
	_floor.set_shader_parameter("flow", t)
	_floor.set_shader_parameter("cut", contact_u(t) if t >= FIRE else 0.0)
	var glow := 0.0
	if t >= FIRE and t < BOOM:
		glow = lerpf(1.0, 0.45, smoothstep(OFF, OFF + 20.0, t))
	_floor.set_shader_parameter("glow", glow)
	_floor.set_shader_parameter("fuse", fuse(t))
	_floor.set_shader_parameter("pulse", 0.5 + 0.5 * sin(t * 0.9))
	var a := t - BOOM
	_floor.set_shader_parameter("boom", clampf(a / CASCADE, 0.0, 1.0) * 1.06 if a >= 0.0 else -1.0)
	_floor.set_shader_parameter("sheet", 0.4 + 2.6 * (1.0 - exp(-maxf(a, 0.0) / 18.0)))
	_floor.set_shader_parameter("wet", 1.0 - smoothstep(90.0, AFTER, a) if a >= 0.0 else 0.0)


# ---------------------------------------------------------------- per tick

func sample(t: float) -> void:
	_used = [0, 0]
	_skin.set_shader_parameter("flow", t)
	_wall_skin.set_shader_parameter("flow", t)
	_wall_skin.set_shader_parameter("erode", smoothstep(BOOM + 44.0, BOOM + CASCADE + 96.0, t) if t >= BOOM else 0.0)
	_wall_skin.set_shader_parameter("base_foam", 0.3)
	_light.set_shader_parameter("flow", t)
	_draw_orb(t)
	_draw_beam(t)
	_draw_geysers(t)
	_draw_wall(t)
	_w.flush(_water)
	_ww.flush(_wall)
	_bw.flush(_beam)
	_draw_drops(t)
	_draw_mist(t)
	_lights(t)
	_draw_floor(t)
	for i in range(_used[0], _puffs.size()):
		_puffs[i].visible = false
	for i in range(_used[1], _glows.size()):
		_glows[i].visible = false


# ---------------------------------------------------------------- geometry helpers

## A tube along path into buffer m: radii per point, foam per point, `sides` round; still (COLOR.b) 1 keeps the skin's
## churn off thin things; strength goes into COLOR.a (the beam light reads it).
func _tube(m: Mesh3, path: PackedVector3Array, radii: PackedFloat32Array, foam: PackedFloat32Array, sides: int, still: float, strength := 1.0) -> void:
	var rows: Array = []
	var colors: Array = []
	var count := path.size()
	var ref := Vector3.UP
	for k in range(count):
		var tangent := (path[mini(k + 1, count - 1)] - path[maxi(k - 1, 0)]).normalized()
		if absf(tangent.dot(ref)) > 0.95:
			ref = Vector3.RIGHT
		var side := tangent.cross(ref).normalized()
		var up2 := side.cross(tangent)
		var row := PackedVector3Array()
		var tint := PackedColorArray()
		for q in range(sides + 1):
			var a := TAU * q / sides
			row.append(path[k] + (side * cos(a) + up2 * sin(a)) * radii[k])
			tint.append(Color(foam[k], 0.6, still, strength))
		rows.append(row)
		colors.append(tint)
	m.grid(rows, colors)


## A lumpy ball of water into buffer m.
func _sphere(m: Mesh3, c: Vector3, r: float, foam: float, t: float) -> void:
	var rows: Array = []
	var colors: Array = []
	for la in range(11):
		var th := PI * la / 10.0
		var row := PackedVector3Array()
		var tint := PackedColorArray()
		for lo in range(17):
			var ph := TAU * lo / 16.0
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var bulge := 1.0 + 0.07 * sin(d.x * 5.0 + t * 0.31) * sin(d.y * 4.0 - t * 0.27) + 0.04 * sin(d.z * 7.0 + t * 0.5)
			row.append(c + d * r * bulge)
			tint.append(Color(foam * (0.6 + 0.4 * smoothstep(0.2, 1.0, d.y)), 0.7, 1.0, 1.0))
		rows.append(row)
		colors.append(tint)
	m.grid(rows, colors)


# a unit ball of water with vertex colours, for the drops
func _bead() -> ArrayMesh:
	var m := Mesh3.new()
	var rows: Array = []
	var colors: Array = []
	for la in range(7):
		var th := PI * la / 6.0
		var row := PackedVector3Array()
		var tint := PackedColorArray()
		for lo in range(11):
			var ph := TAU * lo / 10.0
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			row.append(d)
			tint.append(Color(0.3 + 0.5 * smoothstep(0.3, 1.0, d.y), 0.85, 1.0, 1.0))
		rows.append(row)
		colors.append(tint)
	m.grid(rows, colors)
	var mesh := ArrayMesh.new()
	m.flush(mesh)
	return mesh


func _hash(key: int, salt: int) -> float:
	return fposmod(sin(key * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


func _build_pools() -> void:
	var wisp: Texture2D = VOID.wisp_texture() # game: the shared wisp (made once, ~6 ms)
	for i in range(200):
		var sprite := Sprite3D.new()
		sprite.texture = wisp
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.shaded = false
		sprite.render_priority = 1
		sprite.visible = false
		add_child(sprite)
		_puffs.append(sprite)
	var radial := GradientTexture2D.new()
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(0.5, 0.5)
	radial.fill_to = Vector2(1.0, 0.5)
	radial.width = 128
	radial.height = 128
	radial.gradient = Gradient.new()
	radial.gradient.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
	radial.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(0.7, 0.95, 1, 0.7), Color(0.3, 0.75, 1, 0.22), Color(0.2, 0.6, 1, 0)])
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	for i in range(10):
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		paint.albedo_texture = radial
		paint.no_depth_test = true
		paint.render_priority = 5
		var node := MeshInstance3D.new()
		node.mesh = quad
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)
		_glows.append(node)


func _puff(at: Vector3, size: float, alpha: float, color: Color, turn: float) -> void:
	if alpha <= 0.01 or _used[0] >= _puffs.size():
		return
	var sprite := _puffs[_used[0]]
	_used[0] += 1
	sprite.visible = true
	sprite.position = at
	sprite.pixel_size = size
	sprite.rotation.z = turn
	sprite.modulate = Color(color, alpha)


func _glow(at: Vector3, radius: float, alpha: float) -> void:
	if alpha <= 0.01 or _used[1] >= _glows.size():
		return
	var node := _glows[_used[1]]
	_used[1] += 1
	node.visible = true
	node.position = at
	node.scale = Vector3.ONE * radius
	(node.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, alpha)


# ---------------------------------------------------------------- the caster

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


## The caster at tick t: [torso twist, forward lean (radians), right palm, left palm, squash]. The palms tremble with
## the strain while the ball is crushed.
func body(t: float) -> Array:
	var out := _keyed(body_keys, clampf(t, 0.0, body_keys[-1][0]))
	var strain := smoothstep(SWELL_END, FIRE, t) * (1.0 - smoothstep(FIRE, FIRE + 10.0, t)) + 0.4 * smoothstep(BOOM - 20.0, BOOM, t) * (1.0 if t < BOOM else 0.0)
	var jitter := Vector3(sin(t * 2.3), sin(t * 3.1 + 1.0), sin(t * 2.7 + 2.0)) * 0.008 * strain
	out[2] += jitter
	out[3] -= jitter
	return out


## Key poses: both palms raised over the head round the ball, crushing it; the right palm drives forward to aim and
## sweep the beam out while the left stays up holding the ball; both come back to the chest; the right fist rises,
## then hammers down at the detonation.
func _build_body() -> void:
	var guard := [0.0, 0.0, Vector3(0.2, 0.4, 0.2), Vector3(0.2, 0.42, -0.2), 1.0]
	body_keys = [[0.0] + guard,
		[6.0] + guard,
		[22.0, 0.0, -0.08, Vector3(0.06, 1.08, 0.14), Vector3(0.06, 1.08, -0.14), 1.05], # palms up round the ball
		[SWELL_END, 0.0, -0.1, Vector3(0.05, 1.12, 0.16), Vector3(0.05, 1.12, -0.16), 1.04],
		[FIRE - 6.0, 0.0, -0.14, Vector3(0.04, 1.06, 0.07), Vector3(0.04, 1.06, -0.07), 0.94], # crushing it
		[FIRE, 0.0, 0.12, Vector3(0.42, 0.92, 0.08), Vector3(0.0, 1.12, -0.1), 1.06], # right palm drives forward
		[OFF - 20.0, 0.0, 0.18, Vector3(0.52, 0.72, 0.06), Vector3(0.0, 1.1, -0.1), 1.02], # sweeping the beam out
		[OFF + 16.0, 0.0, -0.02, Vector3(0.18, 0.55, 0.1), Vector3(0.12, 0.5, -0.14), 1.0], # back to the chest
		[BOOM - 30.0, 0.0, -0.04, Vector3(0.16, 0.6, 0.1), Vector3(0.14, 0.48, -0.14), 1.0],
		[BOOM - 8.0, 0.0, -0.16, Vector3(0.06, 1.06, 0.12), Vector3(0.12, 0.45, -0.16), 0.95], # the fist rises
		[BOOM, 0.0, 0.34, Vector3(0.4, 0.24, 0.1), Vector3(0.1, 0.5, -0.18), 0.86], # and hammers down
		[BOOM + 34.0, 0.0, 0.24, Vector3(0.38, 0.3, 0.1), Vector3(0.12, 0.5, -0.18), 0.92],
		[BOOM + 100.0] + guard]
