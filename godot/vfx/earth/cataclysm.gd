extends Node3D
## Earth 06 Cataclysm (lab, approved): ten Stone Spikes eruptions along the aim (local -Z),
## 64 px per unit. Driven by the cataclysm field's age (sample); copied from the lab with
## its tween timeline replaced.

const SPIKES = preload("res://vfx/earth/stone_spikes.tscn")
const PX := 64.0
const INTERVAL := 18
# Pack coordinates are distance along the aim and lateral offset.
const POINTS := [
	Vector2(120, 0), Vector2(220, -110), Vector2(220, 110), Vector2(340, 0),
	Vector2(440, -150), Vector2(440, 150), Vector2(560, 0),
	Vector2(660, -120), Vector2(660, 120), Vector2(780, 0),
]

var _erupted := 0


## Field age in ticks (game clock): eruption k appears once the age reaches 1 + 18k,
## the pack's emission ages (the lab played the same beats on a real-time tween).
func sample(age: float) -> void:
	while _erupted < POINTS.size() and age >= 1 + INTERVAL * _erupted:
		var point: Vector2 = POINTS[_erupted]
		_erupt(Vector3(point.y, 0, -point.x) / PX, _erupted)
		_erupted += 1


func erupted() -> int:
	return _erupted


func _erupt(at: Vector3, index: int) -> void:
	var cluster := SPIKES.instantiate() as Node3D
	cluster.position = at
	cluster.rotation.y = index * 1.7
	cluster.scale.y = lerpf(.88, 1.26, index / 9.0)
	add_child(cluster)
	_fault(at, index)

func _fault(at: Vector3, index: int) -> void:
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
	seam.position = at
	seam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(seam)
	var fade := create_tween()
	fade.tween_property(material, "albedo_color", Color("#493529"), .18)
	fade.tween_property(material, "albedo_color:a", 0.0, .57)
	fade.tween_callback(seam.queue_free)
