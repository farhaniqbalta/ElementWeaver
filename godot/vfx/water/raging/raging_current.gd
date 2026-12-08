extends Node3D
## WH01 Raging Current presentation (artifact `water-13-raging-current`), in the approved Water skin.
## Feed it authoritative events (channel start/end, bolt emitted/hit/expired, aim) and call
## advance(ticks) once per rendered frame. Ground positions are (x, z) in units, 1 unit = 64 px.
## Bolts move in a straight line at their emitted velocity, as the core moves them; the caller
## says when one hits or expires.

@export var ring_radius := 0.625      ## = 40 px bolt spawn offset
@export var ring_height := 0.32       ## waist height of the 0.6-unit caster
@export var tube := 0.085             ## ring tube radius
@export var circulation := 0.11       ## rad per tick
@export var gather_ticks := 10.0      ## = action windup
@export var disperse_ticks := 22.0
@export var emit_every := 6.0         ## only times the cosmetic bulge before each bolt
@export var bolt_head_radius := 0.095 ## core hit radius is 12 px = 0.19
@export var bolt_length := 0.9
@export var max_droplets := 700
@export var side_angle := 50.0        ## degrees off the aim where alternate bolts leave the ring
@export var converge_ticks := 6.0    ## ticks for a bolt to curve from the ring onto its own lane

const RING_SHADER := preload("res://vfx/water/raging/ring.gdshader")
const BOLT_SHADER := preload("res://vfx/water/raging/bolt.gdshader")
const SPLASH_SHADER := preload("res://vfx/water/raging/splash.gdshader")
const GRAVITY := 9.8 / 3600.0  # units per tick^2

enum { IDLE, CHANNEL, DISPERSE }

var _state := IDLE
var _t := 0.0
var _end_t := 0.0
var _flow := 0.0
var _aim := 0.0
var _origin := Vector3.ZERO
var _next_emit := 0.0
var _side := 1.0  # left / right alternation, like the alternating palm pushes
var _rings: Array[ShaderMaterial] = []
var _ring_nodes: Array[MeshInstance3D] = []
var _ring_specs := [[1.0, 1.0, 0.0, 0.025], [0.84, 0.5, 2.3, 0.045]]  # radius, tube, seed, wave
var _bolts := {}
var _splashes: Array = []
var _rng := RandomNumberGenerator.new()
var _dp := PackedVector3Array()
var _dv := PackedVector3Array()
var _dl := PackedFloat32Array()
var _dm := PackedFloat32Array()
var _ds := PackedFloat32Array()
var _mm: MultiMesh
var _bolt_mesh: ArrayMesh
var _splash_mesh: ArrayMesh


func _ready() -> void:
	_rng.seed = 13
	var ring_mesh := _grid(128, 18, AABB(Vector3(-2, -1, -2), Vector3(4, 3, 4)))
	_bolt_mesh = _grid(32, 14, AABB(Vector3(-1, -1, -1), Vector3(2, 2, 3)))
	_splash_mesh = _grid(48, 10, AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2)))
	# the main ring and a thinner braided strand inside it
	for spec in _ring_specs:
		var m := ShaderMaterial.new()
		m.shader = RING_SHADER
		m.set_shader_parameter("seed", spec[2])
		m.set_shader_parameter("wave_amp", spec[3])
		var mi := MeshInstance3D.new()
		mi.mesh = ring_mesh
		mi.material_override = m
		mi.visible = false
		add_child(mi)
		_rings.append(m)
		_ring_nodes.append(mi)
	# droplets: the approved basic attack droplet material
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 6
	ball.rings = 3
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.albedo_color = Color(0.62, 0.88, 0.95)
	ball.material = skin
	_mm.mesh = ball
	_mm.instance_count = max_droplets
	_mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	mmi.custom_aabb = AABB(Vector3(-64, -2, -64), Vector3(128, 8, 128))
	add_child(mmi)


# --- authoritative events -------------------------------------------------

func channel_start(origin: Vector2, aim: Vector2) -> void:
	_origin = Vector3(origin.x, 0, origin.y)
	_state = CHANNEL
	_t = 0.0
	_aim = aim.angle()
	_next_emit = gather_ticks
	for i in _rings.size():
		_ring_nodes[i].position = _origin
		_ring_nodes[i].visible = true
		_rings[i].set_shader_parameter("cover_start", _aim + PI * (0.7 + 0.4 * i))
		_rings[i].set_shader_parameter("disperse", 0.0)
	# water drawn up from the ground around the caster
	for i in 40:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(0.95, 1.4)
		var p := _origin + Vector3(cos(a) * r, 0.02, sin(a) * r)
		var target := _origin + Vector3(cos(a + 0.6) * ring_radius, ring_height, sin(a + 0.6) * ring_radius)
		var life := _rng.randf_range(7.0, 11.0)
		var v := (target - p) / life
		v.y += GRAVITY * life * 0.5
		_spawn_drop(p, v, life, _rng.randf_range(0.02, 0.04))


func follow(origin: Vector2, aim: Vector2) -> void:
	_origin = Vector3(origin.x, 0, origin.y)
	_aim = aim.angle()
	for ring in _ring_nodes:
		ring.position = _origin


func is_live() -> bool:
	return _state != IDLE or not _bolts.is_empty() or not _splashes.is_empty() or not _dp.is_empty()


func bolt_moved(id: Vector2i, ground_pos: Vector2, vel: Vector2, age: float) -> void:
	var b: Dictionary = _bolts[id]
	b.pos = Vector3(ground_pos.x, ring_height, ground_pos.y)
	b.vel = Vector3(vel.x, 0, vel.y)
	b.age = age
	_place_bolt(b)


func bolt_emitted(id: Vector2i, ground_pos: Vector2, vel: Vector2) -> void:
	var m := ShaderMaterial.new()
	m.shader = BOLT_SHADER
	var mi := MeshInstance3D.new()
	mi.mesh = _bolt_mesh
	mi.material_override = m
	add_child(mi)
	var pos := Vector3(ground_pos.x, ring_height, ground_pos.y)
	var v := Vector3(vel.x, 0.0, vel.y)
	# where it tears off the ring: this side's flank
	var fwd := v.normalized()
	var a := deg_to_rad(side_angle) * _side
	var ring_pt := _origin + Vector3(0, ring_height, 0) + (fwd * cos(a) + Vector3(-fwd.z, 0, fwd.x) * sin(a)) * ring_radius
	_bolts[id] = {"node": mi, "mat": m, "pos": pos, "vel": v, "age": 0.0, "off": ring_pt - pos}
	_place_bolt(_bolts[id])
	_next_emit = _t + emit_every
	# the portion tearing off this side of the ring
	var start: Vector3 = mi.position
	var lat := Vector3(-v.z, 0, v.x).normalized()
	for i in 6:
		var dv := v * _rng.randf_range(0.15, 0.45) + lat * _side * _rng.randf_range(-0.02, 0.0) + Vector3(0, _rng.randf_range(0.0, 0.015), 0)
		_spawn_drop(start + lat * _rng.randf_range(-0.1, 0.1), dv, _rng.randf_range(8.0, 14.0), _rng.randf_range(0.018, 0.032))
	_side = -_side


func bolt_hit(id: Vector2i, at: Vector2) -> void:
	var b: Dictionary = _bolts.get(id, {})
	if b.is_empty():
		return
	var p := Vector3(at.x, ring_height, at.y)
	var back: Vector3 = -b.vel.normalized()
	_splash(p, back)
	for i in 22:
		var dir: Vector3 = (back * _rng.randf_range(0.2, 1.0) + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.2, 1.3), _rng.randf_range(-1, 1)) * 0.7).normalized()
		_spawn_drop(p, dir * _rng.randf_range(0.015, 0.045), _rng.randf_range(12.0, 22.0), _rng.randf_range(0.02, 0.045))
	_free_bolt(id)


func bolt_expired(id: Vector2i) -> void:
	var b: Dictionary = _bolts.get(id, {})
	if b.is_empty():
		return
	# no target: the bolt loses cohesion and rains out ahead
	var fwd: Vector3 = b.vel.normalized()
	for i in 18:
		var p: Vector3 = b.pos + fwd * _rng.randf_range(0.0, bolt_length)
		var v: Vector3 = b.vel * _rng.randf_range(0.25, 0.6) + Vector3(_rng.randf_range(-0.01, 0.01), _rng.randf_range(0.0, 0.012), _rng.randf_range(-0.01, 0.01))
		_spawn_drop(p, v, _rng.randf_range(16.0, 26.0), _rng.randf_range(0.022, 0.045))
	_free_bolt(id)


func channel_end() -> void:
	if _state != CHANNEL:
		return
	_state = DISPERSE
	_end_t = 0.0
	# the ring lets go: water sheds off along the circulation and falls
	for i in 60:
		var a := _rng.randf() * TAU
		var p := _origin + Vector3(cos(a) * ring_radius, ring_height, sin(a) * ring_radius)
		var tangent := Vector3(-sin(a), 0, cos(a))
		var v := tangent * ring_radius * circulation * _rng.randf_range(0.6, 1.1) + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.003, 0.015)
		_spawn_drop(p, v, _rng.randf_range(14.0, 24.0), _rng.randf_range(0.02, 0.045))


# --- per frame ------------------------------------------------------------

func advance(dt: float) -> void:
	_t += dt
	_flow += circulation * dt
	match _state:
		CHANNEL:
			var cover: float = clamp(_t / (gather_ticks * 0.8), 0.0, 1.0)
			var thick: float = lerp(0.45, 1.0, smoothstep(0.0, gather_ticks * 2.2, _t))
			var pre: float = clamp(1.0 - (_next_emit - _t) / 5.0, 0.0, 1.0)
			for i in _rings.size():
				var spec: Array = _ring_specs[i]
				var m := _rings[i]
				m.set_shader_parameter("cover", cover)
				m.set_shader_parameter("tube", tube * spec[1] * thick)
				m.set_shader_parameter("ring_radius", ring_radius * spec[0])
				m.set_shader_parameter("height", ring_height + 0.02 * i)
				m.set_shader_parameter("aim_angle", _aim + _side * deg_to_rad(side_angle))
				m.set_shader_parameter("bulge", pre * pre * (1.0 - 0.6 * i))
			if _rng.randf() < 0.4 * dt:
				var a := _rng.randf() * TAU
				var p := _origin + Vector3(cos(a), 0, sin(a)) * ring_radius * 1.1 + Vector3(0, ring_height, 0)
				_spawn_drop(p, Vector3(-sin(a), 0.2, cos(a)) * 0.02, 12.0, 0.02)
		DISPERSE:
			_end_t += dt
			var k: float = clamp(_end_t / disperse_ticks, 0.0, 1.0)
			for m in _rings:
				m.set_shader_parameter("disperse", k)
				m.set_shader_parameter("bulge", 0.0)
			if k >= 1.0:
				_state = IDLE
				for n in _ring_nodes:
					n.visible = false
	for i in _rings.size():
		_rings[i].set_shader_parameter("flow_phase", _flow * (1.0 + 0.25 * i))
		_rings[i].set_shader_parameter("flow", _t)
	for id in _bolts.keys():
		var b: Dictionary = _bolts[id]
		b.pos += b.vel * dt
		b.age += dt
		_place_bolt(b)
		if _rng.randf() < 0.4 * dt:
			var tail: Vector3 = _visual_pos(b, b.age) - b.vel.normalized() * bolt_length * _rng.randf_range(0.5, 0.9)
			_spawn_drop(tail, b.vel * 0.3 + Vector3(_rng.randf_range(-0.006, 0.006), 0.004, _rng.randf_range(-0.006, 0.006)), _rng.randf_range(8.0, 12.0), _rng.randf_range(0.015, 0.028))
	for s in _splashes.duplicate():
		s.age += dt
		var p: float = s.age / s.life
		if p >= 1.0:
			s.node.queue_free()
			_splashes.erase(s)
		else:
			s.mat.set_shader_parameter("prog", p)
			s.mat.set_shader_parameter("flow", _t)
	_update_drops(dt)


func _place_bolt(b: Dictionary) -> void:
	# launch: compressed off the ring, then drawn out sharp by its speed
	var k: float = clamp(b.age / 4.0, 0.0, 1.0)
	var m: ShaderMaterial = b.mat
	m.set_shader_parameter("body_length", lerp(0.25, bolt_length, k))
	m.set_shader_parameter("head_r", bolt_head_radius * lerp(1.35, 1.0, k))
	m.set_shader_parameter("flow", b.age)
	var n: MeshInstance3D = b.node
	var p := _visual_pos(b, b.age)
	n.position = p
	var heading := _visual_pos(b, b.age + 0.5) - p
	if not heading.is_zero_approx():
		n.look_at(p + heading, Vector3.UP)


# The bolt leaves the ring at its side and curves onto its authoritative line (its lane).
func _visual_pos(b: Dictionary, age: float) -> Vector3:
	var k: float = pow(1.0 - clamp(age / converge_ticks, 0.0, 1.0), 2.0)
	return b.pos - b.vel * (b.age - age) + b.off * k


func _free_bolt(id: Vector2i) -> void:
	_bolts[id].node.queue_free()
	_bolts.erase(id)


func _splash(p: Vector3, axis_back: Vector3) -> void:
	var m := ShaderMaterial.new()
	m.shader = SPLASH_SHADER
	m.set_shader_parameter("seed", _rng.randf() * 10.0)
	var mi := MeshInstance3D.new()
	mi.mesh = _splash_mesh
	mi.material_override = m
	add_child(mi)
	mi.position = p
	var up := (Vector3.UP * 0.5 + axis_back).normalized()
	var x := up.cross(Vector3.FORWARD if abs(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(x, up, x.cross(up))
	_splashes.append({"node": mi, "mat": m, "age": 0.0, "life": 16.0})


func _spawn_drop(p: Vector3, v: Vector3, life: float, size: float) -> void:
	if _dp.size() >= max_droplets:
		return
	_dp.append(p)
	_dv.append(v)
	_dl.append(life)
	_dm.append(life)
	_ds.append(size)


func _update_drops(dt: float) -> void:
	var i := 0
	while i < _dp.size():
		_dv[i] += Vector3(0, -GRAVITY * dt, 0)
		_dp[i] += _dv[i] * dt
		_dl[i] -= dt
		if _dl[i] <= 0.0 or _dp[i].y < 0.0:
			_dp.remove_at(i)
			_dv.remove_at(i)
			_dl.remove_at(i)
			_dm.remove_at(i)
			_ds.remove_at(i)
		else:
			i += 1
	_mm.visible_instance_count = _dp.size()
	for j in _dp.size():
		# shrink out over the last part of life, stretched along travel like the approved drops
		var s: float = _ds[j] * clamp(_dl[j] / (_dm[j] * 0.35), 0.0, 1.0)
		var along := _dv[j].normalized() if _dv[j].length() > 0.0001 else Vector3.UP
		var basis := Basis(Quaternion(Vector3.UP, along)) * Basis.from_scale(Vector3(s, s * 2.2, s))
		_mm.set_instance_transform(j, Transform3D(basis, _dp[j]))


static func _grid(nu: int, nv: int, aabb: AABB) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in nv + 1:
		for i in nu + 1:
			verts.append(Vector3.ZERO)
			uvs.append(Vector2(float(i) / nu, float(j) / nv))
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			var c := a + nu + 1
			idx.append_array([a, c, a + 1, a + 1, c, c + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = aabb
	return m
