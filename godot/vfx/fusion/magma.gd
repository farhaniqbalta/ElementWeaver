extends "res://vfx/fusion/fusion_effect.gd"
## Fusion 01 · Magma Seam (lab, approved 2026-12-18) on the game's `magma_seam`: an Earth Fault's line
## touched by something hot is transformed into a seam of lava (280 × 44 px, 420 ticks); a Fire Vent
## bursts it (130 px). Ported from lab/spikes/fusion-01-magma-seam/magma_fx.gd (branch
## claude/brave-einstein-dm88aq) with its staging cut: the caster, the fireball, the vent's flight from
## the palms, the enemies, the cameras, the full-frame post and the lights (every material here is
## unshaded, so they lit nothing). The game draws the fault and the heat patch until they fuse.
## Frame: the effect's node sits on the record, +X along the seam, metres of 64 px. Clip tick
## t = IGNITE + the field's age; the fusion is at IGNITE = 0.
##   For the seam's life: lava flowing under drifting crust rafts, the fault's slabs tipping in as rafts,
##   dark banks, a hot glow, scorch, bubbles that pop and spatter, embers and smoke rising.
##   At the fusion: a flash and a burst of embers; the heat runs out from the touch and the ground splits
##   open behind it. Fire first: the heat patch's flames are sucked down into the crack.
##   A vent: a fountain of lava, flame tongues, embers, smoke and a shock ring at the seam's middle,
##   where the core's burst is; the seam, consumed, then cools quickly. Its end: crust closes, it fades.

const ROCK := preload("res://vfx/earth/parts/earth_rock.gdshader")
const PUFF := preload("res://vfx/earth/parts/puff.gdshader")
const EMBER := preload("res://vfx/fire/ember.gdshader")
const LAVA := preload("res://vfx/fusion/lava.gdshader")
const GLOW := preload("res://vfx/fusion/glow.gdshader")
const FLOOR := preload("res://vfx/fusion/seam_floor.gdshader")
const GROUND := preload("res://vfx/water/layers.gd").GROUND
const FAULT_RUN := 14.0 # ticks the cracks take to run
const SPREAD := 24.0 # ticks the heat takes to run to the far end
const OPEN_LAG := 8.0 # ticks the channel opens behind the heat
const LIFE := 420.0 # the seam's lifetime (pack)
const COOL := 90.0 # ticks of cooling at the end of its life
const QUENCH := 60.0 # ticks a consumed seam takes to cool
const FADE := 30.0
const VENT_AFTER := 120.0 # ticks the eruption plays
const VENT_R := 130.0 / PX # the vent's burst (pack), 2.03 m
const PATCH_R := 56.0 / PX # the heat patch, 0.875 m
const IGNITE := 0.0 # the fusion
const FAULT := -30.0 # the fault ruptured before: its slabs and cracks are already up when it fuses
const PATCH_ON := -60.0 # fire first: the heat patch was burning before
const G := 9.8
const ORANGE := Color(1.0, 0.5, 0.14)
const LIGHT := Color(0.74, 0.58, 0.41)
const MIDTONE := Color(0.47, 0.34, 0.24)
const DARK := Color(0.24, 0.17, 0.12)
const ROCK_R := 0.15
const SHAKE_FUSION := 0.5
const SHAKE_VENT := 0.8

var ROUND := false
var FIRE_FIRST := false
var LENGTH := 280.0 / PX
var X0 := -LENGTH * 0.5 # the seam's near end
var X1 := LENGTH * 0.5
var HALF := 44.0 / PX * 0.5 # the seam's half width
var CENTRE := Vector3.ZERO # the round pool's middle
var POOL_R := 1.0
var CONTACT := 0.0 # x of the touch
var COOL_AT := LIFE - COOL # cooling starts
var END_SEAM := LIFE
var VENT := INF # the vent's fire lands on the seam
var VENT_X := 0.0 # the core's burst is at the field's middle
var now := 0.0

var _blocks: Array[Dictionary] = []
var _rafts := MultiMesh.new() # the fault's slabs and the crust boulders on the banks
var _lava := MultiMesh.new()
var _embers := MultiMesh.new()
var _glows := MultiMesh.new()
var _puffs := MultiMesh.new()
var _smoke := MultiMesh.new()
var _rock_skin := ShaderMaterial.new()
var _dust_skin := ShaderMaterial.new()
var _floor := ShaderMaterial.new()
var _plane := PlaneMesh.new()
var _ring := ArrayMesh.new()
var _n := {"lava": 0, "ember": 0, "glow": 0, "dust": 0, "smoke": 0}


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
	for pair: Array in [["light", LIGHT], ["mid", MIDTONE], ["dark", DARK], ["glow", Color(ORANGE.r, ORANGE.g, ORANGE.b, 1.0)],
			["glow_until", 1.0], ["spin", 0.0], ["shrink_from", 1.0], ["shrink_to", 1.0], ["lumpy", 0.4], ["upright", true],
			["stretch", Vector3.ONE]]:
		_rock_skin.set_shader_parameter(pair[0], pair[1])
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = ROCK_R
	rock_mesh.height = ROCK_R * 2.0
	rock_mesh.radial_segments = 6
	rock_mesh.rings = 3
	_pool(_rafts, rock_mesh, _rock_skin, 64, false)
	var lava := ShaderMaterial.new()
	lava.shader = LAVA
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 12
	ball.rings = 6
	_pool(_lava, ball, lava, 260, false)
	var spark := ShaderMaterial.new()
	spark.shader = EMBER
	spark.render_priority = 2
	var quad := QuadMesh.new()
	_pool(_embers, quad, spark, 420, true)
	var halo := ShaderMaterial.new()
	halo.shader = GLOW
	halo.render_priority = 3
	_pool(_glows, quad, halo, 72, true)
	_dust_skin.shader = PUFF
	_dust_skin.render_priority = -1
	_dust_skin.set_shader_parameter("light", Color(0.6, 0.48, 0.36))
	_dust_skin.set_shader_parameter("dark", Color(0.33, 0.24, 0.17))
	_dust_skin.set_shader_parameter("opacity", 0.8)
	_pool(_puffs, quad, _dust_skin, 60, false)
	var smoke_skin := ShaderMaterial.new()
	smoke_skin.shader = PUFF
	smoke_skin.render_priority = -1
	smoke_skin.set_shader_parameter("light", Color(0.36, 0.33, 0.33))
	smoke_skin.set_shader_parameter("dark", Color(0.13, 0.11, 0.11))
	smoke_skin.set_shader_parameter("opacity", 0.42)
	_pool(_smoke, quad, smoke_skin, 90, false)
	var ring_paint := StandardMaterial3D.new()
	ring_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_paint.vertex_color_use_as_albedo = true
	ring_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring_paint.render_priority = 1
	var ring_node := MeshInstance3D.new()
	ring_node.mesh = _ring
	ring_node.material_override = ring_paint
	ring_node.custom_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 9, 12))
	add_child(ring_node)


func _pool(mm: MultiMesh, mesh: Mesh, material: Material, count: int, colors: bool) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = colors
	mm.instance_count = count
	mm.visible_instance_count = 0
	mm.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	node.custom_aabb = AABB(Vector3(-6, -2, -6), Vector3(12, 12, 12))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func begin(at: Vector2, angle: float, line: bool, extent: float, width: float, contact: Vector2,
		other_first: bool, _before: float, age: float) -> void:
	ROUND = not line
	FIRE_FIRST = other_first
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
	for pair: Array in [["seam_a", X0], ["seam_b", X1], ["half_width", HALF], ["ignite_x", CONTACT], ["vent_x", VENT_X],
			["round_mode", 1.0 if ROUND else 0.0], ["centre", Vector2(CENTRE.x, CENTRE.z)], ["pool_r", POOL_R],
			["patch_at", Vector2(contact_point().x, contact_point().z)], ["patch_r", PATCH_R]]:
		_floor.set_shader_parameter(pair[0], pair[1])
	_plan_blocks()
	if age < 10.0:
		shake += SHAKE_FUSION
	follow(at, age)


func follow(_at: Vector2, age: float) -> void:
	sample(IGNITE + age)


func vent(age: float) -> void:
	VENT = IGNITE + age
	shake += SHAKE_VENT


## Its record is gone: one that ran out has been cooling; one consumed early (the vent) quenches now.
func end(age: float) -> void:
	super(age)
	var t := IGNITE + age
	if t < END_SEAM - 1.0:
		COOL_AT = t
		END_SEAM = t + QUENCH


func finished() -> bool:
	return ended >= 0.0 and now >= END_SEAM + FADE and (VENT == INF or now >= VENT + VENT_AFTER)


## Where the hot thing touched the fault, on the ground.
func contact_point() -> Vector3:
	return CENTRE if ROUND else Vector3(CONTACT, 0.0, seam_z(CONTACT))


func vent_point() -> Vector3:
	return CENTRE if ROUND else Vector3(VENT_X, 0.0, seam_z(VENT_X))


## How far p is from the touch, the way the heat runs: along the line, or out from the pool's middle.
func _d(p: Vector3) -> float:
	return Vector2(p.x - CENTRE.x, p.z - CENTRE.z).length() if ROUND else absf(p.x - CONTACT)


static func _h(x: float) -> float:
	var v := sin(x * 12.9898 + 4.1414) * 43758.5453
	return v - floorf(v)


# ---------------------------------------------------------------- the seam over time

## How hot the lava is: 0 before the fusion, 1 molten, cooling to 0 at the end of its life.
func heat(t: float) -> float:
	if t < IGNITE:
		return 0.0
	return smoothstep(IGNITE, IGNITE + 10.0, t) * (1.0 - smoothstep(COOL_AT, END_SEAM, t))


func spread_m(t: float) -> float:
	return _far() * (1.0 - pow(1.0 - clampf((t - IGNITE) / SPREAD, 0.0, 1.0), 2.0)) if t >= IGNITE else 0.0


func _far() -> float:
	return POOL_R + 0.3 if ROUND else maxf(CONTACT - X0, X1 - CONTACT) + 0.4


func open_m(t: float) -> float:
	return spread_m(t - OPEN_LAG) if t >= IGNITE + OPEN_LAG else 0.0


## When the channel opens at distance d from the touch (_d).
func opens_at(d: float) -> float:
	var k := clampf(d / _far(), 0.0, 1.0)
	return IGNITE + OPEN_LAG + SPREAD * (1.0 - sqrt(1.0 - k))


func crust(t: float) -> float:
	return 0.22 + 0.78 * smoothstep(COOL_AT, END_SEAM - 10.0, t)


func seam_z(x: float) -> float:
	return 0.0 if ROUND else 0.06 * sin(x * 2.3)


# ---------------------------------------------------------------- the fault's slabs and the crust boulders

func _plan_blocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 501
	_blocks.clear()
	for i in range(20): # the fault's slabs: two staggered rows along the crack, or a ring heaved up round the stomp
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
		_blocks.append({"kind": 0, "at": at, "size": rng.randf_range(0.13, 0.19), "lift": rng.randf_range(0.04, 0.14),
				"tilt": rng.randf_range(0.2, 0.55), "axis": axis, "yaw": rng.randf() * TAU, "seed": rng.randf(),
				"rise": rise, "side": side})
	for i in range(22): # crust boulders heaped on the banks once the channel opens
		var at: Vector3
		if ROUND:
			var a := rng.randf() * TAU
			at = CENTRE + Vector3(cos(a), 0.0, sin(a)) * POOL_R * rng.randf_range(0.95, 1.25)
		else:
			var x := X0 + 0.2 + rng.randf() * (LENGTH - 0.4)
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			at = Vector3(x, 0.0, seam_z(x) + side * (HALF * rng.randf_range(0.85, 1.25)))
		_blocks.append({"kind": 1, "at": at, "size": rng.randf_range(0.05, 0.1), "seed": rng.randf(),
				"axis": Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5).normalized(), "yaw": rng.randf() * TAU})


func _draw_blocks(t: float) -> void:
	var count := 0
	var hot := heat(t)
	for b in _blocks:
		var at: Vector3 = b["at"]
		var size: float = b["size"]
		var basis: Basis
		var p := at
		var glow := 0.0
		var shown := true
		var open_t := opens_at(_d(at))
		if int(b["kind"]) == 0:
			var rise: float = b["rise"]
			if t < rise:
				continue
			var k := clampf((t - rise) / 8.0, 0.0, 1.0)
			var up := 1.0 - pow(1.0 - k, 3.0) + 0.15 * sin(k * PI) # heaves with a small overshoot
			var tilt := float(b["tilt"]) * up
			p.y = (float(b["lift"]) * up - size * 0.3)
			if t >= open_t:
				# tipped into the lava and sinking as a raft, bobbing, drifting with the flow
				var s := clampf((t - open_t) / 30.0, 0.0, 1.0)
				tilt += 0.35 * s * float(b["side"])
				p.y = lerpf(p.y, -size * 0.5 + 0.02 * sin(t * 0.08 + float(b["seed"]) * 9.0), smoothstep(0.0, 1.0, s))
				var drift := smoothstep(open_t, open_t + 300.0, t)
				if ROUND:
					var rel := (at - CENTRE) * lerpf(1.0, 0.8, s)
					p = CENTRE + rel.rotated(Vector3.UP, -0.5 * drift) + Vector3(0.0, p.y, 0.0) # swirling round the pool
				else:
					p.z = lerpf(at.z, seam_z(at.x) + (at.z - seam_z(at.x)) * 0.6, s)
					p.x += 0.12 * drift
				glow = hot
			elif t >= IGNITE and _d(at) < spread_m(t):
				glow = 0.6 * heat(t) # heat running along the crack under it
			if t > END_SEAM - 20.0:
				p.y -= size * 1.6 * smoothstep(END_SEAM - 20.0, END_SEAM + FADE, t)
				shown = t < END_SEAM + FADE
			basis = Basis(Vector3.UP, float(b["yaw"])) * Basis(b["axis"], tilt)
			basis = basis.scaled_local(Vector3(1.5, 0.5, 1.1) * size / ROCK_R)
		else:
			if t < open_t + 6.0 or t > END_SEAM + FADE:
				continue
			var k := clampf((t - open_t - 6.0) / 10.0, 0.0, 1.0)
			p.y = size * 0.2 - size * 1.2 * smoothstep(END_SEAM, END_SEAM + FADE, t)
			basis = (Basis(Vector3.UP, float(b["yaw"])) * Basis(b["axis"], 0.5)).scaled(Vector3.ONE * size * k / ROCK_R)
			glow = hot * 0.8
		if not shown:
			continue
		_rafts.set_instance_transform(count, Transform3D(basis, p))
		_rafts.set_instance_custom_data(count, Color(0.0, 1.0 - 0.5 * clampf(glow, 0.0, 0.999), float(b["seed"]), 1.0))
		count += 1
	_rafts.visible_instance_count = count


# ---------------------------------------------------------------- molten rock, embers, glows, dust and smoke

func _lava_at(p: Vector3, r: float, hot: float, seed: float) -> void:
	if _n.lava >= _lava.instance_count or r < 0.003:
		return
	_lava.set_instance_transform(_n.lava, Transform3D(Basis().scaled(Vector3.ONE * r), p))
	_lava.set_instance_custom_data(_n.lava, Color(hot, seed, 0.0, 0.0))
	_n.lava += 1


func _lava_blob(p: Vector3, r: Vector3, hot: float, seed: float) -> void:
	if _n.lava >= _lava.instance_count:
		return
	_lava.set_instance_transform(_n.lava, Transform3D(Basis().scaled(r), p))
	_lava.set_instance_custom_data(_n.lava, Color(hot, seed, 0.0, 0.0))
	_n.lava += 1


func _ember_at(p: Vector3, size: float, bright: float, hot: float) -> void:
	if _n.ember >= _embers.instance_count or bright <= 0.01:
		return
	_embers.set_instance_transform(_n.ember, Transform3D(Basis().scaled(Vector3.ONE * size), p))
	_embers.set_instance_color(_n.ember, Color(1, 1, 1, bright))
	_embers.set_instance_custom_data(_n.ember, Color(0.0, hot, 0.0, 0.0))
	_n.ember += 1


func _glow_at(p: Vector3, size: float, color: Color, strength: float) -> void:
	if _n.glow >= _glows.instance_count or strength <= 0.01:
		return
	_glows.set_instance_transform(_n.glow, Transform3D(Basis().scaled(Vector3.ONE * size), p))
	_glows.set_instance_color(_n.glow, Color(color.r, color.g, color.b, strength))
	_n.glow += 1


## A tall glow: a flame tongue.
func _flame_at(p: Vector3, width: float, height: float, color: Color, strength: float) -> void:
	if _n.glow >= _glows.instance_count or strength <= 0.01:
		return
	_glows.set_instance_transform(_n.glow, Transform3D(Basis().scaled(Vector3(width, height, width)), p))
	_glows.set_instance_color(_n.glow, Color(color.r, color.g, color.b, strength))
	_n.glow += 1


func _puff_at(mm: MultiMesh, key: String, p: Vector3, size: float, age: float, seed: float) -> void:
	if _n[key] >= mm.instance_count or age < 0.0 or age >= 1.0:
		return
	mm.set_instance_transform(_n[key], Transform3D(Basis().scaled(Vector3.ONE * size), p))
	mm.set_instance_custom_data(_n[key], Color(seed, age, 0.0, 1.0))
	_n[key] += 1


## A point on the open, molten channel picked by hash key k, or Vector3.INF where the channel is not open there.
func _channel_point(k: float, t: float, spread_z := 0.8) -> Vector3:
	var p: Vector3
	if ROUND:
		var a := _h(k) * TAU
		p = CENTRE + Vector3(cos(a), 0.0, sin(a)) * sqrt(_h(k * 1.7 + 3.0)) * POOL_R * 0.95 * spread_z
	else:
		var x := lerpf(X0 + 0.25, X1 - 0.25, _h(k))
		p = Vector3(x, 0.0, seam_z(x) + (_h(k * 1.7 + 3.0) - 0.5) * 2.0 * HALF * spread_z)
	if t < opens_at(_d(p)) + 4.0:
		return Vector3.INF
	return p


## A flash and a burst of embers at p from tick t0: the fusion.
func _burst(at: Vector3, t0: float, t: float, count: int, size: float) -> void:
	if t < t0 or t >= t0 + 50.0:
		return
	var a := (t - t0) / 60.0
	_glow_at(at + Vector3(0, 0.2, 0), 2.6 * size, ORANGE, 1.1 * exp(-a * 12.0))
	_glow_at(at + Vector3(0, 0.2, 0), 1.0 * size, Color(1.0, 0.9, 0.6), 1.2 * exp(-a * 18.0))
	for j in range(count):
		var dir := _h(j * 1.7 + t0) * TAU
		var up := lerpf(1.5, 4.0, _h(j * 2.3 + t0)) * size
		var out := lerpf(0.6, 2.2, _h(j * 3.1 + t0)) * size
		var p := at + Vector3(cos(dir) * out * a, 0.1 + up * a - 0.5 * G * a * a, sin(dir) * out * a)
		if p.y > 0.0:
			_ember_at(p, 0.06, 1.0 - a * 1.4, 1.0 - a)


func _bubbles(t: float) -> void:
	var hot := heat(t)
	if hot < 0.2:
		return
	for slot in range(16):
		var cycle := 46.0 + 30.0 * _h(slot * 3.7)
		var local := t - IGNITE - 20.0 + _h(slot * 9.1) * cycle
		if local < 0.0:
			continue
		var n := floorf(local / cycle)
		var u := fmod(local, cycle) / cycle
		var key := slot * 31.0 + n * 7.13
		var at := _channel_point(key, t, 0.6)
		if at == Vector3.INF:
			continue
		var r := lerpf(0.05, 0.12, _h(key + 1.0)) * hot
		var swell := 0.7
		if u < swell:
			# the bubble swells out of the lava, a dome
			var k := u / swell
			var rr := r * (0.3 + 0.7 * k)
			_lava_blob(at + Vector3(0.0, rr * (-0.35 + 0.45 * k), 0.0), Vector3(rr, rr * (0.8 + 0.2 * k), rr), hot * (0.8 + 0.2 * k), _h(key))
		else:
			# it pops: a flash, spatter thrown out in arcs, a few embers
			var a := (u - swell) * cycle / 60.0
			_glow_at(at + Vector3(0.0, 0.1, 0.0), 0.5, ORANGE, 0.9 * exp(-a * 14.0) * hot)
			for j in range(6):
				var dir := _h(key * 2.0 + j) * TAU
				var out := lerpf(0.4, 1.0, _h(key * 3.0 + j))
				var up := lerpf(1.6, 2.8, _h(key * 5.0 + j)) * (0.6 + r * 3.0)
				var p := at + Vector3(cos(dir) * out * a, r * 0.3 + up * a - 0.5 * G * a * a, sin(dir) * out * a)
				if p.y > 0.0:
					_lava_at(p, 0.022 + 0.012 * _h(key + j), hot * (1.0 - a * 1.5), _h(key + j * 0.3))
			for j in range(4):
				var p2 := at + Vector3((_h(key + j * 1.3) - 0.5) * 0.3, 0.1 + 1.6 * a, (_h(key + j * 2.1) - 0.5) * 0.3)
				_ember_at(p2, 0.05, (1.0 - a * 2.0) * hot, 1.0 - a)


func _embers_rising(t: float) -> void:
	var hot := heat(t)
	if hot <= 0.02:
		return
	for slot in range(150):
		var cycle := 50.0 + 50.0 * _h(slot * 1.31)
		var local := t - IGNITE + _h(slot * 7.7) * cycle
		var n := floorf(local / cycle)
		var u := fmod(local, cycle) / cycle
		var key := slot * 17.0 + n * 3.3
		var born := t - u * cycle
		if born < IGNITE:
			continue
		var at := _channel_point(key, born, 0.9)
		if at == Vector3.INF:
			continue
		var s := u * cycle / 60.0
		var sway := Vector3(sin(s * 3.0 + key) * 0.12, 0.0, cos(s * 2.3 + key) * 0.12) * s
		var p := at + Vector3(0.0, 0.05 + lerpf(0.5, 1.3, _h(key + 2.0)) * s, 0.0) + sway + Vector3(0.25, 0.0, 0.0) * s
		_ember_at(p, lerpf(0.03, 0.06, _h(key + 4.0)), (1.0 - u) * heat(born) * (0.7 + 0.3 * sin(t * 0.5 + key)), 1.0 - u)


func _smoke_rising(t: float) -> void:
	for slot in range(30):
		var cycle := 110.0 + 60.0 * _h(slot * 2.9)
		var local := t - IGNITE - 10.0 + _h(slot * 4.3) * cycle
		if local < 0.0:
			continue
		var n := floorf(local / cycle)
		var u := fmod(local, cycle) / cycle
		var key := slot * 13.0 + n * 5.9
		var born := t - u * cycle
		if born < IGNITE + 10.0 or born > END_SEAM - 30.0:
			continue
		var at := _channel_point(key, born, 0.7)
		if at == Vector3.INF:
			continue
		var s := u * cycle / 60.0
		var p := at + Vector3(0.18 * s, 0.25 + 0.55 * s, 0.05 * sin(s * 2.0 + key))
		_puff_at(_smoke, "smoke", p, lerpf(0.35, 0.8, u) * (0.6 + 0.4 * heat(born)), u, _h(key))


## Fire first: how strongly the heat patch still burns as the crack swallows it (1 at the fusion, gone in 10 ticks).
func patch_amount(t: float) -> float:
	if not FIRE_FIRST:
		return 0.0
	return 1.0 - smoothstep(IGNITE, IGNITE + 10.0, t)


## Fire first: the heat patch's licking flames, embers and glow, sucked down into the crack.
func _sample_patch(t: float) -> void:
	var amount := patch_amount(t)
	if amount <= 0.0:
		return
	var at := contact_point()
	var suck := smoothstep(IGNITE - 2.0, IGNITE + 10.0, t)
	_glow_at(at + Vector3(0, 0.3 * (1.0 - suck), 0), 2.4, ORANGE, 0.45 * amount * (0.9 + 0.1 * sin(t * 0.7)))
	for slot in range(30):
		var cycle := 26.0 + 20.0 * _h(slot * 2.3)
		var local := t - PATCH_ON + _h(slot * 5.1) * cycle
		var n := floorf(local / cycle)
		var u := fmod(local, cycle) / cycle
		var key := slot * 19.0 + n * 4.7
		var a := _h(key) * TAU
		var base := at + Vector3(cos(a), 0.0, sin(a)) * sqrt(_h(key + 1.0)) * PATCH_R * 0.85
		var axis := CENTRE if ROUND else Vector3(base.x, 0.0, seam_z(base.x)) # pulled down into the crack
		base = base.lerp(axis, suck * (0.6 if ROUND else 0.9))
		var p := base + Vector3((_h(key + 2.0) - 0.5) * 0.1 * u, 0.06 + lerpf(0.35, 0.75, _h(key + 3.0)) * u * (1.0 - suck), 0.0)
		var hot := Color(1.0, 0.82, 0.4).lerp(Color(1.0, 0.32, 0.06), u)
		var tall := lerpf(0.75, 0.3, u) * (0.5 + 0.5 * amount)
		_flame_at(p + Vector3(0.0, tall * 0.3, 0.0), tall * 0.42, tall, hot, 0.75 * amount * (1.0 - u) * smoothstep(0.0, 0.12, u))
		if slot < 20:
			var q := base + Vector3(sin(u * 5.0 + key) * 0.08, 0.1 + 1.2 * u, cos(u * 4.0 + key) * 0.08)
			_ember_at(q, 0.05, (1.0 - u) * amount, 1.0 - u)


## The fusion's flash, and the heat front running out from the touch.
func _sample_fusion(t: float) -> void:
	_sample_patch(t)
	_burst(contact_point(), IGNITE, t, 40, 1.0)
	if t >= IGNITE and t < IGNITE + SPREAD + 6.0:
		var s := spread_m(t)
		if ROUND:
			if s < POOL_R + 0.15:
				for j in range(9):
					var a := j * TAU / 9.0 + 0.3
					_glow_at(CENTRE + Vector3(cos(a) * s, 0.15, sin(a) * s), 0.8, ORANGE, 0.55)
		else:
			for side in [-1.0, 1.0]:
				var x: float = CONTACT + side * s
				if x > X0 - 0.1 and x < X1 + 0.1:
					_glow_at(Vector3(x, 0.15, seam_z(x)), 1.0, ORANGE, 0.7)


## The eruption: a fountain of lava and fire, embers, smoke and a shock ring at the vent.
func _sample_vent(t: float) -> void:
	_ring.clear_surfaces()
	if t < VENT or t >= VENT + VENT_AFTER:
		return
	var a := (t - VENT) / 60.0
	var at := vent_point() + Vector3(0.0, 0.05, 0.0)
	_glow_at(at + Vector3(0, 0.5, 0), 3.0, ORANGE, 0.9 * exp(-a * 7.0))
	_glow_at(at + Vector3(0, 0.4, 0), 1.2, Color(1.0, 0.9, 0.6), 0.9 * exp(-a * 12.0))
	_glow_at(at + Vector3(0, 0.6, 0), 2.0, ORANGE, 0.5 * (1.0 - smoothstep(0.3, 1.2, a)))
	# the fountain: a column of molten blobs up out of the seam that falls back as rain
	for j in range(70):
		var delay := _h(j * 0.7) * 0.35
		var b := a - delay
		if b < 0.0:
			continue
		var dir := _h(j * 1.9) * TAU
		var out := lerpf(0.2, 1.0, pow(_h(j * 2.7), 1.5)) * (VENT_R * 0.55)
		var up := lerpf(3.0, 6.5, _h(j * 3.3)) * (1.0 - 0.4 * out / VENT_R)
		var p := at + Vector3(cos(dir) * out * b, up * b - 0.5 * G * b * b, sin(dir) * out * b * 0.8)
		if p.y <= 0.0:
			continue
		var r := lerpf(0.035, 0.09, _h(j * 4.1)) * (1.0 - 0.3 * b)
		var v := Vector3(cos(dir) * out, up - G * b, sin(dir) * out * 0.8)
		var stretch := 1.0 + clampf(v.length() * 0.08, 0.0, 0.8)
		_lava_blob(p, Vector3(r, r * stretch, r), clampf(1.0 - b * 0.7, 0.2, 1.0), _h(j * 5.0))
	# flame tongues: glows climbing the fountain
	for j in range(10):
		var b := a - j * 0.03
		if b < 0.0 or b > 0.9:
			continue
		var h := 3.5 * b - 3.0 * b * b
		_glow_at(at + Vector3((_h(j * 3.0) - 0.5) * 0.5, maxf(h, 0.1) * lerpf(0.4, 1.0, _h(j)), (_h(j * 5.0) - 0.5) * 0.4), 1.2, ORANGE, 0.6 * (1.0 - b / 0.9))
	# embers flung out
	for j in range(80):
		var dir := _h(j * 2.2 + 9.0) * TAU
		var out := lerpf(0.8, 3.2, _h(j * 1.3 + 2.0))
		var up := lerpf(2.0, 6.0, _h(j * 3.9 + 1.0))
		var p := at + Vector3(cos(dir) * out * a, 0.2 + up * a - 0.5 * G * 0.4 * a * a, sin(dir) * out * a)
		if p.y > 0.0:
			_ember_at(p, 0.06, 1.0 - a / 1.6, 1.0 - a / 2.0)
	# smoke billowing up
	for j in range(14):
		var age := (t - VENT - 4.0 - j * 1.5) / 110.0
		var dir := _h(j * 6.1) * TAU
		var p := at + Vector3(cos(dir) * 0.5 * age, 0.4 + 2.4 * sqrt(maxf(age, 0.0)) * lerpf(0.6, 1.0, _h(j)), sin(dir) * 0.4 * age)
		_puff_at(_smoke, "smoke", p, lerpf(0.6, 1.6, age), age, _h(j * 7.0))
	# the shock ring
	if a < 0.4:
		var k := 1.0 - pow(1.0 - a / 0.4, 2.0)
		var rr := lerpf(0.3, VENT_R + 0.4, k)
		var width := lerpf(0.25, 0.06, k)
		var col := Color(1.0, 0.7, 0.4, 0.85 * (1.0 - k))
		var verts := PackedVector3Array()
		var colors := PackedColorArray()
		var n := 56
		for j in range(n):
			var u0 := TAU * j / n
			var u1 := TAU * (j + 1) / n
			var q := [at + Vector3(cos(u0), 0, sin(u0)) * (rr - width), at + Vector3(cos(u0), 0, sin(u0)) * rr,
					at + Vector3(cos(u1), 0, sin(u1)) * (rr - width), at + Vector3(cos(u1), 0, sin(u1)) * rr]
			for v in [q[0], q[1], q[2], q[2], q[1], q[3]]:
				verts.append(v + Vector3(0, 0.03, 0))
				var cc := col
				if v == q[0] or v == q[2]:
					cc.a *= 0.15
				colors.append(cc)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_COLOR] = colors
		_ring.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func _sample_dust(t: float) -> void:
	# the fault's rupture dust, still settling (the game drew the rupture; its effect ends at the fusion)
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
		var age := (t - born) / 50.0
		_puff_at(_puffs, "dust", p + Vector3(0.0, 0.18 + 0.25 * age, 0.0), lerpf(0.35, 0.6, _h(j)), age, _h(j * 3.0))
	# the fusion throws up a puff of dust and smoke
	for j in range(8):
		var age := (t - IGNITE - j) / 70.0
		var dir := j * TAU / 8.0
		_puff_at(_puffs, "dust", contact_point() + Vector3(cos(dir) * 0.4 * (0.3 + age), 0.2 + 0.4 * age, sin(dir) * 0.3 * (0.3 + age)), 0.55, age, _h(j * 9.0))


func _draw_floor(t: float) -> void:
	_floor.set_shader_parameter("fault", smoothstep(FAULT, FAULT + 10.0, t))
	_floor.set_shader_parameter("crack", clampf((t - FAULT) / FAULT_RUN, 0.0, 1.0))
	_floor.set_shader_parameter("spread", spread_m(t))
	_floor.set_shader_parameter("open", open_m(t))
	_floor.set_shader_parameter("fade", 1.0 - smoothstep(END_SEAM, END_SEAM + FADE, t))
	_floor.set_shader_parameter("heat", heat(t))
	_floor.set_shader_parameter("crust", crust(t))
	_floor.set_shader_parameter("scorch", smoothstep(IGNITE, IGNITE + 60.0, t))
	_floor.set_shader_parameter("patch_scorch", 1.0 if FIRE_FIRST else 0.0)
	_floor.set_shader_parameter("heat_patch", patch_amount(t))
	var a := t - VENT
	_floor.set_shader_parameter("vent", 0.0 if a < 0.0 else 1.2 * exp(-a / 14.0) + 0.25 * exp(-a / 90.0))
	_floor.set_shader_parameter("vent_scorch", 0.0 if a < 0.0 else smoothstep(0.0, 10.0, a))
	_floor.set_shader_parameter("clock", t / 60.0)


func sample(t: float) -> void:
	now = t
	for key in _n:
		_n[key] = 0
	_draw_floor(t)
	_draw_blocks(t)
	if t <= END_SEAM + FADE:
		_bubbles(t)
		_embers_rising(t)
		_smoke_rising(t)
		_sample_fusion(t)
		_sample_dust(t)
	_sample_vent(t)
	_lava.visible_instance_count = _n.lava
	_embers.visible_instance_count = _n.ember
	_glows.visible_instance_count = _n.glow
	_puffs.visible_instance_count = _n.dust
	_smoke.visible_instance_count = _n.smoke
