extends Node3D
## Invisible stand-ins in the raised VFX world for what the 2D world draws under the VFX layer:
## each pawn and each piece of map cover (holdout.gdshader). Where one is nearer than an effect,
## the VFX layer stays clear and the 2D pawn or cover shows, so effects no longer paint over pawns
## in front of them, and fire behind a wall stays behind it. Game (x, y) px -> 3D (x / 64, 0, y / 64).

const HOLDOUT := preload("res://vfx/holdout.gdshader")
const PX := 64.0
const LAYERS := 1 | 4 # the raised effects and the flame tongues (flame.gd FLAME_LAYER), not the ground pass or the storm cloud

var _pawns := MultiMeshInstance3D.new()
var _cover := Node3D.new()
var _cover_material := _material(false)


func _ready() -> void:
	var quad := QuadMesh.new() # the shader places it from its UV: the mesh size does not matter
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	_pawns.multimesh = mm
	_pawns.material_override = _material(true)
	_pawns.layers = LAYERS
	_pawns.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pawns.custom_aabb = AABB(Vector3(-1e4, -100, -1e4), Vector3(2e4, 200, 2e4)) # vertices move in the shader
	add_child(_pawns)
	add_child(_cover)


static func _material(pawn: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = HOLDOUT
	m.set_shader_parameter("pawn", pawn)
	m.render_priority = Material.RENDER_PRIORITY_MIN # before every see-through effect
	return m


## The map's cover, as main.gd draws it: boxes and round pillars rising wall_height and
## pillar_height view px. colliders: sim.map_colliders().
func set_cover(colliders: Array, wall_height: float, pillar_height: float) -> void:
	for child in _cover.get_children():
		child.free()
	for c in colliders:
		if not c.enabled:
			continue
		var piece := MeshInstance3D.new()
		var at: Vector2
		if c.shape == "aabb":
			var box := BoxMesh.new()
			var size: Vector2 = c.max - c.min
			box.size = Vector3(size.x, wall_height, size.y) / PX
			piece.mesh = box
			at = (c.min + c.max) / 2.0
			piece.position = Vector3(at.x, wall_height / 2.0, at.y) / PX
		else:
			var pillar := CylinderMesh.new()
			pillar.top_radius = c.radius / PX
			pillar.bottom_radius = c.radius / PX
			pillar.height = pillar_height / PX
			pillar.radial_segments = 32
			piece.mesh = pillar
			at = c.center
			piece.position = Vector3(at.x, pillar_height / 2.0, at.y) / PX
		piece.material_override = _cover_material
		piece.layers = LAYERS
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cover.add_child(piece)


## Every pawn, from main.gd's pawn MultiMesh buffer (Transform2D + colour, stride floats each).
func show_pawns(buffer: PackedFloat32Array, stride: int, lifted := -1, lift := 0.0) -> void:
	var n := buffer.size() / stride
	var out := PackedFloat32Array()
	out.resize(n * 12)
	for i in n:
		var o := i * stride
		var d := Vector2(buffer[o], buffer[o + 4]).length() / PX # the 2D x axis: the diameter
		var w := i * 12
		out[w] = d
		out[w + 3] = buffer[o + 3] / PX
		out[w + 5] = d
		out[w + 7] = lift / PX if i == lifted else 0.0
		out[w + 10] = d
		out[w + 11] = buffer[o + 7] / PX
	if _pawns.multimesh.instance_count != n:
		_pawns.multimesh.instance_count = n # reallocates: only when the population changes
	if n > 0:
		_pawns.multimesh.buffer = out
