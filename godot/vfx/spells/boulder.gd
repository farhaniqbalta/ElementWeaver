extends "res://vfx/spells/spell_effect.gd"
## M6.5d · Gathering Boulder: Earth 24 · Gathering Boulder from the lab (lab/spikes/earth-24-gathering-boulder/
## boulder_fx.gd at 7054cdd on claude/brave-einstein-dm88aq, after owner review 2), ported beat for beat; everything
## below the game section is the lab's code, unchanged except where marked "game:".
## game: the lab plans a whole cast for one level; the game learns the level only at the release. So the gather is
## planned for the full charge (Lv 3's earth, launched on Lv 3's beats), the boulder's size and height follow the lab's
## level sizes at the game's charge ticks (Lv 1 at 60, Lv 2 at 120, Lv 3 at 190, as the lab's holds), and the release
## plans the drop for the level reached: the chunks that never launched are dropped, the spikes, the dust wall, the
## freeze (3 / 5 / 12) and Lv 3's impact frames, zoom and speed lines are the level's. Effect ticks: the charge's own
## ticks, then the release's (its windup, 12, is the lab's hitch), then the drop field's age from HOLD (its burst at
## 12 is the lab's HIT). While charging it forms over the aim point and follows it (the charge has no point aim of
## its own: down the aim at the lab's crowd distance, as the Lightning javelin does), within the release's range; at
## the release it glides to the release's point through the hitch, then sits on the drop field. The crush plays over the release's windup (the only ticks known
## to come before the drop). The cracks, crater, shadow and shock rings are on the ground layer under the actors; the
## full-screen pass on main's spell screen layer. Left out (non-goals): the lab's crowd (enemy(): staggered, crushed,
## launched, struck by chunks), its two lamps and the caster's poses (body() is kept as the lab's). The stone shaders
## are Earth 01's, already in the game (vfx/earth/spikes/).
## 1 unit = the lab's metre = 64 game px.
## The lab's timeline:
## Earth 24 · Gathering Boulder, the owner's charged Earth move (2026-12-18): "user cast will gather surrounding earth into
## air, it can get bigger overtime, similar to water spike; the differences is that it will be casted above the enemies
## instead of user; the damage is at the end of the casting, the gathered earth will get impacted to surrounding enemies".
##   aim (0-14): the right palm thrusts up at the sky over the crowd, the left rises beside the head;
##   charge (to HOLD): green cracks spread across the ground under the crowd. Chunks of it tear free one after another,
##       each with a puff of dust, and fly up in curving arcs into a mass of rock hanging over the crowd, where they stick.
##       The mass grows as they arrive (bigger chunks later on), green veins glowing in its seams; grit rains off its
##       underside; the enemies under it stagger, pulled toward the middle and leaning back to look up. The camera
##       rumbles and creeps in. The longer the hold, the more earth: LEVEL holds Lv 1 (a tap), Lv 2 and Lv 3 (full);
##   compress (HOLD - 30 to HOLD): the caster clenches both fists overhead; the mass is crushed in, trembling, the veins
##       blaze, the world drains, speed lines close in on it, and it hitches up a little;
##   drop (HOLD to HIT): both fists hammer down and the boulder falls on the crowd, ever faster;
##   impact (HIT): freeze on impact frames (inverted, real, inverted, white), then the boulder bursts. Its shell of
##       chunks flies out in every direction and rains down on the enemies round it; rings of Cataclysm stone spikes
##       erupt from the middle outward; a shock ring and a wall of dust roll out; the core caves into a cracked crater
##       glowing green. Under the boulder enemies are crushed flat, then pop back up; inside the impact radius they are
##       launched tumbling by the spike rings; farther out they are struck by the flying chunks. Huge camera shake with
##       aftershocks as the rings erupt, speed lines, a flash, colour split;
##   aftermath (to END): the spikes crumble from the tip down, the chunks sink away, the dust settles.
## Look: Earth 06 Cataclysm's own stone, used in place from Earth 01 (SquigglyFish Stone Spikes, CC0): earth_rock for
## every chunk and the core, earth_spike for the spikes, puff for the dust, earth_cracks for the cracks and crater. Their
## particle data (seed and age) comes from MultiMesh custom data here, so everything is deterministic.
## Deterministic: sample(t) draws effect tick t (60 per second); warp() turns clip ticks into effect ticks with the
## freeze. Frame: +X toward the crowd, origin at the caster's feet, metres.

const ASSETS := "res://vfx/earth/spikes/" # game: Earth 01's stone, already in the game
const CROWD := Vector3(5.6, 0.0, 0.0) # the crowd's middle: the boulder forms over it
const AIM := 14.0
const GATHER := 12.0 # the first chunk tears free
const COMPRESS := 12.0 # ticks of crushing at the end of the charge (game: the release's windup; the lab's is 30)
const HITCH := 12.0 # ticks it hitches up before it drops
const FALL := 12.0 # ticks of the drop
const AFTER := 190.0
const SPIKE_LIFE := 130.0
const SPIKE_SPEED := 0.2 # m per tick, the spike rings running out
const G := 12.0
const MID := 0.4 # m, an enemy's middle above its feet
const LIE := 0.13
# per level: hold ticks, boulder radius m, height of its underside m, gather radius m, chunks, chunk trip ticks (min,
# max), impact radius m, big (impact frames and camera zoom: Lv 3 only), freeze ticks, camera shake m, spikes per ring (inner to outer), spike height m, dust puffs
const LEVEL := [
	{"name": "Lv 1", "hold": 60.0, "radius": 0.6, "base": 2.4, "gather": 2.0, "rocks": 34, "trip": [22.0, 30.0], "impact": 1.8, "big": false, "freeze": 3.0, "shake": 0.12, "rings": [6, 9], "spike": 1.05, "dust": 18},
	{"name": "Lv 2", "hold": 120.0, "radius": 1.0, "base": 3.1, "gather": 2.8, "rocks": 66, "trip": [26.0, 38.0], "impact": 2.6, "big": false, "freeze": 5.0, "shake": 0.2, "rings": [7, 10, 13], "spike": 1.45, "dust": 28},
	{"name": "Lv 3", "hold": 190.0, "radius": 1.45, "base": 3.8, "gather": 3.6, "rocks": 110, "trip": [30.0, 46.0], "impact": 3.4, "big": true, "freeze": 12.0, "shake": 0.3, "rings": [8, 12, 16], "spike": 2.0, "dust": 40},
]
# mesh sizes as in Cataclysm: the shaders' veins, seams and chunks are laid out in mesh units, so the meshes keep
# Cataclysm's small radii and the instances are scaled up
const ROCK_R := 0.15
const CORE_R := 0.4
const SPIKE_R := 0.21
const LIGHT := Color(0.74, 0.58, 0.41)
const MIDTONE := Color(0.47, 0.34, 0.24)
const DARK := Color(0.24, 0.17, 0.12)
const VEIN := Color(0.45, 0.92, 0.5)

var level := 2
var spec: Dictionary
var HOLD := 0.0 # the charge ends, the drop starts
var HIT := 0.0 # the boulder lands (effect ticks)
var END := 0.0
var eye: Camera3D
var body_keys: Array = []
var _rocks: Array[Dictionary] = []
var _spikes: Array[Dictionary] = []
var _dust: Array[Dictionary] = []
var _grit: Array[Vector4] = []
var _arrive: PackedFloat32Array = []
var _c0 := Vector3.ZERO # the boulder's centre and radius at the impact
var _rad0 := 0.0
var _rock_mm := MultiMesh.new()
var _core_mm := MultiMesh.new()
var _spike_mm := MultiMesh.new()
var _puff_mm := MultiMesh.new()
var _grit_mm := MultiMesh.new()
var _crack_mm := MultiMesh.new()
var _crater_mm := MultiMesh.new()
var _rock_skin := ShaderMaterial.new()
var _core_skin := ShaderMaterial.new()
var _gather_cracks := ShaderMaterial.new()
var _crater_cracks := ShaderMaterial.new()
var _ring := ArrayMesh.new()
var _shadow := MeshInstance3D.new()
var _shadow_paint := StandardMaterial3D.new()


func _ready() -> void:
	var rock := load(ASSETS + "earth_rock.gdshader") as Shader
	for skin: ShaderMaterial in [_rock_skin, _core_skin]:
		skin.shader = rock
		skin.set_shader_parameter("light", LIGHT)
		skin.set_shader_parameter("mid", MIDTONE)
		skin.set_shader_parameter("dark", DARK)
		skin.set_shader_parameter("spin", 0.0)
		skin.set_shader_parameter("glow_until", 2.0) # the veins never cool on their own: glow.a drives them
		skin.set_shader_parameter("shrink_from", 1.0)
		skin.set_shader_parameter("lumpy", 0.42)
	_core_skin.set_shader_parameter("lumpy", 0.38)
	# the core shows only in the gaps between the chunks: darker, so the gaps read as deep seams with green light in them
	_core_skin.set_shader_parameter("light", MIDTONE)
	_core_skin.set_shader_parameter("mid", DARK)
	_core_skin.set_shader_parameter("dark", DARK * 0.7)
	_core_skin.set_shader_parameter("stretch", Vector3(1.0, 0.92, 1.0))
	_core_skin.set_shader_parameter("crumble_from", 0.55) # it caves in after the impact
	_core_skin.set_shader_parameter("chunks", 5.0)
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = ROCK_R
	rock_mesh.height = ROCK_R * 2.0
	rock_mesh.radial_segments = 6
	rock_mesh.rings = 3
	var core_mesh := SphereMesh.new()
	core_mesh.radius = CORE_R
	core_mesh.height = CORE_R * 2.0
	core_mesh.radial_segments = 9
	core_mesh.rings = 5
	_pool(_rock_mm, rock_mesh, _rock_skin, 160)
	_pool(_core_mm, core_mesh, _core_skin, 1)
	_pool(_grit_mm, rock_mesh, _rock_skin, 24)
	var spike := ShaderMaterial.new()
	spike.shader = load(ASSETS + "earth_spike.gdshader")
	for pair: Array in [["light", LIGHT], ["mid", MIDTONE], ["dark", DARK], ["glow", VEIN], ["glow_until", 0.5],
			["height", 1.0], ["base", 1.0], ["taper", 12.0], ["jag", 0.25], ["bend", 0.05], ["strata", 4.0],
			["erupt", 0.07], ["crumble_from", 0.66], ["chunks", 7.0]]:
		spike.set_shader_parameter(pair[0], pair[1])
	var column := CylinderMesh.new()
	column.top_radius = SPIKE_R
	column.bottom_radius = SPIKE_R
	column.height = 1.0
	column.radial_segments = 6
	column.rings = 3
	column.cap_top = false
	column.cap_bottom = false
	_pool(_spike_mm, column, spike, 48)
	var puff := ShaderMaterial.new()
	puff.shader = load(ASSETS + "puff.gdshader")
	puff.render_priority = -1
	puff.set_shader_parameter("light", Color(0.6, 0.48, 0.36))
	puff.set_shader_parameter("dark", Color(0.33, 0.24, 0.17))
	puff.set_shader_parameter("opacity", 0.8)
	puff.set_shader_parameter("soft_distance", 0.12)
	var quad := QuadMesh.new()
	_pool(_puff_mm, quad, puff, 260)
	var cracks := load(ASSETS + "earth_cracks.gdshader") as Shader
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	for pair: Array in [[_gather_cracks, _crack_mm, 7.0, 0.035, 0.0, -4], [_crater_cracks, _crater_mm, 11.0, 0.06, 0.3, -3]]:
		var skin: ShaderMaterial = pair[0]
		skin.shader = cracks
		skin.render_priority = pair[5]
		skin.set_shader_parameter("hot", VEIN)
		skin.set_shader_parameter("edge", Color(0.15, 0.1, 0.07))
		skin.set_shader_parameter("dirt", Color(0.5, 0.38, 0.27, 0.9))
		skin.set_shader_parameter("count", pair[2])
		skin.set_shader_parameter("width", pair[3])
		skin.set_shader_parameter("crater", pair[4])
		_pool(pair[1], plane, skin, 1).layers = GROUND # game: on the floor, under the actors
	var ring_paint := StandardMaterial3D.new()
	ring_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_paint.vertex_color_use_as_albedo = true
	ring_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring_paint.render_priority = 1
	var ring_node := MeshInstance3D.new()
	ring_node.mesh = _ring
	ring_node.material_override = ring_paint
	ring_node.custom_aabb = AABB(Vector3(-4, -1, -8), Vector3(18, 9, 16))
	ring_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring_node.layers = GROUND # game: on the floor, under the actors
	add_child(ring_node)
	var dark := PlaneMesh.new()
	dark.size = Vector2(2.0, 2.0)
	_shadow_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var radial := GradientTexture2D.new()
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(0.5, 0.5)
	radial.fill_to = Vector2(1.0, 0.5)
	radial.gradient = Gradient.new()
	radial.gradient.colors = PackedColorArray([Color(0, 0, 0, 1), Color(0, 0, 0, 0)])
	_shadow_paint.albedo_texture = radial
	_shadow.mesh = dark
	_shadow.material_override = _shadow_paint
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.position = CROWD + Vector3(0, 0.012, 0)
	_shadow.layers = GROUND # game: on the floor, under the actors
	add_child(_shadow)
	ground = true
	set_level(level) # game: the lamps are left out (see the header)


func _pool(mm: MultiMesh, mesh: Mesh, material: Material, count: int) -> MultiMeshInstance3D: # game: returns the node
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.instance_count = count
	mm.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	node.custom_aabb = AABB(Vector3(-4, -2, -9), Vector3(20, 12, 18))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Picks the charge level (0, 1, 2) and plans the whole cast for it.
## game: plans the gather for the full charge (Lv 3's earth); the drop waits for the release (_release).
func set_level(value: int) -> void:
	level = value
	spec = LEVEL[level]
	HOLD = NEVER
	HIT = NEVER
	END = NEVER
	_plan_rocks()
	_plan_dust()
	_build_body()

# ---------------------------------------------------------------- game: driven by the charge, the release and the field

const GROUND := preload("res://vfx/water/layers.gd").GROUND
const MAX_SHAKE_PX := 14.0 # feedback.gd max_shake_px: its offset is trauma² times this
const SHAKE_PX := 0.67 * 1.2 * 64.0 # the lab shake's typical offset per unit of amplitude, in game px
const NEVER := 1.0e9
const RANGE := 420.0 # px: the release's point range (the pack's boulder_N)
const WINDUP := 12.0 # the release's windup: its drop field spawns then (the lab's hitch, HOLD - 12 to HOLD)
const GROWN_AT := [60.0, 120.0, 190.0] # charge ticks: the lab's level sizes (its holds), as the pack's levels
const PLAN_HOLD := AIM + 190.0 # Lv 3's HOLD: the gather's launches are planned for the full charge
const GATHERED := PLAN_HOLD - 30.0 # where the lab's Lv 3 gather ends (its crush starts)

var _cut := NEVER # the charge tick of the release
var _from := Vector3.ZERO # where it was at the release
var _t := -1.0
var _big := true
var _hit_raw := -1.0
var _cancelled := false
var _post: ShaderMaterial


func update(s: Dictionary) -> void:
	_big = s.big
	freeze = 0.0
	if eye == null:
		eye = get_viewport().get_camera_3d()
	if _cancelled:
		visible = false
		return
	if _post == null:
		_post = screen_pass(load("res://vfx/spells/boulder/post.gdshader"))
	var field: Dictionary = s.field
	var t: float
	if not field.is_empty():
		if _cut >= NEVER:
			_release(maxi(int(s.level), 1) - 1, maxf(_t, 0.0))
		t = HOLD + float(field.age)
		position = at(field.pos) - CROWD
	elif int(s.level) > 0:
		if _cut >= NEVER:
			_from = position
			_release(int(s.level) - 1, maxf(_t, 0.0))
		t = _cut + float(s.t)
		position = _from.lerp(_over(s), smoothstep(0.0, WINDUP, float(s.t))) # to the release's point (it has point aim)
	else:
		t = float(s.t) # charging
		position = _over(s)
	if t >= HIT and _hit_raw < 0.0:
		_hit_raw = s.raw
		if _big:
			freeze = float(spec["freeze"])
	_t = t
	# raw: the lab's clip ticks, which run on through the freeze (none without Big hits)
	var raw := t
	if t >= HIT:
		raw = HIT + (float(s.raw) - _hit_raw) if _big else t + float(spec["freeze"])
	sample(t)
	screen.zoom = zoom(t) if _big else 1.0
	shake = sqrt(_amp(t, raw) * SHAKE_PX / MAX_SHAKE_PX)
	_draw_post(t, raw)


## Where the node stands for the aim point now (CROWD on it): the point within RANGE, or down the aim at the lab's
## crowd distance when there is no point aim (the charge).
func _over(s: Dictionary) -> Vector3:
	var to: Vector2 = s.aim_point - s.caster
	if to.length() < PX:
		to = Vector2(s.aim) * CROWD.x * PX
	return at(s.caster + to.limit_length(RANGE)) - CROWD


## The release at charge tick `cut` as Lv `value` + 1: the drop, the burst and the aftermath planned for that level.
func _release(value: int, cut: float) -> void:
	_cut = cut
	level = value
	spec = LEVEL[level]
	HOLD = cut + WINDUP
	HIT = HOLD + FALL
	END = HIT + AFTER
	var kept: Array[Dictionary] = []
	for rock_ in _rocks: # the earth that never tore free stays in the ground
		if float(rock_["launch"]) < cut:
			kept.append(rock_)
	var need: int = int(LEVEL[0]["rocks"]) - kept.size()
	for rock_ in _rocks: # a short charge: Lv 1's earth snaps up through the hitch
		if need <= 0:
			break
		if float(rock_["launch"]) >= cut:
			var quick: Dictionary = rock_.duplicate()
			quick["launch"] = cut + float(need % 4)
			quick["fly"] = WINDUP - 2.0 - float(need % 4)
			kept.append(quick)
			need -= 1
	_rocks = kept
	_arrive.clear()
	for rock_ in _rocks:
		_arrive.append(float(rock_["launch"]) + float(rock_["fly"]))
	_c0 = centre(HIT)
	_rad0 = radius(HIT)
	_plan_spikes()
	_plan_dust()


## The charge held by tick t: the charge's ticks, stopping at the release; a release before Lv 1's 60 ticks grows on
## to 60 through the hitch (the spec: Lv 1 is reached at once).
func _held(t: float) -> float:
	if _cut < GROWN_AT[0] and t > _cut:
		return lerpf(_cut, GROWN_AT[0], smoothstep(_cut, HOLD, t))
	return minf(t, _cut)


## The lab's level sizes (radius, base, gather) at the charge held by tick t: Lv 1's at 60 (growing to it from the
## first chunk), Lv 2's at 120, Lv 3's from 190.
func _grown(key: String, t: float) -> float:
	var held := _held(t)
	if held < GROWN_AT[0]:
		var first: float = LEVEL[0][key]
		return first * (0.24 + 0.76 * smoothstep(GATHER, GROWN_AT[0], held)) if key == "radius" else first
	for i in range(1, GROWN_AT.size()):
		if held < GROWN_AT[i]:
			var k: float = (held - GROWN_AT[i - 1]) / (GROWN_AT[i] - GROWN_AT[i - 1])
			return lerpf(float(LEVEL[i - 1][key]), float(LEVEL[i][key]), k)
	return float(LEVEL[2][key])


func cancel() -> void:
	_cancelled = true
	visible = false
	for cover in _passes:
		cover.visible = false


func finished() -> bool:
	return _cancelled or _t >= END


# The lab stage's post pass (game: on main's spell screen layer; the impact frames and the flash are Big hits).
func _draw_post(t: float, raw: float) -> void:
	if _post == null:
		return
	var frame: Vector2 = _passes[0].get_viewport_rect().size
	var state: Dictionary = post(t, raw)
	if not _big:
		state.impact = 0.0
		state.flash = 0.0
	_post.set_shader_parameter("centre", uv(to_global(focus(t))))
	_post.set_shader_parameter("aspect", frame.x / frame.y)
	for key: String in state:
		_post.set_shader_parameter(key, state[key])


func finish() -> float:
	return END


## Clip ticks to effect ticks: the effect holds at the impact for the level's freeze.
func warp(raw: float) -> float:
	if raw < HIT:
		return raw
	if raw < HIT + float(spec["freeze"]):
		return HIT
	return raw - float(spec["freeze"])


func unwarp(t: float) -> float:
	return t if t <= HIT else t + float(spec["freeze"])


func phase(t: float) -> String:
	if t < AIM:
		return "aim"
	if t < HOLD - COMPRESS:
		return "gather"
	if t < HOLD:
		return "compress"
	if t < HIT:
		return "drop"
	if t < HIT + 50.0:
		return "impact"
	return "aftermath"


# ---------------------------------------------------------------- the boulder

## How much of the earth has arrived (0..1), smoothed over each chunk's arrival.
func gathered(t: float) -> float:
	var sum := 0.0
	for a in _arrive:
		sum += smoothstep(a - 3.0, a + 5.0, t)
	return sum / maxf(_arrive.size(), 1.0)


## The boulder's radius: a small core at first, growing with the volume of earth gathered, crushed in at the end.
func radius(t: float) -> float:
	var r := _grown("radius", t) * smoothstep(GATHER - 6.0, GATHER + 14.0, _held(t)) # game: the level sizes by the charge held
	r *= 1.0 - 0.09 * smoothstep(HOLD - COMPRESS, HOLD - 6.0, t)
	if t >= HIT:
		r *= 1.0 - 0.15 * smoothstep(0.0, 6.0, t - HIT)
	return maxf(r, 0.0)


## Where the boulder's centre is: over the crowd, its underside at the level's base height; trembling as it is crushed,
## hitching up, then dropping onto the crowd.
func centre(t: float) -> Vector3:
	var r := radius(minf(t, HOLD))
	var hover := _grown("base", t) + r # game: the level heights by the charge held + 0.06 * sin(t * 0.07) * smoothstep(GATHER, GATHER + 30.0, t)
	var shiver := smoothstep(HOLD - COMPRESS, HOLD, t) * (0.0 if t >= HOLD else 1.0)
	var c := CROWD + Vector3(0.0, hover, 0.0) + Vector3(sin(t * 2.7), sin(t * 3.3 + 1.0), sin(t * 2.1 + 2.0)) * 0.025 * shiver
	c.y += 0.3 * float(spec["radius"]) * smoothstep(HOLD - HITCH, HOLD - 1.0, t)
	if t >= HOLD:
		var top := hover + 0.3 * float(spec["radius"])
		var k := clampf((t - HOLD) / FALL, 0.0, 1.0)
		c = CROWD + Vector3(0.0, lerpf(top, r * 0.72, pow(k, 2.2)), 0.0)
	if t >= HIT:
		c = CROWD + Vector3(0.0, r * 0.72 - r * 0.9 * smoothstep(HIT + 20.0, HIT + 120.0, t), 0.0)
	return c


## How bright the veins are: they warm as the earth gathers and blaze while it is crushed.
func veins(t: float) -> float:
	var v := 0.25 + 0.35 * gathered(t) + 0.5 * smoothstep(HOLD - COMPRESS, HOLD, t)
	if t >= HIT:
		v = 1.0 * exp(-(t - HIT) / 40.0) + 0.1
	return v


func _plan_rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2400 + level
	_rocks.clear()
	_arrive.clear()
	var n: int = spec["rocks"]
	var trip: Array = spec["trip"]
	var last: float = PLAN_HOLD - 30.0 + 6.0 - float(trip[1]) # game: Lv 3's full charge (the lab's 30-tick crush)
	var full: float = spec["radius"]
	var gather: float = spec["gather"]
	var typical := 2.0 * full / sqrt(float(n)) # chunk radius that just covers the shell
	# shell slots: a Fibonacci sphere, shuffled so the shell fills unevenly
	var slots: Array[Vector3] = []
	for i in range(n):
		var y := 1.0 - 2.0 * (i + 0.5) / n
		var a := i * 2.39996
		slots.append(Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)))
	for i in range(n - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var s := slots[i]
		slots[i] = slots[j]
		slots[j] = s
	for i in range(n):
		var k := pow(float(i) / maxf(n - 1, 1), 0.85) # launches crowd toward the end: ever more earth
		var launch := lerpf(GATHER, last, k) + rng.randf_range(-2.0, 2.0)
		var ang := rng.randf() * TAU
		var dist := lerpf(0.5, gather, sqrt(rng.randf()))
		var size := typical * lerpf(0.65, 1.25, k) * rng.randf_range(0.8, 1.2)
		var fly := rng.randf_range(float(trip[0]), float(trip[1]))
		var axis := Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5).normalized()
		_rocks.append({"ground": CROWD + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist), "launch": launch, "fly": fly,
				"size": size, "slot": slots[i], "axis": axis, "spin": rng.randf_range(1.5, 4.0) * (1.0 if rng.randf() < 0.5 else -1.0),
				"seed": rng.randf(), "side": rng.randf_range(-0.6, 0.6), "h": rng.randf(), "out": rng.randf()})
		_arrive.append(launch + fly)
	_grit.clear()
	for i in range(_grit_mm.instance_count): # grit falling off the underside: cycle, offset, size, seed
		_grit.append(Vector4(rng.randf_range(26.0, 44.0), rng.randf_range(0.0, 40.0), rng.randf_range(0.025, 0.05) * (0.6 + 0.4 * full), rng.randf()))


func _bez(a: Vector3, b: Vector3, c: Vector3, d: Vector3, k: float) -> Vector3:
	var u := 1.0 - k
	return a * u * u * u + b * 3.0 * u * u * k + c * 3.0 * u * k * k + d * k * k * k


## Chunk i at tick t: [position, basis (scaled), shown].
func rock(i: int, t: float) -> Array:
	var r: Dictionary = _rocks[i]
	var size: float = r["size"]
	var launch: float = r["launch"]
	var fly: float = r["fly"]
	var axis: Vector3 = r["axis"]
	var spin: float = r["spin"]
	var slot: Vector3 = r["slot"]
	var ground: Vector3 = r["ground"]
	if t < launch:
		return [ground, Basis(), false]
	if t < HIT:
		var tt := minf(t, launch + fly)
		var k := (tt - launch) / fly
		var c := centre(tt)
		var rad := radius(tt)
		var out := Vector3(ground.x - c.x, 0.0, ground.z - c.z)
		out = out.normalized() if out.length() > 0.01 else Vector3.RIGHT
		var side := out.cross(Vector3.UP) * float(r["side"])
		var p0 := ground + Vector3(0.0, -size * 0.6, 0.0)
		var p1 := ground + Vector3(0.0, 1.1 + 0.25 * c.y, 0.0) + side * 0.5
		var p2 := c + slot * (rad + 0.8) + out * 0.5 + side * 0.6
		var home := centre(t) + slot * radius(t) * 0.86 # stuck: rides with the boulder as it hitches and drops
		var at := _bez(p0, p1, p2, c + slot * rad * 0.86, pow(k, 1.5))
		if t >= launch + fly:
			at = home
		var turn := spin * (tt - launch) / 60.0 * TAU
		var grow := lerpf(0.5, 1.0, smoothstep(0.0, 0.3, k))
		return [at, Basis(axis, turn).scaled(Vector3.ONE * size * grow / ROCK_R), true]
	# the impact: the shell bursts outward and rains down round the crater; the underside stays, embedded
	var start := _c0 + slot * _rad0 * 0.86
	var settled := spin * fly / 60.0 * TAU
	if slot.y < -0.4:
		var sink := smoothstep(HIT + 70.0, HIT + 140.0, t)
		var at := Vector3(start.x, maxf(start.y, size * 0.2) - size * 1.4 * sink, start.z)
		return [at, Basis(axis, settled).scaled(Vector3.ONE * size / ROCK_R), sink < 0.99]
	var flat := Vector3(slot.x, 0.0, slot.z)
	flat = flat.normalized() if flat.length() > 0.05 else Vector3(cos(float(r["h"]) * TAU), 0.0, sin(float(r["h"]) * TAU))
	var impact: float = spec["impact"]
	var reach := lerpf(0.55 * impact, impact + 1.8, pow(float(r["out"]), 0.8))
	var up := lerpf(2.4, 6.0, float(r["h"])) * (0.7 + 0.3 * slot.y + 0.3)
	var y0 := start.y - size * 0.5
	var land := (up + sqrt(up * up + 2.0 * G * maxf(y0, 0.0))) / G
	var go := maxf(reach - Vector2(start.x - CROWD.x, start.z - CROWD.z).length(), 0.3) / land
	var s := (t - HIT) / 60.0
	var at: Vector3
	var turn := settled
	if s < land:
		at = start + flat * go * s
		at.y = start.y + up * s - 0.5 * G * s * s
		turn += spin * 2.0 * s * TAU
	else:
		var slide := 1.0 - exp(-(s - land) * 6.0)
		at = start + flat * (go * land + 0.35 * slide)
		at.y = size * 0.45
		turn += spin * 2.0 * land * TAU + 0.8 * slide
	var gone := smoothstep(HIT + land * 60.0 + 70.0, HIT + land * 60.0 + 110.0, t)
	at.y -= size * 1.2 * gone
	return [at, Basis(axis, turn).scaled(Vector3.ONE * size / ROCK_R), gone < 0.99]


func _draw_rocks(t: float) -> void:
	_rock_skin.set_shader_parameter("glow", Color(VEIN.r, VEIN.g, VEIN.b, 0.0)) # plain stone, as Cataclysm's rocks
	var zero := Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)
	for i in range(_rock_mm.instance_count):
		if i >= _rocks.size():
			_rock_mm.set_instance_transform(i, zero)
			continue
		var state := rock(i, t)
		_rock_mm.set_instance_transform(i, Transform3D(state[1], state[0]) if state[2] else zero)
		_rock_mm.set_instance_custom_data(i, Color(0.0, 0.5, float(_rocks[i]["seed"]), 1.0))
	# the core, filling the gaps between the chunks; it caves in after the impact
	var r := radius(t)
	var shown := r > 0.01 and t < HIT + 120.0
	var core_age := 0.4 if t < HIT else 0.55 + 0.45 * smoothstep(HIT + 8.0, HIT + 110.0, t)
	var squash := Vector3(1.0, 1.0, 1.0)
	if t >= HIT:
		var a := t - HIT
		squash = Vector3(1.18, 0.62 + 0.1 * exp(-a / 8.0), 1.18)
	_core_mm.set_instance_transform(0, Transform3D(Basis().scaled(squash * r * 0.84 / CORE_R), centre(t)) if shown else zero)
	_core_mm.set_instance_custom_data(0, Color(0.0, core_age, 0.37, 1.0))
	_core_skin.set_shader_parameter("glow", Color(VEIN.r, VEIN.g, VEIN.b, clampf(veins(t), 0.0, 1.0)))
	# grit falling off its underside while it hangs
	for i in range(_grit_mm.instance_count):
		var g := _grit[i]
		var on := t > GATHER + 20.0 and t < HOLD
		if not on:
			_grit_mm.set_instance_transform(i, zero)
			continue
		var phase_ := fmod(t + g.y, g.x) / g.x
		var c := centre(t - phase_ * g.x)
		var rr := radius(t - phase_ * g.x)
		var a := g.w * TAU
		var from := c + Vector3(cos(a) * rr * 0.6, -rr * 0.85, sin(a) * rr * 0.6)
		var s := phase_ * g.x / 60.0
		var at := from + Vector3(0.0, -0.5 * G * s * s * 0.6, 0.0)
		var size := g.z * (1.0 - smoothstep(0.85, 1.0, phase_))
		_grit_mm.set_instance_transform(i, Transform3D(Basis(Vector3(g.w, 1.0, 0.3).normalized(), t * 0.1).scaled(Vector3.ONE * size / ROCK_R), at) if at.y > 0.0 else zero)
		_grit_mm.set_instance_custom_data(i, Color(0.0, 0.5, g.w, 1.0))


# ---------------------------------------------------------------- the burst

func _plan_spikes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2410 + level
	_spikes.clear()
	var rings: Array = spec["rings"]
	var impact: float = spec["impact"]
	for k in range(rings.size()):
		var f := float(k) / maxf(rings.size() - 1, 1)
		var rr := impact * lerpf(0.42, 1.0, f)
		var count: int = rings[k]
		for j in range(count):
			var a := (j + rng.randf_range(-0.3, 0.3)) * TAU / count + k * 0.4
			var d := rr * rng.randf_range(0.9, 1.08)
			var at := CROWD + Vector3(cos(a) * d, 0.0, sin(a) * d)
			var h := float(spec["spike"]) * lerpf(1.0, 0.62, f) * rng.randf_range(0.75, 1.15)
			var tilt := lerpf(0.18, 0.5, f) + rng.randf_range(-0.08, 0.08)
			var away := Vector3(cos(a), 0.0, sin(a))
			_spikes.append({"at": at, "h": h, "w": h * rng.randf_range(0.17, 0.23), "axis": away.cross(Vector3.UP),
					"tilt": tilt, "start": HIT + 2.0 + d / SPIKE_SPEED, "seed": rng.randf(), "turn": rng.randf() * TAU})


func _draw_spikes(t: float) -> void:
	var zero := Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)
	for i in range(_spike_mm.instance_count):
		if i >= _spikes.size():
			_spike_mm.set_instance_transform(i, zero)
			continue
		var s: Dictionary = _spikes[i]
		var age := (t - float(s["start"])) / SPIKE_LIFE
		if age < 0.0 or age >= 1.0:
			_spike_mm.set_instance_transform(i, zero)
			continue
		var b := Basis(s["axis"], -float(s["tilt"])) * Basis(Vector3.UP, float(s["turn"]))
		var w: float = s["w"]
		_spike_mm.set_instance_transform(i, Transform3D(b.scaled_local(Vector3(w / SPIKE_R, float(s["h"]), w / SPIKE_R)), s["at"] - Vector3(0, 0.05, 0)))
		_spike_mm.set_instance_custom_data(i, Color(float(s["seed"]), age, 0.0, 1.0))


func _plan_dust() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2420 + level
	_dust.clear()
	for r in _rocks: # a puff where each chunk tears free
		_dust.append({"kind": 0, "at": r["ground"], "start": float(r["launch"]) - 2.0, "life": 40.0, "size": float(r["size"]) * 2.4, "seed": float(r["seed"])}) # game: the chunk's seed, so the release's re-plan keeps the puffs in the air
	for s in _spikes: # a jet of dust at each spike's foot
		_dust.append({"kind": 0, "at": s["at"] + Vector3(0, 0.2, 0), "start": float(s["start"]), "life": 60.0, "size": float(s["h"]) * 0.5, "seed": rng.randf()})
	var n: int = spec["dust"]
	var impact: float = spec["impact"]
	for j in range(n): # the dust wall rolling out from the impact
		var a := (j + rng.randf()) * TAU / n
		_dust.append({"kind": 1, "dir": Vector3(cos(a), 0.0, sin(a)), "from": float(spec["radius"]) * 0.8,
				"to": impact + rng.randf_range(0.4, 1.4), "start": HIT + rng.randf_range(0.0, 4.0), "life": rng.randf_range(80.0, 120.0),
				"size": rng.randf_range(0.7, 1.15) * (0.4 + 0.17 * impact), "seed": rng.randf(), "lift": rng.randf_range(0.1, 0.6)})


func _draw_dust(t: float) -> void:
	var zero := Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)
	for i in range(_puff_mm.instance_count):
		if i >= _dust.size():
			_puff_mm.set_instance_transform(i, zero)
			continue
		var d: Dictionary = _dust[i]
		var age := (t - float(d["start"])) / float(d["life"])
		if age < 0.0 or age >= 1.0:
			_puff_mm.set_instance_transform(i, zero)
			continue
		var at: Vector3
		var size: float = d["size"]
		if int(d["kind"]) == 0:
			at = d["at"] + Vector3(0.0, size * 0.35 + age * 0.3, 0.0)
		else:
			var run := 1.0 - pow(1.0 - minf(age * 2.2, 1.0), 3.0)
			var dist := lerpf(float(d["from"]), float(d["to"]), run)
			at = CROWD + (d["dir"] as Vector3) * dist + Vector3(0.0, size * 0.4 + float(d["lift"]) * age, 0.0)
			size *= lerpf(0.6, 1.3, run)
		_puff_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * size), at))
		_puff_mm.set_instance_custom_data(i, Color(float(d["seed"]), age, 0.0, 1.0))


func _draw_ground(t: float) -> void:
	var zero := Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)
	# the gather cracks: spreading through the charge, fading after the impact
	# game: the release is not known while the charge is held, so the cracks keep their own clock: they run out over
	# the lab's Lv 1 gather (0.9 of its hold) and grow with the gather area; after the impact they cool and fade on the
	# lab's beats (cooled by HIT + 60, fading from HIT + 20 to HIT + 90)
	var gather := _grown("gather", t)
	var age := 0.5 * clampf((t - GATHER) / (0.9 * (AIM + 60.0 - GATHER)), 0.0, 1.0) if t < HIT else 0.5 + 0.5 * (t - HIT) / 90.0
	if t < GATHER:
		age = -1.0
	_gather_cracks.set_shader_parameter("spread", 0.5)
	_gather_cracks.set_shader_parameter("ease", 1.4)
	_gather_cracks.set_shader_parameter("glow_until", 0.5 + 0.5 * 60.0 / 90.0)
	_gather_cracks.set_shader_parameter("fade_from", 0.5 + 0.5 * 20.0 / 90.0)
	_gather_cracks.set_shader_parameter("fade_to", 1.0)
	_gather_cracks.set_shader_parameter("hot", Color(0.15, 0.1, 0.07).lerp(VEIN, clampf(0.3 + veins(t), 0.0, 1.0)))
	var on := age >= 0.0 and age < 1.0
	_crack_mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * (gather + 0.4)), CROWD + Vector3(0, 0.01, 0)) if on else zero)
	_crack_mm.set_instance_custom_data(0, Color(0.31, clampf(age, 0.0, 1.0), 0.0, 1.0))
	# the crater: cracks running out from the impact
	var impact: float = spec["impact"]
	var a2 := (t - HIT) / (AFTER - 10.0)
	_crater_cracks.set_shader_parameter("spread", 0.08)
	_crater_cracks.set_shader_parameter("ease", 3.0)
	_crater_cracks.set_shader_parameter("glow_until", 0.65)
	_crater_cracks.set_shader_parameter("fade_from", 0.72)
	_crater_cracks.set_shader_parameter("fade_to", 1.0)
	var on2 := a2 >= 0.0 and a2 < 1.0
	_crater_mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * (impact + 0.8)), CROWD + Vector3(0, 0.015, 0)) if on2 else zero)
	_crater_mm.set_instance_custom_data(0, Color(0.73, clampf(a2, 0.0, 1.0), 0.0, 1.0))
	# the boulder's shadow, darker and tighter as it comes down
	var c := centre(t)
	var r := radius(t)
	var low := clampf(1.0 - (c.y - r) / 3.0, 0.0, 1.0)
	_shadow.visible = r > 0.01 and t < HIT + 6.0
	_shadow.scale = Vector3.ONE * r * lerpf(1.5, 1.1, low)
	_shadow_paint.albedo_color = Color(1, 1, 1, lerpf(0.35, 0.75, low))
	# the shock rings: a pale one and a green one racing out from the impact
	_ring.clear_surfaces()
	if t >= HIT and t < HIT + 26.0:
		var a := t - HIT
		var verts := PackedVector3Array()
		var colors := PackedColorArray()
		for pair: Array in [[0.0, Color(1.0, 0.95, 0.82)], [3.0, Color(VEIN.r, VEIN.g, VEIN.b)]]:
			var b: float = a - float(pair[0])
			if b < 0.0:
				continue
			var k := 1.0 - pow(1.0 - clampf(b / 22.0, 0.0, 1.0), 2.0)
			var rr := lerpf(float(spec["radius"]) * 0.8, impact + 2.6, k)
			var width := lerpf(0.35, 0.08, k)
			var col: Color = pair[1]
			col.a = 0.85 * (1.0 - k)
			var n := 64
			for j in range(n):
				var u0 := TAU * j / n
				var u1 := TAU * (j + 1) / n
				var p := [Vector3(cos(u0), 0, sin(u0)), Vector3(cos(u1), 0, sin(u1))]
				var q := [CROWD + p[0] * (rr - width) + Vector3(0, 0.04, 0), CROWD + p[0] * rr + Vector3(0, 0.04, 0),
						CROWD + p[1] * (rr - width) + Vector3(0, 0.04, 0), CROWD + p[1] * rr + Vector3(0, 0.04, 0)]
				for v in [q[0], q[1], q[2], q[2], q[1], q[3]]:
					verts.append(v)
					var cc := col
					if v == q[0] or v == q[2]:
						cc.a *= 0.2
					colors.append(cc)
		if verts.size() > 0:
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_COLOR] = colors
			_ring.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func sample(t: float) -> void:
	_draw_rocks(t)
	_draw_spikes(t)
	_draw_dust(t)
	_draw_ground(t) # game: the lamps are left out


# ---------------------------------------------------------------- camera and frame

## game: the lab's shake(t, raw) amplitude; the camera's trauma is set from it, the jitter is feedback's.
func _amp(t: float, raw: float) -> float:
	var big: float = spec["shake"]
	var amp := 0.003 + 0.012 * gathered(t) * (1.0 if t >= GATHER else 0.0) + 0.03 * smoothstep(HOLD - COMPRESS, HOLD, t) * (0.0 if t >= HOLD else 1.0)
	if t >= HOLD and t < HIT:
		amp = 0.02
	if t >= HIT:
		var a := t - HIT
		var rings: Array = spec["rings"]
		amp = big * exp(-a / 12.0) + 0.004
		for k in range(rings.size()): # an aftershock as each spike ring erupts
			var f := float(k) / maxf(rings.size() - 1, 1)
			var at := 2.0 + float(spec["impact"]) * lerpf(0.42, 1.0, f) / SPIKE_SPEED
			amp += big * 0.22 * exp(-pow(a - at, 2.0) / 18.0)
		if raw < HIT + float(spec["freeze"]):
			amp = big * 0.6
	return amp


## The camera's size over its rest size: creeping in while the earth gathers and while it is crushed, pulled back as it
## drops, punched in at the impact and kicked out past rest. Lv 3 only: the smaller levels hold the camera still.
func zoom(t: float) -> float:
	if not spec["big"]:
		return 1.0
	if t < HOLD:
		return 1.0 - 0.06 * smoothstep(GATHER, GATHERED, t) - 0.06 * smoothstep(HOLD - COMPRESS, HOLD, t) # game: GATHERED
	if t < HIT:
		return lerpf(0.88, 0.95, smoothstep(HOLD, HIT, t))
	var a := t - HIT
	return 1.05 - 0.05 * smoothstep(20.0, 140.0, a) - 0.16 * exp(-a / 4.0)


## Where the speed lines and colour split centre (world).
func focus(t: float) -> Vector3:
	if t < HIT:
		return centre(t)
	return CROWD + Vector3(0.0, 0.4, 0.0)


## What post.gdshader draws over the frame at effect tick t (raw: clip ticks, for the impact frames in the freeze).
## Speed lines are Lv 3's only, like its impact frames and zoom (owner review 2).
func post(t: float, raw: float) -> Dictionary:
	var out := _frame(t, raw)
	if not spec["big"]:
		out.lines = 0.0
	return out


func _frame(t: float, raw: float) -> Dictionary:
	var out := {"dark": 0.0, "tint": 0.0, "lines": 0.0, "clear": 0.22, "seed": floorf(raw / 3.0), "split": 0.0,
			"flash": 0.0, "impact": 0.0, "vignette": 0.25}
	if t < HOLD:
		var g := smoothstep(GATHER, GATHERED, t) # game: the gather's dimming on Lv 3's beats (the release is not known)
		var k := smoothstep(HOLD - COMPRESS, HOLD, t)
		out.dark = 0.12 * g + 0.4 * k
		out.tint = 0.12 * g * (1.0 - k)
		out.lines = 0.55 * k
		out.clear = lerpf(0.34, 0.2, k)
		out.vignette = 0.25 + 0.1 * g + 0.3 * k
		out.split = 0.006 * k
		return out
	if t < HIT:
		var k := smoothstep(HOLD, HIT, t)
		out.dark = 0.4 * (1.0 - k) + 0.2
		out.lines = 0.8
		out.clear = lerpf(0.2, 0.12, k)
		out.vignette = 0.5
		out.split = 0.008 + 0.012 * k
		return out
	var freeze: float = spec["freeze"]
	var g := raw - HIT
	if g < freeze and not spec["big"]:
		# the smaller levels: a hitstop on a flash, no impact frames
		out.flash = 0.5 - 0.06 * g
		out.lines = 0.7
		out.split = 0.015
		out.clear = 0.14
		return out
	if g < freeze:
		# Lv 3's impact frames: inverted, real, inverted, white, inverted, white
		var f := g / freeze * 12.0
		out.impact = 1.0 if f < 3.0 or (f >= 5.0 and f < 7.0) or (f >= 9.0 and f < 10.0) else 0.0
		out.flash = 0.85 if (f >= 7.0 and f < 9.0) or f >= 10.0 else 0.0
		out.dark = 0.3
		out.lines = 1.0
		out.split = 0.03
		out.clear = 0.1
		return out
	var a := t - HIT
	out.flash = 0.75 * exp(-a / 5.0)
	out.split = 0.025 * exp(-a / 10.0)
	out.lines = 0.9 * exp(-a / 14.0)
	out.tint = 0.18 * exp(-a / 40.0)
	out.clear = 0.1 + 0.2 * smoothstep(0.0, 20.0, a)
	out.vignette = 0.25
	return out


# game: the lab's crowd (_place_enemies, _struck, enemy(); _find_landing fed it) is left out: the core moves the
# enemies.


# ---------------------------------------------------------------- the caster

func _keyed(table: Array, t: float) -> Array:
	var i := 0
	while i < table.size() - 2 and t >= table[i + 1][0]:
		i += 1
	var u := clampf((t - table[i][0]) / (table[i + 1][0] - table[i][0]), 0.0, 1.0)
	var k: Array = [table[maxi(i - 1, 0)], table[i], table[i + 1], table[mini(i + 2, table.size() - 1)]]
	var out := []
	for field in range(1, table[0].size()):
		if k[1][field] is Vector3:
			out.append((k[1][field] as Vector3).cubic_interpolate(k[2][field], k[0][field], k[3][field], u))
		else:
			out.append(cubic_interpolate(k[1][field], k[2][field], k[0][field], k[3][field], u))
	return out


## The caster at tick t: [torso twist, forward lean (radians), right palm, left palm, squash]. The palms tremble with
## the strain as the earth gathers and while it is crushed.
func body(t: float) -> Array:
	var out := _keyed(body_keys, clampf(t, 0.0, body_keys[-1][0]))
	var strain := (0.3 * gathered(t) + smoothstep(HOLD - COMPRESS, HOLD, t)) * (0.0 if t >= HOLD else 1.0)
	var jitter := Vector3(sin(t * 2.3), sin(t * 3.1 + 1.0), sin(t * 2.7 + 2.0)) * 0.012 * strain
	out[2] += jitter
	out[3] -= jitter
	return out


## Key poses: the right palm thrusts up at the sky over the crowd and the left rises beside the head; both lift higher
## as the earth gathers; both fists clench overhead to crush it; both hammer down for the drop; back to guard.
func _build_body() -> void:
	var guard := [0.0, 0.0, Vector3(0.2, 0.4, 0.2), Vector3(0.2, 0.42, -0.2), 1.0]
	body_keys = [[0.0] + guard,
		[4.0] + guard,
		[AIM, 0.0, -0.1, Vector3(0.46, 0.95, 0.1), Vector3(0.08, 1.02, -0.2), 1.05], # palm up at the sky over the crowd
		[HOLD - COMPRESS, 0.0, -0.16, Vector3(0.4, 1.12, 0.12), Vector3(0.1, 1.14, -0.2), 1.06], # lifting the earth
		[HOLD - 8.0, 0.0, -0.2, Vector3(0.12, 1.16, 0.08), Vector3(0.12, 1.16, -0.08), 0.95], # fists clenched overhead
		[HOLD + 4.0, 0.0, 0.1, Vector3(0.4, 0.7, 0.1), Vector3(0.38, 0.72, -0.1), 1.0],
		[HIT, 0.0, 0.36, Vector3(0.44, 0.22, 0.1), Vector3(0.42, 0.24, -0.1), 0.86], # and hammered down
		[HIT + 40.0, 0.0, 0.26, Vector3(0.4, 0.28, 0.1), Vector3(0.38, 0.3, -0.12), 0.92],
		[HIT + 110.0] + guard,
		[HIT + 200.0] + guard]
