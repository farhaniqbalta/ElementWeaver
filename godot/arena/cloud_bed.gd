@tool
class_name ArenaCloudBed
extends Node3D
## A cloud bed for the arena, editable in the Inspector: relief-marched (one plane, the cumulus
## heightfield marched per pixel), stacked slices, or one displaced plane. Its look lives in `material` (shape, motion and colour groups).

enum Kind { SLICES, PLANE, RELIEF }

const SHADERS := {Kind.SLICES: preload("res://arena/cloud_slices.gdshader"), Kind.PLANE: preload("res://arena/cloud_plane.gdshader"), Kind.RELIEF: preload("res://arena/cloud_relief.gdshader")}
const NOISE := preload("res://arena/cloud_noise.png")

@export var kind := Kind.SLICES:
	set(v):
		kind = v
		_rebuild()
@export_range(2, 64) var slices := 24: ## slices only: more = smoother sides, more overdraw
	set(v):
		slices = v
		_rebuild()
@export var extent := Vector2(170.0, 150.0):
	set(v):
		extent = v
		_rebuild()
@export var bottom := -14.0:
	set(v):
		bottom = v
		_rebuild()
@export var height := 11.0:
	set(v):
		height = v
		_rebuild()
@export_range(16, 512) var subdivisions := 220: ## plane only
	set(v):
		subdivisions = v
		_rebuild()
@export var material: ShaderMaterial


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if material == null or material.shader != SHADERS[kind]:
		var m := ShaderMaterial.new()
		m.shader = SHADERS[kind]
		if material != null: # keep shared look settings when switching kind
			for p in material.shader.get_shader_uniform_list():
				m.set_shader_parameter(p.name, material.get_shader_parameter(p.name))
		material = m
	material.set_shader_parameter("cloud_noise", NOISE)
	if kind == Kind.SLICES:
		material.set_shader_parameter("bed_bottom", bottom)
		material.set_shader_parameter("bed_height", height)
		material.set_shader_parameter("slice_step", 1.0 / slices)
		var mesh := PlaneMesh.new()
		mesh.size = extent
		for i in slices:
			_add(mesh, bottom + height * (i + 0.5) / slices)
	elif kind == Kind.RELIEF:
		material.set_shader_parameter("bed_bottom", bottom)
		material.set_shader_parameter("bed_height", height)
		var mesh := PlaneMesh.new()
		mesh.size = extent
		_add(mesh, bottom + height)
	else:
		material.set_shader_parameter("bed_height", height)
		var mesh := PlaneMesh.new()
		mesh.size = extent
		mesh.subdivide_width = subdivisions
		mesh.subdivide_depth = subdivisions
		_add(mesh, bottom)


func _add(mesh: Mesh, y: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position.y = y - position.y
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Gives this bed a private copy of its material, for per-stage parameters such as the baked
## meadow field: a viewport texture set on the shared sea_relief.tres stayed unbound (the bed
## sampled the default white texture), and the stage should not edit the saved resource anyway.
func own_material() -> void:
	material = material.duplicate()
	for c in get_children():
		c.material_override = material


## Sets one look parameter (shader uniform) on the bed.
func set_look(param: String, value: Variant) -> void:
	material.set_shader_parameter(param, value)
