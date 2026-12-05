extends Node3D
## EH01 Monument Drive presentation (artifact `earth-15-monument-drive`), in the approved Earth stone look
## (the faceted block builder of Earth 07–11 and the Earth 05 dust and gravel).
## Drive it from authoritative state:
##   cast(spawn, aim)        heavy starts: ground tension, then the monument rises on the spawn point
##   travel(pos)             each tick while the core's `monument` field moves (after launch)
##   crush(target_pos)       the monument hit a body (once per body)
##   settled(pos)            the field settled into `monument_wall`
##   expired()               the wall ended (lifetime, or a newer cast)
##   advance(ticks)          every rendered frame
## Ground positions are (x, z) in units, 1 unit = 40 px. The broad face is perpendicular to the aim.

const PARTS = preload("res://vfx/earth/parts/boulder_parts.tscn")

@export var width := 180.0 / 40.0       ## monument line length (broad face)
@export var thickness := 70.0 / 40.0    ## monument line width (along travel)
@export var height := 3.6               ## visual only
@export var raise_ticks := 12.0         ## = earth_strike_heavy windup
@export var collapse_ticks := 22.0
@export var trail_fade_ticks := 90.0

# Strata, bottom to top: height share, width scale, thickness scale, x shift, z shift, tint.
const STRATA := [
	[0.34, 1.00, 1.00, 0.00, 0.00, Color(0.88, 0.86, 0.84)],
	[0.24, 0.98, 0.96, 0.06, -0.03, Color(0.98, 0.96, 0.92)],
	[0.24, 0.96, 0.93, -0.05, 0.02, Color(0.84, 0.83, 0.83)],
	[0.18, 0.92, 0.88, 0.04, -0.02, Color(0.96, 0.93, 0.88)],
]

enum { IDLE, RISING, TRAVEL, WALL, COLLAPSE }

var _state := IDLE
var _t := 0.0
var _parts: Node3D
var _mono: Node3D
var _layers: Array[MeshInstance3D] = []
var _layer_base: Array[Vector3] = []
var _crown: Array[MeshInstance3D] = []
var _scar_mat := StandardMaterial3D.new()
var _trail_mat := StandardMaterial3D.new()
var _scars: Array[MeshInstance3D] = []
var _trail: MeshInstance3D
var _launch := Vector3.ZERO
var _pos := Vector3.ZERO
var _prev := Vector3.ZERO
var _speed := 0.0
var _aim_basis := Basis.IDENTITY
var _trail_age := -1.0
var _dust_acc := 0.0
var _frac := 1.0  # ticks since the last travel() update, for smooth slow motion
var _rubble: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 15
	_parts = PARTS.instantiate()
	add_child(_parts)
	for m in [_scar_mat, _trail_mat]:
		m.albedo_color = Color("#26231f")
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mono = Node3D.new()
	_mono.visible = false
	add_child(_mono)
	var y := 0.0
	for i in STRATA.size():
		var s: Array = STRATA[i]
		var h: float = height * s[0]
		var m := _make_rock(150 + i, Vector3(width * s[1], h * 1.04, thickness * s[2]), 3, s[5])
		_mono.add_child(m)
		m.position = Vector3(s[3], y + h * 0.5, s[4])
		_layers.append(m)
		_layer_base.append(m.position)
		y += h
	# a broken crown on the top bed so the silhouette is not a box
	for k in 3:
		var c := _make_rock(170 + k, Vector3(_rng.randf_range(0.7, 1.2), _rng.randf_range(0.35, 0.6), thickness * 0.6), 2, Color(0.9, 0.88, 0.84))
		_mono.add_child(c)
		c.position = Vector3(-1.2 + k * 1.25 + _rng.randf_range(-0.2, 0.2), y + 0.12, _rng.randf_range(-0.15, 0.15))
		c.rotation.z = _rng.randf_range(-0.25, 0.25)
		_crown.append(c)
	_trail = _flat(Vector3(1, 0.006, 1), _trail_mat)


# --- authoritative events -------------------------------------------------

func cast(spawn: Vector2, aim: Vector2) -> void:
	_state = RISING
	_t = 0.0
	_pos = Vector3(spawn.x, 0, spawn.y)
	_prev = _pos
	_aim_basis = Basis(Vector3.UP, -aim.angle() - PI / 2)
	_mono.basis = _aim_basis
	_mono.position = _pos + Vector3(0, -height - 0.2, 0)
	_mono.visible = true
	for i in _layers.size():
		_layers[i].position = _layer_base[i]
		_layers[i].rotation = Vector3.ZERO
	# ground tension: fracture footprint and cracks at the raise point
	var band := _flat(Vector3(width * 1.05, 0.008, thickness * 1.15), _scar_mat)
	band.position = _pos + Vector3(0, 0.012, 0)
	band.basis = _aim_basis
	_scars.append(band)
	for k in 7:
		var c := _flat(Vector3(_rng.randf_range(0.6, 1.4), 0.01, 0.05), _scar_mat)
		c.position = _pos + _aim_basis * Vector3(_rng.randf_range(-width * 0.6, width * 0.6), 0.02, _rng.randf_range(-1.2, 1.2))
		c.basis = _aim_basis * Basis(Vector3.UP, _rng.randf_range(-0.7, 0.7))
		_scars.append(c)
	_burst(_pos + Vector3(0, 0.1, 0), 0.8, Vector3.UP)


func travel(pos: Vector2) -> void:
	if _state == RISING:
		_state = TRAVEL
		_launch = _pos
		_trail_age = 0.0
		# the surge breaks it free of the raise pit
		for k in 4:
			_burst(_pos + _aim_basis * Vector3(-width * 0.4 + k * width * 0.27, 0.1, thickness * 0.5), 1.1, _aim_basis * Vector3(0, 0.6, 1))
	_prev = _pos
	_pos = Vector3(pos.x, 0, pos.y)
	_frac = 0.0


func crush(target: Vector2) -> void:
	var p := Vector3(target.x, 0.5, target.y)
	var fwd := _aim_basis * Vector3(0, 0, -1)
	_burst(p, 0.9, fwd + Vector3.UP * 0.6)
	for k in 4:
		_spawn_rubble(p + Vector3(0, 0.2, 0), fwd * _rng.randf_range(0.04, 0.09) + Vector3(_rng.randf_range(-0.04, 0.04), _rng.randf_range(0.03, 0.07), _rng.randf_range(-0.04, 0.04)), _rng.randf_range(0.14, 0.26))


func settled(pos: Vector2) -> void:
	_pos = Vector3(pos.x, 0, pos.y)
	_state = WALL
	_t = 0.0
	# it grinds to rest and locks into the ground: a thump along the base
	for k in 5:
		_burst(_pos + _aim_basis * Vector3(-width * 0.45 + k * width * 0.225, 0.1, thickness * 0.55), 1.0, _aim_basis * Vector3(0, 0.5, 1))


func expired() -> void:
	if _state != WALL:
		return
	_state = COLLAPSE
	_t = 0.0
	for k in 5:
		_burst(_pos + _aim_basis * Vector3(-width * 0.45 + k * width * 0.225, 1.0, 0), 1.2, Vector3.UP)


# --- per frame ------------------------------------------------------------

func advance(dt: float) -> void:
	_t += dt
	match _state:
		RISING:
			# fast out, abrupt lock at full height (no overshoot)
			var k: float = clamp((_t - 2.0) / (raise_ticks - 2.0), 0.0, 1.0)
			var up := 1.0 - pow(1.0 - k, 5.0)
			_mono.position = _pos + Vector3(0, lerp(-height - 0.2, 0.0, up), 0)
			_mono.basis = _aim_basis * Basis(Vector3.RIGHT, 0.12 * (1.0 - up))
			if k > 0.0 and k < 1.0 and _rng.randf() < 0.5 * dt:
				_burst(_pos + _aim_basis * Vector3(_rng.randf_range(-width * 0.5, width * 0.5), 0.1, _rng.randf_range(-0.9, 0.9)), 0.7, Vector3.UP)
		TRAVEL:
			var step := _pos - _prev
			_speed = step.length()
			_frac += dt
			_mono.position = _prev.lerp(_pos, clamp(_frac, 0.0, 1.0))
			# leans back a touch at the surge, settles upright as it slows
			_mono.basis = _aim_basis * Basis(Vector3.RIGHT, -min(_speed * 0.25, 0.1))
			# ground-contact dust and kicked fragments, scaled by speed
			_dust_acc += dt * clamp(_speed / 0.3, 0.0, 1.0)
			while _dust_acc >= 2.0:
				_dust_acc -= 2.0
				var side: float = _rng.randf_range(-0.5, 0.5)
				var at := _mono.position + _aim_basis * Vector3(side * width, 0.1, thickness * 0.4)
				_burst(at, 0.9, _aim_basis * Vector3(side, 0.5, 0.6))
				_spawn_rubble(_mono.position + _aim_basis * Vector3(side * width, 0.15, -thickness * 0.6), _aim_basis * Vector3(side * 0.05, 0.0, -0.06) * (_speed / 0.4) + Vector3(0, 0.05, 0), _rng.randf_range(0.1, 0.2))
		WALL:
			_mono.position = _pos + Vector3(0, -0.06 * smoothstep(0.0, 6.0, _t), 0)
			var shudder: float = sin(_t * 2.4) * 0.015 * max(0.0, 1.0 - _t / 12.0)
			_mono.basis = _aim_basis * Basis(Vector3.FORWARD, shudder)
		COLLAPSE:
			# it fails along its bedding planes: strata slide off and sink
			var k: float = clamp(_t / collapse_ticks, 0.0, 1.0)
			for i in _layers.size():
				var side := 1.0 if i % 2 == 0 else -1.0
				var d: float = smoothstep(float(i) * 0.08, 1.0, k)
				_layers[i].position = _layer_base[i] + Vector3(side * 0.6 * d, -(_layer_base[i].y + 0.3) * d, side * 0.25 * d)
				_layers[i].rotation = Vector3(side * 0.35 * d, 0, side * 0.5 * d)
			for c in _crown:
				c.position.y -= 0.12 * dt * k
			if k >= 1.0 and _t > collapse_ticks + 1.0:
				_state = IDLE
				_mono.visible = false
				for j in 10:
					_spawn_rubble(_pos + _aim_basis * Vector3(_rng.randf_range(-width * 0.5, width * 0.5), 0.15, _rng.randf_range(-0.8, 0.8)), Vector3.ZERO, _rng.randf_range(0.18, 0.38), 60.0)
	_update_trail(dt)
	_update_rubble(dt)
	var scar_fade: float = 1.0
	if _trail_age >= 0.0:
		scar_fade = 1.0 - smoothstep(0.0, trail_fade_ticks, _trail_age)
	if _state == IDLE:
		scar_fade = 0.0
	_scar_mat.albedo_color.a = 0.8 * scar_fade


func _update_trail(dt: float) -> void:
	if _trail_age < 0.0:
		_trail.visible = false
		return
	if _state != TRAVEL:
		_trail_age += dt
	var a := _launch
	var b := _mono.position if _state == TRAVEL else _pos
	var len := a.distance_to(b)
	_trail.visible = len > 0.05
	_trail.position = (a + b) * 0.5 + Vector3(0, 0.01, 0)
	_trail.basis = _aim_basis * Basis.from_scale(Vector3(width * 0.95, 1, len))
	_trail_mat.albedo_color.a = 0.42 * (1.0 - smoothstep(0.0, trail_fade_ticks, _trail_age))


func _spawn_rubble(p: Vector3, v: Vector3, size: float, rest := 30.0) -> void:
	var m := _make_rock(200 + _rubble.size() % 40, Vector3.ONE * size, 1)
	add_child(m)
	m.position = p
	m.rotation = Vector3(_rng.randf() * TAU, _rng.randf() * TAU, 0)
	_rubble.append({"node": m, "v": v, "age": 0.0, "rest": rest})


func _update_rubble(dt: float) -> void:
	for r in _rubble.duplicate():
		r.age += dt
		var n: MeshInstance3D = r.node
		if n.position.y > 0.08:
			r.v.y -= 0.004 * dt
			n.position += r.v * dt
			n.rotation.x += 0.15 * dt
		else:
			n.position.y = 0.08
			r.v = Vector3.ZERO
		var fade: float = 1.0 - smoothstep(r.rest, r.rest + 25.0, r.age)
		n.scale = Vector3.ONE * fade
		if fade <= 0.0:
			n.queue_free()
			_rubble.erase(r)


func _flat(size: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


# Approved Earth dust and gravel (Earth 05 Boulder parts, CC0 1.0, SquigglyFish), as Earth 11 bursts them.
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


# Approved Earth faceted block (copied from Earth 11's builder): subdivided box with jittered vertices,
# flat shading, sandstone-to-slate tint. Added here: horizontal bedding lines for layered bedrock.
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
		var jit := Vector3(h - .5, fposmod(h * 7.3, 1.0) - .5, fposmod(h * 3.7, 1.0) - .5) * .22
		# big blocks keep the approved facet size instead of warping: jitter capped per axis
		moved.append(v * size + jit * size.min(Vector3.ONE * 0.7))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, idx.size(), 3):
		var a := moved[idx[t]]; var b := moved[idx[t + 1]]; var c := moved[idx[t + 2]]
		var n := (b - a).cross(c - a).normalized()
		var tone := clampf(n.y * .5 + .8 + (fposmod(sin(t * 12.9 + seed_id) * 999.0, 1.0) - .5) * .35, 0, 1)
		var cy := (a.y + b.y + c.y) / 3.0 / size.y
		var low := clampf((.1 - cy) * 1.5, 0, .5)
		# thin darker bedding lines across the face
		var bed := 0.18 * (1.0 - smoothstep(0.0, 0.06, abs(fposmod(cy * 3.0 + 0.5, 1.0) - 0.5)))
		var col := Color("#554f46").lerp(Color("#dcb882"), tone).darkened(low + bed)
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
	return mi
