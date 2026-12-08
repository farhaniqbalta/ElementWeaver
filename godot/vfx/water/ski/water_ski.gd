extends Node3D
## WD01 Water Ski presentation (artifact `water-14-water-ski`), in the approved Water skin.
## Drive it from authoritative state: dodge_start(), then rider(pos, vel) every tick while the
## dodge runs, pool_spawned() on the field spawn, pool_removed() when the core removes it
## (replaced by a newer pool or expired), and advance(ticks) every rendered frame.
## Positions are (x, z) ground units, 1 unit = 64 px.

@export var sheet_radius := 0.34      ## the riding body, around the 0.17-unit peg base
@export var pool_radius := 60.0 / 64.0 ## ski_pool circle r 60 px
@export var peak_speed := 560.0 / 64.0 / 60.0  ## units per tick, for normalising the look
@export var settle_ticks := 9.0       ## riding body spreads into the pool
@export var pool_spread_ticks := 8.0
@export var drain_ticks := 10.0       ## cosmetic drain after the core removes a pool
@export var max_droplets := 300

const SHEET_SHADER := preload("res://vfx/water/ski/sheet.gdshader")
const POOL_SHADER := preload("res://vfx/water/ski/pool.gdshader")
const GRAVITY := 9.8 / 3600.0

var _sheet: MeshInstance3D
var _sheet_mat: ShaderMaterial
var _riding := false
var _ride_t := 0.0
var _settle := -1.0
var _speed := 0.0
var _travel := 0.0
var _dir := Vector2.RIGHT
var _t := 0.0
var _pools := {}   # id -> {node, mat, age, life, drain}
var _rng := RandomNumberGenerator.new()
var _dp := PackedVector3Array()
var _dv := PackedVector3Array()
var _dl := PackedFloat32Array()
var _dm := PackedFloat32Array()
var _ds := PackedFloat32Array()
var _mm: MultiMesh


func _ready() -> void:
	_rng.seed = 14
	_sheet_mat = ShaderMaterial.new()
	_sheet_mat.shader = SHEET_SHADER
	_sheet = MeshInstance3D.new()
	_sheet.layers = preload("res://vfx/water/layers.gd").GROUND
	_sheet.mesh = _grid(72, 14, AABB(Vector3(-2, -0.5, -2), Vector3(4, 1.5, 4)))
	_sheet.material_override = _sheet_mat
	_sheet.visible = false
	add_child(_sheet)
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

func dodge_start(pos: Vector2, dir: Vector2) -> void:
	_riding = true
	_ride_t = 0.0
	_settle = -1.0
	_travel = 0.0
	_dir = dir.normalized()
	_sheet.visible = true
	_place_sheet(pos)
	# no added latency: water is guided in under the feet from tick 0
	for i in 16:
		var a := _rng.randf() * TAU
		var p := Vector3(pos.x + cos(a) * 0.5, 0.02, pos.y + sin(a) * 0.5)
		var target := Vector3(pos.x, 0.04, pos.y) + Vector3(dir.x, 0, dir.y) * 0.3
		_spawn_drop(p, (target - p) / 5.0 + Vector3(0, 0.01, 0), 5.0, _rng.randf_range(0.015, 0.03))


## Every dodge tick: the actor's authoritative position and lunge velocity (units per tick).
func rider(pos: Vector2, vel: Vector2, dt: float) -> void:
	if vel.length() > 0.0001:
		_dir = vel.normalized()
	_speed = clamp(vel.length() / peak_speed, 0.0, 1.0)
	_travel += vel.length() * dt
	_place_sheet(pos)
	# restrained spray off the bow corners, thrown back and out
	if _speed > 0.5:
		var fwd := Vector3(_dir.x, 0, _dir.y)
		var lat := Vector3(-_dir.y, 0, _dir.x)
		for s in [-1.0, 1.0]:
			if _rng.randf() < 0.8 * dt:
				var p: Vector3 = Vector3(pos.x, 0.06, pos.y) + fwd * sheet_radius * 0.8 + lat * s * sheet_radius * 0.7
				var v: Vector3 = (lat * s * _rng.randf_range(0.008, 0.02) - fwd * _rng.randf_range(0.0, 0.01) + Vector3(0, _rng.randf_range(0.012, 0.024), 0))
				_spawn_drop(p, v, _rng.randf_range(10.0, 16.0), _rng.randf_range(0.014, 0.026))


## The real wet field appears where the dodge stopped.
func pool_spawned(id: Vector2i, pos: Vector2, radius: float, age: float, life_ticks: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = POOL_SHADER
	m.set_shader_parameter("edge", radius)
	m.set_shader_parameter("inflow", _dir)
	var q := MeshInstance3D.new()
	q.layers = preload("res://vfx/water/layers.gd").GROUND
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * radius * 2.5
	q.mesh = pm
	q.material_override = m
	q.position = Vector3(pos.x, 0.008, pos.y)
	q.sorting_offset = -1.0
	add_child(q)
	_pools[id] = {"node": q, "mat": m, "age": age, "life": life_ticks, "drain": -1.0}
	# the riding body settles into it
	if _riding:
		dodge_end()
		_place_sheet(pos)


## Draw relocation: the pool visual follows the field.
func pool_moved(id: Vector2i, pos: Vector2) -> void:
	if _pools.has(id):
		_pools[id].node.position = Vector3(pos.x, 0.008, pos.y)


## The core removed the field (a newer pool replaced it, or it expired): drain what is left.
func dodge_end() -> void:
	if _riding:
		_riding = false
		_settle = 0.0


func has_ground() -> bool:
	return _sheet.visible or not _pools.is_empty()


func has_spray() -> bool:
	return not _dp.is_empty()


func pool_removed(id: Vector2i, moved := false) -> void:
	if moved and _pools.has(id):
		_pools[id].node.hide()
		_pools[id].node.queue_free()
		_pools.erase(id)
		return
	if _pools.has(id) and _pools[id].drain < 0.0:
		_pools[id].drain = 0.0


# --- per frame ------------------------------------------------------------

func advance(dt: float) -> void:
	_t += dt
	if _riding:
		_ride_t += dt
	if _settle >= 0.0:
		_settle += dt / settle_ticks
		_speed = max(_speed - 0.3 * dt, 0.0)
		if _settle >= 1.0:
			_settle = -1.0
			_sheet.visible = false
	_sheet_mat.set_shader_parameter("grow", clamp(0.35 + _ride_t / 3.0, 0.0, 1.0) if _settle < 0.0 else 1.0)
	_sheet_mat.set_shader_parameter("speed", _speed)
	_sheet_mat.set_shader_parameter("settle", max(_settle, 0.0))
	_sheet_mat.set_shader_parameter("spread", pool_radius / sheet_radius * 0.75)
	_sheet_mat.set_shader_parameter("flow", _t)
	_sheet_mat.set_shader_parameter("travel", _travel)
	_sheet_mat.set_shader_parameter("radius", sheet_radius)
	for id in _pools.keys():
		var p: Dictionary = _pools[id]
		p.age += dt
		var presence: float = 1.0
		# dries out over its last 40 ticks, gone at the authoritative expiry
		presence = clamp((p.life - p.age) / 40.0, 0.0, 1.0)
		if p.drain >= 0.0:
			p.drain += dt
			presence = min(presence, 1.0 - p.drain / drain_ticks)
		var m: ShaderMaterial = p.mat
		m.set_shader_parameter("spread", smoothstep(0.0, pool_spread_ticks, p.age))
		m.set_shader_parameter("field", presence)
		m.set_shader_parameter("flow", _t)
		m.set_shader_parameter("age", p.age)
		if presence <= 0.0:
			p.node.queue_free()
			_pools.erase(id)
	_update_drops(dt)


func _place_sheet(pos: Vector2) -> void:
	_sheet.position = Vector3(pos.x, 0.0, pos.y)
	# local -Z faces the travel direction
	_sheet.rotation.y = -_dir.angle() - PI / 2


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
