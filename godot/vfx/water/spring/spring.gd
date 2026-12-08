extends Node3D
# Copied from ElementWeaver-Visual-Experiment 28683b2 (Water 10, lab/spikes/water-10-rising-spring); paths, plus the constants marked "var:" made settable.
## W04 Rising Spring. sample(t) draws any tick (60/s, t from the cast); +X is the aim, +Z the caster's right.
## water_surge in the main repo's pack.json (0bca3f8): one flood_water at the aim point. Presentation only.

const PX := 64.0
const FLOOR := "res://vfx/water/spring/pool.gdshader"
const WATER := "res://vfx/water/water.gdshader"
const SPAWN := 6 # windup
var LIFE := 420.0 # var: the field's lifetime
var RADIUS := 90.0 / PX # var: the field's radius
var AT := Vector2(220.0 / PX, 0.0) # var: # aim point, inside the 240 px range
const RING := 24

var _floor: ShaderMaterial
var _dots := MultiMesh.new()
var _drops: Array[Dictionary] = []
var _marks: Array[MeshInstance3D] = []
var _mound: MeshInstance3D
var _bubbles: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 10
	_build_common()
	_mound = _water_node()
	for i in range(14):
		var a := i * 2.399
		var node := _water_node()
		node.mesh = _dome(1.0, 1.0, 0.0, 0.0, 0.15)
		_bubbles.append({"node": node, "at": AT + Vector2(cos(a), sin(a)) * (0.12 + 0.065 * i), "born": 5.0 + i * 1.3, "size": _rng.randf_range(0.07, 0.13)})
	# short splashes thrown by the emergence
	for i in range(70):
		var a := _rng.randf() * TAU
		_add_drop(_rng.randf_range(6.0, 21.0), Vector3(AT.x, 0.15, AT.y) + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.0, 0.35),
				Vector3(cos(a) * _rng.randf_range(0.5, 2.0), _rng.randf_range(0.7, 2.4), sin(a) * _rng.randf_range(0.5, 2.0)), _rng.randf_range(0.009, 0.02))
	_finish_drops()
	sample(0.0)


func end() -> float:
	return SPAWN + LIFE


## The core's field at tick t: [alive, position px, radius px].
func field(t: float) -> Array:
	return [t >= SPAWN and t < SPAWN + LIFE, AT * PX, RADIUS * PX]


## Pool entries for the floor shader: the footprint is wet at once (the field is live), water fills it after.
func pool_entries(t: float, at: Vector2) -> Array:
	var fade := 1.0 - smoothstep(end() - 24.0, end(), t)
	var out := []
	# moisture beads before the pool exists
	if t < SPAWN + 6.0:
		for i in range(7):
			var a := i * 2.399
			var r := 0.1 * sqrt(i + 0.5)
			out.append(Vector4(at.x + cos(a) * r, at.y + sin(a) * r, 0.05 + 0.1 * smoothstep(i * 0.5, i * 0.5 + 4.0, t), smoothstep(i * 0.5, i * 0.5 + 3.0, t)))
	if t >= SPAWN:
		out.append(Vector4(at.x, at.y, RADIUS, 0.45 * fade))
		out.append(Vector4(at.x, at.y, RADIUS * (0.3 + 0.7 * smoothstep(SPAWN, SPAWN + 15.0, t)), 0.92 * fade))
	return out


func sample(t: float) -> void:
	set_floor(t, pool_entries(t, AT), 1.0 - smoothstep(22.0, 90.0, t) * 0.88)
	# modest bubbling emergence, never a geyser; the supply stops by tick 24
	var up := smoothstep(4.0, 10.0, t) * (1.0 - smoothstep(14.0, 25.0, t))
	_mound.visible = up > 0.02
	if _mound.visible:
		_mound.mesh = _dome(0.3 + 0.4 * smoothstep(4.0, 22.0, t), 0.27 * up * (1.0 + 0.15 * sin(t * 1.4)), t, 0.35, 0.55)
		_mound.position = Vector3(AT.x, 0.0, AT.y)
		_mound.material_override.set_shader_parameter("flow", t)
	for item in _bubbles:
		var age: float = (t - item.born) / 12.0
		item.node.visible = age > 0.0 and age < 1.0
		if item.node.visible:
			var s: float = item.size * sqrt(sin(age * PI))
			item.node.position = Vector3(item.at.x, 0.01, item.at.y)
			item.node.scale = Vector3(s, s * 0.8, s)
	draw_drops(t)


func set_floor(t: float, entries: Array, ripple: float) -> void:
	var pools := PackedVector4Array(entries)
	var deep := PackedFloat32Array()
	deep.resize(16)
	deep.fill(0.0)
	_floor.set_shader_parameter("count", pools.size())
	pools.resize(16)
	_floor.set_shader_parameter("pools", pools)
	_floor.set_shader_parameter("flood", deep)
	_floor.set_shader_parameter("flow", t)
	_floor.set_shader_parameter("rain", ripple)


## Orange core hit areas.
func guide(on: bool, t: float) -> void:
	var state := field(t)
	_mark(0, on and state[0], state[1] / PX, state[2] / PX)


func _mark(i: int, show_: bool, at: Vector2, radius: float) -> void:
	_marks[i].visible = show_
	if show_:
		var ring: TorusMesh = _marks[i].mesh
		ring.inner_radius = radius - 0.025
		ring.outer_radius = radius + 0.025
		_marks[i].position = Vector3(at.x, 0.05, at.y)


func _build_common() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(16, 12)
	_floor = ShaderMaterial.new()
	_floor.shader = load(FLOOR)
	_floor.render_priority = -8
	_floor.set_shader_parameter("cover", -2.0) # no storm footprint
	var ground := MeshInstance3D.new()
	ground.layers = preload("res://vfx/water/layers.gd").GROUND
	ground.mesh = plane
	ground.material_override = _floor
	ground.position = Vector3(0, 0.012, 0)
	add_child(ground)
	var orange := StandardMaterial3D.new()
	orange.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orange.albedo_color = Color(1.0, 0.35, 0.12)
	orange.no_depth_test = true
	for i in range(2):
		var mark := MeshInstance3D.new()
		mark.mesh = TorusMesh.new()
		mark.material_override = orange
		mark.visible = false
		add_child(mark)
		_marks.append(mark)


func _water_node() -> MeshInstance3D:
	var skin := ShaderMaterial.new()
	skin.shader = load(WATER)
	skin.set_shader_parameter("churn", 0.04)
	var node := MeshInstance3D.new()
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


# a lumpy water dome standing on the ground
## foam: 0..1 whitewater weight at the crown
func _dome(radius: float, height: float, t: float, lumps: float, foam: float) -> ArrayMesh:
	var grid: Array[PackedVector3Array] = []
	var paint: Array[PackedColorArray] = []
	for i in range(13):
		var up := PI * 0.5 * i / 12.0
		var ring := PackedVector3Array()
		var tint := PackedColorArray()
		for j in range(RING * 2 + 1):
			var a := TAU * j / (RING * 2)
			var edge := 1.0 + (0.11 * sin(a * 3.0 + t * 0.2) + 0.06 * sin(a * 7.0 - t * 0.3)) * (1.0 - sin(up))
			var lump := 1.0 + lumps * (sin(a * 3.0 + t * 0.5) * sin(up * 4.0 - t * 0.8) + 0.4 * sin(a * 5.0 - t * 0.7) * cos(up))
			ring.append(Vector3(cos(a) * cos(up) * radius * edge, sin(up) * height * lump + 0.01, sin(a) * cos(up) * radius * edge))
			tint.append(Color(clampf(foam * sin(up) + (0.3 if i < 2 else 0.0), 0.0, 1.0), 0.5 * sin(up), 0))
		grid.append(ring)
		paint.append(tint)
	return surface(grid, paint)


func _add_drop(born: float, at: Vector3, v: Vector3, size: float) -> void:
	_drops.append({"born": born, "at": at, "v": v, "size": size})


func _finish_drops() -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 6
	ball.rings = 3
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.albedo_color = Color(0.62, 0.88, 0.95)
	ball.material = skin
	_dots.transform_format = MultiMesh.TRANSFORM_3D
	_dots.mesh = ball
	_dots.instance_count = _drops.size()
	var node := MultiMeshInstance3D.new()
	node.multimesh = _dots
	node.custom_aabb = AABB(Vector3(-2, -1, -6), Vector3(14, 6, 12))
	add_child(node)


func draw_drops(t: float, shift: float = 0.0) -> void:
	for i in range(_drops.size()):
		var drop := _drops[i]
		var age: float = (t - shift - drop.born) / 60.0
		var spot: Vector3 = drop.at + drop.v * age + Vector3(0, -4.9 * age * age, 0)
		var size: float = drop.size * (1.0 - smoothstep(0.25, 0.65, age)) if age >= 0.0 and spot.y > 0.0 else 0.0
		var along: Vector3 = (drop.v + Vector3(0, -9.8 * maxf(age, 0.0), 0)).normalized()
		_dots.set_instance_transform(i, Transform3D(Basis(Quaternion(Vector3.UP, along)) * Basis.from_scale(Vector3(size, size * 2.0, size)), spot))


# smooth surface from rows of points; normals from grid neighbours (as in Water 05)
func surface(grid: Array[PackedVector3Array], paint: Array[PackedColorArray]) -> ArrayMesh:
	var rows := grid.size()
	var cols := grid[0].size()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for i in range(rows):
		for j in range(cols):
			var along := grid[mini(i + 1, rows - 1)][j] - grid[maxi(i - 1, 0)][j]
			var across := grid[i][mini(j + 1, cols - 1)] - grid[i][maxi(j - 1, 0)]
			points.append(grid[i][j])
			normals.append(across.cross(along).normalized())
			uvs.append(Vector2(float(i) / (rows - 1) * 3.0, float(j) / (cols - 1)))
			colors.append(paint[i][j])
	for i in range(rows - 1):
		for j in range(cols - 1):
			var a := i * cols + j
			var b := a + cols
			index.append_array(PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
