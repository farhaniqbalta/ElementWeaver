extends Node3D
## Invisible stand-ins in the raised VFX world for what the 2D world draws under the VFX layer:
## each pawn and each piece of map cover (holdout.gdshader). Where one is nearer than an effect,
## the VFX layer stays clear and the 2D pawn or cover shows, so effects no longer paint over pawns
## in front of them, and fire behind a wall stays behind it. Game (x, y) px -> 3D (x / px, 0, y / px).
## Also used in the character's viewport (px 100) for the cover alone, so walls hide the 3D model, and
## for the player's 3D character in the VFX world: a stand-in masked by the character's own render.

const HOLDOUT := preload("res://vfx/holdout.gdshader")
const PX := 64.0
## The character stand-in's silhouette bounds in px (ground width, height above the foot): room for the
## wanderer at character_view.HERO_SCALE with its hands out or raised, its scarf and its lean.
const CHARACTER_BOX := Vector2(80.0, 70.0)
const LAYERS := 1 | 4 # the raised effects and the flame tongues (flame.gd FLAME_LAYER), not the ground pass or the storm cloud

var _pawns := MultiMeshInstance3D.new()
var _cover := Node3D.new()
var _cover_material := _material(false)
var _character := MultiMeshInstance3D.new()
var px := PX # game px per 3D unit in the viewport this lives in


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
	var one := MultiMesh.new()
	one.transform_format = MultiMesh.TRANSFORM_3D
	one.mesh = quad
	_character.multimesh = one
	_character.material_override = _material(true)
	_character.layers = LAYERS
	_character.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_character.custom_aabb = _pawns.custom_aabb
	_character.visible = false
	add_child(_character)


## The player's 3D character, masked by its render (`mask`: the character viewport's texture, laid out
## on screen as this viewport is), standing at ground point `foot` (px) lifted `lift` view px. Without a
## mask it is cleared.
func show_character(mask: Texture2D, foot: Vector2, lift := 0.0) -> void:
	_character.visible = mask != null
	if mask == null:
		return
	var m: ShaderMaterial = _character.material_override
	m.set_shader_parameter("mask", mask)
	m.set_shader_parameter("masked", true)
	var w := CHARACTER_BOX.x / 1.24 / px # the quad spans 1.24 widths and rises 1.23 heights (holdout.gdshader)
	var h := CHARACTER_BOX.y / 1.23 / px
	_character.multimesh.instance_count = 1
	_character.multimesh.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3(w, h, w)), Vector3(foot.x / px, lift / px, foot.y / px)))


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
			box.size = Vector3(size.x, wall_height, size.y) / px
			piece.mesh = box
			at = (c.min + c.max) / 2.0
			piece.position = Vector3(at.x, wall_height / 2.0, at.y) / px
		else:
			var pillar := CylinderMesh.new()
			pillar.top_radius = c.radius / px
			pillar.bottom_radius = c.radius / px
			pillar.height = pillar_height / px
			pillar.radial_segments = 32
			piece.mesh = pillar
			at = c.center
			piece.position = Vector3(at.x, pillar_height / 2.0, at.y) / px
		piece.material_override = _cover_material
		piece.layers = LAYERS
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cover.add_child(piece)


## Every pawn, from main.gd's pawn MultiMesh buffer (Transform2D + colour, stride floats each).
## `hidden`: a pawn drawn as the 3D character instead (show_character stands in for it).
func show_pawns(buffer: PackedFloat32Array, stride: int, lifted := -1, lift := 0.0, hidden := -1) -> void:
	var n := buffer.size() / stride
	var out := PackedFloat32Array()
	out.resize(n * 12)
	for i in n:
		var o := i * stride
		var d := 0.0 if i == hidden else Vector2(buffer[o], buffer[o + 4]).length() / px # the 2D x axis: the diameter
		var w := i * 12
		out[w] = d
		out[w + 3] = buffer[o + 3] / px
		out[w + 5] = d
		out[w + 7] = lift / px if i == lifted else 0.0
		out[w + 10] = d
		out[w + 11] = buffer[o + 7] / px
	if _pawns.multimesh.instance_count != n:
		_pawns.multimesh.instance_count = n # reallocates: only when the population changes
	if n > 0:
		_pawns.multimesh.buffer = out
