extends Node3D
## Earth E04 Stone Bastion: a tall continuous Great Stone Wall of connected slabs on a heavy footing.
## Fracture footprint -> near-simultaneous rise -> abrupt lock -> stationary -> collapse to low rubble.
## Local -Z is the aim; the wall runs along X with open ends. 60 ticks per second.
## Visual only: collision, duration and size are NOT gameplay truth.
signal fractured
signal locked
signal expired

const PARTS = preload("res://vfx/earth/parts/boulder_parts.tscn")
@export var wall_z := -3.2
@export var auto_free := false
@export var height_scale := 0.8 # M6.1d: about half the old height (was 1.65)
const RISE_AT := 10.0
const RISE := 10.0
const EXPIRE_AT := 150.0
const COLLAPSE := 16.0
const END := 225.0
# Slab: x, width, height, thickness, z offset, lean (rad).
const SLABS := [
	[-2.75, 1.05, 1.75, 1.0, .10, .04], [-1.85, 1.1, 2.3, 1.05, -.08, -.03], [-.9, 1.1, 2.7, 1.1, .06, .02],
	[.05, 1.15, 2.95, 1.1, -.05, -.02], [1.0, 1.1, 2.55, 1.05, .08, .03], [1.9, 1.1, 2.15, 1.0, -.07, -.04],
	[2.75, 1.0, 1.7, .95, .09, .05],
]
const FOOT_COUNT := 9

var _age := 0.0
var _sample := -1
var _parts: Node3D
var _slabs: Array[MeshInstance3D] = []
var _delay: Array[float] = []
var _feet: Array[MeshInstance3D] = []
var _rubble: Array[MeshInstance3D] = []
var _scar: Array[MeshInstance3D] = []
var _scar_mat := StandardMaterial3D.new()

func _ready() -> void:
	_parts = PARTS.instantiate()
	add_child(_parts)
	_scar_mat.albedo_color = Color("#26231f")
	_scar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_scar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in SLABS.size():
		var d: Array = SLABS[i]
		var m := _make_rock(60 + i, Vector3(d[1], d[2] * height_scale, d[3]), 2)
		m.visible = false
		_slabs.append(m)
		_delay.append(rng.randf_range(0, 2.5)) # near-simultaneous, not identical
	for i in FOOT_COUNT:
		var f := _make_rock(90 + i, Vector3(1.35, .7, 1.8), 1, Color(.82, .82, .88))
		f.visible = false
		_feet.append(f)
	for i in 14:
		var r := _make_rock(120 + i, Vector3.ONE * rng.randf_range(.2, .42), 1)
		r.visible = false
		_rubble.append(r)
	# Footprint fracture: dark band with cracks along the wall line.
	var band := _flat(Vector3(6.6, .008, 2.0), Vector3(0, .012, wall_z))
	_scar.append(band)
	for i in 6:
		_scar.append(_flat(Vector3(rng.randf_range(.6, 1.2), .01, .05), Vector3(-2.6 + i * 1.05, .02, wall_z + rng.randf_range(-.9, .9))))
	for s in _scar: s.rotation.y = 0.0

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
	for i in SLABS.size():
		_update_slab(i, tick)
	for i in FOOT_COUNT:
		_update_foot(i, tick)
	_update_rubble(tick)
	var fade := (1.0 - smoothstep(EXPIRE_AT + 30, END, tick))
	_scar_mat.albedo_color.a = .8 * smoothstep(0, 4, tick) * fade
	if auto_free and tick > END + 2:
		queue_free()

func _cue(tick: int) -> void:
	if tick == 0:
		fractured.emit()
		for s in _scar: s.visible = true
		_burst(Vector3(0, .1, wall_z), .7, Vector3(0, 1, 0))
	elif tick == int(RISE_AT):
		# Dust thrown out along the foundation as the wall comes up.
		for k in 5:
			var x := -2.7 + k * 1.35
			_burst(Vector3(x, .1, wall_z + .7), 1.0, Vector3(0, .5, 1))
	elif tick == int(RISE_AT + RISE):
		locked.emit()
		for k in 4:
			_burst(Vector3(-2.2 + k * 1.5, .1, wall_z + .8), .8, Vector3(0, .4, 1))
	elif tick == int(EXPIRE_AT):
		expired.emit()
		for k in 6:
			_burst(Vector3(-2.7 + k * 1.1, .8, wall_z + .6), 1.1, Vector3(0, .6, 1))
		for i in _rubble.size():
			var x := -2.8 + 5.6 * i / (_rubble.size() - 1) + sin(i * 3.1) * .25
			_rubble[i].position = Vector3(x, .15, wall_z + sin(i * 1.7) * .9)
			_rubble[i].rotation = Vector3(i, i * 2.0, 0)
			_rubble[i].visible = true

func _update_slab(i: int, tick: float) -> void:
	var d: Array = SLABS[i]
	var h: float = d[2] * height_scale
	var m := _slabs[i]
	var t := clampf((tick - RISE_AT - _delay[i]) / RISE, 0, 1)
	m.visible = tick >= RISE_AT + _delay[i] and tick < EXPIRE_AT + COLLAPSE + 4
	# Fast out, abrupt stop at the top: ease-out quint, so it locks hard with no overshoot.
	var up := 1.0 - pow(1.0 - t, 5.0)
	var down := smoothstep(EXPIRE_AT + i * 1.5, EXPIRE_AT + i * 1.5 + COLLAPSE, tick)
	var shudder := 0.0
	var since_lock := tick - (RISE_AT + _delay[i] + RISE)
	if since_lock > 0 and since_lock < 12:
		shudder = sin(since_lock * 2.2) * .012 * (1.0 - since_lock / 12.0)
	var side := 1.0 if i % 2 == 0 else -1.0
	m.position = Vector3(d[0], lerpf(-h * .5 - .1, h * .5 - .12, up) - down * (h * .85), wall_z + d[4] + down * .3)
	m.rotation = Vector3(down * .5 * side, 0, d[5] * up + shudder + down * .25 * side)

func _update_foot(i: int, tick: float) -> void:
	var f := _feet[i]
	var x := -3.0 + i * .75
	var t := clampf((tick - RISE_AT + 2) / 8.0, 0, 1)
	var down := smoothstep(EXPIRE_AT + 10, EXPIRE_AT + COLLAPSE + 14, tick)
	f.visible = tick >= RISE_AT - 2 and tick < EXPIRE_AT + COLLAPSE + 18
	f.position = Vector3(x, lerpf(-.7, .15, t) - down * .7, wall_z + .05 * sin(i * 2.3))
	f.rotation.y = sin(i * 1.9) * .12

func _update_rubble(tick: float) -> void:
	var fade := smoothstep(END - 35, END, tick)
	for r in _rubble:
		r.scale = Vector3.ONE * (1.0 - fade)

func _burst(at: Vector3, size: float, dir := Vector3.ZERO) -> void:
	for layer in ["Dust", "Gravel"]:
		var e := _parts.get_node(layer).duplicate() as CPUParticles3D
		e.position = at
		e.scale = Vector3.ONE * size
		if dir != Vector3.ZERO:
			e.direction = dir.normalized()
			e.spread = 35.0
			e.initial_velocity_min += .6
			e.initial_velocity_max += 1.2
		e.finished.connect(e.queue_free)
		add_child(e)
		e.restart()

# Faceted block: subdivided box with jittered vertices, flat shading, sandstone-to-slate tint.
func _make_rock(seed_id: int, size: Vector3, subdiv: int, tint := Color.WHITE) -> MeshInstance3D:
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
	mat.albedo_color = tint
	mi.material_override = mat
	add_child(mi)
	return mi
