extends "res://vfx/ranged/shots.gd"
## Earth 21 Orbiting Stones (lab, approved 2026-12-15) on the live ranged combo: three stones tear out of
## the ground during the first cast and orbit the caster; each shot throws the one nearest the striking
## hand, and it shatters where the core ends the shot, as wide as the burst it left. Stones nobody throws
## crumble once the combo is over. 1 unit = 64 px, as in the lab.

const PARTS := preload("res://vfx/earth/parts/boulder_parts.tscn")
const GROUND := preload("res://vfx/ranged/stone_ground.gdshader")
const STONES := 3
const HALF := [0.165, 0.15, 0.175] # the lab's stone half widths, units
const BIG := 1.3 # the two-palm stone, over the others
const SOCKET_R := 0.7
const ORBIT := Vector3(0.74, 0.6, 0.042) # radius, height, radians per tick
const RISE := 9.0 # ticks to climb into the orbit
const PULL := 7.0 # ticks a stone takes to come to the striking hand
const IDLE := 20.0 # ticks without a ranged action until the rest crumble
const FALL := 9.0 # ticks they take to drop
const STRIKE := [Vector3(0.38, 0.52, 0.16), Vector3(0.38, 0.52, -0.16), Vector3(0.44, 0.6, 0.0)] # right, left, both palms
const MAX_BITS := 360
const MAX_SHARDS := 96
const MARK_LIFE := 70.0

static var _rocks: Array[ArrayMesh] = []
static var _shard: ArrayMesh

var ring: Array[float] = [-1.0, -1.0, -1.0] # tick each orbiting stone was raised, -1 none
var _falling := -1.0 # tick the unthrown stones started to drop
var _last := -1e9 # last tick with a ranged action
var _at := Vector2.ZERO # the caster, px
var _aim := Vector2.RIGHT
var _pick := -1 # the stone coming to the hand
var _nodes: Array[MeshInstance3D] = []
var _marks: Array[Dictionary] = [] # {at (px), r, wave (px), born, seed}
var _quads: Array[MeshInstance3D] = []
var _bits: Array[Dictionary] = []
var _shards: Array[Dictionary] = []
var _mm := {} # "dust", "gravel", "shard" -> MultiMesh
var _rng := RandomNumberGenerator.new()
var _skin := StandardMaterial3D.new()
var _floor := ShaderMaterial.new()
var _plane := PlaneMesh.new()


func _init() -> void:
	element = "earth"


func _ready() -> void:
	_rng.seed = 21
	_skin.vertex_color_use_as_albedo = true
	_skin.roughness = 1.0
	_floor.shader = GROUND
	_floor.render_priority = -8
	if _rocks.is_empty():
		for i in STONES:
			_rocks.append(_facet(70 + i, 2, Vector3(1.0, 0.82, 0.9)))
		_shard = _facet(300, 1, Vector3(1.0, 0.75, 0.85))
	var parts := PARTS.instantiate()
	_mm.dust = _multimesh((parts.get_node("Dust") as CPUParticles3D).mesh, MAX_BITS, true)
	_mm.gravel = _multimesh((parts.get_node("Gravel") as CPUParticles3D).mesh, MAX_BITS, true)
	_mm.shard = _multimesh(_shard, MAX_SHARDS, false, _skin)
	parts.free()
	_stone(0).visible = false
	_quad(0).visible = false


func _multimesh(mesh: Mesh, most: int, custom: bool, material: Material = null) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = most
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	node.custom_aabb = AABB(Vector3(-1e4, -10, -1e4), Vector3(2e4, 40, 2e4))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mm


func _stone(i: int) -> MeshInstance3D:
	while _nodes.size() <= i:
		var node := MeshInstance3D.new()
		node.material_override = _skin
		node.mesh = _rocks[_nodes.size() % STONES]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_nodes.append(node)
	return _nodes[i]


func _quad(i: int) -> MeshInstance3D:
	while _quads.size() <= i:
		var node := MeshInstance3D.new()
		node.mesh = _plane
		node.material_override = _floor
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_quads.append(node)
	return _quads[i]


# ---------------------------------------------------------------- the stones

func _cast_started() -> void:
	_at = cast.at
	if _falling >= 0.0: # the old ones are let go; new ones rise
		_crumble()
	if cast.n == 1 or ring.max() < 0.0:
		for i in STONES:
			if ring[i] < 0.0:
				ring[i] = floorf(now) + i
				var s := _socket(i)
				var at := _at + Vector2(s.x, s.z) * 64.0
				_mark(at, HALF[i] * 0.8, 0.0)
				_burst_bits(Vector3(at.x / 64.0, 0.05, at.y / 64.0), 0.6, Vector3.UP, ring[i])
	_pick = -1


func _fired(s: Dictionary) -> void:
	s.stone = _pick if _pick >= 0 else (s.n - 1) % STONES
	s.hand = _hand(s.n)
	ring[s.stone] = -1.0
	_pick = -1


func _landed(s: Dictionary) -> void:
	var splash: float = s.splash if s.splash > 0.0 else 56.0
	var k := splash / 56.0 * (1.15 if s.n == 3 else 1.0)
	var at := Vector3(s.pos.x / 64.0, 0.42, s.pos.y / 64.0)
	var way := Vector3(s.dir.x, 0.0, s.dir.y)
	var ground := Vector3(at.x, 0.05, at.z)
	_mark(s.pos, 0.2 * k, splash)
	_throw_shards(at, 4, Vector2(0.05, 0.1) * k, way, Vector2(1.0, 2.4), Vector2(0.8, 2.0), 1.1)
	for i in 6: # shards thrown out all round, about as far as the splash reaches
		_throw_shards(at, 1, Vector2(0.04, 0.08) * k, Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0), Vector2(1.6, 2.6) * k, Vector2(0.6, 1.4), 0.3)
	_burst_bits(at, 0.9 * k, way + Vector3(0, 0.7, 0), s.ended)
	_burst_bits(ground, 0.7 * k, Vector3.ZERO, s.ended + 1.0)
	for i in 5: # a ring of dust thrown out by the burst
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 5.0 + 0.4)
		_burst_bits(ground + out * splash / 64.0 * 0.55, 0.6 * k, out + Vector3(0, 0.4, 0), s.ended + 1.5, false)


func _draw(_ticks: int) -> void:
	if not cast.is_empty():
		_at = cast.at
		_aim = cast.aim
		_last = now
		_falling = -1.0
		if _pick < 0 and cast.t >= cast.w - PULL and cast.t < cast.w:
			_pick = _nearest(_hand(cast.n))
	elif ring.max() >= 0.0:
		if _falling < 0.0 and now - _last > IDLE:
			_falling = now
		elif _falling >= 0.0 and now - _falling > FALL:
			_crumble()
	if cast.is_empty():
		_pick = -1
	var used := 0
	var quads := 0
	for i in STONES:
		if ring[i] < 0.0 or now < ring[i]:
			continue
		var at := _orbiting(i)
		var size: float = HALF[i] * 2.0
		if i == _pick:
			at = at.lerp(_hand(cast.n), smoothstep(cast.w - PULL, cast.w - 1.0, cast.t))
			size *= lerpf(1.0, BIG, cast.t / cast.w) if cast.n == 3 else 1.0
		_put(used, i, at, Basis(Vector3(0.3, 1.0, 0.25 * (i - 1)).normalized(), 0.05 * (now - ring[i]) + i * 1.3), size)
		_shadow(quads, at, size * 0.7)
		used += 1
		quads += 1
	for key in shots:
		var s: Dictionary = shots[key]
		if s.ended >= 0.0:
			continue
		var d: float = s.travelled / 64.0
		var ahead: Vector2 = s.from + s.dir * s.travelled
		var at := Vector3(ahead.x / 64.0, lerpf(s.hand.y, 0.42, clampf(d / 3.0, 0.0, 1.0)), ahead.y / 64.0)
		var size: float = HALF[s.stone] * 2.0 * (BIG if s.n == 3 else 1.0)
		var tumble := Basis(Vector3(s.dir.x, 0, s.dir.y).cross(Vector3.UP).normalized(), -0.6 * (now - s.born) / (BIG if s.n == 3 else 1.0))
		_put(used, s.stone, at, tumble * Basis(Vector3.UP, s.born), size)
		_shadow(quads, at, size * 0.7)
		used += 1
		quads += 1
	for i in range(used, _nodes.size()):
		_nodes[i].visible = false
	quads = _draw_marks(quads)
	for i in range(quads, _quads.size()):
		_quads[i].visible = false
	_draw_bits()
	_draw_shards()


func _put(i: int, rock: int, at: Vector3, turn: Basis, size: float) -> void:
	var node := _stone(i)
	node.visible = true
	node.mesh = _rocks[rock]
	node.transform = Transform3D(turn.scaled(Vector3.ONE * size), at)


## The striking hand, in world units.
func _hand(n: int) -> Vector3:
	return frame(_at, _aim) * (STRIKE[n - 1] as Vector3)


func _socket(i: int) -> Vector3:
	var a := TAU * i / STONES + 0.35
	return Vector3(SOCKET_R * cos(a), -0.2, SOCKET_R * sin(a))


## Where stone i is while nobody throws it: out of its socket, into the orbit, and down again.
func _orbiting(i: int) -> Vector3:
	var a := TAU * i / STONES + ORBIT.z * now
	var orbit := Vector3(ORBIT.x * cos(a), ORBIT.y + 0.06 * sin(a * 2.0 + i) + 0.025 * sin(now * 0.09 + i * 1.7), ORBIT.x * sin(a))
	var k := clampf((now - ring[i]) / RISE, 0.0, 1.0)
	var s := _socket(i)
	var climb := Vector3(s.x, lerpf(s.y, orbit.y, 1.0 - pow(1.0 - k, 3.0)), s.z)
	var at := climb.lerp(orbit, smoothstep(0.35, 1.0, k))
	if _falling >= 0.0:
		at.y = lerpf(at.y, 0.1, pow(clampf((now - _falling) / FALL, 0.0, 1.0), 2.0))
	return at + Vector3(_at.x / 64.0, 0.0, _at.y / 64.0)


func _nearest(to: Vector3) -> int:
	var best := -1
	for i in STONES:
		if ring[i] >= 0.0 and (best < 0 or _orbiting(i).distance_to(to) < _orbiting(best).distance_to(to)):
			best = i
	return best


## The stones nobody threw break on the ground.
func _crumble() -> void:
	for i in STONES:
		if ring[i] < 0.0:
			continue
		var at := _orbiting(i)
		_throw_shards(at, 4, Vector2(0.05, 0.1), Vector3.RIGHT.rotated(Vector3.UP, i * 2.1), Vector2(0.3, 0.9), Vector2(0.3, 0.8), PI)
		_burst_bits(Vector3(at.x, 0.05, at.z), 0.6, Vector3.ZERO, now)
		ring[i] = -1.0
	_falling = -1.0


# ---------------------------------------------------------------- ground marks

func _mark(at: Vector2, r: float, wave: float) -> void:
	_marks.append({"at": at, "r": r, "wave": wave, "born": now, "seed": _rng.randf() * 40.0})


func _shadow(i: int, at: Vector3, r: float) -> void:
	var q := _quad(i)
	_lay(q, Vector2(at.x, at.z), r)
	q.set_instance_shader_parameter("shadow", Vector2(r, 0.5 * clampf(at.y * 3.0, 0.0, 1.0)))
	q.set_instance_shader_parameter("torn", Vector2.ZERO)
	q.set_instance_shader_parameter("wave", Vector2(-1.0, 0.1))


func _draw_marks(i: int) -> int:
	_marks = _marks.filter(func(m): return now - m.born < MARK_LIFE)
	for m in _marks:
		var q := _quad(i)
		var age: float = now - m.born
		_lay(q, m.at / 64.0, maxf(m.r * 2.0, m.wave / 64.0 * 1.8 if age < 22.0 else 0.0))
		q.set_instance_shader_parameter("shadow", Vector2.ZERO)
		q.set_instance_shader_parameter("torn", Vector2(m.r, smoothstep(0.0, 2.5, age) * (1.0 - smoothstep(MARK_LIFE - 25.0, MARK_LIFE, age))))
		q.set_instance_shader_parameter("wave", Vector2(age if m.wave > 0.0 else -1.0, m.wave / 64.0))
		q.set_instance_shader_parameter("seed", m.seed)
		i += 1
	return i


func _lay(q: MeshInstance3D, at: Vector2, half: float) -> void:
	q.visible = true
	q.position = Vector3(at.x, 0.012, at.y)
	q.scale = Vector3(half, 1.0, half) # the plane is 2 x 2
	q.set_instance_shader_parameter("half_size", half)


# ---------------------------------------------------------------- dust, gravel, shards

## One burst of the approved Earth 05 dust (5 puffs) and gravel (7 bits): dir ZERO goes up, wide.
func _burst_bits(at: Vector3, size: float, dir: Vector3, born: float, gravel := true) -> void:
	var aimed := dir != Vector3.ZERO
	var base := dir.normalized() if aimed else Vector3.UP
	for kind: String in ["dust", "gravel"] if gravel else ["dust"]:
		var dust := kind == "dust"
		for i in 5 if dust else 7:
			var speed := (_rng.randf_range(0.1, 0.5) if dust else _rng.randf_range(0.4, 1.5)) + (_rng.randf_range(0.6, 1.2) if aimed else 0.0)
			_bits.append({"kind": kind, "born": born, "at": at, "size": size, "off": _cone(Vector3.UP, PI) * _rng.randf_range(0.0, 0.15),
				"v": _cone(base, deg_to_rad(35.0 if aimed else (60.0 if dust else 180.0))) * speed, "damp": _rng.randf_range(1.0, 2.0),
				"scale": _rng.randf_range(0.7, 1.3) * size, "angle": _rng.randf_range(0.0, TAU), "seed": _rng.randf(), "life": 24.0 if dust else 21.6})


func _cone(axis: Vector3, spread: float) -> Vector3:
	var side := axis.cross(Vector3(0.31, 0.17, 0.93)).normalized()
	return axis.rotated(side, acos(lerpf(1.0, cos(spread), _rng.randf()))).rotated(axis, _rng.randf_range(0.0, TAU)).normalized()


func _draw_bits() -> void:
	_bits = _bits.filter(func(b): return now - b.born < b.life)
	var n := {"dust": 0, "gravel": 0}
	for b in _bits:
		var age: float = (now - b.born) / 60.0
		var i: int = n[b.kind]
		if age < 0.0 or i >= MAX_BITS:
			continue
		n[b.kind] = i + 1
		var p: Vector3
		if b.kind == "dust":
			var speed: float = b.v.length()
			var a := minf(age, speed / b.damp)
			p = b.off + b.v / maxf(speed, 1e-4) * (speed * a - 0.5 * b.damp * a * a) + Vector3(0, 0.15 * age * age, 0)
		else:
			p = b.off + b.v * age + Vector3(0, -3.0 * age * age, 0)
		var at: Vector3 = b.at + p * b.size
		at.y = maxf(at.y, 0.03)
		_mm[b.kind].set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * b.scale), at))
		_mm[b.kind].set_instance_custom_data(i, Color(b.angle, (now - b.born) / b.life, b.seed, 1.0))
	for kind in n:
		_mm[kind].visible_instance_count = n[kind]


## n shards from `at`: thrown along dir (speed and upward speed in units a second), they fall, rest and shrink away.
func _throw_shards(at: Vector3, n: int, size: Vector2, dir: Vector3, speed: Vector2, up: Vector2, spread: float) -> void:
	for i in n:
		var s := _rng.randf_range(size.x, size.y)
		var v := dir.rotated(Vector3.UP, _rng.randf_range(-spread, spread) * 0.7) * _rng.randf_range(speed.x, speed.y) + Vector3(0, _rng.randf_range(up.x, up.y), 0)
		_shards.append({"born": now, "at": at, "v": v, "size": s, "land": (v.y + sqrt(v.y * v.y + 19.6 * maxf(at.y - s * 0.35, 0.0))) / 9.8,
			"axis": _cone(Vector3.UP, PI), "spin": _rng.randf_range(8.0, 16.0), "rest": _rng.randf_range(0.45, 0.7)})


func _draw_shards() -> void:
	_shards = _shards.filter(func(f): return (now - f.born) / 60.0 < f.rest + 0.35)
	var n := mini(_shards.size(), MAX_SHARDS)
	for i in n:
		var f := _shards[_shards.size() - 1 - i] # the newest, if there are too many
		var age: float = (now - f.born) / 60.0
		var a := minf(age, f.land)
		var p: Vector3 = f.at + f.v * a + Vector3(0, -4.9 * a * a, 0)
		p.y = maxf(p.y, f.size * 0.35)
		_mm.shard.set_instance_transform(i, Transform3D(Basis(f.axis, f.spin * a).scaled(Vector3.ONE * f.size * (1.0 - smoothstep(f.rest, f.rest + 0.35, age))), p))
	_mm.shard.visible_instance_count = n


# The approved Earth faceted block builder (Earth 07-21) at unit size: jittered vertices, flat shading,
# sandstone-to-slate tint per facet, darker toward the bottom.
static func _facet(seed_id: int, subdiv: int, size: Vector3) -> ArrayMesh:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.subdivide_width = subdiv
	box.subdivide_height = subdiv
	box.subdivide_depth = subdiv * 2
	var arrays := box.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var moved := PackedVector3Array()
	for v in verts:
		var h := fposmod(sin(v.snapped(Vector3.ONE * .01).dot(Vector3(12.9, 78.2, 37.7)) + seed_id * 3.1) * 43758.5, 1.0)
		moved.append(v * size + (Vector3(h, fposmod(h * 7.3, 1.0), fposmod(h * 3.7, 1.0)) - Vector3.ONE * .5) * .22 * size * .7)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, idx.size(), 3):
		var tri := [moved[idx[t]], moved[idx[t + 1]], moved[idx[t + 2]]]
		var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
		var tone := clampf(n.y * .5 + .8 + (fposmod(sin(t * 12.9 + seed_id) * 999.0, 1.0) - .5) * .35, 0, 1)
		var low := clampf((.1 - (tri[0].y + tri[1].y + tri[2].y) / 3.0 / size.y) * 1.5, 0, .5)
		st.set_color(Color("#554f46").lerp(Color("#dcb882"), tone).darkened(low))
		for p in tri:
			st.add_vertex(p)
	st.generate_normals()
	return st.commit()


func reset() -> void:
	super.reset()
	ring = [-1.0, -1.0, -1.0]
	_falling = -1.0
	_last = -1e9
	_pick = -1
	_marks.clear()
	_bits.clear()
	_shards.clear()
	_draw(0)


func count() -> int:
	return shots.size() + int(not cast.is_empty() or ring.max() >= 0.0 or not _shards.is_empty() or not _marks.is_empty())
