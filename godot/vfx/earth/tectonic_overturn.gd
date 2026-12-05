extends Node3D
## Earth E03 Tectonic Overturn: after a stomp fracture, broad bedrock plates buckle and tilt up in
## succession along the aim, each larger and differently skewed, then partly settle.
## Local -Z is the aim. 60 ticks per second. Visual only: no collision implied.
signal stomp
signal plate_risen(index: int, z: float)

const PARTS = preload("res://vfx/earth/parts/boulder_parts.tscn")
@export var first_z := -1.3
@export var auto_free := false
const PUNCH := 12.0   # first uplift starts when the punch lands
const STEP := 6.0     # ticks between sections
const RISE := 11.0
const SETTLE_AT := 74.0
const END := 135.0
# Per plate: hinge z, width (x), thickness, length along aim, peak tilt (rad), roll, x offset.
const PLATES := [
	[0.0, 1.5, .42, 1.1, .50, .10, -.10],
	[1.05, 1.8, .50, 1.3, .60, -.14, .22],
	[2.2, 2.2, .58, 1.5, .72, .12, -.25],
	[3.5, 2.6, .68, 1.7, .84, -.10, .18],
	[4.95, 3.1, .80, 1.9, .98, .16, -.12],
]

var _age := 0.0
var _sample := -1
var _parts: Node3D
var _pivots: Array[Node3D] = []
var _frags: Array[MeshInstance3D] = []
var _vel: Array[Vector3] = []
var _scar: Array[MeshInstance3D] = []
var _scar_mat := StandardMaterial3D.new()

func _ready() -> void:
	_parts = PARTS.instantiate()
	add_child(_parts)
	_scar_mat.albedo_color = Color("#26231f")
	_scar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_scar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in PLATES.size():
		var d: Array = PLATES[i]
		var pivot := Node3D.new()
		pivot.position = Vector3(d[6], -d[2], first_z - d[0])
		add_child(pivot)
		var plate := _make_rock(40 + i, Vector3(d[1], d[2], d[3]), 2)
		remove_child(plate)
		plate.position = Vector3(0, d[2] * .5 + .02, -d[3] * .5)
		pivot.add_child(plate)
		pivot.visible = false
		_pivots.append(pivot)
		# Footprint scar left where the plate was torn up.
		var s := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(d[1] * 1.08, .008, d[3] * 1.08)
		s.mesh = b
		s.position = Vector3(d[6], .012, first_z - d[0] - d[3] * .5)
		s.material_override = _scar_mat
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.visible = false
		add_child(s)
		_scar.append(s)
		for k in 2:
			var f := _make_rock(70 + i * 2 + k, Vector3.ONE * (.18 + .035 * i), 1)
			f.visible = false
			_frags.append(f)
			_vel.append(Vector3.ZERO)

func _process(delta: float) -> void:
	_age += delta
	var tick := _age * 60.0
	while _sample < mini(floori(tick), int(END)):
		_sample += 1
		_cue(_sample)
	for i in PLATES.size():
		_update_plate(i, tick)
	_update_frags(tick)
	_scar_mat.albedo_color.a = .8 * (1.0 - smoothstep(SETTLE_AT + 15, END, tick))
	if auto_free and tick > END + 2:
		queue_free()

func _start(i: int) -> float:
	return PUNCH + STEP * i

func _cue(tick: int) -> void:
	if tick == 0:
		stomp.emit()
		_burst(Vector3(0, .1, first_z + .4), .9, Vector3(0, 1, -.4))
		return
	for i in PLATES.size():
		if tick == int(_start(i)):
			var d: Array = PLATES[i]
			var z: float = first_z - d[0] - d[3] * .5
			_pivots[i].visible = true
			_scar[i].visible = true
			plate_risen.emit(i, z)
			# Dust and gravel thrown ahead of the buckling edge, heavier for later plates.
			_burst(Vector3(d[6], .1, first_z - d[0] - d[3]), .8 + .18 * i, Vector3(0, .8, -1))
			for k in 2:
				var f := _frags[i * 2 + k]
				f.position = Vector3(d[6] + (k - .5) * d[1] * .4, .3, first_z - d[0] - d[3] * .8)
				_vel[i * 2 + k] = Vector3((k - .5) * 1.4 + randf_range(-.3, .3), 2.4 + .2 * i, -1.8 - .25 * i)
				f.visible = true

func _update_plate(i: int, tick: float) -> void:
	var d: Array = PLATES[i]
	var t := clampf((tick - _start(i)) / RISE, 0, 1)
	# Back-out ease: the plate overshoots as it buckles, then drops into its tilt.
	var c := 1.70158
	var rise := 1.0 + (c + 1.0) * pow(t - 1.0, 3) + c * pow(t - 1.0, 2)
	var settle := smoothstep(SETTLE_AT + i * 2.0, SETTLE_AT + 22.0 + i * 2.0, tick)
	var tilt: float = d[4] * rise * (1.0 - .55 * settle)
	var fade := smoothstep(END - 30, END, tick)
	var pivot := _pivots[i]
	pivot.rotation = Vector3(tilt, 0, d[5] * rise)
	pivot.position.y = lerpf(-d[2], .02, minf(rise, 1.0)) - fade * d[2] * 1.4
	pivot.position.y += (.12 * i * rise) * (1.0 - settle) # later plates heave higher

func _update_frags(tick: float) -> void:
	var dt := 1.0 / 60.0
	for i in _frags.size():
		var f := _frags[i]
		if not f.visible: continue
		_vel[i].y -= 9.0 * dt
		f.position += _vel[i] * dt
		if f.position.y < .08:
			f.position.y = .08
			_vel[i] = Vector3(_vel[i].x * .3, absf(_vel[i].y) * .25, _vel[i].z * .3)
			if _vel[i].y < .3: _vel[i] = Vector3.ZERO
		f.rotation += Vector3(_vel[i].z, 0, -_vel[i].x) * dt * 2.0
		f.scale = Vector3.ONE * (1.0 - smoothstep(END - 30, END, tick))

func _burst(at: Vector3, size: float, dir := Vector3.ZERO) -> void:
	for layer in ["Dust", "Gravel"]:
		var e := _parts.get_node(layer).duplicate() as CPUParticles3D
		e.position = at
		e.scale = Vector3.ONE * size
		if dir != Vector3.ZERO:
			e.direction = dir.normalized()
			e.spread = 30.0
			e.initial_velocity_min += .8
			e.initial_velocity_max += 1.4
		e.finished.connect(e.queue_free)
		add_child(e)
		e.restart()

# Faceted block: subdivided box with jittered vertices, flat shading, sandstone-to-slate tint.
func _make_rock(seed_id: int, size: Vector3, subdiv: int) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.subdivide_width = subdiv; box.subdivide_height = subdiv; box.subdivide_depth = subdiv * 2
	var arrays := box.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var moved := PackedVector3Array()
	for v in verts:
		var h := fposmod(sin(v.snapped(Vector3.ONE * .01).dot(Vector3(12.9, 78.2, 37.7)) + seed_id * 3.1) * 43758.5, 1.0)
		moved.append((v + Vector3(h - .5, fposmod(h * 7.3, 1.0) - .5, fposmod(h * 3.7, 1.0) - .5) * .22) * size)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, idx.size(), 3):
		var a := moved[idx[t]]; var b := moved[idx[t + 1]]; var c := moved[idx[t + 2]]
		var n := (b - a).cross(c - a).normalized()
		var tone := clampf(n.y * .5 + .8 + (fposmod(sin(t * 12.9 + seed_id) * 999.0, 1.0) - .5) * .35, 0, 1)
		# Darker strata band toward the underside.
		var low := clampf((.1 - (a.y + b.y + c.y) / 3.0 / size.y) * 1.5, 0, .5)
		var col := Color("#554f46").lerp(Color("#dcb882"), tone).darkened(low)
		for p in [a, b, c]:
			st.set_color(col)
			st.add_vertex(p)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mi.material_override = mat
	add_child(mi)
	return mi
