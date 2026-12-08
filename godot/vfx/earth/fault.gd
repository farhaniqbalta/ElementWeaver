extends Node3D
## Earth E05 Fault: the ground along the aim is displaced into a small flight of low stairs.
## Four tiers rise one beside the other (lowest next to untouched ground, highest on the far side),
## section by section as the fracture front travels. Heights are irregular. No wall, no chasm.
## Expiry: the tiers sink flush and only the darkened cracked-ground band remains, then fades.
## Local -Z is the aim. 60 ticks per second. Visual only: geometry and lifetime are NOT gameplay truth.
signal propagated
signal section_risen(index: int, z: float)
signal expired

const PARTS = preload("res://vfx/earth/parts/boulder_parts.tscn")
@export var start_z := -.9
@export var auto_free := false
@export var seed_value := 0   # 0 = a different random layout every cast
const N := 9              # sections along the aim
const SEG := .62
const START := 6.0
const PACE := 3.2         # ticks between sections
const TIER_LAG := 3.0     # ticks between neighbouring tiers of one section
const RISE := 9.0
const EXPIRE_AT := 135.0
const SINK := 28.0
const END := 225.0
const H_MIN := .04                        # irregular top heights are drawn from H_MIN..H_MAX
const H_MAX := .22 # M6.1d: ankle-high broken ground (was .8)
const WIDTH := [.78, .66, .6, .56]
const SLIP := .09                         # each tier is slid this much further along the aim

var _age := 0.0
var _sample := -1
var _parts: Node3D
var _tier: Array = []         # [section][tier] -> MeshInstance3D
var _p: Array = []            # [section][tier] -> {delay, rise, off, tilt, skip}
var _h: Array = []            # [section][tier] -> final top height
var _band: Array[MeshInstance3D] = []
var _cracks: Array[MeshInstance3D] = []
var _chips: Array[MeshInstance3D] = []
var _vel: Array[Vector3] = []
var _band_mat := StandardMaterial3D.new()
var _crack_mat := StandardMaterial3D.new()

func _tier_x(t: int) -> float:
	var x := .6
	for i in t:
		x -= (WIDTH[i] + WIDTH[i + 1]) * .5 - .04
	return x

func _ready() -> void:
	_parts = PARTS.instantiate()
	add_child(_parts)
	for m in [_band_mat, _crack_mat]:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_band_mat.albedo_color = Color("#1d1a17")
	_crack_mat.albedo_color = Color("#14110f")
	var rng := RandomNumberGenerator.new()
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	for k in N:
		var row := []
		var hrow := []
		var prow := []
		for t in 4:
			# Heights are random, and each differs by a clear step from its neighbours across and along the strip.
			var h := rng.randf_range(H_MIN, H_MAX)
			for _try in 12:
				if (t > 0 and absf(h - hrow[t - 1]) < .045) or (k > 0 and absf(h - _h[k - 1][t]) < .033):
					h = rng.randf_range(H_MIN, H_MAX)
			var tint: Color = Color(.5, .52, .62).lerp(Color(1.1, .98, .78), (h - H_MIN) / (H_MAX - H_MIN))
			var sw := rng.randf_range(.8, 1.25)
			var sl := rng.randf_range(.85, 1.35)
			prow.append({
				"delay": rng.randf_range(-3.0, 4.0), "rise": rng.randf_range(6.0, 14.0),
				"off": Vector3(rng.randf_range(-.14, .14), 0, rng.randf_range(-.12, .12)),
				"tilt": Vector3(rng.randf_range(-.14, .14), rng.randf_range(-.3, .3), rng.randf_range(-.14, .14)),
				"skip": rng.randf() < .1})
			var m := _make_rock(300 + k * 4 + t, Vector3((WIDTH[t] + .08) * sw, h + .3, SEG * 1.04 * sl), 1, tint)
			m.visible = false
			row.append(m)
			hrow.append(h)
		_tier.append(row)
		_p.append(prow)
		_h.append(hrow)
		_band.append(_strip(Vector3(2.9, .008, SEG * 1.15), _band_mat))
	# A few short hairline cracks fan out past the last step.
	for a in [-.55, .1, .6]:
		var c := _strip(Vector3(.045, .01, .9), _crack_mat)
		c.rotation.y = a
		_cracks.append(c)
	for i in 8:
		var c := _make_rock(400 + i, Vector3.ONE * (.09 + .02 * (i % 3)), 1)
		c.visible = false
		_chips.append(c)
		_vel.append(Vector3.ZERO)

func _strip(size: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	add_child(m)
	return m

func _seg_z(k: int) -> float:
	return start_z - (k + .5) * SEG

func _reach(k: int) -> float:
	return START + k * PACE

func _process(delta: float) -> void:
	_age += delta
	var tick := _age * 60.0
	while _sample < mini(floori(tick), int(END)):
		_sample += 1
		_cue(_sample)
	var keep := 1.0 - smoothstep(EXPIRE_AT, EXPIRE_AT + SINK, tick)
	var scar := 1.0 - smoothstep(EXPIRE_AT + SINK, END, tick)
	_band_mat.albedo_color.a = lerpf(.3, .55, keep) * scar
	_crack_mat.albedo_color.a = .8 * scar
	for k in N:
		_band[k].visible = tick >= _reach(k)
		_band[k].position = Vector3(_tier_x(2) - .1, .01, _seg_z(k))
		for t in 4:
			_update_tier(k, t, tick, keep)
	for i in _cracks.size():
		var tc := clampf((tick - _reach(N - 1) - 4) / 10.0, 0, 1)
		var c := _cracks[i]
		c.visible = tc > 0
		c.scale = Vector3(1, 1, tc)
		c.position = Vector3(_tier_x(2) - .1 + (i - 1) * .35, .016, _seg_z(N - 1) - SEG * .5 - .35 * tc)
	_update_chips(tick)
	if auto_free and tick > END + 2:
		queue_free()

func _update_tier(k: int, t: int, tick: float, keep: float) -> void:
	var m: MeshInstance3D = _tier[k][t]
	var h: float = _h[k][t]
	var q: Dictionary = _p[k][t]
	var age: float = (tick - _reach(k) - t * TIER_LAG - q["delay"]) / q["rise"]
	m.visible = age > 0 and keep > .01 and not q["skip"]
	var a := clampf(age, 0, 1)
	var c := 1.4
	var e := 1.0 + (c + 1.0) * pow(a - 1.0, 3) + c * pow(a - 1.0, 2) # small overshoot, then drops in
	var top := h * e
	var full := h + .3
	var sink := (1.0 - keep) * (full + .05)
	m.position = Vector3(_tier_x(t), top - full * .5 - sink, _seg_z(k) + SLIP * t) + q["off"]
	m.rotation = q["tilt"]

func _cue(tick: int) -> void:
	if tick == int(START):
		_burst(Vector3(_tier_x(1), .05, start_z - .2), .55, Vector3(0, 1, 0))
	for k in N:
		if tick == int(_reach(k)):
			section_risen.emit(k, _seg_z(k))
		if tick == int(_reach(k) + 4):
			if k % 3 == 0:
				_burst(Vector3(_tier_x(2), .05, _seg_z(k)), .45, Vector3(0, 1, 0))
			var i := k % _chips.size()
			var c := _chips[i]
			c.position = Vector3(_tier_x(k % 4), _h[k][k % 4] + .1, _seg_z(k))
			_vel[i] = Vector3(randf_range(-.6, .6), 1.5, randf_range(-.4, .2))
			c.visible = true
	if tick == int(_reach(N - 1) + 8):
		propagated.emit()
	if tick == int(EXPIRE_AT):
		expired.emit()
		_burst(Vector3(_tier_x(2), .08, start_z - N * SEG * .5), .7, Vector3(0, 1, 0))

func _update_chips(tick: float) -> void:
	var dt := 1.0 / 60.0
	for i in _chips.size():
		var c := _chips[i]
		if not c.visible: continue
		_vel[i].y -= 8.0 * dt
		c.position += _vel[i] * dt
		if c.position.y < .05:
			c.position.y = .05
			_vel[i] = Vector3.ZERO
		if _vel[i] == Vector3.ZERO:
			c.scale = Vector3.ONE * (1.0 - smoothstep(EXPIRE_AT, END, tick))

func _burst(at: Vector3, size: float, dir := Vector3.ZERO) -> void:
	for layer in ["Dust", "Gravel"]:
		var e := _parts.get_node(layer).duplicate() as CPUParticles3D
		e.position = at
		e.scale = Vector3.ONE * size
		if dir != Vector3.ZERO:
			e.direction = dir.normalized()
			e.spread = 40.0
			e.initial_velocity_max *= .7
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
		moved.append((v + Vector3(h - .5, fposmod(h * 7.3, 1.0) - .5, fposmod(h * 3.7, 1.0) - .5) * .1) * size)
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
