extends "res://vfx/fusion/fusion_effect.gd"
## Fusion 02 · Steam (lab, pending after owner review 1: the see-through burst) on the game's `steam`:
## something hot touching something wet turns the wet one into a cloud (72 px, 480 ticks); Water Draw
## moves it; a Fire Vent sets off a pressure burst (140 px) that leaves `wet_ground` (84 px, 300 ticks).
## Ported from lab/spikes/fusion-02-steam/steam_fx.gd (branch claude/brave-einstein-dm88aq) with its
## staging cut: the fire wave and tide crest and their tracks, the vent's flight from the palms, the
## enemies, the cameras, the full-frame post and the lights (every material is unshaded). The game
## draws the heat patch and the wake until they fuse.
## Frame: the node sits where the steam formed (translation only), metres of 64 px. Clip tick
## t = the field's age; the fusion is at CONTACT = 0. The cloud follows the record (Draw), lagging
## its puffs and leaving a trail while it moves. A vent crushes the cloud for 4 ticks (the core
## burst on the vent tick) and bursts it; the wet ground is drawn while its record lives.

const EMBER := preload("res://vfx/fire/ember.gdshader")
const GLOW := preload("res://vfx/fusion/glow.gdshader")
const PUFF := preload("res://vfx/fusion/steam.gdshader")
const FLOOR := preload("res://vfx/fusion/steam_floor.gdshader")
const WATER := preload("res://vfx/water/water.gdshader")
const GROUND := preload("res://vfx/water/layers.gd").GROUND
const SRC := Vector3.ZERO # where the steam formed
const PATCH_R := 56.0 / PX # the heat patch, 0.875 m
const WAKE_R := 40.0 / PX # the wake, 0.625 m
const VENT_R := 140.0 / PX # the pressure burst (pack), 2.19 m
const RESIDUE_R := 84.0 / PX # wet_ground (pack), 1.31 m
const LIFE := 480.0 # the steam's lifetime (pack)
const PATCH_LIFE := 420.0
const TRAVEL := 22.0
const COMPRESS := 4.0 # ticks the vent crushes the cloud before it bursts
const VENT_AFTER := 120.0 # ticks the burst plays
const QUENCH := 40.0 # ticks a cloud consumed some other way takes to thin away
const CONTACT := 0.0 # the fusion
const G := 9.8
const ORANGE := Color(1.0, 0.5, 0.14)
const SHAKE_FUSION := 0.4
const SHAKE_BURST := 0.9

var WATER_FIRST := true
var STEAM_R := 72.0 / PX
var SOURCE_ON := -60.0 # fire first: the heat patch settled
var HISS := Vector3.ZERO # where the two met, inside the cloud
var VENT := INF # the vent's fire reaches the cloud
var BURST := INF
var DIE_FROM := LIFE - 90.0 # left alone: it frays away at the end of its life
var DIE_TO := LIFE
var END := LIFE # its marks on the floor are gone
var now := 0.0

var eye: Camera3D
var _track := PackedVector3Array() # the cloud's centre at each tick of its age
var _live := Vector3.ZERO # the record's position this frame (between ticks)
var _residue_t := -1.0 # `now` at the last wet ground record
var _residue_left := 0.0
var _body_puffs: Array[Dictionary] = []
var _steam := MultiMesh.new()
var _embers := MultiMesh.new()
var _glows := MultiMesh.new()
var _beads := MultiMesh.new()
var _floor := ShaderMaterial.new()
var _floor_node := MeshInstance3D.new()
var _ring := ArrayMesh.new()
var _nodes: Array[GeometryInstance3D] = []
var _n := {"ember": 0, "glow": 0, "bead": 0}
var _puffs: Array = [] # [depth, transform, custom] gathered each tick, drawn far to near


func _init() -> void:
	_floor.shader = FLOOR
	_floor.render_priority = -3
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	_floor_node.mesh = plane
	_floor_node.material_override = _floor
	_floor_node.layers = GROUND
	_floor_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor_node)
	var drop_skin := ShaderMaterial.new()
	drop_skin.shader = WATER
	drop_skin.set_shader_parameter("churn", 0.0)
	_pool(_beads, _bead(), drop_skin, 160, false)
	var puff := ShaderMaterial.new()
	puff.shader = PUFF
	puff.render_priority = 1
	var quad := QuadMesh.new()
	_pool(_steam, quad, puff, 300, false)
	var spark := ShaderMaterial.new()
	spark.shader = EMBER
	spark.render_priority = 2
	_pool(_embers, quad, spark, 300, true)
	var halo := ShaderMaterial.new()
	halo.shader = GLOW
	halo.render_priority = 3
	_pool(_glows, quad, halo, 90, true)
	var ring_paint := StandardMaterial3D.new()
	ring_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_paint.vertex_color_use_as_albedo = true
	ring_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring_paint.render_priority = 2
	var ring_node := MeshInstance3D.new()
	ring_node.mesh = _ring
	ring_node.material_override = ring_paint
	add_child(ring_node)
	_nodes.append(ring_node)
	_floor.set_shader_parameter("patch_r", PATCH_R)
	_floor.set_shader_parameter("wake_r", WAKE_R)
	_floor.set_shader_parameter("residue_r", RESIDUE_R)
	_floor.set_shader_parameter("fire_track", 0.0)
	_floor.set_shader_parameter("tide_track", 0.0)
	_plan_cloud()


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
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_nodes.append(node)


## A unit ball of water with vertex colours, for the drops (Water 23's bead).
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


func begin(at: Vector2, _angle: float, _line: bool, extent: float, _width: float, contact: Vector2,
		other_first: bool, before: float, age: float) -> void:
	WATER_FIRST = not other_first
	STEAM_R = extent / PX
	SOURCE_ON = CONTACT - maxf(before, 1.0)
	position = Vector3(at.x, 0.0, at.y) / PX
	var off := (contact - at) / PX
	HISS = Vector3(off.x, 0.0, off.y).limit_length(STEAM_R * 0.6)
	_floor.set_shader_parameter("origin", position)
	_floor.set_shader_parameter("src", Vector2(SRC.x, SRC.z))
	_floor.set_shader_parameter("cloud_r", STEAM_R)
	_track.resize(int(age) + 1)
	_track.fill(SRC)
	if age < 10.0:
		shake += SHAKE_FUSION
	follow(at, age)


func follow(at: Vector2, age: float) -> void:
	if ended < 0.0:
		var p := Vector3(at.x / PX - position.x, 0.0, at.y / PX - position.z)
		var i := int(age)
		while _track.size() <= i:
			_track.append(p)
		_track[i] = p
		_live = p
	sample(age)


func vent(age: float) -> void:
	VENT = age
	BURST = age + COMPRESS
	END = BURST + 180.0
	shake += SHAKE_BURST


## Its record is gone: burst by a vent, ran out (it frays away), or consumed some other way (it thins fast).
func end(age: float) -> void:
	super(age)
	if VENT == INF and age < DIE_TO - 1.0:
		DIE_FROM = age
		DIE_TO = age + QUENCH
		END = DIE_TO


func residue(_age: float, remaining: float) -> void:
	_residue_t = now
	_residue_left = remaining
	END = now + remaining


func finished() -> bool:
	if ended < 0.0 or now < END or (_residue_t >= 0.0 and now - _residue_t < 1.0):
		return false
	return VENT == INF or now >= BURST + VENT_AFTER


## The cloud's centre (the record's, this frame).
func centre() -> Vector3:
	return cloud_centre(now)


static func _h(x: float) -> float:
	var v := sin(x * 12.9898 + 4.1414) * 43758.5453
	return v - floorf(v)


func tide_at() -> float:
	return CONTACT - 60.0 - TRAVEL if WATER_FIRST else CONTACT - TRAVEL


# ---------------------------------------------------------------- the cloud over time

## Where the cloud was at tick t of its age (where it is now, between ticks).
func cloud_centre(t: float) -> Vector3:
	if _track.is_empty():
		return SRC
	if t >= now - 0.001 and ended < 0.0:
		return _live
	var last := _track.size() - 1
	var k := clampf(t, 0.0, float(last))
	var i := int(k)
	return _track[i].lerp(_track[mini(i + 1, last)], k - i)


## How fast it is being moved (0 still, 1 Draw's speed).
func moving(t: float) -> float:
	return clampf(cloud_centre(t).distance_to(cloud_centre(t - 8.0)) / (8.0 * 0.05), 0.0, 1.0)


## How much cloud there is: 0 before the fusion, 1 full; to 0 at the burst or the end of its life.
func cloud_amount(t: float) -> float:
	if t < CONTACT:
		return 0.0
	var on := smoothstep(CONTACT, CONTACT + 8.0, t)
	if VENT < INF:
		return on * (1.0 if t < BURST else 0.0)
	return on * (1.0 - smoothstep(DIE_FROM, DIE_TO, t))


## How hard the cloud is crushed in before the burst (0 to 1).
func squeeze(t: float) -> float:
	return smoothstep(VENT, BURST, t) if t < BURST else 0.0


func _plan_cloud() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 702
	_body_puffs.clear()
	for i in range(58):
		var rho := sqrt(rng.randf())
		_body_puffs.append({"phi": rng.randf() * TAU, "rho": rho, "h": 0.22 + 1.0 * (1.0 - rho * rho) * rng.randf_range(0.45, 1.0),
				"size": rng.randf_range(0.5, 0.85) * lerpf(1.1, 0.8, rho), "seed": rng.randf(), "lag": rng.randf_range(0.0, 12.0),
				"spin": rng.randf_range(0.08, 0.2), "far": rng.randf_range(1.4, 2.6)})
	for i in range(10): # a low core, so the middle never shows a hole
		_body_puffs.append({"phi": rng.randf() * TAU, "rho": rng.randf_range(0.05, 0.4), "h": rng.randf_range(0.12, 0.42),
				"size": rng.randf_range(0.55, 0.8), "seed": rng.randf(), "lag": rng.randf_range(0.0, 12.0),
				"spin": rng.randf_range(0.08, 0.2), "far": rng.randf_range(1.0, 1.8)})


func _puff_at(p: Vector3, size: float, thin: float, warm: float, alpha: float, seed: float) -> void:
	if alpha <= 0.01 or size <= 0.01 or thin >= 1.0:
		return
	var depth := 0.0
	if eye:
		depth = (to_global(p) - eye.global_position).dot(-eye.global_transform.basis.z)
	_puffs.append([depth, Transform3D(Basis().scaled(Vector3.ONE * size), p), Color(seed, thin, warm, alpha)])


func _flush_puffs() -> void:
	_puffs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var count := mini(_puffs.size(), _steam.instance_count)
	for i in range(count):
		_steam.set_instance_transform(i, _puffs[i][1])
		_steam.set_instance_custom_data(i, _puffs[i][2])
	_steam.visible_instance_count = count
	_puffs.clear()


## The rolling cloud: puffs in a dome turning slowly round its middle and breathing; billowing up out of the spot at
## the fusion; trailing as it is moved; crushed in and glowing orange before the burst; flung out by it.
func _sample_cloud(t: float) -> void:
	if t < CONTACT:
		return
	var amount := cloud_amount(t)
	var k := clampf((t - CONTACT) / 36.0, 0.0, 1.0)
	var bloom := 1.0 + 2.70158 * pow(k - 1.0, 3.0) + 1.70158 * pow(k - 1.0, 2.0) # ease out, overshooting
	var sq := squeeze(t)
	var vent_glow := smoothstep(VENT - 2.0, BURST, t) if t < BURST else 0.0
	var ember_warm := ember(t) * 0.35
	var dying := 0.0 if VENT < INF else smoothstep(DIE_FROM, DIE_TO, t)
	var b := t - BURST
	var held := t if t < BURST else BURST
	var lagging := moving(held)
	for p in _body_puffs:
		var seed: float = p["seed"]
		var c := cloud_centre(held - float(p["lag"]) * lagging)
		var phi: float = float(p["phi"]) + float(p["spin"]) * (held - CONTACT) / 60.0 * (1.0 - 0.5 * float(p["rho"]))
		var dir := Vector3(cos(phi), 0.0, sin(phi))
		var radial: float = float(p["rho"]) * 0.95 * (STEAM_R / 1.125) * (1.0 + 0.06 * sin(held * 0.05 + seed * 9.0)) * (1.0 - 0.3 * sq)
		var height: float = float(p["h"]) * (1.0 + 0.07 * sin(held * 0.04 + seed * 7.0)) * (1.0 - 0.2 * sq) + 0.4 * dying * seed
		var size: float = float(p["size"]) * (1.0 + 0.08 * sin(held * 0.06 + seed * 5.0))
		var rel := dir * radial * bloom + Vector3.UP * height * (bloom + 0.35 * sin(PI * k))
		var pos := c + rel
		if k < 1.0:
			pos = (HISS + Vector3.UP * 0.1).lerp(pos, clampf(bloom, 0.0, 1.3))
		if sq > 0.0:
			pos += Vector3(_h(seed * 31.0 + t) - 0.5, _h(seed * 17.0 + t) - 0.5, _h(seed * 23.0 + t) - 0.5) * 0.05 * sq
		var thin := 0.12 * (1.0 - amount) + dying * 0.75 # it frays away rather than greying
		var warm := clampf(ember_warm * (1.0 - height / 1.4) + 0.9 * vent_glow * (1.0 - float(p["rho"]) * 0.5), 0.0, 1.0)
		var alpha := 0.92 * minf(maxf(amount, 0.0) * 1.6, 1.0)
		if t >= BURST:
			# the burst: flung out from the middle, swelling and thinning away
			var s := b / 60.0
			var out := (rel.normalized() + Vector3.UP * 0.15).normalized()
			pos = c + rel * 0.7 + out * float(p["far"]) * (1.0 - exp(-s * 6.0))
			size *= 1.0 + 0.9 * (1.0 - exp(-s * 4.0))
			thin = 0.25 + 0.75 * smoothstep(0.0, 0.9, s) # see-through from the start
			warm = 0.6 * exp(-b / 6.0)
			alpha = 0.5 * (1.0 - smoothstep(0.3, 1.0, s))
		_puff_at(pos, size * (0.3 + 0.7 * clampf(bloom, 0.0, 1.2)), thin, warm, alpha, seed)
	# wisps curling up off the top while it lives
	if amount > 0.0 and t < BURST:
		for slot in range(26):
			var cycle := 50.0 + 34.0 * _h(slot * 2.1)
			var local := t - CONTACT + _h(slot * 6.3) * cycle
			var u := fmod(local, cycle) / cycle
			var key := slot * 11.0 + floorf(local / cycle) * 3.7
			var born := t - u * cycle
			if born < CONTACT + 10.0:
				continue
			var c := cloud_centre(born)
			var a := _h(key) * TAU
			var base := c + Vector3(cos(a), 0.0, sin(a)) * _h(key + 1.0) * 0.8 + Vector3.UP * (0.8 + 0.5 * _h(key + 2.0))
			var drift := (cloud_centre(t) - cloud_centre(born)) * 0.4
			var pos := base + drift + Vector3(sin(u * 4.0 + key) * 0.12, 1.0 * u, cos(u * 3.0 + key) * 0.12)
			_puff_at(pos, lerpf(0.22, 0.5, u), 0.25 + 0.75 * smoothstep(0.2, 1.0, u), ember_warm * 0.3, 0.45 * sin(PI * u) * amount * (1.0 - dying), _h(key + 5.0))
	# moved (Water Draw): a trail of steam left along the path
	if amount > 0.0 and t < BURST:
		for j in range(18):
			var at := floorf(t / 3.0) * 3.0 - j * 3.0
			var a := (t - at) / 50.0
			var m := moving(at)
			if a < 0.0 or a >= 1.0 or m <= 0.05 or at < CONTACT:
				continue
			var key := at * 0.37
			var pos := cloud_centre(at) + Vector3((_h(key * 3.0) - 0.5) * 0.6, 0.5 + 0.5 * _h(key * 5.0) + 0.3 * a, (_h(key * 7.0) - 0.5) * 0.6)
			_puff_at(pos, lerpf(0.4, 0.65, a), smoothstep(0.1, 1.0, a), 0.0, 0.7 * (1.0 - a) * m * amount, _h(key * 9.0))


## The hiss at the fusion: steam jets out of the spot as the water hits the fire, with spray, a flash and dying embers.
func _sample_hiss(t: float) -> void:
	var a := (t - CONTACT) / 60.0
	if a < 0.0 or a > 1.2:
		return
	_glow_at(HISS + Vector3(0, 0.35, 0), 2.2, Color(0.9, 0.97, 1.0), 0.28 * exp(-a * 10.0))
	_glow_at(HISS + Vector3(0, 0.25, 0), 1.6, ORANGE, 0.7 * exp(-a * 14.0))
	for j in range(26):
		var dir := _h(j * 1.3) * TAU
		var up := lerpf(2.2, 4.6, _h(j * 2.7))
		var out := lerpf(0.6, 1.8, _h(j * 3.9))
		var s := 1.0 - exp(-a * 3.2)
		var pos := HISS + Vector3(cos(dir) * out * s * 0.5, 0.15 + up * s * 0.33, sin(dir) * out * s * 0.5)
		_puff_at(pos, lerpf(0.25, 0.75, s), smoothstep(0.2, 1.0, a / 1.1), 0.4 * exp(-a * 6.0), 0.7 * (1.0 - smoothstep(0.5, 1.1, a)), _h(j * 4.1))
	for j in range(36): # spray
		var dir := _h(j * 5.7) * TAU
		var v := Vector3(cos(dir) * lerpf(0.8, 2.2, _h(j * 6.1)), lerpf(1.6, 3.6, _h(j * 6.9)), sin(dir) * lerpf(0.8, 2.2, _h(j * 6.1)))
		var pos := HISS + Vector3(0.0, 0.1, 0.0) + v * a - Vector3.UP * 0.5 * G * a * a
		if pos.y > 0.0:
			_bead_at(pos, v - Vector3.UP * G * a, 0.035 + 0.02 * _h(j))
	for j in range(24): # sparks snuffed out
		var dir := _h(j * 8.3) * TAU
		var pos := HISS + Vector3(cos(dir) * 1.2 * a, 0.2 + 2.4 * a - 3.0 * a * a, sin(dir) * 1.2 * a)
		if pos.y > 0.0:
			_ember_at(pos, 0.05, 1.0 - a * 3.0, 1.0 - a * 2.0)


# ---------------------------------------------------------------- the heat patch and the wake as they fuse

## Fire first: how strongly the heat patch's flames burn (out at the fusion).
func patch_amount(t: float) -> float:
	if WATER_FIRST:
		return 0.0
	return 1.0 - smoothstep(CONTACT - 2.0, CONTACT + 8.0, t)


## Fire first: the heat patch's embers smouldering on under the steam until the patch's life is over.
func ember(t: float) -> float:
	if WATER_FIRST or t < CONTACT:
		return 0.0
	return 0.8 * smoothstep(CONTACT - 2.0, CONTACT + 10.0, t) * (1.0 - smoothstep(SOURCE_ON + PATCH_LIFE - 40.0, SOURCE_ON + PATCH_LIFE, t))


## The heat patch's last flames: licking tongues, embers rising and a glow, put out by the water.
func _sample_patch(t: float) -> void:
	var amount := patch_amount(t)
	if amount <= 0.0:
		return
	_glow_at(HISS + Vector3(0, 0.3, 0), 2.4, ORANGE, 0.45 * amount * (0.9 + 0.1 * sin(t * 0.7)))
	for slot in range(30):
		var cycle := 26.0 + 20.0 * _h(slot * 2.3)
		var local := t - SOURCE_ON + _h(slot * 5.1) * cycle
		var u := fmod(local, cycle) / cycle
		var key := slot * 19.0 + floorf(local / cycle) * 4.7
		var a := _h(key) * TAU
		var base := HISS + Vector3(cos(a), 0.0, sin(a)) * sqrt(_h(key + 1.0)) * PATCH_R * 0.85
		var p := base + Vector3((_h(key + 2.0) - 0.5) * 0.1 * u, 0.06 + lerpf(0.35, 0.75, _h(key + 3.0)) * u, 0.0)
		var hot := Color(1.0, 0.82, 0.4).lerp(Color(1.0, 0.32, 0.06), u)
		var tall := lerpf(0.75, 0.3, u) * (0.5 + 0.5 * amount)
		_flame_at(p + Vector3(0.0, tall * 0.3, 0.0), tall * 0.42, tall, hot, 0.75 * amount * (1.0 - u) * smoothstep(0.0, 0.12, u))
		if slot < 20:
			_ember_at(base + Vector3(sin(u * 5.0 + key) * 0.08, 0.1 + 1.2 * u, cos(u * 4.0 + key) * 0.08), 0.05, (1.0 - u) * amount, 1.0 - u)


## The wake: water first, the puddle the tide crest left; fire first, the water that lands on the fire. Both boil
## away into the steam.
func wake_amount(t: float) -> float:
	var on := tide_at() + TRAVEL - 2.0
	if t < on:
		return 0.0
	return smoothstep(on, on + 8.0, t) * (1.0 - smoothstep(CONTACT + 30.0, CONTACT + 50.0, t))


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


func _ember_at(p: Vector3, size: float, bright: float, hot: float) -> void:
	if _n.ember >= _embers.instance_count or bright <= 0.01:
		return
	_embers.set_instance_transform(_n.ember, Transform3D(Basis().scaled(Vector3.ONE * size), p))
	_embers.set_instance_color(_n.ember, Color(1, 1, 1, bright))
	_embers.set_instance_custom_data(_n.ember, Color(0.0, hot, 0.0, 0.0))
	_n.ember += 1


func _glow_at(p: Vector3, size: float, color: Color, strength: float) -> void:
	_flame_at(p, size, size, color, strength)


## A glow; tall, a flame tongue.
func _flame_at(p: Vector3, width: float, height: float, color: Color, strength: float) -> void:
	if _n.glow >= _glows.instance_count or strength <= 0.01:
		return
	_glows.set_instance_transform(_n.glow, Transform3D(Basis().scaled(Vector3(width, height, width)), p))
	_glows.set_instance_color(_n.glow, Color(color.r, color.g, color.b, strength))
	_n.glow += 1


# ---------------------------------------------------------------- the vent and the pressure burst

func _sample_vent(t: float) -> void:
	_ring.clear_surfaces()
	if VENT == INF:
		return
	var at := cloud_centre(VENT)
	# inside the crushed cloud: fire glowing through it
	if t >= VENT and t < BURST:
		var k := squeeze(t)
		_glow_at(at + Vector3(0, 0.55, 0), 1.8 + 0.6 * k, ORANGE, 0.5 + 0.4 * k)
	if t < BURST or t >= BURST + VENT_AFTER:
		return
	var a := (t - BURST) / 60.0
	at += Vector3(0.0, 0.05, 0.0)
	_glow_at(at + Vector3(0, 0.6, 0), 4.0, Color(0.9, 0.97, 1.0), 0.6 * exp(-a * 8.0))
	_glow_at(at + Vector3(0, 0.5, 0), 2.2, ORANGE, 0.8 * exp(-a * 14.0))
	# a ring of steam blasted out flat along the ground, and a column thrown up
	for j in range(40):
		var dir := (j + 0.5 * _h(j * 1.1)) * TAU / 40.0
		var reach := VENT_R * lerpf(0.75, 1.15, _h(j * 2.2)) * (1.0 - exp(-a * 5.0))
		var pos := at + Vector3(cos(dir) * reach, 0.25 + 0.3 * _h(j * 3.3) + 0.4 * a, sin(dir) * reach)
		_puff_at(pos, lerpf(0.35, 0.95, minf(a * 2.0, 1.0)), smoothstep(0.15, 1.2, a), 0.0, 0.42 * (1.0 - smoothstep(0.4, 1.3, a)), _h(j * 4.4))
	for j in range(14):
		var s := 1.0 - exp(-a * 3.0)
		var pos := at + Vector3((_h(j * 5.0) - 0.5) * 0.8 * s, 0.4 + 2.6 * s * lerpf(0.5, 1.0, _h(j * 6.0)), (_h(j * 7.0) - 0.5) * 0.8 * s)
		_puff_at(pos, lerpf(0.5, 1.2, s), 0.2 + 0.8 * smoothstep(0.1, 1.5, a), 0.0, 0.38 * (1.0 - smoothstep(0.6, 1.6, a)), _h(j * 8.0))
	# spray
	for j in range(60):
		var dir := _h(j * 9.1) * TAU
		var v := Vector3(cos(dir) * lerpf(2.0, 5.0, _h(j * 9.7)), lerpf(1.0, 3.5, _h(j * 10.3)), sin(dir) * lerpf(2.0, 5.0, _h(j * 9.7)))
		var p := at + Vector3(0.0, 0.4, 0.0) + v * a - Vector3.UP * 0.5 * G * a * a
		if p.y > 0.0:
			_bead_at(p, v - Vector3.UP * G * a, 0.035 + 0.02 * _h(j * 11.0))
	# the shock ring
	if a < 0.45:
		var k := 1.0 - pow(1.0 - a / 0.45, 2.0)
		var rr := lerpf(0.4, VENT_R + 0.4, k)
		var width := lerpf(0.3, 0.07, k)
		var col := Color(0.88, 0.97, 1.0, 0.9 * (1.0 - k))
		var verts := PackedVector3Array()
		var colors := PackedColorArray()
		var n := 64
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


# ---------------------------------------------------------------- floor

func _draw_floor(t: float) -> void:
	var gone := 1.0 - smoothstep(END - 40.0, END, t)
	_floor.set_shader_parameter("clock", t / 60.0)
	_floor.set_shader_parameter("heat_patch", patch_amount(t))
	_floor.set_shader_parameter("ember", ember(t))
	var scorch_from := SOURCE_ON if not WATER_FIRST else CONTACT
	_floor.set_shader_parameter("scorch", smoothstep(scorch_from, scorch_from + 30.0, t) * gone)
	_floor.set_shader_parameter("wake", wake_amount(t))
	_floor.set_shader_parameter("wake_r", WAKE_R * (1.0 - 0.75 * smoothstep(CONTACT, CONTACT + 45.0, t)) * (0.6 + 0.4 * smoothstep(tide_at() + TRAVEL - 2.0, tide_at() + TRAVEL + 10.0, t)))
	_floor.set_shader_parameter("boil", smoothstep(CONTACT - 2.0, CONTACT + 4.0, t))
	_floor.set_shader_parameter("damp", smoothstep(CONTACT + 10.0, CONTACT + 45.0, t) * gone)
	var c := cloud_centre(t)
	_floor.set_shader_parameter("cloud_at", Vector2(c.x, c.z))
	_floor.set_shader_parameter("cloud", cloud_amount(t))
	var b := t - BURST
	var spot := cloud_centre(VENT) if VENT < INF else c
	_floor.set_shader_parameter("residue_at", Vector2(spot.x, spot.z))
	_floor.set_shader_parameter("residue", smoothstep(0.0, 6.0, b) * gone if b >= 0.0 else 0.0)
	_floor.set_shader_parameter("residue_grow", 1.0 - exp(-maxf(b, 0.0) / 8.0))
	# the plane covers where it formed, where the cloud is, and the burst's wet ground
	var lo := Vector3(minf(minf(SRC.x, c.x), spot.x), 0.0, minf(minf(SRC.z, c.z), spot.z)) - Vector3(3.0, 0.0, 3.0)
	var hi := Vector3(maxf(maxf(SRC.x, c.x), spot.x), 0.0, maxf(maxf(SRC.z, c.z), spot.z)) + Vector3(3.0, 0.0, 3.0)
	_floor_node.transform = Transform3D(Basis().scaled(Vector3(hi.x - lo.x, 1.0, hi.z - lo.z)), (lo + hi) * 0.5 + Vector3(0.0, 0.008, 0.0))
	var box := AABB(lo - Vector3(0.0, 2.0, 0.0), hi - lo + Vector3(0.0, 8.0, 0.0))
	for node in _nodes:
		node.custom_aabb = box


func sample(t: float) -> void:
	now = t
	if eye == null and is_inside_tree():
		eye = get_viewport().get_camera_3d()
	for key in _n:
		_n[key] = 0
	_draw_floor(t)
	_sample_patch(t)
	_sample_hiss(t)
	_sample_cloud(t)
	_sample_vent(t)
	_flush_puffs()
	_embers.visible_instance_count = _n.ember
	_glows.visible_instance_count = _n.glow
	_beads.visible_instance_count = _n.bead
