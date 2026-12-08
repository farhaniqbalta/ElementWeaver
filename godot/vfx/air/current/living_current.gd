extends Node3D
## One Living Current kit move (lab Air 06, extracted from its stage.gd): A04 Wandering
## Cyclone, A05 Carry or A06 Tempest, the current-ribbon body, its refraction pass and its
## motes. Origin at the move's anchor, +X the aim, 1 unit = 100 px. The game drives it:
## sample(t, age_ticks, center, trail) every frame. Not taken: the stage's caster, poses,
## placeholder orb, camera and HUD.

const DIR := "res://vfx/air/current/"
const SHAPE := [3, 4, 5]                  # move index in path.gdshaderinc
const GATHER := [16.0, 18.0, 40.0]        # ticks of forming before release
const END := [200.0, 62.0, 340.0]         # ticks after release when the body is gone
const BREAK := [[140.0, 200.0], [24.0, 52.0], [270.0, 340.0]]
const WIDTH := [0.13, 0.12, 0.17]
const BODY_OPACITY := 0.55 # keep pawns visible through overlapping wind ribbons
const STRANDS := [[40, 130], [40, 110], [50, 130]]  # broad veils, fine streamlines
const STEPS := 56

var move := 0 # 0 cyclone, 1 carry, 2 tempest; set before adding to the tree
var palm := Vector3(0.28, 0.8, 0.26) # the caster's near palm in this node's space (the stage's neutral)
var materials: Array[ShaderMaterial] = [] # [current, refract]
var motes: Array[Dictionary] = []
var center := Vector3.ZERO


func _ready() -> void:
	var mesh := _strands(STRANDS[move][0], STRANDS[move][1], 960 + move)
	for kind in range(2):
		var material := ShaderMaterial.new()
		material.shader = load(DIR + ["current.gdshader", "refract.gdshader"][kind])
		material.render_priority = [1, -1][kind]
		material.set_shader_parameter("move", SHAPE[move])
		material.set_shader_parameter("width", WIDTH[move])
		var body := MeshInstance3D.new()
		body.mesh = mesh
		body.material_override = material
		body.custom_aabb = AABB(Vector3(-6, -2, -7), Vector3(20, 8, 14))
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(body)
		materials.append(material)
	_build_motes()
	visible = false


## t: ticks since the move's release (negative while forming) for its gather, break-up and
## fade; age_ticks: ticks the body has lived, for its flow and motes; at: the cyclone base or
## storm eye in this node's space; trail: Carry's target path, oldest first (16).
func sample(t: float, age_ticks: float, at := Vector3.ZERO, trail := PackedVector3Array()) -> void:
	center = at
	visible = t > -GATHER[move] and t < END[move]
	if not visible:
		return
	var gather := smoothstep(-GATHER[move] * 0.6, 6.0, t)
	var breakup := smoothstep(BREAK[move][0], BREAK[move][1], t)
	var presence := smoothstep(-GATHER[move], -2.0, t) * (1.0 - smoothstep(lerpf(BREAK[move][0], END[move], 0.65), END[move], t))
	for material in materials:
		material.set_shader_parameter("age", age_ticks / 60.0)
		material.set_shader_parameter("gather", gather)
		material.set_shader_parameter("breakup", breakup)
		material.set_shader_parameter("palm", palm)
		material.set_shader_parameter("center", center)
		if move == 1:
			material.set_shader_parameter("trail", trail)
			material.set_shader_parameter("link", 0.0 if trail.is_empty() else smoothstep(-16.0, -6.0, t) * (1.0 - smoothstep(20.0, 34.0, t)))
	materials[0].set_shader_parameter("opacity", BODY_OPACITY * presence * lerpf(0.22, 1.0, gather))
	materials[1].set_shader_parameter("strength", BODY_OPACITY * presence * gather * (1.0 - breakup) * (0.25 if move == 2 else 0.45))
	for mote in motes:
		_sample_mote(mote, t, age_ticks)


func done(t: float) -> bool:
	return t >= END[move]


# One mesh of ribbon strips; the shader places every vertex.
func _strands(veils: int, lines: int, seed_value: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in range(veils + lines):
		var random := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		var tag := Vector2(1.0 if i < veils else 0.0, rng.randf())
		var base := vertices.size()
		for step in range(STEPS + 1):
			for side in range(2):
				vertices.append(Vector3.ZERO)
				uvs.append(Vector2(float(step) / STEPS, side))
				uv2s.append(tag)
				colors.append(random)
		for step in range(STEPS):
			var v := base + step * 2
			indices.append_array([v, v + 1, v + 2, v + 1, v + 3, v + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_motes() -> void:
	var sheets := {"vapor": [4, 5, 17], "grit": [8, 1, 8], "leaf": [4, 1, 4]}
	var counts := {"vapor": [8, 0, 22], "grit": [12, 0, 26], "leaf": [10, 0, 26]}
	var rng := RandomNumberGenerator.new()
	rng.seed = 4406 + move
	for kind: String in sheets:
		var texture: Texture2D = load(DIR + "bake/%s.png" % kind) # imported here (the lab read the untracked PNGs at runtime)
		for i in range(counts[kind][move]):
			var sprite := Sprite3D.new()
			sprite.texture = texture
			sprite.hframes = sheets[kind][0]
			sprite.vframes = sheets[kind][1]
			sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sprite.shaded = false
			sprite.no_depth_test = kind != "leaf"  # soft billboards would be cut square by the floor
			sprite.render_priority = 2 if kind == "leaf" else 0
			add_child(sprite)
			motes.append({"node": sprite, "kind": kind, "move": move, "frames": sheets[kind][2],
				"a": rng.randf(), "b": rng.randf()})


func _sample_mote(mote: Dictionary, t: float, motion: float) -> void:
	var sprite: Sprite3D = mote.node
	var move: int = mote.move
	var kind: String = mote.kind
	var a: float = mote.a
	var b: float = mote.b
	var presence := smoothstep(4.0 + b * 10.0, 20.0 + b * 10.0, t) * (1.0 - smoothstep(BREAK[move][0], END[move], t))
	sprite.visible = presence > 0.0
	if not sprite.visible:
		return
	t = motion # the motes keep circling while the game holds the body
	var at: Vector3
	if move == 0:
		var turn := a * TAU + t * (0.16 if kind == "grit" else 0.11)
		var climb := fposmod(t * 0.006 + b, 1.0)
		var radius: float = {"grit": 0.6 + 0.5 * a, "leaf": 0.35 + 0.35 * climb + 0.2 * a, "vapor": 0.3 + 0.2 * a}[kind]
		var height: float = {"grit": 0.08, "leaf": 0.1 + climb * 2.3, "vapor": 0.5 + 1.6 * a}[kind]
		at = center + Vector3(cos(turn) * radius, height, sin(turn) * radius)
	else:
		var storm := 4.2 * lerpf(0.22, 1.0, 1.0 - pow(1.0 - clampf(t / 78.0, 0.0, 1.0), 3.0))
		var inward := fposmod(t * 0.0035 + b, 1.0)   # entrained matter drifts toward the eye, then re-enters outside
		var radius := storm * (0.95 - 0.75 * inward) * (0.85 + 0.2 * a)
		if kind == "vapor":
			radius = storm * (0.45 + 0.45 * a)
		var turn := a * TAU + t * (0.02 + 0.03 * inward)
		var height: float = {"grit": 0.06, "leaf": 0.2 + 0.6 * b, "vapor": 1.1 + 0.3 * b}[kind]
		at = center + Vector3(cos(turn) * radius, height, sin(turn) * radius)
		presence *= smoothstep(0.0, 0.1, inward) * (1.0 - smoothstep(0.85, 1.0, inward))
	sprite.position = at
	match kind:
		"vapor":
			sprite.frame = 4 + int(fposmod(t * 0.15 + a * 8.0, 9.0))
			sprite.pixel_size = 0.005 + 0.003 * a
			sprite.modulate = Color(0.8, 0.84, 0.89, 0.25 * presence)
		"grit":
			sprite.frame = int(fposmod(t * 0.2 + a * 8.0, 8.0))
			sprite.pixel_size = 0.0075
			sprite.modulate = Color(0.85, 0.85, 0.85, 0.45 * presence)
		"leaf":
			sprite.frame = int(t * 0.35 + a * 4.0) % 4
			sprite.flip_h = int(t * 0.12 + b * 2.0) % 2 == 0
			sprite.pixel_size = 0.0042 + 0.0022 * b
			sprite.modulate = Color(0.95, 0.95, 0.9, presence)


# A placeholder only: a robe, a head and two palms so the gesture reads.
