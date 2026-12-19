extends "res://vfx/spells/spell_effect.gd"
## M6.5d · Star Pillar: Fire 24 · Star Pillar from the lab (lab/spikes/fire-24-star-pillar/pillar_fx.gd at 8101e31,
## approved), look B (solar plasma), ported beat for beat; everything below the game section is the lab's code,
## unchanged except where marked "game:".
## game: the effect tick is the cast's own tick until its field spawns (the action's windup, 58: LAUNCH, the thrust),
## then 58 + the field's age: the field's eruption burst (the game's damage) lands at 192, the lab's ERUPT, and its
## pillar bursts tick through the pillar. This node stands where the cast began, turned toward the aim; CENTRE (where
## the star comes down) is the field's position once it spawns, as the star sets off. As Fire Meteor (meteor.gd): the
## tongues go into the game's flame buffer, the circle and the scorch on the ground layer, the full-screen pass on
## main's spell screen layer. Left out (non-goals): the lab's crowd (enemy(): shrinking from the star, lifted and spun
## up the pillar, thrown clear), its light, the camera rising and tilting up the pillar (rise(), tilt(): the game's
## camera only zooms) and the caster's poses (body() is kept for palms(): where the fire gathers and the star forms).
## 1 unit = the lab's metre = 64 game px.
## The lab's timeline:
## Fire 24 · Star Pillar, a fire move the owner described (2026-12-18): "user will cast a compressed fire (it will move
## slowly as a small light/star instead of fire)" and "upon impact, it will summon or expanded into a pillar of flames
## for 2s", and "make it extraordinary".
##   gather (0-40): fire is drawn in out of the air and up off the floor in streams, spiralling into the caster's palms;
##   compress (40): the palms crush it into a star, a pop of light; the world dims, as if the star drank its light;
##   travel (58-178): the palms thrust and the star drifts slowly out over the crowd, a white-hot point with turning rays,
##       shedding sparks, its light gliding over the floor; the enemies shrink from it;
##   touchdown (178): it sinks into the ground; a circle of fire draws itself round the spot and light wells up in it;
##   eruption (192): impact frames and a freeze, then a pillar of fire roars up out of the circle, taller than the frame,
##       white-hot at its heart and swirling, sparks racing up it, a wave of fire rolling out over the floor; the enemies
##       inside are lifted and spun up in it;
##   end (312, 2 s later): the pillar is cut off at the ground and lifts away into the sky, blooming at the top; the
##       enemies drop out of it and are thrown clear; embers rain; the circle smoulders.
## Look: the fire looks the owner accepted on Earth 22 and Fire 23, B (Fire 18 C solar plasma, the default) and C (Fire
## 19 sunfire), on Fire 14's flame renderer; the star is drawn as light (star.gdshader), not fire. Everything is planned
## up front and placed by formula, so sample(t) can draw any tick (60 per second). Frame: +X toward the crowd, origin at
## the caster's feet, 1 unit = 1 m = 100 px.

const HERE := "res://vfx/spells/fire/" # game: the shaders Fire 23 and 24 share
var CENTRE := Vector3(4.6, 0.0, 0.0) # where the star comes down and the pillar stands (game: the field, from its spawn)
const FORM := 40.0 # the star is crushed into being
const LAUNCH := 58.0 # thrust: the star sets off
const HIT := 178.0 # it touches down (2 s of travel)
const ERUPT := 192.0 # the pillar erupts
const HOLD := 6.0 # clip ticks frozen at the eruption
const PILLAR := 120.0 # 2 s
const END := ERUPT + PILLAR
const AFTER := 140.0
const R := 1.1 # m, the pillar's radius
const TALL := 15.0 # m, about how high the pillar reaches (where its smoke and its bloom are)
const SURGES := [40.0, 80.0] # ticks into the pillar: it surges again, twice
const LIFT := 1.5 # m: enemies inside this are lifted up the pillar
const PUSH := 3.2 # m: enemies inside this are thrown back
const STAR := 1.35 # m, the star's quad
const MID := 0.4
const LIE := 0.13
const G := 9.8
const MAX_FLAME := 6400
const MAX_SMOKE := 420
const MAX_EMBER := 3000
const GUARD := [0.0, 0.0, Vector3(0.2, 0.4, 0.2), Vector3(0.2, 0.42, -0.2), 1.0] # twist, lean, right palm, left palm, squash

## The flame texture: the two looks the owner accepted ("Both is good" on Earth 22, both accepted on Fire 23).
const LOOKS := [
	{"name": "B · solar plasma (Fire 18 C)", "flame": "flame_plasma.gdshader", "plasma_tex": "res://vfx/spells/fire/plasma.png"},
] # game: look B only (the owner's default); its composite is the game's flame buffer's

@export var fire_look := 0 ## an index into LOOKS
var eye: Camera3D
var body_keys: Array = []
var _rng := RandomNumberGenerator.new()
var _flames: Array[Dictionary] = []
var _smokes: Array[Dictionary] = []
var _embers: Array[Dictionary] = []
var _mm_flame: MultiMesh
var _mm_smoke: MultiMesh
var _mm_ember: MultiMesh
var _star := MeshInstance3D.new()
var _star_skin := ShaderMaterial.new()
var _crater: ShaderMaterial
var _glow: ShaderMaterial
var _shaders: Array[ShaderMaterial] = [] # every material with a clock


func _ready() -> void:
	_rng.seed = 2401
	ground = true # game: the circle and the scorch are on the floor
	flamed = true # game: the tongues go into the game's flame buffer
	_build_body()
	_build_ground()
	_mm_smoke = _mm("res://vfx/fire/smoke.gdshader", MAX_SMOKE, 1, {"tint": Vector3(0.09, 0.065, 0.06), "strength": 0.5})
	var look: Dictionary = LOOKS[fire_look]
	var textures := {}
	for key in ["noise_tex", "plasma_tex"]:
		if look.has(key):
			textures[key] = load(look[key])
	_mm_flame = _mm(look.flame, MAX_FLAME, FLAME_LAYER, textures) # game: the flame buffer's layer
	_mm_ember = _mm("res://vfx/fire/ember.gdshader", MAX_EMBER, 1, {})
	# game: planned at the first update (the gathering) and when the field spawns (CENTRE)
	_star_skin.shader = load(HERE + "star.gdshader")
	_star_skin.set_shader_parameter("size", STAR)
	_star_skin.render_priority = 10
	_shaders.append(_star_skin)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_star.mesh = quad
	_star.material_override = _star_skin
	_star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_star.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	add_child(_star) # game: the light is left out (see the header)

# ---------------------------------------------------------------- game: driven by the cast and the field

const GROUND := preload("res://vfx/water/layers.gd").GROUND
const FLAME_LAYER := 4 # flame.gd: drawn by the flame buffer's camera
const MAX_SHAKE_PX := 14.0 # feedback.gd max_shake_px: its offset is trauma² times this
const SHAKE_PX := 0.67 * 1.2 * 64.0 # the lab shake's typical offset per unit of amplitude, in game px

var _ground_nodes: Array[MeshInstance3D] = []
var _placed := false
var _planned := false
var _erupt_raw := -1.0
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
	if _cancelled or (field.is_empty() and s.action != "star_pillar"):
		visible = false
		return
	visible = true
	if not _placed:
		_placed = true
		position = at(s.caster)
		var to: Vector2 = s.aim_point - s.caster
		basis = Basis(Vector3.UP, atan2(-to.y, to.x) if to.length() > 1.0 else 0.0)
		_plan_gather()
		_post = screen_pass(load(HERE + "post.gdshader"))
	var t := minf(float(s.t), LAUNCH - 0.01) if field.is_empty() else LAUNCH + float(field.age)
	if not field.is_empty() and not _planned:
		_planned = true
		CENTRE = to_local(at(field.pos))
		CENTRE.y = 0.0
		for node in _ground_nodes:
			node.position = CENTRE + Vector3.UP * node.position.y
		_plan_fire()
	if t >= ERUPT and _erupt_raw < 0.0:
		_erupt_raw = s.raw
		if _big:
			freeze = HOLD
	_t = t
	# raw: the lab's clip ticks, which run on through the freeze (none without Big hits)
	var raw := t
	if t >= ERUPT:
		raw = ERUPT + (float(s.raw) - _erupt_raw) if _big else t + HOLD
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


# The lab stage's _draw_post (game: on main's spell screen layer; the impact frames and the flashes are Big hits).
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
	return END + AFTER


func warp(raw: float) -> float:
	if raw < ERUPT:
		return raw
	if raw < ERUPT + HOLD:
		return ERUPT
	return raw - HOLD


func unwarp(t: float) -> float:
	return t if t <= ERUPT else t + HOLD


func phase(t: float) -> String:
	if t < FORM:
		return "gather"
	if t < LAUNCH:
		return "compress"
	if t < HIT:
		return "travel"
	if t < ERUPT:
		return "touchdown"
	if t < END:
		return "pillar"
	return "aftermath"


## Still beats for capture.gd: [effect tick, extra clip ticks] (the impact frame is one tick into the freeze).
func stills() -> Array:
	return [[22.0, 0.0], [FORM + 3.0, 0.0], [LAUNCH + 40.0, 0.0], [HIT - 16.0, 0.0], [HIT + 10.0, 0.0], [ERUPT, 1.0],
			[ERUPT + 14.0, 0.0], [ERUPT + 80.0, 0.0], [END + 26.0, 0.0]]


## Where the palms meet, where the fire gathers and the star is held.
func palms(t: float) -> Vector3:
	var pose := body(t)
	return (pose[2] + pose[3]) * 0.5 + Vector3(0, 0.04, 0)


## The star's centre: held between the palms, then drifting slowly out over the crowd on a low arc and down into the
## ground at CENTRE; it sinks into the ground after the touchdown.
func star_at(t: float) -> Vector3:
	if t < LAUNCH:
		return palms(t) + Vector3(0.06, 0.0, 0.0)
	var from := palms(LAUNCH) + Vector3(0.06, 0.0, 0.0)
	if t < HIT:
		var u := (t - LAUNCH) / (HIT - LAUNCH)
		var go := 0.75 * u + 0.25 * u * u * (3.0 - 2.0 * u)
		var p := from.lerp(CENTRE, go)
		p.y = lerpf(from.y, 0.06, pow(go, 3.0)) + 0.32 * sin(PI * go) * (1.0 - go * 0.5) + 0.03 * sin(t * 0.21)
		p.z += 0.12 * sin(PI * go * 2.0)
		return p
	return CENTRE + Vector3.UP * lerpf(0.06, -0.05, smoothstep(HIT, HIT + 12.0, t))


## The star's brightness and flare.
func star_glow(t: float) -> Vector2:
	if t < FORM - 6.0:
		return Vector2.ZERO
	if t < HIT:
		var born := smoothstep(FORM - 6.0, FORM, t)
		var pop := 3.0 * exp(-maxf(t - FORM, 0.0) / 5.0) * float(t >= FORM)
		var breath := 0.08 * sin(t * 0.35)
		return Vector2(born * (1.0 + breath), pop)
	var a := t - HIT
	return Vector2(1.0 - smoothstep(4.0, 13.0, a), 2.4 * exp(-a / 3.0))


## How hard the pillar is surging `a` ticks after the eruption: 1 at each of SURGES, dying away.
func surge(a: float) -> float:
	var k := 0.0
	for s: float in SURGES:
		if a >= s and a < PILLAR:
			k = maxf(k, exp(-(a - s) / 9.0) * smoothstep(s, s + 2.0, a))
	return k


## The latest surge at or before `a` (0, the eruption, if none yet).
func last_surge(a: float) -> float:
	var at := 0.0
	for s: float in SURGES:
		if a >= s:
			at = s
	return at


## game: the lab's shake(t, raw) amplitude; the camera's trauma is set from it, the jitter is feedback's.
func _amp(t: float, raw: float) -> float:
	var amp := 0.003 * smoothstep(0.0, FORM, t) * float(t < FORM)
	if t >= FORM and t < FORM + 10.0:
		amp = 0.025 * exp(-(t - FORM) / 3.0)
	if t >= LAUNCH and t < HIT:
		amp = 0.003
	if t >= HIT and t < ERUPT:
		amp = 0.02 * exp(-(t - HIT) / 4.0) + 0.012 * smoothstep(HIT, ERUPT, t)
	var a := t - ERUPT
	if a >= 0.0:
		if raw < ERUPT + HOLD:
			amp = 0.08
		elif a < PILLAR:
			amp = 0.28 * exp(-a / 10.0) + 0.03 + 0.16 * surge(a)
		else:
			amp = 0.06 * exp(-(a - PILLAR) / 8.0) + 0.006 * exp(-(a - PILLAR) / 40.0)
	return amp


## The camera's size over its rest size: closing in a little on the star, pulled back for the pillar.
func zoom(t: float) -> float:
	var z := 1.0 - 0.06 * smoothstep(FORM, LAUNCH + 40.0, t)
	var a := t - ERUPT
	if a >= 0.0:
		z = lerpf(1.38, 1.1, smoothstep(PILLAR + 10.0, PILLAR + AFTER, a)) - 0.14 * exp(-a / 6.0)
	return z


## How far (units, up the frame) the camera rises to take in the pillar.
func rise(t: float) -> float:
	return 2.6 * smoothstep(ERUPT, ERUPT + 30.0, t) * (1.0 - 0.75 * smoothstep(END + 30.0, END + AFTER, t))


## How far (radians) a perspective camera tilts up to look up the pillar; the stage applies it to the low camera.
func tilt(t: float) -> float:
	return 0.19 * smoothstep(ERUPT, ERUPT + 26.0, t) * (1.0 - 0.8 * smoothstep(END + 30.0, END + AFTER, t))


func windiness(t: float) -> float:
	var a := t - ERUPT
	if a < 0.0:
		return 0.25 * smoothstep(0.0, FORM, t) * float(t < LAUNCH)
	return 0.9 * exp(-a / 25.0) + 0.3 * float(a < PILLAR)


## What post.gdshader draws at effect tick t (raw: clip ticks, for the impact frames inside the freeze). ring is in
## metres at CENTRE; the stage turns it into screen units.
func post(t: float, raw: float) -> Dictionary:
	var out := {"dark": 0.5 * smoothstep(10.0, FORM + 4.0, t), "sky": 0.0, "ring": 0.0, "ring_amp": 0.0, "split": 0.0, "flash": 0.0,
			"impact": 0.0, "shimmer": 0.0, "shimmer_r": 2.0}
	if t >= FORM:
		out.flash = 0.22 * exp(-(t - FORM) / 4.0)
	if t >= HIT:
		out.dark = lerpf(0.5, 0.62, smoothstep(HIT, ERUPT, t))
		out.flash = 0.3 * exp(-(t - HIT) / 4.0)
	var a := t - ERUPT
	if a < 0.0:
		return out
	var f := raw - ERUPT
	if f < HOLD:
		out.impact = 1.0 if f < 2.0 or (f >= 4.0 and f < 6.0) else 0.0
		out.flash = 0.0 if f < 4.0 else 0.6
		out.split = 0.02
		return out
	var burning := 1.0 - smoothstep(PILLAR, PILLAR + 50.0, a)
	out.dark = lerpf(0.12, 0.3, smoothstep(PILLAR, PILLAR + AFTER, a))
	out.sky = 0.55 * smoothstep(0.0, 12.0, a) * burning
	out.flash = 0.85 * exp(-a / 5.0) + 0.25 * exp(-maxf(a - PILLAR, 0.0) / 6.0) * float(a >= PILLAR)
	out.ring = 0.3 + 6.0 * (1.0 - exp(-a / 11.0))
	out.ring_amp = 0.055 * exp(-a / 13.0)
	out.split = 0.016 * exp(-a / 9.0)
	var s := last_surge(a)
	if s > 0.0 and a < PILLAR:
		out.ring = 0.3 + 4.5 * (1.0 - exp(-(a - s) / 10.0))
		out.ring_amp = 0.04 * exp(-(a - s) / 12.0)
		out.split = 0.012 * exp(-(a - s) / 8.0)
		out.flash += 0.3 * surge(a)
	out.shimmer = 0.011 * smoothstep(0.0, 8.0, a) * burning + 0.004 * (1.0 - burning) * (1.0 - smoothstep(PILLAR, PILLAR + AFTER, a))
	out.shimmer_r = 3.2
	return out


# game: the lab's crowd (_place_enemies, _lifted, enemy()) is left out: the core moves the enemies.


# ---------------------------------------------------------------- fire, smoke, embers (planned up front)

## A flame tongue: born at tick `born` at p0 with velocity v0 (m/s), slowed by drag, lifted by buoy (m/s²).
func _flame(born: float, p0: Vector3, v0: Vector3, drag: float, buoy: float, life: float, s0: float, s1: float, heat: float,
		op := 1.0) -> void:
	_flames.append({"born": born, "p0": p0, "v0": v0, "k": drag, "b": buoy, "life": life, "s0": s0, "s1": s1, "heat": heat, "op": op,
			"seed": _rng.randf(), "roll": _rng.randf()})


func _ember(born: float, p0: Vector3, v0: Vector3, life: float) -> void:
	_embers.append({"born": born, "p0": p0, "v0": v0, "life": life, "seed": _rng.randf()})


func _puff(born: float, p0: Vector3, v0: Vector3, k: float, b: float, life: float, s: float) -> void:
	_smokes.append({"born": born, "p0": p0, "v0": v0, "k": k, "b": b, "life": life, "s": s, "seed": _rng.randf()})


func _unit() -> Vector3:
	return Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()


## game: the travel, the circle, the pillar and after, once CENTRE is known (the gathering is planned at the cast).
func _plan_fire() -> void:
	_plan_travel()
	_plan_circle()
	_plan_pillar()
	_plan_after()


## Fire drawn in out of the air round the palms, spiralling inward, and streams of it pulled up off the floor round
## the caster, piling up into a ball of fire between the palms; ever more of it, ever hotter, until the palms crush it
## small and into the star.
func _plan_gather() -> void:
	for ti in range(0, int(FORM) - 2):
		var t := float(ti)
		var k := t / FORM
		var at := palms(minf(t + 18.0, FORM))
		var last := (FORM - 1.0 - t) / 60.0 # all of it is gone into the star by FORM
		for j in range(int(4.0 + 9.0 * k)):
			var dir := _unit()
			var swirl := dir.cross(Vector3.UP).normalized()
			var r := _rng.randf_range(0.55, 0.85)
			var life := minf(_rng.randf_range(0.26, 0.36), last)
			_flame(t + _rng.randf(), at + dir * r, -dir * r * 2.6 / life * 0.5 + swirl * 1.4, 0.9, 0.0, life, _rng.randf_range(0.36, 0.46),
					0.26, lerpf(0.85, 1.0, k))
		for j in range(int(2.0 + 4.0 * k)):
			var ang := _rng.randf() * TAU
			var p := Vector3(cos(ang), 0.0, sin(ang)) * _rng.randf_range(1.0, 1.5) + Vector3.UP * 0.1
			var to := (at - p).normalized()
			_flame(t + _rng.randf(), p, to * _rng.randf_range(3.5, 4.5) + to.cross(Vector3.UP) * 1.2, 1.0, 0.0, minf(_rng.randf_range(0.32, 0.42), last),
					0.42, 0.24, lerpf(0.8, 1.0, k))
		# the fire piling up between the palms, a ball that grows and then is crushed small
		var ball := lerpf(0.16, 0.42, k) * (1.0 - smoothstep(FORM - 12.0, FORM - 2.0, t))
		for j in range(4):
			_flame(t + _rng.randf(), palms(t) + _unit() * ball * 0.4, _unit() * 0.4, 1.0, 0.5, minf(_rng.randf_range(0.12, 0.18), last), ball, ball * 1.2, 1.0)
		if ti % 3 == 0:
			var from := at + _unit() * 0.7
			_ember(t, from, (at - from) * 3.0, minf(0.3, last))
	# the pop as it is crushed into a star: sparks burst out
	var at := palms(FORM)
	for i in range(70):
		_ember(FORM + _rng.randf_range(0.0, 2.0), at, _unit() * _rng.randf_range(2.0, 7.0), _rng.randf_range(0.3, 0.8))


## Sparks shed off the star as it drifts.
func _plan_travel() -> void:
	for ti in range(int(FORM), int(HIT)):
		var t := float(ti)
		var p := star_at(t)
		for j in range(2):
			_ember(t + _rng.randf(), p + _unit() * 0.05, _unit() * _rng.randf_range(0.3, 1.2) + Vector3.DOWN * 0.4, _rng.randf_range(0.35, 0.8))


## The touchdown: a circle of fire drawing itself round the spot, both ways round from the side the star came from,
## then burning low and ever higher until the eruption.
func _plan_circle() -> void:
	var sweep := 12.0
	for ti in range(int(HIT), int(ERUPT)):
		var t := float(ti)
		var a := t - HIT
		var drawn := minf(a / sweep, 1.0)
		for side: float in [-1.0, 1.0]:
			var ang := PI + side * PI * drawn
			for j in range(2):
				var o := ang + _rng.randf_range(-0.08, 0.08)
				_flame(t + _rng.randf(), CENTRE + Vector3(cos(o) * R, 0.12, sin(o) * R), Vector3(0, _rng.randf_range(1.5, 2.6), 0), 2.0, 2.0,
						_rng.randf_range(0.3, 0.45), 0.2, _rng.randf_range(0.42, 0.6), 1.0)
		for j in range(int(4.0 + 10.0 * drawn)):
			var o := PI + _rng.randf_range(-1.0, 1.0) * PI * drawn
			_flame(t + _rng.randf(), CENTRE + Vector3(cos(o) * R, 0.1, sin(o) * R), Vector3(0, _rng.randf_range(0.8, 1.8 + 2.0 * a / 14.0), 0), 2.0,
					1.5, _rng.randf_range(0.25, 0.4), 0.15, _rng.randf_range(0.3, 0.45) * (1.0 + 0.6 * a / 14.0), 0.9)
		if ti % 2 == 0:
			_ember(t, CENTRE + Vector3(_rng.randf_range(-0.6, 0.6), 0.05, _rng.randf_range(-0.6, 0.6)), Vector3(0, _rng.randf_range(1.0, 3.0), 0), 0.6)


## The pillar: a burst, a wave of fire rolling out over the floor, then for PILLAR ticks a swirling column born over
## the whole circle (a white-hot heart, licks round its foot, sparks racing up), cut off at the ground at END so the
## last of it lifts away into the sky and blooms at the top. A tube: every tongue keeps its size as it rises and the
## twist is gentle, so the pillar is as wide at the top as at its foot.
func _plan_pillar() -> void:
	# the burst
	for i in range(90):
		var r := sqrt(_rng.randf()) * R
		var ang := _rng.randf() * TAU
		var out := Vector3(cos(ang), 0.0, sin(ang))
		_flame(ERUPT + _rng.randf_range(0.0, 3.0), CENTRE + out * r + Vector3.UP * 0.3, Vector3.UP * _rng.randf_range(20.0, 30.0) + out * _rng.randf_range(1.0, 4.0),
				1.4, 3.0, _rng.randf_range(0.45, 0.7), 0.9, _rng.randf_range(1.6, 2.4), 1.0)
	# the wave of fire rolling out over the floor
	for ai in range(0, 30):
		var a := float(ai)
		var rr := R + 2.2 * (1.0 - exp(-a / 9.0))
		var speed := 2.2 / 9.0 * exp(-a / 9.0) * 60.0
		var u := a / 30.0
		var count := int(lerpf(22.0, 6.0, u))
		var turn := _rng.randf() * TAU
		for j in range(count):
			var ang := turn + TAU * (j + _rng.randf_range(-0.3, 0.3)) / count
			var out := Vector3(cos(ang), 0.0, sin(ang))
			_flame(ERUPT + a + _rng.randf(), CENTRE + out * rr + Vector3.UP * 0.15, out * speed * 0.5 + Vector3.UP * _rng.randf_range(1.5, 3.0), 3.0, 1.5,
					_rng.randf_range(0.25, 0.4), 0.4, _rng.randf_range(0.9, 1.3) * lerpf(1.0, 0.5, u), lerpf(1.0, 0.75, u))
	# the column
	for ti in range(int(ERUPT), int(END)):
		var t := float(ti)
		var a := t - ERUPT
		var push := surge(a)
		var width := lerpf(0.65, 1.0, smoothstep(0.0, 18.0, a)) * (1.0 + 0.04 * sin(a * 0.4) + 0.12 * push)
		for j in range(54 + int(24.0 * push)):
			var f := sqrt(_rng.randf())
			var r := f * R * 0.95 * width
			var ang := _rng.randf() * TAU
			var out := Vector3(cos(ang), 0.0, sin(ang))
			var swirl := out.cross(Vector3.DOWN) * (0.7 + 0.8 * f)
			var size := _rng.randf_range(0.75, 1.0) * (1.15 - 0.4 * f) * width
			_flame(t + _rng.randf(), CENTRE + out * r + Vector3.UP * 0.2, Vector3.UP * _rng.randf_range(19.0, 25.0) + swirl - out * 0.5 * f, 0.8, 5.0,
					_rng.randf_range(0.75, 0.95), size * 0.92, size, lerpf(1.0, 0.78, f))
		# the white-hot heart
		for j in range(10):
			var r := sqrt(_rng.randf()) * R * 0.35
			var ang := _rng.randf() * TAU
			_flame(t + _rng.randf(), CENTRE + Vector3(cos(ang) * r, 0.25, sin(ang) * r), Vector3.UP * _rng.randf_range(22.0, 28.0), 0.8, 5.0,
					_rng.randf_range(0.6, 0.75), 0.9, 0.95, 1.0)
		# licks round its foot
		for j in range(5):
			var ang := _rng.randf() * TAU
			var out := Vector3(cos(ang), 0.0, sin(ang))
			_flame(t + _rng.randf(), CENTRE + out * R * _rng.randf_range(0.9, 1.1) + Vector3.UP * 0.1, out * _rng.randf_range(0.8, 1.6) + Vector3.UP * _rng.randf_range(2.0, 3.5),
					2.5, 2.0, _rng.randf_range(0.25, 0.4), 0.3, _rng.randf_range(0.55, 0.8), 0.95)
		# sparks racing up it
		for j in range(12):
			var r := sqrt(_rng.randf()) * R * 1.1
			var ang := _rng.randf() * TAU
			_ember(t + _rng.randf(), CENTRE + Vector3(cos(ang) * r, 0.3, sin(ang) * r), Vector3(_rng.randf_range(-1, 1), _rng.randf_range(20.0, 30.0), _rng.randf_range(-1, 1)),
					_rng.randf_range(0.8, 1.2))
		# two serpents of fire coiling up round it, just outside it, each with a spiral of sparks
		for k in range(2):
			var turn := PI * k - 0.12 * a
			for j in range(6):
				var ang := turn + _rng.randf_range(-0.1, 0.1)
				var out := Vector3(cos(ang), 0.0, sin(ang))
				_flame(t + _rng.randf(), CENTRE + out * R * 1.95 * width + Vector3.UP * 0.2,
						Vector3.UP * _rng.randf_range(22.0, 24.0) + out.cross(Vector3.DOWN) * 0.3, 0.8, 5.0, _rng.randf_range(0.75, 0.85), 0.38,
						0.45, 1.0)
			for j in range(3):
				var ang := turn + _rng.randf_range(-0.15, 0.15)
				var out := Vector3(cos(ang), 0.0, sin(ang))
				_ember(t + _rng.randf(), CENTRE + out * R * 2.1 * width + Vector3.UP * 0.3, Vector3.UP * _rng.randf_range(22.0, 26.0), _rng.randf_range(0.8, 1.0))
		# fire dragged in across the floor, spiralling into its foot
		if a >= 6.0:
			for j in range(9):
				var ang := _rng.randf() * TAU
				var out := Vector3(cos(ang), 0.0, sin(ang))
				_flame(t + _rng.randf(), CENTRE + out * _rng.randf_range(1.8, 3.2) + Vector3.UP * 0.1,
						-out * _rng.randf_range(3.0, 4.5) + out.cross(Vector3.DOWN) * _rng.randf_range(2.5, 3.5), 0.8, 0.6, _rng.randf_range(0.4, 0.55), 0.3,
						_rng.randf_range(0.5, 0.65), 0.85)
			for j in range(4):
				var ang := _rng.randf() * TAU
				var out := Vector3(cos(ang), 0.0, sin(ang))
				_ember(t + _rng.randf(), CENTRE + out * _rng.randf_range(2.0, 3.4) + Vector3.UP * 0.1, -out * 4.0 + out.cross(Vector3.DOWN) * 3.0, 0.6)
		# tongues torn off its sides, so its edge is ragged
		for j in range(7):
			var ang := _rng.randf() * TAU
			var out := Vector3(cos(ang), 0.0, sin(ang))
			_flame(t + _rng.randf(), CENTRE + out * R * 0.85 * width + Vector3.UP * _rng.randf_range(1.5, TALL * 0.7),
					out * _rng.randf_range(1.0, 1.8) + Vector3.UP * _rng.randf_range(10.0, 15.0) + out.cross(Vector3.DOWN) * 0.5, 2.0, 2.0,
					_rng.randf_range(0.3, 0.42), 0.4, _rng.randf_range(0.45, 0.6), 0.8)
		# dark smoke swirling round its foot
		var ring := _rng.randf() * TAU
		var rout := Vector3(cos(ring), 0.0, sin(ring))
		_puff(t, CENTRE + rout * _rng.randf_range(1.5, 2.2) + Vector3.UP * 0.4, rout.cross(Vector3.DOWN) * 2.0 - rout * 0.4 + Vector3.UP * 0.8, 1.0, 0.4,
				_rng.randf_range(1.0, 1.4), _rng.randf_range(0.7, 1.0))
		# smoke boiling off its top
		if ti % 2 == 0:
			var ang := _rng.randf() * TAU
			_puff(t + 20.0, CENTRE + Vector3(cos(ang) * 0.8, _rng.randf_range(TALL - 2.0, TALL), sin(ang) * 0.8),
					Vector3(cos(ang) * 1.2, _rng.randf_range(1.0, 2.0), sin(ang) * 1.2), 0.9, 0.5, _rng.randf_range(1.2, 1.8), _rng.randf_range(1.2, 1.8))
	# each surge throws a collar of fire up the column and a ring of fire out along the floor
	for sa: float in SURGES:
		var at := ERUPT + sa
		for i in range(64):
			var ang := TAU * (i + _rng.randf()) / 64.0
			var out := Vector3(cos(ang), 0.0, sin(ang))
			_flame(at + _rng.randf_range(0.0, 2.0), CENTRE + out * R * 1.1 + Vector3.UP * 0.3, out * 0.6 + Vector3.UP * _rng.randf_range(23.5, 24.5),
					0.8, 5.0, _rng.randf_range(0.75, 0.8), 0.75, 0.85, 1.0)
		for ai in range(0, 18):
			var rr := R + 1.5 * (1.0 - exp(-float(ai) / 6.0))
			var count := int(lerpf(18.0, 6.0, ai / 18.0))
			var turn := _rng.randf() * TAU
			for j in range(count):
				var ang := turn + TAU * (j + _rng.randf_range(-0.3, 0.3)) / count
				var out := Vector3(cos(ang), 0.0, sin(ang))
				_flame(at + ai + _rng.randf(), CENTRE + out * rr + Vector3.UP * 0.12, out * 3.0 + Vector3.UP * _rng.randf_range(1.5, 2.5), 3.0, 1.5,
						_rng.randf_range(0.25, 0.35), 0.35, _rng.randf_range(0.7, 1.0) * lerpf(1.0, 0.5, ai / 18.0), 0.95)
		for i in range(80):
			var dir := _unit()
			dir.y = absf(dir.y) + 0.5
			_ember(at + _rng.randf_range(0.0, 3.0), CENTRE + Vector3.UP * _rng.randf_range(0.5, 3.0), dir.normalized() * _rng.randf_range(8.0, 18.0), _rng.randf_range(0.7, 1.3))
	# the bloom at the top as the cut-off column lifts away
	for i in range(150):
		var ang := _rng.randf() * TAU
		var out := Vector3(cos(ang), 0.0, sin(ang))
		_flame(END + 16.0 + _rng.randf_range(0.0, 26.0), CENTRE + Vector3.UP * _rng.randf_range(TALL - 2.5, TALL) + out * _rng.randf_range(0.0, 0.8),
				out * _rng.randf_range(4.0, 7.0) + Vector3.UP * _rng.randf_range(1.0, 2.5), 1.4, 1.0, _rng.randf_range(0.7, 1.0), 1.1, _rng.randf_range(1.8, 2.6),
				_rng.randf_range(0.6, 0.8))
	# embers raining down out of the bloom
	for i in range(420):
		var ang := _rng.randf() * TAU
		var r := _rng.randf_range(0.2, 3.0)
		_ember(END + 14.0 + _rng.randf_range(0.0, 50.0), CENTRE + Vector3(cos(ang) * r, _rng.randf_range(4.0, TALL), sin(ang) * r),
				Vector3(cos(ang) * 1.0, _rng.randf_range(-9.0, -4.0), sin(ang) * 1.0), _rng.randf_range(1.0, 1.8))


## The aftermath: the circle burning low and dying, smoke rising from it, sparks drifting up.
func _plan_after() -> void:
	for ti in range(int(END), int(END + AFTER)):
		var t := float(ti)
		var calm := 1.0 - smoothstep(END, END + AFTER, t)
		var n := int(1.0 + 4.0 * calm) if _rng.randf() < 0.4 + 0.6 * calm else 0
		for j in range(n):
			var ang := _rng.randf() * TAU
			var r := R * sqrt(_rng.randf()) * 1.05
			_flame(t, CENTRE + Vector3(cos(ang) * r, 0.15, sin(ang) * r), Vector3(0, _rng.randf_range(0.6, 1.4), 0), 1.5, 0.6,
					_rng.randf_range(0.45, 0.75), 0.2, _rng.randf_range(0.45, 0.75) * (0.5 + 0.5 * calm), lerpf(0.55, 0.9, calm))
	for i in range(130):
		var ang := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * R
		_puff(END + 6.0 + (AFTER - 30.0) * pow(_rng.randf(), 1.3), CENTRE + Vector3(cos(ang) * r, 0.6, sin(ang) * r),
				Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(1.2, 2.2), _rng.randf_range(-0.3, 0.3)), 0.8, 0.4, _rng.randf_range(1.6, 2.4),
				_rng.randf_range(0.9, 1.5))
	for i in range(200):
		var ang := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * R * 1.4
		_ember(END + (AFTER - 20.0) * _rng.randf(), CENTRE + Vector3(cos(ang) * r, 0.2, sin(ang) * r),
				Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(0.8, 2.0), _rng.randf_range(-0.3, 0.3)), _rng.randf_range(0.8, 1.5))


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
		p.y = maxf(p.y, 0.08)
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
	var m := 0
	for s in _smokes:
		var age: float = (t - float(s.born)) / 60.0
		var life: float = s.life
		if age < 0.0 or age >= life or m >= MAX_SMOKE:
			continue
		var p: Vector3 = _drift(s.p0, s.v0, s.k, s.b, age)[0]
		p.y = maxf(p.y, 0.2)
		var u := age / life
		var sc: float = float(s.s) * (1.0 + 0.9 * u)
		_mm_smoke.set_instance_transform(m, Transform3D(Basis(Vector3.UP * sc * 1.3, Vector3.RIGHT * sc, Vector3.BACK), p))
		_mm_smoke.set_instance_color(m, Color(1, 1, 1, sin(PI * u) * 0.8))
		_mm_smoke.set_instance_custom_data(m, Color(0.35 + 0.6 * u, 0.3, s.seed, s.seed))
		m += 1
	_mm_smoke.visible_instance_count = m
	var e := 0
	for em in _embers:
		var age: float = (t - float(em.born)) / 60.0
		var life: float = em.life
		if age < 0.0 or age >= life or e >= MAX_EMBER:
			continue
		var p: Vector3 = _drift(em.p0, em.v0, 1.8, 1.2, age)[0]
		p.x += sin(age * 9.0 + float(em.seed) * 40.0) * 0.06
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


# ---------------------------------------------------------------- the star, ground and light

func _draw_star(t: float) -> void:
	var g := star_glow(t)
	_star.visible = g.x > 0.001
	_star.position = star_at(t)
	_star_skin.set_shader_parameter("glow", g.x)
	_star_skin.set_shader_parameter("flare", g.y)
	_star_skin.set_shader_parameter("spin", t * 0.025)


func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(14.0, 14.0)
	for which in ["crater", "glow"]:
		var m := ShaderMaterial.new()
		m.shader = load(HERE + which + ".gdshader")
		m.render_priority = -8 if which == "crater" else -7
		m.set_shader_parameter("seed", 7.1)
		if which == "crater":
			m.set_shader_parameter("bowl", R * 0.95)
			m.set_shader_parameter("scar", 2.8)
			_crater = m
		else:
			m.set_shader_parameter("bowl", R * 1.15)
			m.set_shader_parameter("scar", 2.4)
			m.set_shader_parameter("cracks", 0.8)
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
	var a := t - ERUPT
	var s := star_at(t)
	var g := star_glow(t)
	# the star's light on the floor, a tight pool that glides under it
	_glow.set_shader_parameter("light", (0.25 + 0.5 * g.y) * g.x if t >= FORM - 6.0 and t < HIT + 12.0 else 0.0)
	_glow.set_shader_parameter("light_r", clampf(0.35 + s.y * 0.5, 0.35, 1.2))
	_glow.set_shader_parameter("light_at", Vector2(s.x - CENTRE.x, s.z - CENTRE.z))
	# light welling up in the circle before the eruption, white-hot under the pillar, then cooling
	var heat := 0.0
	if t >= HIT:
		heat = 0.6 * smoothstep(HIT + 2.0, ERUPT, t)
	if a >= 0.0:
		heat = lerpf(1.0, 0.35, smoothstep(PILLAR, PILLAR + AFTER, a))
	_glow.set_shader_parameter("heat", heat)
	_glow.set_shader_parameter("reach", 0.0 if t < HIT else R * 0.5 + R * 1.2 * smoothstep(HIT, ERUPT + 20.0, t))
	_glow.set_shader_parameter("smoulder", 0.0 if a < PILLAR else smoothstep(PILLAR, PILLAR + 20.0, a) * lerpf(1.0, 0.4, smoothstep(PILLAR + 20.0, PILLAR + AFTER, a)))
	_crater.set_shader_parameter("open", smoothstep(4.0, 30.0, a) if a >= 0.0 else 0.0)
	# game: the lab's light is left out (see the header)


# ---------------------------------------------------------------- sample

func sample(t: float) -> void:
	for m in _shaders:
		m.set_shader_parameter("clock", t / 60.0)
	_draw_star(t)
	_draw_fire(t)
	_draw_ground(t)


func _hash(key: int, salt: int) -> float:
	return fposmod(sin(key * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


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


## The caster at tick t: [torso twist, forward lean (radians), right palm, left palm, squash].
func body(t: float) -> Array:
	var out := _keyed(body_keys, clampf(t, 0.0, body_keys[-1][0]))
	var strain := smoothstep(10.0, FORM, t) * (1.0 if t < FORM + 2.0 else 0.0)
	var jitter := Vector3(sin(t * 2.3), sin(t * 3.1 + 1.0), sin(t * 2.7 + 2.0)) * 0.008 * strain
	out[2] += jitter
	out[3] -= jitter
	return out


## Key poses: the palms opened wide to draw the fire in, pressed together ever harder to crush it, drawn back, thrust
## out to send the star off, held out guiding it, then flung up to call the pillar out of the ground.
func _build_body() -> void:
	body_keys = [[0.0] + GUARD,
		[8.0, 0.0, 0.04, Vector3(0.28, 0.66, 0.3), Vector3(0.28, 0.67, -0.3), 1.02], # opened wide
		[FORM - 10.0, 0.0, 0.08, Vector3(0.34, 0.64, 0.12), Vector3(0.34, 0.65, -0.12), 0.95], # pressing in
		[FORM, 0.0, 0.12, Vector3(0.36, 0.63, 0.045), Vector3(0.36, 0.64, -0.045), 0.9], # crushed
		[LAUNCH - 8.0, -0.12, -0.08, Vector3(0.24, 0.68, 0.06), Vector3(0.24, 0.69, -0.06), 1.03], # drawn back
		[LAUNCH, 0.0, 0.24, Vector3(0.56, 0.62, 0.07), Vector3(0.56, 0.63, -0.07), 0.9], # thrust
		[LAUNCH + 30.0, 0.0, 0.14, Vector3(0.5, 0.6, 0.12), Vector3(0.5, 0.61, -0.12), 0.95], # guiding it
		[HIT, 0.0, 0.1, Vector3(0.46, 0.5, 0.14), Vector3(0.46, 0.51, -0.14), 0.94],
		[ERUPT - 4.0, 0.0, 0.16, Vector3(0.4, 0.36, 0.2), Vector3(0.4, 0.37, -0.2), 0.9], # low, gathering
		[ERUPT + 2.0, 0.0, -0.16, Vector3(0.36, 1.02, 0.26), Vector3(0.36, 1.03, -0.26), 1.08], # flung up
		[END, 0.0, -0.1, Vector3(0.32, 0.96, 0.24), Vector3(0.32, 0.97, -0.24), 1.05],
		[END + 50.0] + GUARD]
