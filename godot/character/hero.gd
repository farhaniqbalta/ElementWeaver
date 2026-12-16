extends Node3D
## Hero 02 · the astral wanderer (M6.4d), ported from the lab's cast stage (spikes/hero-02-astral-wanderer):
## a hooded ivory robe with a starry face, two floating glowing hands, a trailing scarf and a ground glow
## in the element colour. No skeleton: apply() takes a HeroPose pose. Local frame: hem ~1 wide, y up, +Z
## forward; character_view scales and places it.

const Props := preload("res://character/hero_props.gd")
const ROBE := preload("res://character/robe.gdshader")
const HOVER := 0.1

var body := Node3D.new()
var robe_mat := ShaderMaterial.new()
var scarf := MeshInstance3D.new()
var scarf_mat := StandardMaterial3D.new()
var hands: Array = [] # [mesh, mesh material, halo, halo material]
var glow_disc_mat: StandardMaterial3D
var scarf_phase := 0.0 # the scarf's travelling wave, advanced by speed each frame (not clock × speed: that jumps late in a session)
var _time := -1.0
var _follow := {} # the shown h1, h2, lean, twist: eased toward each new pose so cancels and swaps never snap
const FOLLOW := 0.05 # s to cover ~63% of a pose jump (3 ticks)
var _dot := GradientTexture2D.new()


func _init() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.25, Color(1, 1, 1, 0.55))
	_dot.gradient = g
	_dot.fill = GradientTexture2D.FILL_RADIAL
	_dot.fill_from = Vector2(0.5, 0.5)
	_dot.fill_to = Vector2(1.0, 0.5)
	var shadow := PlaneMesh.new()
	shadow.size = Vector2(1.3, 1.3)
	var sm := _glow_mat(Color(0, 0, 0, 0.55), false)
	sm.render_priority = -1
	_mesh(self, shadow, sm, Transform3D(Basis.IDENTITY, Vector3(0, 0.004, 0)))
	var glow := PlaneMesh.new()
	glow.size = Vector2(2.4, 2.4)
	glow_disc_mat = _glow_mat(Color(1, 0.5, 0.12, 0.28), false)
	glow_disc_mat.render_priority = -1
	_mesh(self, glow, glow_disc_mat, Transform3D(Basis.IDENTITY, Vector3(0, 0.006, 0)))
	add_child(body)
	robe_mat.shader = ROBE
	robe_mat.set_shader_parameter("cloth", Vector3(1.0, 0.9, 0.7))
	robe_mat.set_shader_parameter("clasp_h", 0.535)
	robe_mat.set_shader_parameter("self_glow", 0.16)
	robe_mat.set_shader_parameter("face_y", Props.WANDERER_FACE_Y)
	_mesh(body, Props.wanderer(), robe_mat)
	scarf_mat.emission_enabled = true
	scarf_mat.emission_energy_multiplier = 0.35
	scarf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	scarf_mat.roughness = 0.7
	scarf.material_override = scarf_mat
	scarf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(scarf)
	for i in 2:
		var sphere := SphereMesh.new()
		sphere.radius = 0.08
		sphere.height = 0.16
		var m := StandardMaterial3D.new()
		m.emission_enabled = true
		var h := _mesh(body, sphere, m)
		var hm := _glow_mat(Color.WHITE)
		var q := QuadMesh.new()
		q.size = Vector2(0.42, 0.42)
		var halo := _mesh(body, q, hm)
		hands.append([h, m, halo, hm])


## Pose the body and hands (`q`: HeroPose.pose()), colour everything `col`; `time` (s) runs the scarf.
func apply(q: Dictionary, col: Color, time: float) -> void:
	var dt := clampf(time - _time, 0.0, 0.1) if _time >= 0.0 else 0.0 # a new world's clock restarts: no step
	_time = time
	var k := 1.0 - exp(-dt / FOLLOW) if not _follow.is_empty() else 1.0
	for key in ["h1", "h2", "lean", "twist"]:
		_follow[key] = lerp(_follow.get(key, q[key]), q[key], k)
	var sq: float = q.squash
	body.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(_follow.lean), deg_to_rad(_follow.twist), 0.0)).scaled(Vector3(1.0 / sqrt(sq), sq, 1.0 / sqrt(sq))),
		Vector3(0.0, HOVER + q.bob, 0.0))
	robe_mat.set_shader_parameter("element", Vector3(col.r, col.g, col.b))
	glow_disc_mat.albedo_color = Color(col, 0.22 + 0.06 * q.glow)
	scarf_mat.albedo_color = col.lerp(Color.WHITE, 0.2)
	scarf_mat.emission = col
	var m: float = q.move
	scarf_phase = fmod(scarf_phase + dt * (3.0 + 5.0 * m), TAU * 100.0)
	scarf.mesh = Props.scarf(Vector3(0.0, 0.9, -0.14), 0.8 + 0.12 * m, 0.2, 16, scarf_phase, lerpf(1.0, 0.45, m), lerpf(1.0, 0.25, m))
	for i in 2:
		var h: Array = hands[i]
		var at: Vector3 = _follow.h1 if i == 0 else _follow.h2
		h[0].position = at
		h[2].position = at
		h[1].albedo_color = col.lerp(Color.WHITE, 0.45)
		h[1].emission = col
		h[1].emission_energy_multiplier = 0.6 + 0.4 * q.glow
		h[3].albedo_color = Color(col, clampf(0.4 + 0.15 * q.glow, 0.0, 1.0))
		h[2].scale = Vector3.ONE * (0.8 + 0.25 * q.glow)


func _glow_mat(col: Color, billboard := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA # mix, not the lab's add: add leaves the transparent viewport's alpha at 0, so it never shows
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
	m.albedo_texture = _dot
	m.albedo_color = col
	return m


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, xf := Transform3D.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
