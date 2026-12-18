extends "res://vfx/ranged/shots.gd"
## Air 11 Palm Blast (lab, approved 2026-12-15) on the live ranged combo. Each cast draws wind in round
## the caster and into the palm; the shot is a small stream of wind (broad veils of Air 06's current, fine
## lines over them, wind pushed out over the ground, eddies in its wake) on the shot's record; where the
## core ends it, a ring of air rolls out over the floor, as wide as the burst it left. The wind lines are
## tracers carried by the lab's velocity fields, stepped once a game tick (the lab re-integrated each from
## birth every frame), with fewer of them. Lives under air_fx's air_root: 1 unit = 100 px, heights x 0.6.

const UNIT := 100.0
const WIND := preload("res://vfx/ranged/wind.gdshader")
enum { CAST, FLOW, WAKE, RING, FLOOR }
const TRAILS := [9, 22, 12, 15, 12] # ticks of trail behind a tracer of each kind
const POINTS := 8 # trail points drawn at most
const STREAM := 0.32 # the stream's radius over the shot's visual radius
const VEIL_LENGTH := 3.2
const VEIL_WIDTH := 1.8
const VEIL_POINTS := 12
const VEIL_ROWS := 4
const RING_HEIGHT := 0.16
const LOOK := 2.5 # visual radius over the shot's hit radius (the lab drew 40 and 60 px)
const AFTER := 52
const MAX_TRACERS := 150 # sustained fire keeps up to 5 shots live: the script budget (2 ms a frame) caps it
const DUST := Color("#d9c6a5")
const LEAF := Color("#a9b48f")
const PALE := Color("#c9f1ff")
const POOL := Color("#8ad0f4")
var _eye := Vector3(0, 0.616, 0.788) # the view in this node's frame, once a frame

static var _wisp_texture: ImageTexture
static var _radial: GradientTexture2D
static var _leaf_mesh: ArrayMesh

var tracers: Array[Dictionary] = []
var _gust := {} # the running cast: {at, palm, aim, launched (tick, -1 not yet), size, spin, rush}
var _mesh := ArrayMesh.new()
var _paint := ShaderMaterial.new()
var _wv := PackedVector3Array()
var _wn := PackedVector3Array()
var _wu := PackedVector2Array()
var _wu2 := PackedVector2Array()
var _wc := PackedColorArray()
var _wi := PackedInt32Array()
var _mm := {} # leaf, puff, glow, pool -> MultiMesh
var _rng := RandomNumberGenerator.new()
var _key := 0


func _init() -> void:
	element = "air"
	after = AFTER


func _ready() -> void:
	_rng.seed = 11
	_paint.shader = WIND
	_paint.render_priority = 3
	_paint.set_shader_parameter("strength", 1.9)
	_paint.set_shader_parameter("veil", 2.3)
	var lines := MeshInstance3D.new()
	lines.mesh = _mesh
	lines.material_override = _paint
	lines.custom_aabb = AABB(Vector3(-1e4, -10, -1e4), Vector3(2e4, 40, 2e4))
	lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lines)
	_build_parts()


# ---------------------------------------------------------------- casts and shots

func _cast_started() -> void:
	var size := 1.5 if cast.n == 3 else 1.0
	_gust = {"launched": -1.0, "size": minf(size, 1.3), "power": size, "spin": -1.0 if cast.n == 2 else 1.0,
		"rush": clampf(20.0 / maxf(cast.w, 1.0), 1.0, 2.5)}
	_follow_gust()
	var count := int(16 * size) # air drawn in from all round the caster
	for i in count:
		var a := _rng.randf() * TAU
		var reach: float = _rng.randf_range(0.75, 1.35) * _gust.size
		var look := "leaf" if i % 9 == 4 else ("puff" if i % 7 == 3 else "line")
		_add(CAST, look, Vector3(cos(a) * reach, 0.04 if look == "puff" else 0.03 + 0.55 * pow(_rng.randf(), 1.6), sin(a) * reach),
			-i * cast.w * 0.6 / count, _rng.randf_range(28.0, 36.0) / _gust.rush, {"gust": _gust, "spin": _gust.spin})
	count = int(10 * size) # wind skims the ground, spiralling in to the caster's feet
	for i in count:
		var a := _rng.randf() * TAU
		var h := Vector3(cos(a), 0.0, sin(a))
		var dir: Vector3 = (Vector3(-h.z, 0.0, h.x) * _gust.spin - h * 0.6).normalized()
		_floor_wind(h * _rng.randf_range(0.7, 1.4) * _gust.size, dir, _turn(dir, -h) * _rng.randf_range(0.035, 0.05) * _gust.rush,
			_rng.randf_range(0.035, 0.055) * _gust.size * _gust.rush, 24.0, -i * cast.w * 0.5 / count, {"gust": _gust})


func _follow_gust() -> void:
	var at: Vector2 = cast.at / UNIT
	var aim: Vector2 = cast.aim
	_gust.at = Vector3(at.x, 0.0, at.y)
	_gust.aim = Vector3(aim.x, 0.0, aim.y)
	var side := Vector3(-aim.y, 0.0, aim.x) * (0.0 if cast.n == 3 else (0.1 if cast.n == 1 else -0.1))
	_gust.palm = _gust.at + _gust.aim * HAND / UNIT + side + Vector3(0, 0.44, 0)


func _fired(s: Dictionary) -> void:
	s.r = s.radius * LOOK / UNIT
	s.power = 1.5 if s.n == 3 else 1.0
	s.spin = -1.0 if s.n == 2 else 1.0
	s.debt = [0.0, 0.0, 0.0]
	s.seed = _rng.randi() % 1000
	if not _gust.is_empty():
		_gust.launched = now
	var f3 := Vector3(s.dir.x, 0.0, s.dir.y)
	var lat := f3.cross(Vector3.UP).normalized()
	var at := Vector3(s.from.x / UNIT, 0.0, s.from.y / UNIT)
	for i in int(8 * s.power): # the push: a gust fans out over the ground from the caster's feet
		var dir := f3.rotated(Vector3.UP, _rng.randf_range(-0.75, 0.75))
		_floor_wind(at - f3 * 0.1 + lat * _rng.randf_range(-0.12, 0.12), dir, _rng.randf_range(-0.012, 0.012),
			_rng.randf_range(0.11, 0.18) * minf(s.power, 1.3), 10.0, -_rng.randf_range(0.0, 4.0))


func _landed(s: Dictionary) -> void:
	s.splash_r = (s.splash if s.splash > 0.0 else s.radius * 3.0) / UNIT
	var c := _head(s)
	var f3 := Vector3(s.dir.x, 0.0, s.dir.y)
	var lat := f3.cross(Vector3.UP).normalized()
	var size := minf(s.power, 1.3)
	for i in int(16 * s.power): # the air slams down and out, rolling up into a ring vortex over the floor
		var a := _rng.randf_range(-PI, PI) * (0.5 + 0.5 * _rng.randf())
		var out := f3 * cos(a) + lat * sin(a)
		var psi := _rng.randf() * TAU
		var core: Vector3 = Vector3(c.x, RING_HEIGHT * size, c.z) + out * s.r * 0.5
		_add(RING, "leaf" if i % 5 == 2 else "line", core + (out * cos(psi) + Vector3.UP * sin(psi)) * s.r * _rng.randf_range(0.15, 0.4),
			-_rng.randf_range(0.0, 3.0), _rng.randf_range(30.0, 42.0), {"shot": s})
	for i in int(12 * s.power): # and wind runs out over the floor
		var a := _rng.randf_range(-2.6, 2.6) * (0.35 + 0.65 * _rng.randf())
		var dir := f3 * cos(a) + lat * sin(a)
		_floor_wind(Vector3(c.x, 0.015, c.z) + dir * _rng.randf_range(0.15, 0.35), dir, signf(a) * _rng.randf_range(0.03, 0.06),
			_rng.randf_range(0.09, 0.15) * size * s.splash_r / 1.0, 11.0, -_rng.randf_range(0.0, 6.0))


## A shot's stream head, in units.
func _head(s: Dictionary) -> Vector3:
	var p: Vector2 = s.pos / UNIT
	return Vector3(p.x, maxf(0.42, s.r * 0.8), p.y)


func _add(kind: int, look: String, from: Vector3, age: float, life: float, extra := {}) -> void:
	if tracers.size() >= MAX_TRACERS:
		return
	_key += 1
	var tr := {"kind": kind, "look": look, "p": from, "age": age, "life": life, "pts": PackedVector3Array(), "key": _key,
		"width": _rng.randf_range(0.011, 0.02) if kind in [CAST, FLOW, WAKE, RING] else _rng.randf_range(0.022, 0.036),
		"alpha": _rng.randf_range(0.6, 1.0), "seeds": Color(_hash(_key, 1), _hash(_key, 2), _hash(_key, 3)), "extra": Vector2(_hash(_key, 4), _hash(_key, 5))}
	tr.merge(extra)
	tracers.append(tr)


func _floor_wind(from: Vector3, dir: Vector3, bend: float, speed: float, decay: float, age: float, extra := {}) -> void:
	var e := {"dir": dir, "bend": bend, "speed": speed, "decay": decay}
	e.merge(extra)
	_add(FLOOR, "puff" if _rng.randf() < 0.25 else "line", from, age, _rng.randf_range(22.0, 30.0), e)


func _turn(dir: Vector3, target: Vector3) -> float:
	return 1.0 if dir.cross(target).y >= 0.0 else -1.0


# ---------------------------------------------------------------- the air, once a game tick

func _draw(ticks: int) -> void:
	if not cast.is_empty() and not _gust.is_empty() and _gust.launched < 0.0:
		_follow_gust()
	elif cast.is_empty() and not _gust.is_empty() and _gust.launched < 0.0:
		_gust.launched = now - 20.0 # cut off: the drawn-in air calms and drifts away
	if not _gust.is_empty() and _gust.launched >= 0.0 and now - _gust.launched > 20.0:
		_gust = {} # its tracers keep their own reference
	for i in ticks:
		_emit_flight()
		for tr in tracers:
			_step(tr)
		tracers = tracers.filter(func(tr): return tr.age < tr.life)
	_render()


func _emit_flight() -> void:
	for s in shots.values():
		if s.ended >= 0.0 or not s.has("debt"):
			continue
		var c := _head(s)
		var f3 := Vector3(s.dir.x, 0.0, s.dir.y)
		var lat := f3.cross(Vector3.UP).normalized()
		var size := minf(s.power, 1.3)
		s.debt[0] += 0.6 * s.power # the stream pushes the air under it out over the ground on both sides
		while s.debt[0] >= 1.0:
			s.debt[0] -= 1.0
			var side := 1.0 if _rng.randf() < 0.5 else -1.0
			var dir := (lat * side + f3 * 0.45).normalized()
			_floor_wind(Vector3(c.x, 0.0, c.z) + lat * side * _rng.randf_range(0.1, 0.5) * s.r, dir,
				_turn(dir, -f3) * _rng.randf_range(0.03, 0.05), _rng.randf_range(0.05, 0.09) * size, 13.0, 0.0)
		s.debt[1] += 0.45 * s.power # fine lines streaking along the stream, in its head's frame
		while s.debt[1] >= 1.0:
			s.debt[1] -= 1.0
			var a := _rng.randf() * TAU
			var rho: float = s.r * STREAM * (0.15 + 0.85 * sqrt(_rng.randf()))
			_add(FLOW, "line", Vector3(_rng.randf_range(-0.1, 0.2) * s.r, rho * sin(a), rho * cos(a)), 0.0, _rng.randf_range(24.0, 30.0),
				{"shot": s, "spin": s.spin, "phase": _rng.randf() * TAU})
		s.debt[2] += 0.25 * s.power # eddies rolling in its wake
		while s.debt[2] >= 1.0:
			s.debt[2] -= 1.0
			var pivot: Vector3 = c - f3 * s.r * 0.9 + lat * _rng.randf_range(-0.7, 0.7) * s.r + Vector3.UP * _rng.randf_range(-0.5, 0.5) * s.r
			var axis := (lat * _rng.randf_range(-1.0, 1.0) + Vector3.UP * _rng.randf_range(-1.0, 1.0)).normalized()
			_add(WAKE, "leaf" if _rng.randf() < 0.15 else "line", pivot + axis.cross(f3).normalized() * _rng.randf_range(0.05, 0.13) * size,
				0.0, _rng.randf_range(18.0, 26.0), {"pivot": pivot, "axis": axis, "f3": f3,
				"turn": _rng.randf_range(0.28, 0.45) * (1.0 if _rng.randf() < 0.5 else -1.0)})


func _step(tr: Dictionary) -> void:
	tr.age += 1.0
	if tr.age <= 0.0:
		return
	if tr.kind == FLOW and tr.shot.ended >= 0.0 and now - tr.shot.ended > 5.0:
		tr.age = tr.life
		return
	tr.p += velocity(tr, tr.p)
	if tr.kind != FLOW:
		tr.p.y = maxf(tr.p.y, 0.012)
	tr.pts.append(tr.p)
	if tr.pts.size() > TRAILS[tr.kind] + 1:
		tr.pts.remove_at(0)


## The air's velocity (units a tick) at p for a tracer (the lab's fields).
func velocity(tr: Dictionary, p: Vector3) -> Vector3:
	match int(tr.kind):
		CAST:
			var g: Dictionary = tr.gust
			var o: Vector3 = g.palm
			var to := o - p
			var d := to.length() + 1e-4
			var launched: bool = g.launched >= 0.0
			if not launched and d < 0.05:
				return Vector3.ZERO # taken in at the palm
			var h := Vector3(p.x - g.at.x, 0.0, p.z - g.at.z)
			var rho := h.length() + 1e-4
			var near := 1.0 - smoothstep(0.12, 0.7, d)
			var size: float = g.size
			var v: Vector3 = Vector3(-h.z, 0.0, h.x) / rho * tr.spin * (0.03 + 0.022 / (rho + 0.2)) * size * (1.0 - near)
			v += -h / rho * 0.02 * size * (1.0 - near)
			v.y += (o.y - p.y) * 0.035 * (1.0 - near)
			v += to / d * (0.02 + 0.08 * near)
			v += (g.aim as Vector3).cross(to / d) * 0.045 * near * tr.spin
			var since: float = now - g.launched if launched else -1.0
			v *= g.rush * (1.0 - smoothstep(0.0, 14.0, since))
			var jet := smoothstep(-1.0, 1.0, since) * (1.0 - smoothstep(6.0, 18.0, since))
			if jet > 0.0: # the release: air at the palm shoots out after the stream
				v = v.lerp(g.aim * 0.11 + (p - o) * 0.04, jet * exp(-d * d / 0.12))
			return v
		FLOW: # in the stream head's frame: x along the flight, y up, z to the side
			var s: Dictionary = tr.shot
			var v := Vector3(-s.step / UNIT * 0.55, 0.0, 0.0)
			v += Vector3(1.0, 0.0, 0.0).cross(p) * 0.1 * tr.spin
			var t := now + float(tr.key)
			v += Vector3(0.0, sin(t * 0.5 + tr.phase + p.x * 9.0), cos(t * 0.45 + tr.phase * 1.3 + p.x * 8.0)) * 0.004
			v += Vector3(0.0, p.y, p.z) * 0.012 * smoothstep(0.0, -0.8, p.x)
			return v
		WAKE:
			var pivot: Vector3 = tr.pivot + tr.f3 * 0.45 * (1.0 - exp(-tr.age / 9.0))
			var arm := p - pivot
			return tr.f3 * 0.05 * exp(-tr.age / 9.0) + (tr.axis as Vector3).cross(arm) * tr.turn * exp(-tr.age / 30.0) + arm * 0.012
		RING: # a ring vortex over the floor, spreading out to the burst's radius
			var s: Dictionary = tr.shot
			var age: float = now - s.ended
			var f3 := Vector3(s.dir.x, 0.0, s.dir.y)
			var hit := _head(s)
			var size := minf(s.power, 1.3)
			var c: Vector3 = Vector3(hit.x, RING_HEIGHT * size, hit.z) + f3 * s.r * 0.6 * (1.0 - exp(-age / 12.0))
			var rel: Vector3 = p - c
			var radial := Vector3(rel.x, 0.0, rel.z)
			var out := radial.normalized() if radial.length() > 1e-3 else f3
			var ahead := 1.0 + 0.3 * out.dot(f3)
			var ring: float = s.r * 0.5 + (s.splash_r - s.r * 0.5) * ahead * (1.0 - exp(-age / 13.0))
			var grow: float = (s.splash_r - s.r * 0.5) * ahead * exp(-age / 13.0) / 13.0 * 0.75
			var arm: Vector3 = p - (c + out * ring)
			var swirl: float = 0.13 * size * exp(-age / 30.0) * 0.22 / (arm.length() + 0.22)
			var v: Vector3 = out.cross(Vector3.UP).cross(arm).normalized() * swirl + out * grow
			if p.y < 0.03 and v.y < 0.0:
				v.y = 0.0
			return v
		FLOOR:
			return (tr.dir as Vector3).rotated(Vector3.UP, tr.bend * tr.age) * tr.speed * exp(-tr.age / tr.decay)
	return Vector3.ZERO


# ---------------------------------------------------------------- drawing

func _render() -> void:
	_eye = _view()
	var used := {"leaf": 0, "puff": 0, "glow": 0, "pool": 0}
	for tr in tracers:
		if tr.age <= 0.0 or tr.pts.size() < 2:
			continue
		var fade := smoothstep(0.0, 4.0, tr.age) * (1.0 - smoothstep(tr.life - 8.0, tr.life, tr.age))
		var pts: PackedVector3Array = tr.pts
		if tr.kind == FLOW:
			var s: Dictionary = tr.shot
			fade *= 1.0 - smoothstep(s.ended, s.ended + 5.0, now) if s.ended >= 0.0 else 1.0
			var c := _head(s)
			var f3 := Vector3(s.dir.x, 0.0, s.dir.y)
			var basis := Basis(f3, Vector3.UP, f3.cross(Vector3.UP).normalized())
			pts = PackedVector3Array()
			for q in tr.pts:
				pts.append(c + basis * q)
		var head := pts[pts.size() - 1]
		match tr.look:
			"leaf":
				_put("leaf", used, Transform3D(Basis.from_euler(Vector3(_hash(tr.key, 7), _hash(tr.key, 8), _hash(tr.key, 9)) * tr.age * 0.5)
					.scaled(Vector3.ONE * (0.06 + 0.03 * _hash(tr.key, 6))), head), Color(LEAF, 0.9 * fade))
			"puff":
				_put("puff", used, Transform3D(Basis(Vector3.BACK, _hash(tr.key, 6) * TAU).scaled(Vector3.ONE * 0.34 * (0.7 + tr.age / tr.life)),
					head + Vector3.UP * 0.05), Color(DUST, 0.2 * fade))
			_:
				_stroke(pts, tr.width, tr.alpha * fade, tr, tr.kind == FLOOR)
	if not cast.is_empty() and not _gust.is_empty() and _gust.launched < 0.0: # the gathering glow, the light on the floor
		var charge := clampf(cast.t / cast.w, 0.0, 1.0)
		_put("pool", used, _flat(_gust.at, 1.2 * _gust.size), Color(POOL, 0.26 * charge))
		_put("glow", used, _ball(_gust.palm, (0.14 + 0.2 * charge) * minf(_gust.power, 1.25)), Color(PALE, 0.8 * charge))
	for s in shots.values():
		if not s.has("r"):
			continue
		if s.ended < 0.0:
			_put("pool", used, _flat(_head(s), s.r * 1.6), Color(POOL, 0.22))
		elif s.hit and now - s.ended < AFTER:
			var h: float = now - s.ended
			_put("pool", used, _flat(_head(s), s.splash_r * 1.2), Color(POOL, 0.38 * (1.0 - smoothstep(4.0, 40.0, h))))
			_put("glow", used, _ball(_head(s), 0.4 * s.power * (1.0 + h / 10.0)), Color(PALE, 0.75 * (1.0 - smoothstep(0.0, 12.0, h))))
		_stream(s)
	for kind in used:
		_mm[kind].visible_instance_count = used[kind]
	_flush()


func _put(kind: String, used: Dictionary, xf: Transform3D, color: Color) -> void:
	var mm: MultiMesh = _mm[kind]
	var i: int = used[kind]
	if color.a <= 0.01 or i >= mm.instance_count:
		return
	mm.set_instance_transform(i, xf)
	mm.set_instance_color(i, color)
	used[kind] = i + 1


func _flat(at: Vector3, radius: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(radius, 1.0, radius)), Vector3(at.x, 0.012, at.z))


func _ball(at: Vector3, radius: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * radius * 2.0), at)


## The stream's body: a few broad veils of Air 06's current twisting round the aim behind its head.
func _stream(s: Dictionary) -> void:
	var fl: float = now - s.born
	var gone: float = smoothstep(s.ended, s.ended + 12.0, now) if s.ended >= 0.0 else 0.0
	if gone >= 1.0:
		return
	var r: float = s.r
	var f3 := Vector3(s.dir.x, 0.0, s.dir.y)
	var basis := Basis(f3, Vector3.UP, f3.cross(Vector3.UP).normalized())
	var c := _head(s)
	var length := minf(r * VEIL_LENGTH, s.travelled / UNIT + 0.1) * (1.0 - 0.6 * gone)
	if length < 0.05:
		return
	var bands := 4 if s.n == 3 else 3
	for b in bands:
		var key: int = s.seed * 10 + b
		var pts := PackedVector3Array()
		var sides := PackedVector3Array()
		for i in VEIL_POINTS:
			var back := 1.0 - float(i) / (VEIL_POINTS - 1)
			var th: float = TAU * b / bands + s.spin * (now * 0.1 + back * 1.5) + _hash(key, 11) * 0.6
			var radial := Vector3(0.0, sin(th), cos(th))
			pts.append(c + basis * (Vector3(-length * back, 0.0, 0.0) + radial * r * STREAM * (0.25 + 1.1 * back) * (1.0 + 0.4 * gone)))
			sides.append(basis * radial)
		_band(pts, sides, r * VEIL_WIDTH * (0.85 + 0.3 * _hash(key, 12)), 0.85 * smoothstep(-1.0, 6.0, fl) * (1.0 - gone), key)


func _view() -> Vector3:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return Vector3(0, 0.616, 0.788)
	return (global_basis.inverse() * cam.global_basis.z).normalized() # this node is squashed: the view in its own frame


## A broad veil along pts (Air 06's kind 1): its width runs along `sides`, widening toward the tail.
func _band(pts: PackedVector3Array, sides: PackedVector3Array, width: float, alpha: float, key: int) -> void:
	var count := pts.size()
	if count < 2 or alpha <= 0.004:
		return
	var seeds := Color(_hash(key, 1), _hash(key, 2), _hash(key, 3), minf(alpha, 1.0))
	var extra := Vector2(_hash(key, 4), _hash(key, 5))
	var base := _wv.size()
	var view := _eye
	for i in count:
		var u := float(i) / (count - 1)
		var prof := minf(1.0, minf(u / 0.45, (1.0 - u) / 0.12))
		var tangent := (pts[mini(i + 1, count - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var facing_side := tangent.cross(view).normalized()
		var side := (sides[i] + facing_side * signf(facing_side.dot(sides[i]) + 1e-4) * 0.35).normalized()
		side = (side - tangent * side.dot(tangent)).normalized()
		var tint := Color(seeds.r, seeds.g, seeds.b, seeds.a * smoothstep(0.12, 0.5, absf(tangent.cross(side).normalized().dot(view))))
		var w := width * maxf(0.08, sin(prof * PI * 0.5)) * (0.6 + 0.6 * (1.0 - u)) * 0.5
		for row in VEIL_ROWS + 1:
			var v := float(row) / VEIL_ROWS
			_wv.append(pts[i] + side * w * (1.0 - 2.0 * v))
			_wn.append(Vector3.RIGHT)
			_wu.append(Vector2(u, v))
			_wu2.append(extra)
			_wc.append(tint)
	var stride := VEIL_ROWS + 1
	for i in count - 1:
		for row in VEIL_ROWS:
			var k := base + i * stride + row
			_wi.append(k)
			_wi.append(k + 1)
			_wi.append(k + stride)
			_wi.append(k + 1)
			_wi.append(k + stride + 1)
			_wi.append(k + stride)


## A wind line along pts (Air 06's kind 0): tapered at both ends; flat ones lie on the floor.
func _stroke(all: PackedVector3Array, width: float, alpha: float, tr: Dictionary, flat: bool) -> void:
	if alpha <= 0.004:
		return
	var pts := all
	if all.size() > POINTS: # every few trail points, always the newest
		pts = PackedVector3Array()
		var every := ceili(float(all.size() - 1) / (POINTS - 1))
		for i in range((all.size() - 1) % every, all.size(), every):
			pts.append(all[i])
	var count := pts.size()
	var seeds: Color = tr.seeds
	seeds.a = minf(alpha, 1.0)
	var extra: Vector2 = tr.extra
	var base := _wv.size()
	var view := _eye
	for i in count:
		var side := (pts[mini(i + 1, count - 1)] - pts[maxi(i - 1, 0)]).cross(Vector3.UP if flat else view)
		side = side.normalized() if side.length_squared() > 1e-12 else Vector3.BACK
		var u := float(i) / (count - 1)
		var w := width * 3.0 * maxf(0.06, sin(minf(1.0, minf(u / 0.25, (1.0 - u) / 0.3)) * PI * 0.5)) * 0.5
		var at := pts[i] + (Vector3.UP * 0.003 if flat else Vector3.ZERO)
		_wv.append(at + side * w) # plain appends: a literal array per call allocates
		_wv.append(at - side * w)
		_wn.append(Vector3.UP)
		_wn.append(Vector3.UP)
		_wu.append(Vector2(u, 0.0))
		_wu.append(Vector2(u, 1.0))
		_wu2.append(extra)
		_wu2.append(extra)
		_wc.append(seeds)
		_wc.append(seeds)
	for i in count - 1:
		var k := base + i * 2
		_wi.append(k)
		_wi.append(k + 1)
		_wi.append(k + 2)
		_wi.append(k + 1)
		_wi.append(k + 3)
		_wi.append(k + 2)


func _flush() -> void:
	_paint.set_shader_parameter("age", now / 60.0)
	_mesh.clear_surfaces()
	if not _wi.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _wv
		arrays[Mesh.ARRAY_NORMAL] = _wn
		arrays[Mesh.ARRAY_TEX_UV] = _wu
		arrays[Mesh.ARRAY_TEX_UV2] = _wu2
		arrays[Mesh.ARRAY_COLOR] = _wc
		arrays[Mesh.ARRAY_INDEX] = _wi
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for array in [_wv, _wn, _wu, _wu2, _wc, _wi]:
		array.clear()


static func _hash(key: int, salt: int) -> float:
	return fposmod(sin(key * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


# ---------------------------------------------------------------- leaves, dust, glows, pools

func _build_parts() -> void:
	if _leaf_mesh == null:
		_leaf_mesh = _leaf()
		_wisp_texture = _wisp()
		_radial = GradientTexture2D.new()
		_radial.fill = GradientTexture2D.FILL_RADIAL
		_radial.fill_from = Vector2(0.5, 0.5)
		_radial.fill_to = Vector2(1.0, 0.5)
		_radial.gradient = Gradient.new()
		_radial.gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		_radial.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	var leaf := _paint_of(null, false, false)
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mm.leaf = _multimesh(_leaf_mesh, leaf, 48)
	var quad := QuadMesh.new()
	var puff := _paint_of(_wisp_texture, true, false)
	puff.render_priority = -1
	_mm.puff = _multimesh(quad, puff, 64)
	var glow := _paint_of(_radial, true, false)
	glow.render_priority = 4
	_mm.glow = _multimesh(quad, glow, 8)
	var plane := PlaneMesh.new()
	plane.size = Vector2(2, 2)
	var pool := _paint_of(_radial, false, true)
	pool.render_priority = -4
	_mm.pool = _multimesh(plane, pool, 12)


func _paint_of(texture: Texture2D, billboard: bool, add: bool) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = texture
	if billboard:
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		paint.billboard_keep_scale = true
	if add:
		paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return paint


func _multimesh(mesh: Mesh, paint: Material, most: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = most
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = paint
	node.custom_aabb = AABB(Vector3(-1e4, -10, -1e4), Vector3(2e4, 40, 2e4))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mm


## A lens-shaped leaf, about 1 long.
static func _leaf() -> ArrayMesh:
	var outline := PackedVector3Array()
	for i in 9:
		outline.append(Vector3(i / 8.0 - 0.5, 0, sin(i / 8.0 * PI) * 0.32))
	for i in range(7, 0, -1):
		outline.append(Vector3(i / 8.0 - 0.5, 0, -sin(i / 8.0 * PI) * 0.32))
	var verts := PackedVector3Array()
	for i in range(1, outline.size() - 1):
		verts.append_array([outline[0], outline[i], outline[i + 1]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Air 09's wisp: warped noise in a soft disc, porous rather than a round puff.
static func _wisp() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 1109
	noise.frequency = 0.028
	noise.fractal_octaves = 4
	var size := 64
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var q := Vector2(x, y) / (size - 1.0) * 2.0 - Vector2.ONE
			var s := 96.0 / size # the lab's 96 px pattern
			var warp := Vector2(noise.get_noise_2d(x * s + 300, y * s), noise.get_noise_2d(x * s, y * s + 300)) * 0.35
			var disc := (1.0 - smoothstep(0.35, 1.0, (q + warp).length())) * (1.0 - smoothstep(0.7, 0.98, q.length()))
			image.set_pixel(x, y, Color(1, 1, 1, disc * smoothstep(-0.35, 0.3, noise.get_noise_2d(x * s * 1.3 + 50, y * s * 1.3))))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func reset() -> void:
	super.reset()
	tracers.clear()
	_gust = {}
	_render()


func count() -> int:
	return shots.size() + int(not cast.is_empty() or not tracers.is_empty())
