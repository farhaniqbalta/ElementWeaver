extends Node3D
## ED01 Seismic Leap presentation (artifact `earth-16-seismic-leap`), in the approved Earth stone look
## (the faceted block builder of Earth 07–11 and the Earth 05 dust and gravel).
## Drive it from authoritative state:
##   leap_start(pos, dir)   dodge tick 0: cracks under the foot, an angled launch pillar (cosmetic)
##   rider(pos, k)          every leap tick: ground position, k = 0..1 through the lunge (drives the shadow)
##   land(pos, radius)      the landing hit's first active tick: radial shockwave matching the hit radius
##   advance(ticks)         every rendered frame
## lift(k) gives the visual height for the caster; gameplay stays on the ground plane.
## Ground positions are (x, z) in units, 1 unit = 40 px.

const PARTS = preload("res://vfx/earth/parts/boulder_parts.tscn")

@export var leap_height := 1.25         ## visual peak height
@export var pillar_size := Vector3(0.42, 1.45, 0.42)
@export var pillar_tilt := 0.45         ## radians, leaning along the leap
@export var shard_count := 16
@export var crack_count := 9
@export var fade_ticks := 50.0          ## fractures settle; no persistent field

var _parts: Node3D
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _scar_mat := StandardMaterial3D.new()
var _shadow_mat := StandardMaterial3D.new()
var _shadow: MeshInstance3D
var _pillar: Dictionary = {}
var _rings: Array[Dictionary] = []
var _rubble: Array[Dictionary] = []


static func lift(k: float) -> float:
	# quick rise off the pillar, a little hang, then a heavy drop into the landing
	return 4.0 * k * (1.0 - k) * (1.0 - 0.25 * k)


func _ready() -> void:
	_rng.seed = 16
	_parts = PARTS.instantiate()
	add_child(_parts)
	_scar_mat.albedo_color = Color("#26231f")
	_scar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_scar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_mat.albedo_color = Color(0, 0, 0, 0.0)
	_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.32
	disc.bottom_radius = 0.32
	disc.height = 0.004
	_shadow.mesh = disc
	_shadow.material_override = _shadow_mat
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)


# --- authoritative events -------------------------------------------------

func leap_start(pos: Vector2, dir: Vector2) -> void:
	var p := Vector3(pos.x, 0, pos.y)
	var d := Vector3(dir.x, 0, dir.y).normalized()
	# the planted foot cracks the ground
	var cracks: Array[MeshInstance3D] = []
	for k in 5:
		var c := _flat(Vector3(_rng.randf_range(0.35, 0.7), 0.01, 0.04))
		c.position = p + Vector3(0, 0.02, 0)
		c.rotation.y = _rng.randf() * TAU
		c.position += c.basis * Vector3(0.2, 0, 0)
		cracks.append(c)
	# angled pillar bursts from beneath the supporting foot, leaning along the leap
	var m := _make_rock(300 + _rings.size(), pillar_size, 2, Color(0.9, 0.88, 0.84))
	add_child(m)
	var axis := d.cross(Vector3.UP).normalized()
	var basis := Basis(Vector3.UP, -Vector2(dir.x, dir.y).angle() - PI / 2)
	_pillar = {"node": m, "pos": p - d * 0.15, "tilt": Basis(axis, -pillar_tilt) * basis, "age": 0.0, "cracks": cracks, "dir": d}
	_burst(p + Vector3(0, 0.1, 0), 0.8, Vector3.UP + d * 0.3)


func rider(pos: Vector2, k: float) -> void:
	_shadow.position = Vector3(pos.x, 0.012, pos.y)
	var h := lift(k) * leap_height
	_shadow.scale = Vector3.ONE * (1.0 - 0.35 * h / leap_height)
	_shadow_mat.albedo_color.a = 0.5 * (1.0 - 0.4 * h / leap_height) if k < 1.0 else 0.0


func land(pos: Vector2, radius: float) -> void:
	_shadow_mat.albedo_color.a = 0.0
	var p := Vector3(pos.x, 0, pos.y)
	var ring := {"pos": p, "radius": radius, "age": 0.0, "shards": [], "cracks": []}
	# radial fractures out to the hit radius
	for i in crack_count:
		var a := TAU * i / crack_count + _rng.randf_range(-0.2, 0.2)
		var len := radius * _rng.randf_range(0.65, 1.0)
		var c := _flat(Vector3(len, 0.01, _rng.randf_range(0.05, 0.09)))
		c.rotation.y = -a
		c.position = p + Vector3(cos(a), 0, sin(a)) * len * 0.5 + Vector3(0, 0.02, 0)
		c.scale.x = 0.01
		ring.cracks.append({"node": c, "len": len, "a": a})
	var pit := _flat(Vector3(0.9, 0.01, 0.9))
	pit.position = p + Vector3(0, 0.015, 0)
	pit.rotation.y = _rng.randf() * TAU
	ring.cracks.append({"node": pit, "len": 0.0, "a": 0.0})
	# a ring of small upthrust stones runs out from the fist to the edge of the hit
	for i in shard_count:
		var a := TAU * i / shard_count + _rng.randf_range(-0.12, 0.12)
		var s := _make_rock(320 + i, Vector3(_rng.randf_range(0.16, 0.26), _rng.randf_range(0.3, 0.5), _rng.randf_range(0.16, 0.26)), 1)
		add_child(s)
		s.visible = false
		ring.shards.append({"node": s, "a": a, "r": radius * _rng.randf_range(0.82, 1.0), "tilt": _rng.randf_range(0.25, 0.6)})
	_rings.append(ring)
	_burst(p + Vector3(0, 0.1, 0), 1.2, Vector3.UP)
	for k in 6:
		var a := TAU * k / 6.0
		_burst(p + Vector3(cos(a), 0, sin(a)) * radius * 0.8 + Vector3(0, 0.1, 0), 0.8, Vector3(cos(a), 0.6, sin(a)))
	for k in 8:
		var a := _rng.randf() * TAU
		_spawn_rubble(p + Vector3(0, 0.15, 0), Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.03, 0.06) + Vector3(0, _rng.randf_range(0.04, 0.08), 0), _rng.randf_range(0.08, 0.15))


# --- per frame ------------------------------------------------------------

func advance(dt: float) -> void:
	_t += dt
	if not _pillar.is_empty():
		_pillar.age += dt
		var age: float = _pillar.age
		var n: MeshInstance3D = _pillar.node
		var h: float = pillar_size.y
		# shoots up in 3 ticks, propels, then crumbles and sinks
		var up := 1.0 - pow(1.0 - clamp(age / 3.0, 0.0, 1.0), 3.0)
		var crumble := smoothstep(8.0, 22.0, age)
		n.basis = _pillar.tilt
		n.position = _pillar.pos + n.basis * Vector3(0, lerp(-h * 0.5, h * 0.42, up) - crumble * h * 0.9, 0)
		n.scale = Vector3.ONE * (1.0 - 0.3 * crumble)
		if age >= 8.0 and age - dt < 8.0:
			var top: Vector3 = n.position + n.basis * Vector3(0, h * 0.45, 0)
			_burst(top, 0.8, Vector3.UP)
			for k in 5:
				_spawn_rubble(top - n.basis * Vector3(0, k * 0.25, 0), Vector3(_rng.randf_range(-0.03, 0.03), 0.02, _rng.randf_range(-0.03, 0.03)), _rng.randf_range(0.12, 0.22))
		var fade: float = 1.0 - smoothstep(10.0, 40.0, age)
		for c in _pillar.cracks:
			c.transparency = 1.0 - fade
		if age > 40.0:
			n.queue_free()
			for c in _pillar.cracks:
				c.queue_free()
			_pillar = {}
	for ring in _rings.duplicate():
		ring.age += dt
		var age: float = ring.age
		var out := 1.0 - pow(1.0 - clamp(age / 6.0, 0.0, 1.0), 2.0)
		var fade: float = 1.0 - smoothstep(fade_ticks * 0.5, fade_ticks, age)
		for c in ring.cracks:
			var n: MeshInstance3D = c.node
			if c.len > 0.0:
				n.scale.x = max(out, 0.01)
				n.position = ring.pos + Vector3(cos(c.a), 0, sin(c.a)) * c.len * 0.5 * out + Vector3(0, 0.02, 0)
			n.transparency = 1.0 - fade
		for s in ring.shards:
			var n: MeshInstance3D = s.node
			# each stone pops up as the wave reaches it, then drops back
			var reach: float = s.r / ring.radius * 6.0
			var life: float = (age - reach) / 14.0
			n.visible = life > 0.0 and life < 1.0
			var pop: float = sin(clamp(life, 0.0, 1.0) * PI)
			var dir := Vector3(cos(s.a), 0, sin(s.a))
			n.position = ring.pos + dir * s.r + Vector3(0, -0.2 + 0.4 * pop, 0)
			n.basis = Basis(dir.cross(Vector3.UP).normalized(), -s.tilt * pop)
		if age > fade_ticks:
			for c in ring.cracks:
				c.node.queue_free()
			for s in ring.shards:
				s.node.queue_free()
			_rings.erase(ring)
	_update_rubble(dt)


func _spawn_rubble(p: Vector3, v: Vector3, size: float) -> void:
	var m := _make_rock(360 + _rubble.size() % 30, Vector3.ONE * size, 1)
	add_child(m)
	m.position = p
	m.rotation = Vector3(_rng.randf() * TAU, _rng.randf() * TAU, 0)
	_rubble.append({"node": m, "v": v, "age": 0.0})


func _update_rubble(dt: float) -> void:
	for r in _rubble.duplicate():
		r.age += dt
		var n: MeshInstance3D = r.node
		if n.position.y > 0.06:
			r.v.y -= 0.004 * dt
			n.position += r.v * dt
			n.rotation.x += 0.2 * dt
		else:
			n.position.y = 0.06
		var fade: float = 1.0 - smoothstep(25.0, 45.0, r.age)
		n.scale = Vector3.ONE * fade
		if fade <= 0.0:
			n.queue_free()
			_rubble.erase(r)


func _flat(size: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = _scar_mat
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
# flat shading, sandstone-to-slate tint.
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
	return mi
