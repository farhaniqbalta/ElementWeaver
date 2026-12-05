extends Node3D
## Earth E02 Mountain Sweep: one thick slab fractures at the origin side, rises partly, slides
## sideways close to the ground across the lane, decelerates, then breaks into heavy fragments.
## Local -Z is the aim; the sweep runs from local -X to +X. 60 ticks per second.
signal sweep_started
signal slab_passed(x: float)

const PARTS = preload("res://vfx/earth/parts/boulder_parts.tscn")
@export var start_x := -3.2
@export var end_x := 3.2
@export var lane_z := -2.6
@export var slab_size := Vector3(1.1, .8, 2.6) # x thickness, y height, z length along aim
@export var auto_free := false
const RISE := 16.0
const SLIDE_FROM := 10.0
const SLIDE_TO := 56.0
const BREAK := 60.0
const END := 110.0

var _age := 0.0
var _sample := -1
var _parts: Node3D
var _slab: MeshInstance3D
var _frags: Array[MeshInstance3D] = []
var _vel: Array[Vector3] = []
var _scar: Array[MeshInstance3D] = []
var _groove: MeshInstance3D
var _lines: Array[MeshInstance3D] = []
var _scar_mat := StandardMaterial3D.new()

func _ready() -> void:
	_parts = PARTS.instantiate()
	add_child(_parts)
	_slab = _make_rock(3, slab_size, 2)
	_slab.visible = false
	for i in 8:
		var f := _make_rock(20 + i, Vector3.ONE * (.3 + .12 * (i % 3)), 1)
		f.visible = false
		_frags.append(f)
		_vel.append(Vector3.ZERO)
	_scar_mat.albedo_color = Color("#26231f")
	_scar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_scar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Extraction scar under the origin end: footprint patch plus long cracks along the aim.
	for i in 4:
		var s := _flat(Vector3(.06 + (.05 if i == 0 else 0.0), .008, slab_size.z * (1.0 - .18 * i)), Vector3(start_x + (i - 1.5) * .28, .014, lane_z))
		_scar.append(s)
	_scar.append(_flat(Vector3(slab_size.x * 1.3, .008, slab_size.z * 1.1), Vector3(start_x, .01, lane_z)))
	# Scrape groove: grows along the path with the slab.
	_groove = _flat(Vector3(1, .008, .5), Vector3(start_x, .012, lane_z))
	_groove.visible = false
	for k in 3:
		var line := _flat(Vector3(1, .01, .07), Vector3(start_x, .02, lane_z + (k - 1) * slab_size.z * .3))
		_lines.append(line)

func _flat(size: Vector3, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	m.material_override = _scar_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	add_child(m)
	return m

func _process(delta: float) -> void:
	_age += delta
	var tick := _age * 60.0
	while _sample < mini(floori(tick), int(END)):
		_sample += 1
		_cue(_sample)
	_update_slab(tick)
	_update_frags(tick)
	_scar_mat.albedo_color.a = .85 * smoothstep(0, 4, tick) * (1.0 - smoothstep(BREAK + 15, END, tick))
	if auto_free and tick > END + 2:
		queue_free()

func _slab_x(tick: float) -> float:
	var t := clampf((tick - SLIDE_FROM) / (SLIDE_TO - SLIDE_FROM), 0, 1)
	return lerpf(start_x, end_x, t * t * (3.0 - 2.0 * t)) # eases in and out: deceleration at the endpoint

func _cue(tick: int) -> void:
	if tick == 0:
		for s in _scar: s.visible = true
		_burst(Vector3(start_x, .1, lane_z), 1.0, 1.3)
	elif tick == int(SLIDE_FROM):
		sweep_started.emit()
	elif tick > SLIDE_FROM and tick < SLIDE_TO and tick % 2 == 0:
		# Friction: dust and kicked gravel stream off the trailing underside edge, three points
		# along the slab length, strength follows slab speed.
		var x := _slab_x(tick)
		var power := clampf(absf(_slab_x(tick + 1.0) - x) / .12, .3, 1.6)
		for k in 3:
			var z := lane_z + (k - 1) * slab_size.z * .38 + randf_range(-.15, .15)
			_burst(Vector3(x - slab_size.x * .5, .06, z), .55 * power, 1.0, Vector3(-1, .35, randf_range(-.4, .4)))
	elif tick == int(BREAK):
		_burst(Vector3(end_x, .15, lane_z), 1.3, 1.3)
		_slab.visible = false
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for i in _frags.size():
			_frags[i].position = Vector3(end_x, .3, lane_z + (i - 3.5) * .32)
			_vel[i] = Vector3(rng.randf_range(.5, 1.8), rng.randf_range(1.2, 2.4), rng.randf_range(-.8, .8))
			_frags[i].visible = true
	elif tick == int(BREAK) + 10:
		_burst(Vector3(end_x + .4, .1, lane_z), .8, 1.0)

func _update_slab(tick: float) -> void:
	if tick >= BREAK:
		return
	_slab.visible = true
	var up := smoothstep(0, RISE, tick)
	var x := _slab_x(tick)
	var speed := absf(_slab_x(tick + 1.0) - x)
	# Underside stays near the ground: lifts only ~.18 above it while sliding.
	var y := lerpf(-slab_size.y * .55, slab_size.y * .5 + .12, up)
	_slab.position = Vector3(x, y, lane_z)
	# Origin end tips up while torn free, then settles level; leans into the motion by speed.
	_slab.rotation = Vector3(0, 0, lerpf(.35, 0.0, up) - speed * .5) + Vector3(0, sin(tick * .5) * .004, 0)
	if tick > SLIDE_FROM:
		_groove.visible = true
		var len := maxf(x - start_x, .01)
		(_groove.mesh as BoxMesh).size = Vector3(len, .008, slab_size.z * .55)
		for line in _lines:
			line.visible = true
			(line.mesh as BoxMesh).size = Vector3(len, .01, .07)
			line.position.x = start_x + len * .5
		_groove.position.x = start_x + len * .5

func _update_frags(tick: float) -> void:
	var dt := 1.0 / 60.0
	for i in _frags.size():
		var f := _frags[i]
		if not f.visible or tick < BREAK: continue
		_vel[i].y -= 9.0 * dt
		f.position += _vel[i] * dt
		if f.position.y < .1:
			f.position.y = .1
			_vel[i] = Vector3(_vel[i].x * .3, absf(_vel[i].y) * .2, _vel[i].z * .3)
			if _vel[i].y < .3: _vel[i] = Vector3.ZERO
		f.rotation += Vector3(_vel[i].z, 0, -_vel[i].x) * dt * 2.0
		f.scale = Vector3.ONE * (1.0 - smoothstep(END - 25, END, tick))

func _burst(at: Vector3, size: float, _spread := 1.0, dir := Vector3.ZERO) -> void:
	for layer in ["Dust", "Gravel"]:
		var e := _parts.get_node(layer).duplicate() as CPUParticles3D
		e.position = at
		e.scale = Vector3.ONE * size
		if dir != Vector3.ZERO:
			e.direction = dir.normalized()
			e.spread = 25.0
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
