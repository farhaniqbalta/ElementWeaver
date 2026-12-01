extends Node3D
## One eruption of the Earth 06 Cataclysm. The spike scripted ten on its own timer; here the
## game decides where and when, and says how far along the path each one is.

const SPIKES = preload("res://vfx/earth/stone_spikes.tscn")
const PX := 64.0
const LIFETIME := 4.0 # seconds; longer than the cluster's last layer

var order := 0.0 # 0 = first eruption of the path, 1 = last; set before add_child
var yaw := 0.0 # the cast's aim


func _ready() -> void:
	var index := roundi(order * 9.0)
	var cluster := SPIKES.instantiate() as Node3D
	cluster.rotation.y = index * 1.7
	cluster.scale.y = lerpf(.88, 1.26, order)
	add_child(cluster)
	_fault(index)
	create_tween().tween_callback(queue_free).set_delay(LIFETIME)


func _fault(index: int) -> void:
	var strip := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color("#ad7444")
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for part in 12:
		var x := (part - 6.0) * (280.0 / 12.0 / PX)
		var z := sin(part * 2.7 + index) * .17
		var next_x := x + 280.0 / 12.0 / PX
		var next_z := sin((part + 1) * 2.7 + index) * .17
		var width := sin(part / 12.0 * PI) * .065
		var next_width := sin((part + 1) / 12.0 * PI) * .065
		var a := Vector3(x, .02, z - width)
		var b := Vector3(x, .02, z + width)
		var c := Vector3(next_x, .02, next_z - next_width)
		var d := Vector3(next_x, .02, next_z + next_width)
		for vertex in [a, b, c, c, b, d]:
			strip.surface_add_vertex(vertex)
	strip.surface_end()
	var seam := MeshInstance3D.new()
	seam.mesh = strip
	seam.rotation.y = yaw
	seam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(seam)
	var fade := create_tween()
	fade.tween_property(material, "albedo_color", Color("#493529"), .18)
	fade.tween_property(material, "albedo_color:a", 0.0, .57)
	fade.tween_callback(seam.queue_free)
