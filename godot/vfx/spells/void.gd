extends "res://vfx/spells/spell_effect.gd"
## M6.5b · Void: Air 12 · Vacuum from the lab (lab/spikes/air-12-vacuum/vacuum_fx.gd at 8101e31, approved), ported
## beat for beat; everything below the timeline is the lab's code, unchanged except where marked "game:".
## The lab's timeline (effect ticks):
##   cast (0-26): the Void action's windup (26);
##   void (26-200): the void field's first 174 ticks; crush (200-212): its last 12;
##   thunderclap (212): the field's end (its burst is the game's damage); HOLD ticks of freeze there (Big hits),
##       on the impact frames counted on the raw clock; aftermath to 332.
## game: the effect node sits on the void field (CENTRE is its origin), so the lens and the rubble are where the
## game's pull is; nothing is drawn before the field spawns (the lab draws only a few faint lines in the last 4
## ticks of the cast). Left out (non-goals): the lab's crowd (enemy(), swallowed and flung) and the caster's
## poses (body()): the core moves the enemies, the jelly layer and the hero draw them.
## 1 unit = the lab's metre = 64 game px.

const HERE := "res://vfx/spells/"
const CENTRE := Vector3.ZERO # the vacuum's foot (game: the void field's position, where this node sits)
const HEART := 1.2 # m, the height of the vacuum's heart
const PULL := 3.0 # m: air and enemies inside this radius are drawn in
const BUBBLE := 0.72 # m: the void's radius at full draw
const OPEN := 26.0 # tick the void opens
const DRAW_END := 200.0 # tick the void starts to collapse
const CRUSH := 12.0 # ticks of the collapse
const BOOM := DRAW_END + CRUSH # the thunderclap (effect ticks)
const HOLD := 10.0 # clip ticks frozen at the crush
const AFTER := 120.0 # ticks after the thunderclap
const G := 12.0 # m/s²
const TRAIL := 10 # ticks of trail behind a wind line
const DUST := Color("#d9c6a5")
const SMOKE := Color("#c6c0dc") # the thunderclap's dust wall, lifted from the lilac ground
const ROCK := Color("#3f3a5c")
const ROCKS := 70
const LEAF := Color("#a9b48f")

var eye: Camera3D # strokes face this camera
var _wind_mesh := ArrayMesh.new()
var _wind := ShaderMaterial.new()
var _wv := PackedVector3Array()
var _wu := PackedVector2Array()
var _wu2 := PackedVector2Array()
var _wc := PackedColorArray()
var _wi := PackedInt32Array()
var _wn := PackedVector3Array()
var _rocks: Array[MeshInstance3D] = []
var _rock_plan: Array[Dictionary] = []
var _trail: Array[PackedVector3Array] = [] # game: each line's points so far, from _trail_lo, at whole ticks + _trail_ph
var _trail_lo := PackedInt32Array()
var _trail_ph := PackedFloat64Array()
var _lines: Array[Dictionary] = []
var _leaves: Array[MeshInstance3D] = []
var _puffs: Array[Sprite3D] = []
var _glows: Array[Sprite3D] = []
var _pools: Array[MeshInstance3D] = []
var _shades: Array[MeshInstance3D] = []
var _used := [0, 0, 0, 0, 0] # leaves, puffs, glows, pools, shades drawn this tick
var strokes := 0 # game: strokes drawn this tick
var _t := -1.0 # game: the effect tick last drawn
var _boom_raw := -1.0 # game: the raw tick the clap came
var _big := true # game: the Big hits setting
var _cancelled := false


func _ready() -> void:
	_wind.shader = load(HERE + "wind.gdshader")
	_wind.render_priority = 3
	_wind.set_shader_parameter("strength", 1.9)
	var lines := MeshInstance3D.new()
	lines.mesh = _wind_mesh
	lines.material_override = _wind
	lines.custom_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 8, 16)) # game: round CENTRE
	lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lines)
	_build_pools()
	_build_rocks()
	_build_lines()


func finish() -> float:
	return BOOM + AFTER


# ---------------------------------------------------------------- game: driven by the void field

const MAX_SHAKE_PX := 14.0 # feedback.gd max_shake_px: its offset is trauma² times this
const SHAKE_PX := 0.67 * 1.2 * 64.0 # shake()'s typical offset per unit of amplitude, in game px


func update(s: Dictionary) -> void:
	_big = s.big
	freeze = 0.0
	if eye == null:
		eye = get_viewport().get_camera_3d()
	var field: Dictionary = s.field
	if field.is_empty() or _cancelled:
		visible = false
		return
	visible = true
	position = at(field.pos)
	var t := OPEN + float(field.age)
	if float(s.field_gone) >= 0.0:
		t = maxf(t, BOOM)
		if _boom_raw < 0.0:
			_boom_raw = s.raw
			if _big:
				freeze = HOLD
	else:
		t = minf(t, BOOM - 0.01)
	_t = t
	# raw: the lab's clip ticks, which run on through the freeze (none without Big hits)
	var raw := t
	if t >= BOOM:
		raw = BOOM + (float(s.raw) - _boom_raw) if _big else t + HOLD
	sample(t)
	var heart_at := to_global(heart())
	var one := unit(heart_at)
	var state := lens(t, raw)
	for k in state:
		screen[k] = state[k] * one if k in ["core", "lens", "reach", "ring"] else state[k]
	screen.centre = uv(heart_at)
	screen.zoom = zoom(t) if _big else 1.0
	shake = sqrt(_amp(t, raw) * SHAKE_PX / MAX_SHAKE_PX)


## shake()'s amplitude (game: the camera's trauma is set from it; the jitter is feedback's).
func _amp(t: float, raw: float) -> float:
	var amp := 0.004 + 0.026 * suction(t)
	if t >= DRAW_END and t <= BOOM:
		amp = 0.05
	var a := t - BOOM
	if a >= 0.0 and raw >= BOOM + HOLD:
		amp = 0.2 * exp(-a / 10.0) + 0.004
	return amp


func cancel() -> void:
	_cancelled = true


func finished() -> bool:
	return _cancelled or _t >= finish()


## How hard the void draws, 0 to 1.
func suction(t: float) -> float:
	return smoothstep(OPEN, OPEN + 50.0, t) * (1.0 if t < BOOM else 0.0)


## The void's radius at tick t: a point that swells, wobbling, then collapses fast.
func void_radius(t: float) -> float:
	if t < OPEN or t >= BOOM:
		return 0.0
	if t < DRAW_END:
		var k := (t - OPEN) / (DRAW_END - OPEN)
		var r := BUBBLE * (0.08 + 0.92 * smoothstep(0.0, 1.0, pow(k, 0.7)))
		return r * (1.0 + 0.04 * sin(t * 0.37) + 0.025 * sin(t * 0.91))
	var c := (t - DRAW_END) / CRUSH
	return maxf(BUBBLE * (1.0 - c * c), 0.02)


func heart() -> Vector3:
	return CENTRE + Vector3.UP * HEART


## The camera's zoom over its rest size: creeping in while the void draws, kicked out by the thunderclap.
func zoom(t: float) -> float:
	var z := 1.0 - 0.14 * smoothstep(OPEN, BOOM, t)
	var a := t - BOOM
	if a >= 0.0:
		z = lerpf(0.86, 1.0, smoothstep(0.0, 70.0, a)) + 0.1 * exp(-a / 8.0)
	return z


## What lens.gdshader draws over the frame at effect tick t (raw: clip ticks, for the impact frames inside the freeze).
## Lengths in metres at the heart (the stage turns them into screen units): core (the disc of nothing), lens (its
## ring), reach (how far out the world is pinched in), ring (the thunderclap's); the rest are strengths.
func lens(t: float, raw: float) -> Dictionary:
	var s := suction(t)
	var crush := smoothstep(DRAW_END, BOOM, t) if t < BOOM else 0.0
	var core := void_radius(t)
	var out := {"core": core, "lens": core * 1.35, "reach": PULL * 1.1, "pinch": 0.3 * s + 0.25 * crush,
			"dark": 0.7 * s + 0.2 * crush, "rim": 0.8 * smoothstep(OPEN, OPEN + 14.0, t) * s + 0.8 * crush,
			"heat": crush, "ring": 0.0, "ring_amp": 0.0, "flash": 0.0, "impact": 0.0, "split": 0.004 * s}
	var a := t - BOOM
	if a < 0.0:
		return out
	var f := raw - BOOM # clip ticks since the clap, counting through the freeze
	if _big and f < HOLD: # game: the impact frames are Big hits
		# impact frames: inverted black and white, a beat of the real frame, inverted again, then white
		out.impact = 1.0 if f < 3.0 or (f >= 5.0 and f < 7.0) else 0.0
		out.flash = 0.0 if f < 7.0 else 0.7
		out.heat = 1.0
		out.dark = 0.5
		out.split = 0.02
		return out
	out.flash = 0.75 * exp(-a / 4.0) if _big else 0.0 # game: the white flash is Big hits
	out.heat = exp(-a / 5.0)
	out.ring = 0.3 + 6.5 * (1.0 - exp(-a / 11.0))
	out.ring_amp = 0.07 * exp(-a / 14.0)
	out.split = 0.014 * exp(-a / 10.0)
	return out


# ---------------------------------------------------------------- wind lines

## Every wind line, planned once: drawn in (IN, in the air; IN_FLOOR, over the floor) or blasted out (OUT, OUT_FLOOR),
## and the slow lines that drift back in afterwards (BACK).
enum { IN, IN_FLOOR, OUT, OUT_FLOOR, BACK }


func _build_lines() -> void:
	_lines.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1202
	var span := BOOM - (OPEN - 4.0)
	for kind: int in [IN, IN_FLOOR]:
		var count := 170 if kind == IN else 110
		for i in range(count):
			# more of them as the draw builds
			var born := OPEN - 4.0 + span * sqrt((i + rng.randf()) / count)
			var life := rng.randf_range(34.0, 60.0)
			life = minf(life, BOOM - born + 1.0) # whatever is still out there is snatched in by the crush
			if life < 6.0:
				continue
			var look := "line"
			if kind == IN_FLOOR and i % 4 == 1:
				look = "puff"
			elif i % 13 == 6:
				look = "leaf"
			_lines.append({"kind": kind, "look": look, "born": born, "life": life, "a": rng.randf() * TAU,
					"rho": lerpf(0.9, PULL * 1.15, sqrt(rng.randf())), "h": 0.05 + 1.5 * pow(rng.randf(), 1.4),
					"width": rng.randf_range(0.022, 0.04) if kind == IN else rng.randf_range(0.03, 0.05),
					"alpha": rng.randf_range(0.6, 1.0), "key": kind * 1000 + i})
	for kind: int in [OUT, OUT_FLOOR]:
		var count := 110 if kind == OUT else 90
		for i in range(count):
			var look := "line"
			if kind == OUT_FLOOR and i % 3 == 1:
				look = "puff"
			elif i % 9 == 4:
				look = "leaf"
			_lines.append({"kind": kind, "look": look, "born": BOOM + rng.randf_range(0.0, 5.0), "life": rng.randf_range(26.0, 46.0),
					"a": rng.randf() * TAU, "e": rng.randf_range(-0.15, 1.0), "rho": rng.randf_range(0.1, 0.35),
					"reach": rng.randf_range(2.8, 5.5), "width": rng.randf_range(0.025, 0.04) if kind == OUT else rng.randf_range(0.035, 0.055),
					"alpha": rng.randf_range(0.4, 0.8), "key": kind * 1000 + i})
	for i in range(40):
		_lines.append({"kind": BACK, "look": "puff" if i % 3 == 0 else "line", "born": BOOM + 40.0 + rng.randf_range(0.0, 60.0),
				"life": rng.randf_range(40.0, 60.0), "a": rng.randf() * TAU, "rho": rng.randf_range(2.6, 4.0),
				"width": rng.randf_range(0.02, 0.03), "alpha": rng.randf_range(0.35, 0.6), "key": BACK * 1000 + i})


## A line's position at its age: drawn-in lines run straight at the heart (or over the floor at the foot), slow at first
## and ever faster; blasted lines fly out fast and slow down. No line turns round the centre.
func _line_at(ln: Dictionary, age: float) -> Vector3:
	var a: float = ln.a
	var flat := Vector3(cos(a), 0.0, sin(a))
	var across := Vector3(-flat.z, 0.0, flat.x)
	var life: float = ln.life
	match int(ln.kind):
		IN, IN_FLOOR:
			var u := pow(clampf(age / life, 0.0, 1.0), 2.0)
			var rho: float = ln.rho * (1.0 - u)
			var sway := across * 0.05 * sin(age * 0.25 + a * 7.0) * (1.0 - u)
			if ln.kind == IN_FLOOR:
				return CENTRE + flat * rho + sway + Vector3.UP * 0.012
			var y := lerpf(ln.h, HEART, smoothstep(0.0, 1.0, u))
			return CENTRE + flat * rho + sway + Vector3.UP * y
		OUT:
			var u := 1.0 - exp(-age / 8.0)
			var e: float = ln.e
			var d := (flat * cos(e) + Vector3.UP * sin(e)).normalized()
			var p := heart() + d * (float(ln.rho) + float(ln.reach) * u)
			p.y = maxf(p.y, 0.015)
			return p
		OUT_FLOOR:
			var u := 1.0 - exp(-age / 9.0)
			return CENTRE + flat * (float(ln.rho) + float(ln.reach) * u) + Vector3.UP * 0.012
		BACK:
			var u := age / life
			return CENTRE + flat * float(ln.rho) * (1.0 - 0.35 * u) + Vector3.UP * 0.012
	return CENTRE


func _draw_lines(t: float) -> void:
	if _trail.size() != _lines.size():
		_trail.resize(_lines.size())
		_trail_lo.resize(_lines.size())
		_trail_ph.resize(_lines.size())
		_trail_ph.fill(-1.0)
	for i in range(_lines.size()):
		var ln: Dictionary = _lines[i]
		var age: float = t - float(ln.born)
		var life: float = ln.life
		if age <= 0.0 or age >= life:
			continue
		# game: a line's point is a pure function of its age, and ages step by whole ticks, so each point is worked out
		# once and kept (the lab works out all TRAIL + 1 of them every frame): the same trail, about a tenth of the work.
		var base := floori(age)
		var ph := age - base
		var lo := maxi(base - TRAIL, 0)
		var c: PackedVector3Array = _trail[i]
		if _trail_ph[i] != ph or lo < _trail_lo[i] or lo > _trail_lo[i] + c.size():
			c = PackedVector3Array()
			_trail_lo[i] = lo
			_trail_ph[i] = ph
		var from: int = _trail_lo[i]
		while from + c.size() <= base:
			c.append(_line_at(ln, from + c.size() + ph))
		_trail[i] = c
		var pts := c.slice(lo - from, base - from + 1)
		var head := c[base - from]
		var fade := smoothstep(0.0, 5.0, age) * (1.0 - smoothstep(life - 8.0, life, age))
		if ln.kind == IN or ln.kind == IN_FLOOR:
			var u := pow(age / life, 2.0)
			fade = smoothstep(0.0, 6.0, age) * (1.0 - smoothstep(0.8, 1.0, u)) # swallowed at the void
			if head.distance_to(heart() if ln.kind == IN else CENTRE) < void_radius(t) * 0.9:
				fade *= 0.2
		var key: int = ln.key
		match ln.look:
			"leaf":
				_leaf(head, Vector3(_hash(key, 7), _hash(key, 8), _hash(key, 9)) * age * 0.4, 0.07 + 0.03 * _hash(key, 6), 0.9 * fade)
			"puff":
				var grow := 1.0 + (age / life) * (2.5 if ln.kind == OUT_FLOOR else 0.6)
				_puff(head + Vector3.UP * 0.06, 0.006 * grow, 0.15 * fade, DUST, _hash(key, 6) * TAU)
			_:
				if pts.size() >= 2:
					stroke(pts, ln.width, float(ln.alpha) * fade, key, ln.kind == IN_FLOOR or ln.kind == OUT_FLOOR or ln.kind == BACK)


# ---------------------------------------------------------------- rubble, rings, dust wall

## Ground rubble: faceted stones lying about the crowd, torn up nearest first and swallowed with the air, then thrown out
## by the thunderclap to rain down round the swept floor.
func _build_rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1203
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 6
	mesh.rings = 3
	var paint := StandardMaterial3D.new()
	paint.albedo_color = ROCK
	paint.roughness = 1.0
	for i in range(ROCKS):
		var a := rng.randf() * TAU
		var rho := lerpf(0.8, PULL * 1.1, sqrt(rng.randf()))
		var size := rng.randf_range(0.04, 0.13)
		var near := clampf((rho - 0.8) / (PULL * 1.1 - 0.8), 0.0, 1.0)
		var plan := {"spot": CENTRE + Vector3(cos(a), 0.0, sin(a)) * rho, "size": size,
				"shape": Vector3(rng.randf_range(0.7, 1.3), rng.randf_range(0.5, 0.9), rng.randf_range(0.7, 1.3)),
				"spin": Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.25,
				"tear": OPEN + 25.0 + 120.0 * near + rng.randf_range(0.0, 25.0), "trip": 26.0 + 30.0 * near,
				"out": rng.randf() * TAU, "rise": rng.randf_range(0.15, 1.0), "speed": rng.randf_range(6.0, 13.0)}
		_rock_plan.append(plan)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_rocks.append(node)


func _draw_rocks(t: float) -> void:
	var core := void_radius(t)
	for i in range(ROCKS):
		var plan: Dictionary = _rock_plan[i]
		var node := _rocks[i]
		var spot: Vector3 = plan.spot
		var size: float = plan.size
		var spin: Vector3 = plan.spin
		var at := spot + Vector3.UP * size * 0.3
		var turn := Vector3.ZERO
		var scale := 1.0
		var a := t - BOOM
		if a < 0.0:
			var tear: float = plan.tear
			# rattling before it tears free; then hauled in, ever faster, and swallowed
			var u := clampf((t - tear) / float(plan.trip), 0.0, 1.0)
			u = maxf(u, smoothstep(DRAW_END, BOOM, t))
			if t < tear:
				var rattle := smoothstep(tear - 30.0, tear, t) * suction(t)
				at += Vector3(sin(t * 3.1 + i), absf(sin(t * 4.3 + i * 2.0)), sin(t * 2.7 + i)) * 0.012 * rattle
			else:
				var e := pow(u, 2.2)
				at = at.lerp(heart(), e) + Vector3.UP * 0.35 * sin(PI * minf(u * 1.6, 1.0)) * (1.0 - e)
				turn = spin * (t - tear)
				scale = smoothstep(core * 0.4, core * 1.1, at.distance_to(heart())) if core > 0.0 else 0.0
				if u >= 1.0:
					scale = 0.0
		else:
			# thrown out of the heart, slowed by the air, falling, and come to rest
			var s := a / 60.0
			var dir := Vector3(cos(plan.out), 0.0, sin(plan.out))
			var rise: float = float(plan.rise) * float(plan.speed) * 0.6
			var v: float = plan.speed
			var from := heart()
			var land := (rise + sqrt(rise * rise + 2.0 * G * (from.y - size * 0.3))) / G
			var go := minf(s, land)
			at = from + dir * v * 0.3 * (1.0 - exp(-go / 0.3))
			at.y = from.y + rise * go - 0.5 * G * go * go if s < land else size * 0.3
			turn = spin * 60.0 * go * 3.0
		node.visible = scale > 0.01
		node.position = at
		node.basis = Basis.from_euler(turn).scaled(Vector3(plan.shape) * size * scale)


## Rings of air closing in over the floor while the void draws (ever faster as they close), and the thunderclap's wall
## of dust rolling out.
func _draw_rings(t: float) -> void:
	for n in range(9):
		var born := OPEN + 8.0 + n * 20.0
		var life := 46.0
		var u := (t - born) / life
		if u <= 0.0 or u >= 1.0 or t >= BOOM:
			continue
		var rr := 0.25 + PULL * 1.25 * (1.0 - pow(u, 1.6))
		var fade := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.85, 1.0, u)) * suction(t)
		for arc in range(5):
			var a0 := TAU * arc / 5.0 + _hash(n * 7 + arc, 1) * 0.6
			var span := 0.75 + 0.35 * _hash(n * 7 + arc, 2)
			var pts := PackedVector3Array()
			for q in range(13):
				var th := a0 + span * q / 12.0
				pts.append(CENTRE + Vector3(cos(th), 0.0, sin(th)) * rr * (1.0 + 0.03 * sin(th * 6.0 + n)) + Vector3.UP * 0.014)
			stroke(pts, 0.05 + 0.05 * u, 0.85 * fade, 8000 + n * 10 + arc, true)
	var a := t - BOOM
	if a >= 0.0 and a < 70.0:
		var rr := 0.4 + 4.6 * (1.0 - exp(-a / 12.0))
		var fade := smoothstep(0.0, 3.0, a) * (1.0 - smoothstep(18.0, 70.0, a))
		for i in range(44):
			var th := TAU * (i + _hash(i, 3)) / 44.0
			var at := CENTRE + Vector3(cos(th), 0.0, sin(th)) * rr * (0.92 + 0.12 * _hash(i, 4)) + Vector3.UP * (0.12 + 0.25 * _hash(i, 5))
			_puff(at, 0.009 + 0.018 * smoothstep(0.0, 70.0, a) + 0.006 * _hash(i, 6), 0.42 * fade, SMOKE, _hash(i, 7) * TAU + a * 0.01)


# ---------------------------------------------------------------- drawing

func sample(t: float) -> void:
	_used = [0, 0, 0, 0, 0]
	_wind.set_shader_parameter("age", t / 60.0)
	strokes = 0
	_draw_rocks(t)
	_draw_rings(t)
	_draw_lines(t)
	_lights(t)
	_flush()
	for i in range(_used[0], _leaves.size()):
		_leaves[i].visible = false
	for i in range(_used[1], _puffs.size()):
		_puffs[i].visible = false
	for i in range(_used[2], _glows.size()):
		_glows[i].visible = false
	for i in range(_used[3], _pools.size()):
		_pools[i].visible = false
	for i in range(_used[4], _shades.size()):
		_shades[i].visible = false


## The ground darkening under the void, the light at its heart in the crush, the thunderclap's flash, the torn ring of
## wind it drives out over the floor, and the swept floor after.
func _lights(t: float) -> void:
	var s := suction(t)
	_shade(CENTRE + Vector3.UP * 0.01, 1.0 + 1.6 * s, 0.4 * s)
	if t >= DRAW_END and t < BOOM:
		var k := (t - DRAW_END) / CRUSH
		_glow(heart(), 0.1 + 0.35 * k, 0.5 + 0.5 * k)
	var a := t - BOOM
	if a >= 0.0:
		_glow(heart(), 0.5 + 2.2 * (1.0 - exp(-a / 6.0)), 0.95 * (1.0 - smoothstep(0.0, 18.0, a)))
		_pool(CENTRE + Vector3.UP * 0.012, 0.6 + 3.4 * (1.0 - exp(-a / 9.0)), 0.5 * (1.0 - smoothstep(0.0, 40.0, a)))
		_shade(CENTRE + Vector3.UP * 0.008, PULL * 0.9, 0.22 * smoothstep(10.0, 40.0, a) * (1.0 - smoothstep(70.0, AFTER, a)))
		if a < 34.0: # the torn ring of wind running out over the floor
			var rr := 0.3 + 4.0 * (1.0 - exp(-a / 9.0))
			var fade := 1.0 - smoothstep(14.0, 34.0, a)
			for arc in range(14):
				var a0 := TAU * arc / 14.0 + _hash(arc, 1) * 0.3
				var span := 0.28 + 0.12 * _hash(arc, 2)
				var pts := PackedVector3Array()
				for q in range(9):
					var th := a0 + span * q / 8.0
					var wob := 1.0 + 0.04 * sin(th * 5.0 + arc)
					pts.append(CENTRE + Vector3(cos(th), 0.0, sin(th)) * rr * wob + Vector3.UP * 0.015)
				stroke(pts, 0.05 + 0.03 * _hash(arc, 3), 0.9 * fade, 9000 + arc, true)


# ---------------------------------------------------------------- strokes (Air 11's)

func _view_at(at: Vector3) -> Vector3:
	if eye == null:
		return Vector3(0, 0.616, 0.788)
	if eye.projection == Camera3D.PROJECTION_ORTHOGONAL:
		return eye.global_basis.z
	return (eye.global_position - at).normalized()


## A wind stroke along pts in Air 06's current texture (Air 11's stroke(), unchanged): tapered at both ends, porous
## silvery streaks flowing along it. Flat strokes lie on the floor; the rest face the camera.
func stroke(pts: PackedVector3Array, width: float, alpha: float, key: int, flat := false, head := 0.25, tail := 0.3) -> void:
	var count := pts.size()
	if count < 2 or alpha <= 0.004:
		return
	strokes += 1
	var seeds := Color(_hash(key, 1), _hash(key, 2), _hash(key, 3), minf(alpha, 1.0))
	var extra := Vector2(_hash(key, 4), _hash(key, 5))
	var base := _wv.size()
	var view := _view_at(pts[count / 2])
	for i in range(count):
		var tangent := pts[mini(i + 1, count - 1)] - pts[maxi(i - 1, 0)]
		var side := tangent.cross(Vector3.UP if flat else view)
		side = side.normalized() if side.length_squared() > 1e-12 else Vector3.BACK
		var u := float(i) / (count - 1)
		var prof := minf(1.0, minf(u / head, (1.0 - u) / tail))
		var w := width * 3.0 * maxf(0.06, sin(prof * PI * 0.5)) * 0.5
		var at := pts[i] + (Vector3.UP * 0.003 if flat else Vector3.ZERO)
		_wv.append(at + side * w)
		_wv.append(at - side * w)
		_wn.append(Vector3.UP)
		_wn.append(Vector3.UP)
		_wu.append(Vector2(u, 0.0))
		_wu.append(Vector2(u, 1.0))
		_wu2.append(extra)
		_wu2.append(extra)
		_wc.append(seeds)
		_wc.append(seeds)
	for i in range(count - 1):
		var k := base + i * 2
		_wi.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])


func _hash(key: int, salt: int) -> float:
	return fposmod(sin(key * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


func _flush() -> void:
	_wind_mesh.clear_surfaces()
	if not _wi.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _wv
		arrays[Mesh.ARRAY_NORMAL] = _wn
		arrays[Mesh.ARRAY_TEX_UV] = _wu
		arrays[Mesh.ARRAY_TEX_UV2] = _wu2
		arrays[Mesh.ARRAY_COLOR] = _wc
		arrays[Mesh.ARRAY_INDEX] = _wi
		_wind_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for array in [_wv, _wn, _wu, _wu2, _wc, _wi]:
		array.clear()


# ---------------------------------------------------------------- leaves, dust, glows, pools (Air 11's)

func _build_pools() -> void:
	var leaf := ArrayMesh.new() # a lens-shaped leaf, about 1 long
	var outline := PackedVector3Array()
	for i in range(9):
		var s := i / 8.0
		outline.append(Vector3(s - 0.5, 0, sin(s * PI) * 0.32))
	for i in range(7, 0, -1):
		var s := i / 8.0
		outline.append(Vector3(s - 0.5, 0, -sin(s * PI) * 0.32))
	var verts := PackedVector3Array()
	for i in range(1, outline.size() - 1):
		verts.append_array([outline[0], outline[i], outline[i + 1]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	leaf.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for i in range(80):
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.albedo_color = LEAF
		var node := MeshInstance3D.new()
		node.mesh = leaf
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_leaves.append(node)
	var wisp := wisp_texture()
	for i in range(240):
		var sprite := Sprite3D.new()
		sprite.texture = wisp
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.shaded = false
		sprite.render_priority = -1
		sprite.no_depth_test = true # low dust would otherwise be cut by the floor
		add_child(sprite)
		_puffs.append(sprite)
	var radial := GradientTexture2D.new()
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(0.5, 0.5)
	radial.fill_to = Vector2(1.0, 0.5)
	radial.width = 128
	radial.height = 128
	radial.gradient = Gradient.new()
	radial.gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	radial.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	for i in range(4):
		var sprite := Sprite3D.new()
		sprite.texture = radial
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.shaded = false
		sprite.render_priority = 4
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		add_child(sprite)
		_glows.append(sprite)
	var plane := PlaneMesh.new()
	plane.size = Vector2(2, 2)
	for dark in [false, true]:
		for i in range(3):
			var paint := StandardMaterial3D.new()
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			paint.blend_mode = BaseMaterial3D.BLEND_MODE_MIX if dark else BaseMaterial3D.BLEND_MODE_ADD
			paint.albedo_texture = radial
			paint.render_priority = -4
			var node := MeshInstance3D.new()
			node.mesh = plane
			node.material_override = paint
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			(_shades if dark else _pools).append(node)


# Air 09's wisp: warped noise in a soft disc, porous rather than a round puff.
## game: one wisp for every cast (it took ~6 ms to make): made at the spells' warm-up (spell_fx), or on the first cast.
static var _wisp_tex: ImageTexture


static func wisp_texture() -> ImageTexture:
	if _wisp_tex == null:
		_wisp_tex = _wisp()
	return _wisp_tex


static func _wisp() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 1109
	noise.frequency = 0.028
	noise.fractal_octaves = 4
	var size := 96
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var q := Vector2(x, y) / (size - 1.0) * 2.0 - Vector2.ONE
			var warp_ := Vector2(noise.get_noise_2d(x + 300, y), noise.get_noise_2d(x, y + 300)) * 0.35
			var disc := (1.0 - smoothstep(0.35, 1.0, (q + warp_).length())) * (1.0 - smoothstep(0.7, 0.98, q.length()))
			var holes := smoothstep(-0.35, 0.3, noise.get_noise_2d(x * 1.3 + 50, y * 1.3))
			image.set_pixel(x, y, Color(1, 1, 1, disc * holes))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _leaf(at: Vector3, turn: Vector3, size: float, alpha: float) -> void:
	if alpha <= 0.01 or _used[0] >= _leaves.size():
		return
	var node := _leaves[_used[0]]
	_used[0] += 1
	node.visible = true
	node.position = at
	node.basis = Basis.from_euler(turn).scaled(Vector3.ONE * size)
	(node.material_override as StandardMaterial3D).albedo_color = Color(LEAF, alpha)


func _puff(at: Vector3, size: float, alpha: float, color: Color, turn: float) -> void:
	if alpha <= 0.01 or _used[1] >= _puffs.size():
		return
	var sprite := _puffs[_used[1]]
	_used[1] += 1
	sprite.visible = true
	sprite.position = at
	sprite.pixel_size = size
	sprite.rotation.z = turn
	sprite.modulate = Color(color, alpha)


func _glow(at: Vector3, radius: float, alpha: float) -> void:
	if alpha <= 0.01 or _used[2] >= _glows.size():
		return
	var sprite := _glows[_used[2]]
	_used[2] += 1
	sprite.visible = true
	sprite.position = at
	sprite.pixel_size = radius * 2.0 / 128.0
	sprite.modulate = Color(Color("#c9f1ff"), alpha)


func _pool(at: Vector3, radius: float, alpha: float) -> void:
	if alpha <= 0.01 or _used[3] >= _pools.size():
		return
	var node := _pools[_used[3]]
	_used[3] += 1
	node.visible = true
	node.position = at
	node.scale = Vector3.ONE * radius
	(node.material_override as StandardMaterial3D).albedo_color = Color(Color("#8ad0f4"), alpha)


## A dark soft disc on the floor (the ground in the void's shadow).
func _shade(at: Vector3, radius: float, alpha: float) -> void:
	if alpha <= 0.01 or _used[4] >= _shades.size():
		return
	var node := _shades[_used[4]]
	_used[4] += 1
	node.visible = true
	node.position = at
	node.scale = Vector3.ONE * radius
	(node.material_override as StandardMaterial3D).albedo_color = Color(0.01, 0.015, 0.04, alpha)
