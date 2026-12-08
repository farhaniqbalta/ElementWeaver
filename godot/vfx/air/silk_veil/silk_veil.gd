extends Node3D
## One Silk Veil move (lab Air 05, extracted from its stage.gd): A01 Wind Sweep, A02 Air Dome
## or A03 Spiral Gale, its veil layers and its leaves, grit and dust. Origin at the caster's
## feet, +X the aim, 1 unit = 100 px. The game drives it: sample(life, clock) every frame.
## Not taken: the stage's caster and poses, world, HUD, and the pressure-haze layer (it bends
## the screen behind it, and the overlay behind it is empty).

const DIR := "res://vfx/air/silk_veil/"
const RELEASE := [0.40, 1.15, 2.05]   # seconds into the loop when each move commits
const GATHER := [0.32, 0.35, 0.40]    # gathering before release
const SPAN := [0.75, 0.65, 1.15]      # release until the body is gone
const GRID := [[96, 20], [96, 32], [140, 28]]   # mesh segments along, across the flow
# Veil layers per move: scale, opacity, sharp (0 soft veil .. 1 streamlines), flow speed.
const LAYERS := [
	[[1.08, 0.45, 0.0, 0.8], [1.0, 0.55, 0.0, 1.0], [0.94, 0.4, 0.3, 1.3], [0.98, 0.35, 1.0, 1.6]],
	[[1.06, 0.34, 0.0, 0.8], [1.0, 0.5, 0.0, 1.0], [0.9, 0.42, 0.4, 1.25], [0.97, 0.55, 1.0, 1.5]],
	[[1.12, 0.4, 0.0, 0.8], [1.0, 0.6, 0.0, 1.0], [0.78, 0.5, 0.45, 1.3], [0.93, 0.6, 1.0, 1.7]],
]

var shape := 0 # 0 sweep, 1 dome, 2 gale; set before adding to the tree
var mats: Array[ShaderMaterial] = []
var bits: Array[Dictionary] = [] # leaves, grit and dust: {sprite, move, kind, i, n, k}


func _ready() -> void:
	var mesh := _grid(GRID[shape][0], GRID[shape][1])
	var layers: Array = LAYERS[shape]
	for i in range(layers.size()):
		var l: Array = layers[i]
		var m := ShaderMaterial.new()
		m.shader = preload("res://vfx/air/silk_veil/veil.gdshader")
		m.render_priority = i + 1
		m.set_shader_parameter("shape", shape)
		m.set_shader_parameter("gather", GATHER[shape])
		m.set_shader_parameter("span", SPAN[shape])
		m.set_shader_parameter("seed", 3.7 * (i + 1) + 11.0 * shape)
		m.set_shader_parameter("scale", l[0])
		m.set_shader_parameter("opacity", l[1] * 0.75)
		m.set_shader_parameter("sharp", l[2])
		m.set_shader_parameter("speed", l[3])
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(16, 6, 8))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mats.append(m)
	_build_bits()
	visible = false


## life: seconds since the move's release (negative while gathering); clock: seconds, for the
## veils' flow scroll.
func sample(life: float, clock: float) -> void:
	visible = life > -GATHER[shape] and life < SPAN[shape]
	if not visible:
		return
	for m in mats:
		m.set_shader_parameter("life", life)
		m.set_shader_parameter("clock", clock)
	for b in bits:
		_place_bit(b, life + RELEASE[shape]) # the stage's clock, so its life is ours


func done(life: float) -> bool:
	return life >= SPAN[shape]


func _grid(nu: int, nv: int) -> ArrayMesh:
	var uvs := PackedVector2Array()
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in range(nv + 1):
		for i in range(nu + 1):
			uvs.append(Vector2(float(i) / nu, float(j) / nv))
			verts.append(Vector3.ZERO)
	for j in range(nv):
		for i in range(nu):
			var a := j * (nu + 1) + i
			idx.append_array([a, a + 1, a + nu + 1, a + 1, a + nu + 2, a + nu + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- leaves, grit and dust (the stage's, for this move only) -------------------------------------

func _build_bits() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 505 + shape
	var sheets := {"leaf": [load(DIR + "bake/leaf.png"), 8, 1, 0.010], "grit": [load(DIR + "bake/grit.png"), 4, 1, 0.02],
		"dust": [load(DIR + "bake/dust.png"), 4, 5, 0.0075]}
	var counts := {"leaf": [10, 12, 12], "grit": [8, 10, 10], "dust": [3, 7, 4]}
	for kind: String in ["dust", "grit", "leaf"]:
		for i in range(counts[kind][shape]):
			var s := Sprite3D.new()
			s.texture = sheets[kind][0]
			s.hframes = sheets[kind][1]
			s.vframes = sheets[kind][2]
			s.pixel_size = sheets[kind][3]
			s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST if kind != "dust" else BaseMaterial3D.TEXTURE_FILTER_LINEAR
			s.shaded = false
			s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			s.render_priority = 20 if kind == "leaf" else -2
			s.visible = false
			add_child(s)
			bits.append({"sprite": s, "move": shape, "kind": kind, "i": i, "n": counts[kind][shape],
				"k": Vector3(rng.randf(), rng.randf(), rng.randf())})


func _out_cubic(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


func _place_bit(b: Dictionary, t: float) -> void:
	var s: Sprite3D = b.sprite
	var move: int = b.move
	var k: Vector3 = b.k
	var life: float = t - RELEASE[move]
	var g := clampf((life + GATHER[move]) / GATHER[move], 0.0, 1.0)
	var p := clampf(life / SPAN[move], 0.0, 1.0)
	var pos := Vector3.ZERO
	var alpha := 0.0
	var u: float = (b.i + k.x * 0.8) / b.n
	match [b.kind, move]:
		["leaf", 0]:   # carried along the advancing bank, flung a little further out
			var a := lerpf(1.25, -1.0, u)
			var r := lerpf(0.9, 1.4, g) + 1.2 * _out_cubic(p) + 0.6 * p * k.y
			pos = Vector3(cos(a) * r + 1.7 * _out_cubic(p), 0.3 + 0.6 * k.z + 0.4 * sin(t * 6.0 + k.y * 6.0), sin(a) * r)
			alpha = (1.0 if g > u else 0.0) * (1.0 - smoothstep(0.7, 1.0, p)) * smoothstep(-0.05, 0.05, life + GATHER[move] * (1.0 - u))
		["leaf", 1]:   # lifted from the floor and thrown outward with the dome, circling as they go
			var a := u * TAU + p * 2.2
			var r := lerpf(0.4 + 0.5 * k.y, 2.0 + 0.5 * k.y, _out_cubic(p / 0.45)) + 0.9 * p * p
			pos = Vector3(cos(a) * r, 0.15 + (1.4 * k.z) * sin(PI * minf(p * 1.4, 1.0)), sin(a) * r)
			alpha = smoothstep(0.0, 0.06, life) * (1.0 - smoothstep(0.65, 1.0, p))
		["leaf", 2]:   # spiralling down the gale, riding ahead faster than the body
			var lf := maxf(life, 0.0)
			var head := 0.6 + 5.6 * _out_cubic(lf / 0.38) + maxf(lf - 0.38, 0.0) * 1.6
			var x := 0.8 + fmod(u + lf * (0.5 + 0.4 * k.y), 1.0) * (head - 0.8)
			var ph := k.z * TAU + lf * 14.0
			pos = Vector3(x, 1.0 + cos(ph) * 0.62, sin(ph) * 0.62)
			alpha = smoothstep(0.02, 0.1, life) * (1.0 - smoothstep(0.7, 1.0, p))
		["grit", 0]:
			var a := lerpf(1.1, -0.9, u)
			var r := 1.3 + 1.4 * _out_cubic(p) + 0.4 * k.y
			pos = Vector3(cos(a) * r + 1.5 * _out_cubic(p), 0.08, sin(a) * r)
			alpha = smoothstep(0.0, 0.08, life) * (1.0 - smoothstep(0.55, 0.9, p))
		["grit", 1]:
			var a := u * TAU
			var r := 0.6 + 2.0 * _out_cubic(p / 0.5) + 0.3 * k.y
			pos = Vector3(cos(a) * r, 0.08, sin(a) * r)
			alpha = smoothstep(0.0, 0.05, life) * (1.0 - smoothstep(0.45, 0.85, p))
		["grit", 2]:
			var lf := maxf(life, 0.0)
			var x := 1.0 + u * 5.2 + lf * 1.5
			pos = Vector3(x, 0.08, (k.y - 0.5) * 0.9)
			var passed := clampf((0.6 + 5.6 * _out_cubic(lf / 0.38) - x) * 2.0, 0.0, 1.0)
			alpha = passed * (1.0 - smoothstep(0.5, 0.9, p))
		["dust", 0]:   # puffs kicked up under the front as it passes
			var a := lerpf(1.0, -0.8, u)
			var r := 1.6 + 0.6 * k.y
			pos = Vector3(cos(a) * r + 0.6, 0.35, sin(a) * r)
			_dust(s, life - 0.04 - 0.08 * u, pos)
			return
		["dust", 1]:   # ring of puffs at the dome's footprint
			var a := u * TAU
			pos = Vector3(cos(a), 0.0, sin(a)) * (1.8 + 0.3 * k.y) + Vector3(0, 0.35, 0)
			_dust(s, life - 0.1, pos, cos(a) < 0.0)
			return
		["dust", 2]:   # along the gale's path as the head passes over
			var x := 1.8 + u * 4.2
			pos = Vector3(x, 0.35, (k.y - 0.5) * 0.5)
			_dust(s, life - 0.38 * pow(clampf((x - 0.6) / 5.6, 0.0, 1.0), 2.0), pos)
			return
	s.position = pos
	s.frame = int(t * 14.0 + k.y * 8.0) % s.hframes if b.kind == "leaf" else b.i % s.hframes
	alpha *= 0.85 if b.kind == "grit" else 1.0
	s.modulate = Color(0.85, 0.85, 0.85, alpha) if b.kind == "leaf" else Color(1, 1, 1, alpha)
	s.visible = alpha > 0.01


# Plays one dust flipbook (17 frames at 20 fps) that started `age` seconds ago at `pos`.
func _dust(s: Sprite3D, age: float, pos: Vector3, flip := false) -> void:
	s.position = pos
	s.flip_h = flip
	var f := int(age * 20.0)
	s.visible = age >= 0.0 and f < 17
	if s.visible:
		s.frame = f
		s.modulate = Color(0.75, 0.73, 0.7, 0.3)
