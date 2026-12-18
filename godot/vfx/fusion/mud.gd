extends "res://vfx/fusion/fusion_effect.gd"
## Fusion 03 · Mud Trench (lab, pending) on the game's `mud_trench`: an Earth Fault's line touched by
## something wet is transformed into a trench of mud (280 × 44 px, 360 ticks) that mires whoever is in
## it. Ported from lab/spikes/fusion-03-mud-trench/mud_fx.gd (branch claude/brave-einstein-dm88aq) with
## its staging cut: the caster, the tide crest and its spray, the enemies and the mud at their feet, the
## cameras and the full-frame post. The game draws the fault and the wake until they fuse.
## Frame: the node sits on the record, +X along the trench, metres of 64 px. Clip tick t = FUSE + the
## field's age; the fusion is at FUSE = 0.
##   At the fusion: a gulp and a muddy splash, a heap of mud welling up; the water soaks along the cracks
##   both ways and behind it the ground splits open into thick mud, gushing up along the crack, the slabs
##   tipping and sinking into it, clods heaped on the banks. Water first: the puddle drains into the crack.
##   For the trench's life: slow glossy mud, standing water, gloopy bubbles that swell and burst, wet banks.
##   Its last 90 ticks: it dries to cracked clay; then it fades.

const ROCK := preload("res://vfx/earth/parts/earth_rock.gdshader")
const PUFF := preload("res://vfx/earth/parts/puff.gdshader")
const MUD := preload("res://vfx/fusion/mud.gdshader")
const WATER := preload("res://vfx/water/water.gdshader")
const FLOOR := preload("res://vfx/fusion/trench_floor.gdshader")
const GROUND := preload("res://vfx/water/layers.gd").GROUND
const WAKE_R := 40.0 / PX # the wake, 0.625 m
const FAULT_RUN := 14.0 # ticks the cracks take to run
const SPREAD := 24.0 # ticks the soak takes to run to the far end
const OPEN_LAG := 8.0 # ticks the channel opens behind the soak
const LIFE := 360.0 # the trench's lifetime (pack)
const DRY := 90.0 # ticks of drying at the end of its life
const QUENCH := 40.0 # ticks a trench consumed early takes to dry
const FADE := 30.0
const FUSE := 0.0 # the fusion
const FAULT := -30.0 # the fault ruptured before: its slabs and cracks are already up when it fuses
const G := 9.8
const ROCK_R := 0.15
const LIGHT := Color(0.74, 0.58, 0.41)
const MIDTONE := Color(0.47, 0.34, 0.24)
const DARK := Color(0.24, 0.17, 0.12)
const SHAKE_FUSION := 0.4

var ROUND := false
var WATER_FIRST := false
var LENGTH := 280.0 / PX
var X0 := -LENGTH * 0.5 # the trench's near end
var X1 := LENGTH * 0.5
var HALF := 44.0 / PX * 0.5 # the trench's half width
var CENTRE := Vector3.ZERO # the round pool's middle
var POOL_R := 1.0
var CONTACT := 0.0 # x of the touch
var WAKE_ON := FUSE # the wake lies there (water first: long before)
var DRY_AT := LIFE - DRY # drying starts
var END_MUD := LIFE
var now := 0.0

var _blocks: Array[Dictionary] = []
var _clods: Array[Dictionary] = []
var _gush: Array[Dictionary] = []
var _slabs := MultiMesh.new()
var _wet_slabs := MultiMesh.new() # the slabs once the mud has them: wet and dark
var _mud := MultiMesh.new()
var _beads := MultiMesh.new()
var _puffs := MultiMesh.new()
var _rock_skin := ShaderMaterial.new()
var _floor := ShaderMaterial.new()
var _plane := PlaneMesh.new()
var _n := {"mud": 0, "bead": 0, "dust": 0}


func _init() -> void:
	_floor.shader = FLOOR
	_floor.render_priority = -3
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = _plane
	floor_node.material_override = _floor
	floor_node.position.y = 0.008
	floor_node.layers = GROUND
	floor_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_node)
	_rock_skin.shader = ROCK
	for pair: Array in [["light", LIGHT], ["mid", MIDTONE], ["dark", DARK], ["glow", Color(1.0, 0.5, 0.14, 1.0)],
			["glow_until", 1.0], ["spin", 0.0], ["shrink_from", 1.0], ["shrink_to", 1.0], ["lumpy", 0.4], ["upright", true],
			["stretch", Vector3.ONE]]:
		_rock_skin.set_shader_parameter(pair[0], pair[1])
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = ROCK_R
	rock_mesh.height = ROCK_R * 2.0
	rock_mesh.radial_segments = 6
	rock_mesh.rings = 3
	_pool(_slabs, rock_mesh, _rock_skin, 24)
	var wet_skin: ShaderMaterial = _rock_skin.duplicate()
	for pair: Array in [["light", Color(0.42, 0.31, 0.21)], ["mid", Color(0.27, 0.18, 0.12)], ["dark", Color(0.12, 0.08, 0.055)]]:
		wet_skin.set_shader_parameter(pair[0], pair[1])
	_pool(_wet_slabs, rock_mesh, wet_skin, 24)
	var mud := ShaderMaterial.new()
	mud.shader = MUD
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 12
	ball.rings = 6
	_pool(_mud, ball, mud, 420)
	var drop_skin := ShaderMaterial.new()
	drop_skin.shader = WATER
	drop_skin.set_shader_parameter("churn", 0.0)
	_pool(_beads, _bead(), drop_skin, 120)
	var dust := ShaderMaterial.new()
	dust.shader = PUFF
	dust.render_priority = -1
	dust.set_shader_parameter("light", Color(0.6, 0.48, 0.36))
	dust.set_shader_parameter("dark", Color(0.33, 0.24, 0.17))
	dust.set_shader_parameter("opacity", 0.8)
	_pool(_puffs, QuadMesh.new(), dust, 40)
	_floor.set_shader_parameter("tide_track", 0.0)


func _pool(mm: MultiMesh, mesh: Mesh, material: Material, count: int) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.instance_count = count
	mm.visible_instance_count = 0
	mm.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	node.custom_aabb = AABB(Vector3(-6, -2, -6), Vector3(12, 10, 12))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## A water drop: a unit sphere tinted for the Water 08 skin (white on top, aqua).
func _bead() -> ArrayMesh:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for la in range(7):
		var th := PI * la / 6.0
		for lo in range(11):
			var ph := TAU * lo / 10.0
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			v.append(d)
			c.append(Color(0.3 + 0.5 * smoothstep(0.3, 1.0, d.y), 0.85, 1.0, 1.0))
			uv.append(Vector2(la / 6.0, lo / 10.0))
	for r in range(6):
		for k in range(10):
			var a := r * 11 + k
			idx.append_array([a, a + 11, a + 1, a + 1, a + 11, a + 12])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func begin(at: Vector2, angle: float, line: bool, extent: float, width: float, contact: Vector2,
		other_first: bool, _before: float, age: float) -> void:
	ROUND = not line
	WATER_FIRST = other_first
	WAKE_ON = FUSE - 60.0 if WATER_FIRST else FUSE
	transform = Transform3D(Basis(Vector3.UP, -angle), Vector3(at.x, 0.0, at.y) / PX)
	if ROUND:
		POOL_R = extent / PX
		LENGTH = POOL_R * 2.0
	else:
		LENGTH = extent * 2.0 / PX
		HALF = width * 0.5 / PX
	X0 = -LENGTH * 0.5
	X1 = LENGTH * 0.5
	CONTACT = clampf((contact - at).dot(Vector2.from_angle(angle)) / PX, X0, X1)
	_plane.size = Vector2(LENGTH + 4.0, maxf(6.0, LENGTH + 4.0) if ROUND else 6.0)
	for pair: Array in [["seam_a", X0], ["seam_b", X1], ["half_width", HALF], ["touch_x", CONTACT],
			["round_mode", 1.0 if ROUND else 0.0], ["centre", Vector2(CENTRE.x, CENTRE.z)], ["pool_r", POOL_R],
			["wake_at", Vector2(contact_point().x, contact_point().z)], ["wake_r", WAKE_R]]:
		_floor.set_shader_parameter(pair[0], pair[1])
	_plan_blocks()
	_plan_mud()
	if age < 10.0:
		shake += SHAKE_FUSION
	follow(at, age)


func follow(_at: Vector2, age: float) -> void:
	sample(FUSE + age)


## Its record is gone: one that ran out has been drying; one consumed early dries now.
func end(age: float) -> void:
	super(age)
	var t := FUSE + age
	if t < END_MUD - 1.0:
		DRY_AT = t
		END_MUD = t + QUENCH


func finished() -> bool:
	return ended >= 0.0 and now >= END_MUD + FADE


## Where the water touched the fault, on the ground.
func contact_point() -> Vector3:
	return CENTRE if ROUND else Vector3(CONTACT, 0.0, seam_z(CONTACT))


## How far p is from the touch, the way the water runs: along the line, or out from the pool's middle.
func _d(p: Vector3) -> float:
	return Vector2(p.x - CENTRE.x, p.z - CENTRE.z).length() if ROUND else absf(p.x - CONTACT)


static func _h(x: float) -> float:
	var v := sin(x * 12.9898 + 4.1414) * 43758.5453
	return v - floorf(v)


# ---------------------------------------------------------------- the trench over time

## How fresh the mud is: 0 before the fusion, 1 from just after it to the end of its life.
func wetness(t: float) -> float:
	if t < FUSE:
		return 0.0
	return smoothstep(FUSE, FUSE + 10.0, t) * (1.0 - smoothstep(END_MUD, END_MUD + FADE, t))


## 0 wet, 1 dried out to cracked clay.
func dryness(t: float) -> float:
	return smoothstep(DRY_AT, END_MUD - 10.0, t)


func spread_m(t: float) -> float:
	return _far() * (1.0 - pow(1.0 - clampf((t - FUSE) / SPREAD, 0.0, 1.0), 2.0)) if t >= FUSE else 0.0


func _far() -> float:
	return POOL_R + 0.3 if ROUND else maxf(CONTACT - X0, X1 - CONTACT) + 0.4


func open_m(t: float) -> float:
	return spread_m(t - OPEN_LAG) if t >= FUSE + OPEN_LAG else 0.0


## When the channel opens at distance d from the touch (_d).
func opens_at(d: float) -> float:
	var k := clampf(d / _far(), 0.0, 1.0)
	return FUSE + OPEN_LAG + SPREAD * (1.0 - sqrt(1.0 - k))


func seam_z(x: float) -> float:
	return 0.0 if ROUND else 0.06 * sin(x * 2.3)


## The wake's puddle: 1 lying there; drained into the crack by the fusion.
func wake_amount(t: float) -> float:
	if t < WAKE_ON - 2.0:
		return 0.0
	return smoothstep(WAKE_ON - 2.0, WAKE_ON + 6.0, t) * (1.0 - smoothstep(FUSE + 6.0, FUSE + 20.0, t))


func drain(t: float) -> float:
	return smoothstep(FUSE - 2.0, FUSE + 16.0, t)


# ---------------------------------------------------------------- the fault's slabs, sinking into the mud

func _plan_blocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 503
	_blocks.clear()
	for i in range(20): # two staggered rows along the crack, or a ring heaved up round the stomp
		var at: Vector3
		var rise: float
		var axis: Vector3
		var side := 1.0 if i % 2 == 0 else -1.0
		if ROUND:
			var a := (i + rng.randf_range(-0.3, 0.3)) / 20.0 * TAU
			var r := POOL_R * (0.92 if i % 2 == 0 else 0.62) * rng.randf_range(0.9, 1.08)
			at = CENTRE + Vector3(cos(a) * r, 0.0, sin(a) * r)
			rise = FAULT + FAULT_RUN * 0.6 * (1.0 - r / POOL_R) + rng.randf_range(-1.5, 1.5) # the rim first, then inward
			axis = Vector3(-sin(a), 0.0, cos(a)) # tipped out like a crater rim
		else:
			var x := X0 + (i + 0.5) / 20.0 * LENGTH + rng.randf_range(-0.06, 0.06)
			at = Vector3(x, 0.0, seam_z(x) + side * rng.randf_range(0.05, 0.17))
			rise = FAULT + FAULT_RUN * (x - X0) / LENGTH + rng.randf_range(-2.0, 2.0)
			axis = Vector3(rng.randf() - 0.5, 0.0, rng.randf() - 0.5).normalized()
		_blocks.append({"at": at, "size": rng.randf_range(0.13, 0.19), "lift": rng.randf_range(0.04, 0.14),
				"tilt": rng.randf_range(0.2, 0.55), "axis": axis, "yaw": rng.randf() * TAU, "seed": rng.randf(),
				"rise": rise, "side": side, "sink": rng.randf_range(0.15, 0.4)})


func _draw_blocks(t: float) -> void:
	var count := 0
	var wet_count := 0
	for b in _blocks:
		var at: Vector3 = b["at"]
		var size: float = b["size"]
		var rise: float = b["rise"]
		if t < rise or t >= END_MUD + FADE:
			continue
		var k := clampf((t - rise) / 8.0, 0.0, 1.0)
		var up := 1.0 - pow(1.0 - k, 3.0) + 0.15 * sin(k * PI) # heaves with a small overshoot
		var tilt := float(b["tilt"]) * up
		var p := at
		p.y = float(b["lift"]) * up - size * 0.3
		var open_t := opens_at(_d(at))
		if t >= open_t:
			# tipped over into the mud and sinking slowly, swaying a little; it sticks there, half buried
			var s := clampf((t - open_t) / 70.0, 0.0, 1.0)
			var e := 1.0 - pow(1.0 - s, 2.0)
			tilt += 0.45 * e * float(b["side"])
			p.y = lerpf(p.y, -size * float(b["sink"]), e) + 0.01 * sin(t * 0.05 + float(b["seed"]) * 9.0) * (1.0 - dryness(t))
			if ROUND:
				var rel := (at - CENTRE) * lerpf(1.0, 0.85, e)
				p = CENTRE + rel.rotated(Vector3.UP, -0.12 * smoothstep(open_t, open_t + 300.0, t)) + Vector3(0.0, p.y, 0.0)
			else:
				p.z = lerpf(at.z, seam_z(at.x) + (at.z - seam_z(at.x)) * 0.6, e)
		if t > END_MUD:
			p.y -= size * 0.8 * smoothstep(END_MUD, END_MUD + FADE, t)
		var basis := Basis(Vector3.UP, float(b["yaw"])) * Basis(b["axis"], tilt)
		basis = basis.scaled_local(Vector3(1.5, 0.5, 1.1) * size / ROCK_R)
		if t >= open_t + 5.0:
			_wet_slabs.set_instance_transform(wet_count, Transform3D(basis, p))
			_wet_slabs.set_instance_custom_data(wet_count, Color(0.0, 1.0, float(b["seed"]), 1.0))
			wet_count += 1
		else:
			_slabs.set_instance_transform(count, Transform3D(basis, p))
			_slabs.set_instance_custom_data(count, Color(0.0, 1.0, float(b["seed"]), 1.0))
			count += 1
	_slabs.visible_instance_count = count
	_wet_slabs.visible_instance_count = wet_count


# ---------------------------------------------------------------- mud, water drops and dust

## The mud thrown up as the crack splits open (a gush at each point, in turn) and the clods it heaps on the banks.
func _plan_mud() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	_gush.clear()
	_clods.clear()
	for i in range(22):
		var p: Vector3
		if ROUND:
			var a := i * 2.39996 # a sunflower spiral over the pool
			p = CENTRE + Vector3(cos(a), 0.0, sin(a)) * POOL_R * 0.85 * sqrt((i + 0.5) / 22.0)
		else:
			var x := lerpf(X0 + 0.25, X1 - 0.25, (i + 0.5) / 22.0)
			p = Vector3(x, 0.0, seam_z(x))
		_gush.append({"at": p, "t": opens_at(_d(p)) + rng.randf_range(0.0, 3.0), "seed": rng.randf()})
	for i in range(16):
		var at: Vector3
		if ROUND:
			var a := rng.randf() * TAU
			at = CENTRE + Vector3(cos(a), 0.0, sin(a)) * POOL_R * rng.randf_range(0.92, 1.2)
		else:
			var x := X0 + 0.2 + rng.randf() * (LENGTH - 0.4)
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			at = Vector3(x, 0.0, seam_z(x) + side * HALF * rng.randf_range(0.9, 1.35))
		_clods.append({"at": at, "size": rng.randf_range(0.04, 0.085), "seed": rng.randf(), "t": opens_at(_d(at)) + rng.randf_range(4.0, 12.0)})


func _mud_at(p: Vector3, r: Vector3, wet: float, seed: float) -> void:
	if _n.mud >= _mud.instance_count or r.x < 0.003:
		return
	_mud.set_instance_transform(_n.mud, Transform3D(Basis().scaled(r), p))
	_mud.set_instance_custom_data(_n.mud, Color(wet, seed, 0.0, 0.0))
	_n.mud += 1


## A blob of mud in flight, stretched along its velocity.
func _fling(p: Vector3, vel: Vector3, r: float, wet: float, seed: float) -> void:
	if _n.mud >= _mud.instance_count:
		return
	var speed := vel.length()
	var xf := Transform3D(Basis().scaled(Vector3.ONE * r), p)
	if speed > 0.01:
		var y := vel / speed
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		var stretch := 1.0 + minf(speed * 0.15, 1.0)
		xf = Transform3D(Basis(x * r / sqrt(stretch), y * r * stretch, z * r / sqrt(stretch)), p)
	_mud.set_instance_transform(_n.mud, xf)
	_mud.set_instance_custom_data(_n.mud, Color(wet, seed, 0.0, 0.0))
	_n.mud += 1


func _bead_at(p: Vector3, vel: Vector3, size: float) -> void:
	if _n.bead >= _beads.instance_count:
		return
	var speed := vel.length()
	var xf := Transform3D(Basis().scaled(Vector3.ONE * size), p)
	if speed > 0.01:
		var y := vel / speed
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		var stretch := 1.0 + minf(speed * 0.18, 1.6)
		xf = Transform3D(Basis(x * size / sqrt(stretch), y * size * stretch, z * size / sqrt(stretch)), p)
	_beads.set_instance_transform(_n.bead, xf)
	_n.bead += 1


func _puff_at(p: Vector3, size: float, age: float, seed: float) -> void:
	if _n.dust >= _puffs.instance_count or age < 0.0 or age >= 1.0:
		return
	_puffs.set_instance_transform(_n.dust, Transform3D(Basis().scaled(Vector3.ONE * size), p))
	_puffs.set_instance_custom_data(_n.dust, Color(seed, age, 0.0, 1.0))
	_n.dust += 1


## A splash of mud thrown out round p from tick t0: count blobs, up to reach metres out and height up. wet: 1 thick
## mud, 0 muddy water.
func _splash(at: Vector3, t0: float, t: float, count: int, reach: float, height: float, size: float, wet: float, key: float) -> void:
	var a := (t - t0) / 60.0
	if a < 0.0 or a > 1.2:
		return
	for j in range(count):
		var dir := _h(j * 1.7 + key) * TAU
		var out := lerpf(0.4, 1.0, _h(j * 3.1 + key)) * reach
		var up := lerpf(0.5, 1.0, _h(j * 2.3 + key)) * height
		var v := Vector3(cos(dir) * out, up, sin(dir) * out)
		var p := at + Vector3(0.0, 0.04, 0.0) + v * a - Vector3.UP * 0.5 * G * a * a
		if p.y > 0.0:
			_fling(p, v - Vector3.UP * G * a, size * lerpf(0.6, 1.2, _h(j * 4.1 + key)), wet, _h(j + key))
		elif p.y > -0.4:
			# landed: a flattened splat that settles into the ground
			var land := Vector3(p.x, 0.012, p.z)
			var s := size * lerpf(0.6, 1.2, _h(j * 4.1 + key)) * (1.0 - smoothstep(0.0, 0.4, -p.y))
			_mud_at(land, Vector3(s * 1.5, s * 0.3, s * 1.5), wet, _h(j + key))


## A point on the open mud picked by hash key k, or Vector3.INF where it is not open there.
func _channel_point(k: float, t: float, spread_z := 0.8) -> Vector3:
	var p: Vector3
	if ROUND:
		var a := _h(k) * TAU
		p = CENTRE + Vector3(cos(a), 0.0, sin(a)) * sqrt(_h(k * 1.7 + 3.0)) * POOL_R * 0.9 * spread_z
	else:
		var x := lerpf(X0 + 0.3, X1 - 0.3, _h(k))
		p = Vector3(x, 0.0, seam_z(x) + (_h(k * 1.7 + 3.0) - 0.5) * 2.0 * HALF * spread_z)
	if t < opens_at(_d(p)) + 8.0:
		return Vector3.INF
	return p


## The mud splitting open: at each point along the crack in turn, a gush of mud welling up and slopping over; the clods
## it heaps on the banks.
func _sample_gush(t: float) -> void:
	for g in _gush:
		var t0: float = g["t"]
		var a := t - t0
		if a < 0.0 or a > 70.0:
			continue
		var at: Vector3 = g["at"]
		var seed: float = g["seed"]
		# a swelling mound that slumps back
		var k := a / 70.0
		var h := 0.09 * sin(PI * minf(a / 26.0, 1.0)) * (1.0 - k)
		if h > 0.005:
			_mud_at(at + Vector3(0.0, h * 0.1, 0.0), Vector3(0.26, h, 0.22) * (1.2 if ROUND else 1.0), 1.0, seed)
		_splash(at, t0 + 3.0, t, 3, 0.8, 2.2, 0.035, 1.0, seed * 50.0)
	var dry := dryness(t)
	for c in _clods:
		var t0: float = c["t"]
		if t < t0 or t >= END_MUD + FADE:
			continue
		var at: Vector3 = c["at"]
		var size: float = c["size"]
		var k := clampf((t - t0) / 6.0, 0.0, 1.0)
		var s := size * (k + 0.2 * sin(PI * k)) * (1.0 - smoothstep(END_MUD, END_MUD + FADE, t))
		_mud_at(at + Vector3(0.0, s * 0.05, 0.0), Vector3(s * 1.7, s * 0.4, s * 1.4), 1.0 - 0.85 * dry, float(c["seed"]))


## Bubbles: gloopy domes of mud that swell slowly out of the trench and burst with a slop of spatter.
func _bubbles(t: float) -> void:
	var wet := wetness(t) * (1.0 - dryness(t))
	if wet < 0.2:
		return
	for slot in range(12):
		var cycle := 70.0 + 40.0 * _h(slot * 3.7)
		var local := t - FUSE - 40.0 + _h(slot * 9.1) * cycle
		if local < 0.0:
			continue
		var n := floorf(local / cycle)
		var u := fmod(local, cycle) / cycle
		var key := slot * 31.0 + n * 7.13
		var at := _channel_point(key, t, 0.6)
		if at == Vector3.INF:
			continue
		var r := lerpf(0.06, 0.13, _h(key + 1.0)) * wet
		var swell := 0.82
		if u < swell:
			var k := u / swell
			var rr := r * (0.3 + 0.7 * k * k)
			_mud_at(at + Vector3(0.0, rr * (-0.45 + 0.5 * k), 0.0), Vector3(rr, rr * (0.7 + 0.25 * k), rr), 1.0, _h(key))
		else:
			_splash(at, t - (u - swell) * cycle, t, 4, 0.45, 1.3 + 5.0 * r, 0.024, 1.0, key)


## The fusion: the water gulped down into the crack, a muddy splash thrown up round the touch, a heap of mud welling.
func _sample_fusion(t: float) -> void:
	var at := contact_point()
	# water first: the puddle's rim pouring in toward the crack, in drops
	if WATER_FIRST and t >= FUSE - 14.0 and t < FUSE + 16.0:
		for j in range(10):
			var u := fmod((t - FAULT) / 14.0 + _h(j * 1.9), 1.0)
			var a := _h(j * 2.9) * TAU
			var from := at + Vector3(cos(a), 0.0, sin(a)) * WAKE_R * 0.9
			var to := Vector3(from.x, 0.0, seam_z(from.x)) if not ROUND else at
			_bead_at(from.lerp(to, u) + Vector3(0.0, 0.02 + 0.05 * sin(PI * u), 0.0), (to - from) * 2.0, 0.022)
	_splash(at, FUSE, t, 22, 1.3, 3.0, 0.04, 0.0, 3.0) # muddy water
	_splash(at, FUSE + 2.0, t, 14, 0.9, 2.2, 0.05, 1.0, 9.0) # thick mud
	var a := t - FUSE
	if a >= 0.0 and a < 50.0:
		var h := 0.24 * sin(PI * minf(a / 18.0, 1.0)) * (1.0 - a / 50.0)
		_mud_at(at + Vector3(0.0, h * 0.25, 0.0), Vector3(0.32, maxf(h, 0.0), 0.32), 1.0, 0.4)


## The fault's rupture dust, still settling (the game drew the rupture; its effect ends at the fusion).
func _sample_dust(t: float) -> void:
	for j in range(16):
		var p: Vector3
		var born: float
		if ROUND:
			if j % 2 == 1:
				continue # half as many round the ring
			var a := j * TAU / 16.0
			p = CENTRE + Vector3(cos(a), 0.0, sin(a)) * POOL_R * 1.05
			born = FAULT + _h(j * 1.3) * 3.0
		else:
			var x := X0 + (j + 0.5) / 16.0 * LENGTH
			p = Vector3(x, 0.0, seam_z(x) + (0.25 if j % 2 == 0 else -0.25))
			born = FAULT + FAULT_RUN * (x - X0) / LENGTH
		if WATER_FIRST and _d(p) < WAKE_R + 0.2:
			continue # no dust out of the puddle
		var age := (t - born) / 50.0
		_puff_at(p + Vector3(0.0, 0.18 + 0.25 * age, 0.0), lerpf(0.35, 0.6, _h(j)), age, _h(j * 3.0))


func _draw_floor(t: float) -> void:
	_floor.set_shader_parameter("fault", smoothstep(FAULT, FAULT + 10.0, t))
	_floor.set_shader_parameter("crack", clampf((t - FAULT) / FAULT_RUN, 0.0, 1.0))
	_floor.set_shader_parameter("spread", spread_m(t))
	_floor.set_shader_parameter("open", open_m(t))
	_floor.set_shader_parameter("fade", 1.0 - smoothstep(END_MUD, END_MUD + FADE, t))
	_floor.set_shader_parameter("wetness", wetness(t))
	_floor.set_shader_parameter("dry", dryness(t))
	_floor.set_shader_parameter("splat", smoothstep(FUSE + 6.0, FUSE + 40.0, t))
	_floor.set_shader_parameter("wake", wake_amount(t))
	_floor.set_shader_parameter("drain", drain(t))
	_floor.set_shader_parameter("clock", t / 60.0)


func sample(t: float) -> void:
	now = t
	for key in _n:
		_n[key] = 0
	_draw_floor(t)
	_draw_blocks(t)
	if t < END_MUD + FADE:
		_sample_fusion(t)
		_sample_gush(t)
		_bubbles(t)
		_sample_dust(t)
	_mud.visible_instance_count = _n.mud
	_beads.visible_instance_count = _n.bead
	_puffs.visible_instance_count = _n.dust
