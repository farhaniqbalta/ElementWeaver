extends "res://vfx/spells/spell_effect.gd"
## M6.5b · Lightning: Lightning 06 · Thunder Javelin from the lab (lab/spikes/lightning-06-thunder-javelin/javelin_fx.gd
## at claude/brave-einstein-dm88aq b45d250, owner reviews 1-3; pending, its latest build per the owner's rule), driven by the game; the drawing code is the lab's,
## unchanged except where marked "game:". Effect ticks are the lab's: the hold's tick + AIM.
##   charge: the lightning action; the javelin grows through the lab's levels (drawn at 60 / 120 / 190 ticks of the
##       hold, the game's Lv 2 and Lv 3 at 120 and 190) with its pulses, magic circles, arcs and sky bolts; past 160 it
##       compresses, and holds compressed while the hold goes on;
##   wind-up: the lightning_N action's windup (10, the lab's WIND); throw: the fly field's life (11 / 10 / 9);
##   impact: the field's end (its burst is the game's damage): the level's freeze (Big hits; impact frames, zoom and
##       speed lines at Lv 3 only), the sky bolts, ground discharge, a bolt to each enemy inside the strike radius at
##       that tick, the trunk of lightning, the ground shattering up, cracks, rings, sparks, dust and the glassy scorch
##       (the game's scorch field is hidden under it).
## game: the frame is the caster's (+x down the aim) until the release; the javelin aims at the player's aim point.
## Left out (non-goals): the lab's crowd (enemy(): electrocuted, thrown) and the caster's poses (body()).

const ASSETS := "res://vfx/spells/javelin/"
const HERE := "res://vfx/spells/javelin/"
const J0 := Vector3(0.05, 2.3, 0.0) # where the javelin forms, over the caster's head
const AIM := 14.0
const COMPRESS := 30.0 # ticks of compressing at the end of the charge
const WIND := 10.0 # ticks of the wind-up
const AFTER := 210.0
const STEPS := [60.0, 120.0, 190.0] # hold ticks at which each level is reached
const LENGTHS := [1.4, 2.0, 2.8] # the javelin's length at each level, m
const G := 12.0
const MID := 0.4 # m, an enemy's middle above its feet
const ROCK_R := 0.2 # the slabs' and debris' rock mesh, scaled per instance
const PALM := Vector3(0.05, 1.18, 0.12) # game: the raised palm of the lab's pose (body() is left out)
const NEVER := 1.0e9
const MAX_SHAKE_PX := 14.0 # feedback.gd max_shake_px: its offset is trauma² times this
const SHAKE_PX := 0.67 * 1.2 * 64.0 # shake()'s typical offset per unit of amplitude, in game px
const CORE := Color(1.0, 1.0, 0.97)
const HALO := Color(1.0, 0.95, 0.45) # cool lemon
# per level: hold ticks, impact radius m, flight ticks, sky bolts stacked on the javelin (ticks after the impact), sky
# bolts in a ring round it, ground discharge arcs, fulgurite cracks, sparks, dust puffs, big (impact frames, camera
# zoom and speed lines: Lv 3 only), freeze ticks, camera shake m
const LEVEL := [
	{"name": "Lv 1", "hold": 60.0, "radius": 1.7, "flight": 11.0, "sky": [0.0], "ring": 0, "arcs": 7, "cracks": 7, "sparks": 40, "dust": 10, "big": false, "freeze": 3.0, "shake": 0.12},
	{"name": "Lv 2", "hold": 120.0, "radius": 2.5, "flight": 10.0, "sky": [0.0, 4.0], "ring": 3, "arcs": 11, "cracks": 10, "sparks": 70, "dust": 16, "big": false, "freeze": 5.0, "shake": 0.2},
	{"name": "Lv 3", "hold": 190.0, "radius": 3.4, "flight": 9.0, "sky": [0.0, 3.0, 7.0], "ring": 6, "arcs": 16, "cracks": 14, "sparks": 110, "dust": 24, "big": true, "freeze": 12.0, "shake": 0.3},
]

var level := 2
var spec: Dictionary
var HOLD := 0.0 # the charge ends, the wind-up starts
var THROW := 0.0 # the javelin leaves
var HIT := 0.0 # it strikes (effect ticks)
var END := 0.0
var D := Vector3.RIGHT # the throw's direction
var eye: Camera3D
var TARGET := Vector3(6.4, 0.0, 0.0) # where it strikes (game: the aim point, then the fly field)
var _paths := {} # game: _path's results, by its arguments
var enemies: Array[Vector3] = [] # game: the enemies inside the strike radius at the strike (local)
var _t := -1.0
var _start_tick := -1.0
var _released := false
var _hit_raw := -1.0
var _big := true
var _cancelled := false
var _cancel_t := 0.0
var _burn: MeshInstance3D
var _rv := PackedVector3Array() # the ribbons, rebuilt each tick
var _ruv := PackedVector2Array()
var _rc := PackedColorArray()
var _ri := PackedInt32Array()
var _bolts := ArrayMesh.new()
var _glows := MultiMesh.new()
var _circles := MultiMesh.new()
var _slabs := MultiMesh.new()
var _debris := MultiMesh.new()
var _slab_specs: Array[Dictionary] = []
var _debris_specs: Array[Dictionary] = []
var _spear := MeshInstance3D.new()
var _aura := MeshInstance3D.new()
var _spear_paint := ShaderMaterial.new()
var _aura_paint := ShaderMaterial.new()
var _puffs := MultiMesh.new()
var _scorch := ShaderMaterial.new()
var _charge_lamp := OmniLight3D.new()
var _flash_lamp := OmniLight3D.new()
var _n := {"glow": 0, "dust": 0, "circle": 0}


func _ready() -> void:
	var bolt := ShaderMaterial.new()
	bolt.shader = load(HERE + "bolt.gdshader")
	bolt.render_priority = 2
	var node := MeshInstance3D.new()
	node.mesh = _bolts
	node.material_override = bolt
	node.custom_aabb = AABB(Vector3(-6, -2, -8), Vector3(22, 16, 16))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var halo := ShaderMaterial.new()
	halo.shader = load(HERE + "glow.gdshader")
	halo.render_priority = 3
	_pool(_glows, QuadMesh.new(), halo, 260, true)
	var sigil := ShaderMaterial.new()
	sigil.shader = load(HERE + "magic_circle.gdshader")
	sigil.render_priority = 1
	var disc := QuadMesh.new()
	disc.size = Vector2(2.0, 2.0)
	_pool(_circles, disc, sigil, 3, false)
	var stone := ShaderMaterial.new() # the ground's slabs: Earth 01's rock shader in the arena's slate, lemon veins
	stone.shader = load(ASSETS + "earth_rock.gdshader")
	for pair: Array in [["light", Color(0.38, 0.37, 0.53)], ["mid", Color(0.22, 0.21, 0.33)], ["dark", Color(0.1, 0.1, 0.16)],
			["glow", Color(1.0, 0.95, 0.45, 1.0)], ["glow_until", 1.0], ["spin", 0.0], ["shrink_from", 1.0],
			["shrink_to", 1.0], ["lumpy", 0.3], ["upright", true], ["stretch", Vector3.ONE]]:
		stone.set_shader_parameter(pair[0], pair[1])
	var rock := SphereMesh.new()
	rock.radius = ROCK_R # the rock shader's veins are scaled for rocks this size
	rock.height = ROCK_R * 2.0
	rock.radial_segments = 7
	rock.rings = 3
	_pool(_slabs, rock, stone, 40, false)
	var grit: ShaderMaterial = stone.duplicate()
	grit.set_shader_parameter("lumpy", 0.45)
	_pool(_debris, rock, grit, 30, false)
	var spear := _build_spear()
	_spear_paint.shader = load(HERE + "javelin.gdshader")
	_spear.mesh = spear
	_spear.material_override = _spear_paint
	_spear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_spear)
	_aura_paint.shader = load(HERE + "javelin_aura.gdshader")
	_aura_paint.render_priority = 2
	_aura.mesh = _build_spear(0.6, false) # the wings stay crisp, outside the aura
	_aura.material_override = _aura_paint
	_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_aura)
	var dust := ShaderMaterial.new()
	dust.shader = load(ASSETS + "puff.gdshader")
	dust.render_priority = -1
	dust.set_shader_parameter("light", Color(0.5, 0.48, 0.52))
	dust.set_shader_parameter("dark", Color(0.2, 0.19, 0.24))
	dust.set_shader_parameter("opacity", 0.7)
	_pool(_puffs, QuadMesh.new(), dust, 40, false)
	_scorch.shader = load(HERE + "scorch.gdshader")
	_scorch.render_priority = -3
	var plane := PlaneMesh.new()
	plane.size = Vector2(5.0, 5.0)
	_burn = MeshInstance3D.new()
	_burn.mesh = plane
	_burn.material_override = _scorch
	_burn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_burn)
	_aim_at(TARGET)
	_charge_lamp.light_color = HALO
	_charge_lamp.omni_range = 4.0
	add_child(_charge_lamp)
	_flash_lamp.light_color = Color(1.0, 0.98, 0.82)
	_flash_lamp.omni_range = 8.0
	add_child(_flash_lamp)
	set_level(2)
	HOLD = NEVER
	THROW = NEVER
	HIT = NEVER
	END = NEVER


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
	node.custom_aabb = AABB(Vector3(-6, -2, -8), Vector3(22, 16, 16))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func set_level(value: int) -> void:
	level = value
	spec = LEVEL[level]
	D = (TARGET - J0).normalized()
	_scorch.set_shader_parameter("radius", float(spec["radius"]) * 0.45)


## game: where it strikes (local), and its scorch there.
func _aim_at(p: Vector3) -> void:
	TARGET = Vector3(p.x, 0.0, p.z)
	D = (TARGET - J0).normalized()
	_burn.position = TARGET + Vector3(0.0, 0.006, 0.0)
	_scorch.set_shader_parameter("at", Vector2(TARGET.x, TARGET.z))


func finish() -> float:
	return END


static func _h(x: float) -> float:
	var v := sin(x * 12.9898 + 4.1414) * 43758.5453
	return v - floorf(v)


# ---------------------------------------------------------------- the javelin

## The highest level reached by tick t (-1 before Lv 1), up to the cast's level.
func reached(t: float) -> int:
	var out := -1
	for k in range(level + 1):
		if t >= AIM + float(STEPS[k]):
			out = k
	return out


## How far the charge has come (0 at the aim, 1 at a full Lv 3 hold).
func progress(t: float) -> float:
	return clampf((minf(t, HOLD) - AIM) / float(STEPS[2]), 0.0, 1.0)


## The javelin's length at tick t: it forms, grows toward each level in turn and swells as each is reached.
func javelin_length(t: float) -> float:
	if t < AIM + 4.0:
		return 0.0
	var tt := minf(t, HOLD)
	var marks := [AIM] + STEPS.map(func(s: float) -> float: return AIM + s)
	var lens := [0.3 * float(LENGTHS[0])] + LENGTHS
	var out := float(lens[3])
	for k in range(3): # game: grown by the hold (min(t, HOLD)), whatever level it is cast at
		if tt <= float(marks[k + 1]):
			var u := (tt - float(marks[k])) / (float(marks[k + 1]) - float(marks[k]))
			out = lerpf(float(lens[k]), float(lens[k + 1]), 1.0 - pow(1.0 - u, 2.0))
			break
	for k in range(level + 1): # the pulse as a level is reached
		var at := AIM + float(STEPS[k])
		if t >= at:
			out *= 1.0 + 0.14 * sin(PI * clampf((t - at) / 12.0, 0.0, 1.0))
	return out * smoothstep(AIM + 4.0, AIM + 18.0, t)


func javelin_width(t: float) -> float:
	return 0.03 + 0.022 * javelin_length(minf(t, HOLD))


## Where the javelin is: [tail, tip], or [] once it is gone.
func javelin(t: float) -> Array:
	var length := javelin_length(t)
	if length <= 0.0 or t > HIT + 118.0:
		return []
	var c := J0 + Vector3(0.0, 0.04 * sin(t * 0.13), 0.0)
	var squeeze := smoothstep(HOLD - COMPRESS, HOLD, t) * (1.0 if t < HOLD else 0.0)
	c += Vector3(_h(t * 0.37) - 0.5, _h(t * 0.53) - 0.5, _h(t * 0.71) - 0.5) * 0.03 * squeeze
	if t < HOLD:
		return [c - D * length * 0.5, c + D * length * 0.5]
	var back := smoothstep(HOLD, THROW, t)
	c += -D * 0.45 * back + Vector3.UP * 0.12 * back
	var tip0 := c + D * length * 0.5
	if t < THROW:
		return [c - D * length * 0.5, tip0]
	var end := TARGET + D * length * 0.3 # the tip spears into the ground
	if t < HIT:
		var k := pow((t - THROW) / float(spec["flight"]), 1.15)
		var tip := (J0 - D * 0.45 + Vector3.UP * 0.12 + D * length * 0.5).lerp(end, k)
		return [tip - D * length, tip]
	# stuck in the ground, quivering
	var a := t - HIT
	var side := D.cross(Vector3.UP).normalized()
	var tail := end - D * length + side * 0.05 * sin(a * 1.7) * exp(-a / 18.0) + Vector3.UP * 0.03 * sin(a * 2.3) * exp(-a / 18.0)
	return [tail, end]


func launch_point() -> Vector3:
	return (J0 - D * 0.45 + Vector3.UP * 0.12) - D * javelin_length(HOLD) * 0.5


# ---------------------------------------------------------------- ribbons and bolts

## A ribbon along pts, facing the camera (or lying flat on the ground): w the core width (or widths per point), k the
## brightness (or per point), heat the halo pushed toward white.
func _ribbon(pts: PackedVector3Array, w: Variant, k: Variant, heat: float, flat := false) -> void:
	var n := pts.size()
	if n < 2:
		return
	var from := eye.global_position if eye else Vector3(3.0, 10.0, 12.0)
	var base := _rv.size()
	for i in range(n):
		var p := pts[i]
		var tangent := pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]
		var side: Vector3
		if flat:
			side = tangent.cross(Vector3.UP)
		else:
			side = tangent.cross(from - p)
		if side.length_squared() < 1e-10:
			side = Vector3.UP.cross(tangent) if not flat else Vector3.RIGHT
		side = side.normalized()
		var wi: float = (w as PackedFloat32Array)[i] if w is PackedFloat32Array else float(w)
		var ki: float = (k as PackedFloat32Array)[i] if k is PackedFloat32Array else float(k)
		var half := wi * 3.5
		var lift := Vector3(0.0, 0.015, 0.0) if flat else Vector3.ZERO
		_rv.append(p + side * half + lift)
		_rv.append(p - side * half + lift)
		_ruv.append(Vector2(0.0, -1.0))
		_ruv.append(Vector2(0.0, 1.0))
		_rc.append(Color(ki, heat, 0.0, 1.0))
		_rc.append(Color(ki, heat, 0.0, 1.0))
	for i in range(n - 1):
		var a := base + i * 2
		_ri.append_array([a, a + 1, a + 2, a + 2, a + 1, a + 3])


## Midpoint displacement between a and b, deterministic for the seed; flat keeps it on the ground.
func _path(a: Vector3, b: Vector3, seed: float, rough: float, flat := false) -> PackedVector3Array:
	# game: a path is a pure function of its arguments, and most are asked for again (a bolt keeps its shape 2 ticks, a
	# crack for good), so each is made once and kept: the same bolts for much less work.
	var key := [a, b, seed, rough, flat]
	var kept: Variant = _paths.get(key)
	if kept != null:
		return kept
	var pts := PackedVector3Array([a, b])
	var r := RandomNumberGenerator.new()
	r.seed = int(seed * 7919.0) + 17
	var amp := a.distance_to(b) * rough
	while amp > 0.012 and pts.size() < 129:
		var next := PackedVector3Array()
		for i in range(pts.size() - 1):
			var p := pts[i]
			var q := pts[i + 1]
			var dir := (q - p).normalized()
			var n1 := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
			var n2 := dir.cross(n1).normalized()
			var off := n1 * r.randf_range(-amp, amp)
			if flat:
				off.y = r.randf_range(0.0, amp * 0.15)
			else:
				off += n2 * r.randf_range(-amp, amp)
			next.append(p)
			next.append((p + q) * 0.5 + off)
		next.append(pts[pts.size() - 1])
		pts = next
		amp *= 0.5
	if _paths.size() > 600: # the aim moves while charging: old paths are never asked for again
		_paths.clear()
	_paths[key] = pts
	return pts


## Brightness over a bolt's life: strike, flicker, die (Lightning 01's steps).
static func _flicker(age: float, life: float) -> float:
	if age < 0.0 or age > life:
		return 0.0
	var steps := [1.0, 1.0, 0.35, 0.95, 0.5, 0.8, 0.25, 0.55, 0.15]
	return steps[mini(int(age / life * steps.size()), steps.size() - 1)]


## A bolt from a to b struck at tick born, living life ticks, re-shaped every 2 ticks, with branches and an after-image.
## reveal_ticks > 0: it races out from a over that many ticks.
func _bolt(t: float, born: float, life: float, a: Vector3, b: Vector3, seed: float, w: float, branches: int, rough: float,
		flat := false, heat := 0.0, reveal_ticks := 0.0) -> void:
	var age := t - born
	if age < 0.0 or age > life + 15.0:
		return
	var k := _flicker(age, life)
	if k <= 0.0:
		var ak := 1.0 - (age - life) / 15.0
		var last := _path(a, b, seed + floorf(life / 2.0), rough, flat)
		_ribbon(last, w * 0.5, 0.35 * ak, 0.0, flat)
		return
	var shape := floorf(age / 2.0)
	var pts := _path(a, b, seed + shape, rough, flat)
	if reveal_ticks > 0.0 and age < reveal_ticks:
		var keep := maxi(2, int(pts.size() * (age + 1.0) / (reveal_ticks + 1.0)))
		pts = pts.slice(0, keep)
	_ribbon(pts, w, k, heat, flat)
	var r := RandomNumberGenerator.new()
	r.seed = int((seed + shape) * 31.0) + 5
	var span := a.distance_to(b)
	var dir := (b - a).normalized()
	for i in range(branches):
		var j := r.randi_range(pts.size() / 5, maxi(pts.size() * 4 / 5, pts.size() / 5))
		var p := pts[mini(j, pts.size() - 1)]
		var n1 := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
		var n2 := dir.cross(n1).normalized()
		var off := n1 * r.randf_range(-1.0, 1.0) + (Vector3.ZERO if flat else n2 * r.randf_range(-1.0, 1.0))
		var bdir := (dir + off.normalized() * r.randf_range(0.6, 1.1)).normalized()
		if flat:
			bdir.y = 0.0
		var q := p + bdir.normalized() * span * r.randf_range(0.12, 0.3)
		_ribbon(_path(p, q, seed + shape + i * 13.0, 0.3, flat), w * 0.45, k * 0.8, heat, flat)


func _glow_at(p: Vector3, size: float, color: Color, strength: float) -> void:
	if _n.glow >= _glows.instance_count or strength <= 0.01:
		return
	_glows.set_instance_transform(_n.glow, Transform3D(Basis().scaled(Vector3.ONE * size), p))
	_glows.set_instance_color(_n.glow, Color(color.r, color.g, color.b, strength))
	_n.glow += 1


## A tall glow: a column of light.
func _column_at(p: Vector3, width: float, height: float, color: Color, strength: float) -> void:
	if _n.glow >= _glows.instance_count or strength <= 0.01:
		return
	_glows.set_instance_transform(_n.glow, Transform3D(Basis().scaled(Vector3(width, height, width)), p))
	_glows.set_instance_color(_n.glow, Color(color.r, color.g, color.b, strength))
	_n.glow += 1


func _puff_at(p: Vector3, size: float, age: float, seed: float) -> void:
	if _n.dust >= _puffs.instance_count or age < 0.0 or age >= 1.0:
		return
	_puffs.set_instance_transform(_n.dust, Transform3D(Basis().scaled(Vector3.ONE * size), p))
	_puffs.set_instance_custom_data(_n.dust, Color(seed, age, 0.0, 1.0))
	_n.dust += 1


# ---------------------------------------------------------------- drawing

## The javelin (review 2: a real body): a solid spear, its white-hot heart lemon toward the silhouette with pulses running
## to the point, inside an aura shell crawling with veins, a pommel, a collar and a barbed blade turned to the camera.
## Arcs wind round its shaft, it sheds sparks, and it materialises as it forms and breaks up when it is spent.
func _draw_javelin(t: float) -> void:
	_spear.visible = false
	_aura.visible = false
	var jv := javelin(t)
	if jv.is_empty():
		return
	var tail: Vector3 = jv[0]
	var tip: Vector3 = jv[1]
	var length := tail.distance_to(tip)
	if length < 0.02:
		return
	var w := javelin_width(t)
	var lv := maxi(reached(minf(t, HOLD)), 0)
	var fade := 1.0
	var heat := 0.35 + 0.65 * smoothstep(HOLD - COMPRESS, HOLD, t)
	var dissolve := 1.0 - smoothstep(AIM + 4.0, AIM + 34.0, t) # materialising
	if t >= HIT:
		var a := t - HIT
		fade = 1.0 - smoothstep(80.0, 115.0, a)
		heat = maxf(1.0 - a / 30.0, 0.25)
		dissolve = smoothstep(78.0, 112.0, a) # breaking up
	for k in range(level + 1): # a level reached: it flares
		var at := AIM + float(STEPS[k])
		if t >= at and t < at + 14.0:
			heat = 1.0
	var dir := (tip - tail) / length
	var from := eye.global_position if eye else Vector3(3.0, 10.0, 12.0)
	var side := dir.cross(from - (tail + tip) * 0.5) # the blade's width across the view
	if side.length_squared() < 1e-8:
		side = dir.cross(Vector3.UP)
	side = side.normalized()
	var up := side.cross(dir).normalized()
	var flicker := 0.85 + 0.15 * _flicker(fmod(t, 9.0), 9.0)
	_spear.visible = dissolve < 0.999
	_spear.transform = Transform3D(Basis(side * w, up * w, dir * length), tail)
	_spear_paint.set_shader_parameter("heat", heat)
	_spear_paint.set_shader_parameter("flow", t)
	_spear_paint.set_shader_parameter("dissolve", dissolve)
	var fat := 1.0 + 0.25 * smoothstep(HOLD - COMPRESS, HOLD, t) * (1.0 if t < HOLD else 0.0)
	_aura.visible = fade > 0.01
	_aura.transform = Transform3D(Basis(side * w * fat, up * w * fat, dir * length * 1.08), tail - dir * length * 0.04)
	_aura_paint.set_shader_parameter("strength", (0.75 + 0.35 * heat) * flicker * fade * (1.0 - 0.7 * dissolve))
	_aura_paint.set_shader_parameter("flow", t)
	_aura_paint.set_shader_parameter("shape", floorf(t / 2.0))
	# Lightning 01's halo strokes along it, round the body: a lemon band and a wide faint glow (its core is under the body)
	var axis := PackedVector3Array()
	var halo_w := PackedFloat32Array()
	for i in range(13):
		var u := i / 12.0
		axis.append(tail.lerp(tip, u))
		var head := smoothstep(0.68, 0.76, u) * (1.0 - smoothstep(0.82, 1.0, u))
		halo_w.append(w * (0.3 + 0.45 * head) * (1.0 - 0.8 * smoothstep(0.9, 1.0, u)) * smoothstep(0.0, 0.05, u) + 0.004)
	_ribbon(axis, halo_w, 0.75 * fade * flicker * (1.0 - dissolve), heat * 0.5)
	# arcs winding round the shaft (not the blade, so that its shape stays clean), tighter as it is compressed
	var wraps := 1 + lv + (1 if t >= HOLD - COMPRESS and t < HOLD else 0)
	var spin := t * 0.45
	var shape := floorf(t / 2.0)
	for j in range(wraps):
		var helix := PackedVector3Array()
		var radius := w * (1.6 + 0.4 * lv) * (1.0 - 0.3 * smoothstep(HOLD - COMPRESS, HOLD, t))
		var turns := 2.0 + j
		for i in range(21):
			var u := i / 20.0
			var ang := spin * (1.0 + 0.3 * j) + j * TAU / wraps + u * TAU * turns
			var r := radius * (0.7 + 0.6 * _h(shape * 1.9 + i + j * 7.0)) * sin(PI * u)
			helix.append(tail.lerp(tip, 0.06 + 0.64 * u) + (side * cos(ang) + up * sin(ang)) * r)
		_ribbon(helix, w * 0.12, (0.6 * _flicker(fmod(t + j * 3.0, 9.0), 9.0) + 0.25) * fade * (1.0 - dissolve), 0.3)
	# short crackles jumping off the blade's edges
	for j in range(1 + lv):
		var born := floorf((t + j * 2.0) / 5.0) * 5.0 - j * 2.0
		var key := j * 17.0 + born
		var edge := 1.0 if _h(key) < 0.5 else -1.0
		var u := 0.83 if _h(key + 1.0) < 0.6 else 0.746 # off the wing tips and their middle points
		var p := tail.lerp(tip, u) + side * edge * w * (3.3 if u > 0.8 else 2.6)
		var q := p + (side * edge * 0.25 + dir * (_h(key + 2.0) - 0.3) * 0.2 + up * (_h(key + 3.0) - 0.5) * 0.15)
		_bolt(t, born, 4.0, p, q, key, 0.012, 0, 0.35)
	# its light: a soft halo, smaller than before now that the body carries it
	_glow_at(tail.lerp(tip, 0.45), 0.3 + 0.18 * length, CORE, 0.2 * fade)
	_glow_at(tail.lerp(tip, 0.5), 0.5 + 0.55 * length, HALO, (0.1 + 0.1 * heat) * fade)
	# sparks shed off it
	for j in range(10 + 6 * lv):
		var cycle := 20.0 + 14.0 * _h(j * 2.3)
		var u := fmod(t + _h(j * 5.1) * cycle, cycle) / cycle
		var key := j * 13.0 + floorf((t + _h(j * 5.1) * cycle) / cycle) * 7.7
		var at := tail.lerp(tip, _h(key))
		var drift := Vector3(_h(key + 1.0) - 0.5, _h(key + 2.0) - 0.2, _h(key + 3.0) - 0.5) * 0.9 * u
		_glow_at(at + drift, 0.07, CORE.lerp(HALO, u), (1.0 - u) * fade)


## The spear's mesh (review 3), along +Z from the tail (0) to the point (1), across in units of the javelin's width:
## an eight-sided shaft with a diamond pommel and a collar, then the head: a ridged leaf blade (a diamond cross-section,
## widest a third of the way up, tapering to a fine point) with a forked lightning wing on each side, zigzagging out and
## forward from the collar to a sharp tip. Built once: the javelin's node scales it to its length and width. pad fattens
## it by a fixed amount all round, for the aura shell; wings false leaves the wings out.
const RATIO := 28.0 # about how many widths make a length, to keep the head's cross-sections square to it


func _build_spear(pad := 0.0, wings := true) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	# the shaft: rings of [along, radius]
	var shaft := [[0.0, 0.0], [0.03, 0.75], [0.06, 0.3], [0.09, 0.42], [0.66, 0.38], [0.672, 0.72], [0.70, 0.72],
			[0.712, 0.0]]
	var sides := 8
	for ring in shaft:
		for k in range(sides + 1):
			var a := TAU * k / sides + PI / sides
			var end := float(ring[1]) <= 0.0
			var r: float = float(ring[1]) + (0.0 if end else pad)
			verts.append(Vector3(cos(a) * r, sin(a) * r, ring[0]))
			norms.append(Vector3(cos(a), sin(a), 0.0))
			uvs.append(Vector2(float(k) / sides, ring[0]))
	for r in range(shaft.size() - 1):
		for k in range(sides):
			var a := r * (sides + 1) + k
			index.append_array([a, a + sides + 1, a + 1, a + 1, a + sides + 1, a + sides + 2])
	# the blade: [across, along, half-width, half-thickness]
	_sweep([[0.0, 0.69, 0.4, 0.38], [0.0, 0.725, 1.4, 0.55], [0.0, 0.765, 1.75, 0.6], [0.0, 0.84, 1.25, 0.45],
			[0.0, 0.92, 0.62, 0.26], [0.0, 1.0, 0.0, 0.0]], pad, verts, norms, uvs, index)
	# the two forked wings, zigzagging out and forward like a bolt
	for side_sign: float in ([-1.0, 1.0] if wings else []):
		var wing := [[0.35, 0.69, 0.46, 0.36], [1.8, 0.697, 0.42, 0.34], [1.35, 0.724, 0.4, 0.32], [2.6, 0.746, 0.34, 0.28],
				[2.15, 0.764, 0.28, 0.24], [3.3, 0.83, 0.0, 0.0]]
		for point in wing:
			point[0] = float(point[0]) * side_sign
		_sweep(wing, pad, verts, norms, uvs, index)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A diamond cross-section swept along points [across, along, half-width, half-thickness] in the spear's flat plane (the
## blade's edges in that plane, its ridge out of it), appended to the arrays. The last point is the tip.
func _sweep(points: Array, pad: float, verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array,
		index: PackedInt32Array) -> void:
	var base := verts.size()
	var n := points.size()
	for i in range(n):
		var p: Array = points[i]
		var q: Array = points[mini(i + 1, n - 1)]
		var o: Array = points[maxi(i - 1, 0)]
		var tangent := Vector2(float(q[0]) - float(o[0]), (float(q[1]) - float(o[1])) * RATIO).normalized()
		var across := Vector2(tangent.y, -tangent.x) # in widths: (x, z * RATIO)
		var tip := i == n - 1
		var wd: float = float(p[2]) + (0.0 if tip else pad)
		var th: float = float(p[3]) + (0.0 if tip else pad)
		var c := Vector3(p[0], 0.0, p[1])
		var e := Vector3(across.x, 0.0, across.y / RATIO)
		for corner: Array in [[e * wd, Vector3(across.x, 0.0, across.y)], [Vector3(0.0, th, 0.0), Vector3.UP],
				[-e * wd, -Vector3(across.x, 0.0, across.y)], [Vector3(0.0, -th, 0.0), Vector3.DOWN]]:
			verts.append(c + (corner[0] as Vector3))
			norms.append((corner[1] as Vector3).normalized())
			uvs.append(Vector2(0.25 * float(norms.size() % 4), float(p[1])))
	for i in range(n - 1):
		for k in range(4):
			var a := base + i * 4 + k
			var b := base + i * 4 + (k + 1) % 4
			index.append_array([a, a + 4, b, b, a + 4, b + 4])


## Magic circle k (one for each level reached): its centre, radius, and the tick the javelin's point passes through it.
func circle_at(k: int, t: float) -> Vector3:
	var back := smoothstep(HOLD, THROW, t)
	var length := javelin_length(minf(t, HOLD))
	return J0 + Vector3.UP * 0.12 * back + D * (length * 0.5 + 0.4 + 0.75 * k)


func circle_radius(k: int) -> float:
	return 0.5 + 0.18 * k


func pierced(k: int) -> float:
	var start := launch_point() + D * javelin_length(HOLD)
	var end := TARGET + D * javelin_length(HOLD) * 0.3
	var s := (circle_at(k, THROW) - start).dot(D) / maxf(start.distance_to(end), 0.01)
	return THROW + float(spec["flight"]) * pow(clampf(s, 0.0, 1.0), 1.0 / 1.15)


## The magic circles: each traces itself in over the 40 ticks before its level is reached and locks with a flash; they
## turn slowly, faster as the charge compresses, and flare in the wind-up; each bursts outward as the javelin pierces it.
func _draw_circles(t: float) -> void:
	# set across the throw, but turned half toward the camera so that they read as circles, not slivers
	var from_eye := (eye.global_position - J0).normalized() if eye else Vector3(0.0, 0.5, 0.87)
	var normal := (D + 1.3 * from_eye).normalized()
	var side := normal.cross(Vector3.UP).normalized()
	var up := side.cross(normal).normalized()
	var frame := Basis(side, up, normal)
	for k in range(level + 1):
		var done := AIM + float(STEPS[k])
		var from := done - 40.0
		if t < from:
			continue
		var reveal := clampf((t - from) / 40.0, 0.0, 1.0)
		reveal = 1.0 - pow(1.0 - reveal, 1.6)
		var lock := t - done
		var squeeze := smoothstep(HOLD - COMPRESS, HOLD, t) if t < HOLD else 1.0
		var strength := 0.55 + 0.25 * reveal + 0.2 * squeeze
		var heat := 0.2 + 0.5 * squeeze
		var size := circle_radius(k)
		if lock >= 0.0 and lock < 14.0: # locked: a flash and a pop
			strength += 1.2 * exp(-lock / 4.0)
			heat = maxf(heat, exp(-lock / 6.0))
			size *= 1.0 + 0.12 * sin(PI * lock / 14.0)
		if t >= HOLD and t < THROW:
			strength += 0.3 * smoothstep(HOLD, THROW, t)
		var spin := (t - from) * (0.012 + 0.004 * k) * (1.0 if k % 2 == 0 else -1.0) * (1.0 + 2.0 * squeeze)
		var burst := t - pierced(k)
		if burst >= 0.0:
			if burst > 16.0:
				continue
			var u := burst / 16.0
			strength = (strength + 1.5 * exp(-burst / 3.0)) * (1.0 - u)
			heat = 1.0
			size *= 1.0 + 0.7 * (1.0 - pow(1.0 - u, 2.0))
		var at := circle_at(k, t)
		if strength <= 0.01 or _n.circle >= _circles.instance_count:
			continue
		_circles.set_instance_transform(_n.circle, Transform3D(frame.scaled(Vector3(size, size, size)), at))
		_circles.set_instance_custom_data(_n.circle, Color(spin, strength, reveal, heat))
		_n.circle += 1
		if lock >= 0.0 and lock < 12.0:
			_glow_at(at, size * 2.4, CORE, 0.5 * exp(-lock / 4.0))
		if burst >= 0.0 and burst < 10.0:
			_glow_at(at, size * 2.6, HALO, 0.7 * (1.0 - burst / 10.0))
			for j in range(10): # sparks flung off the rim as it bursts
				var ang := j * TAU / 10.0 + k
				var p := at + (side * cos(ang) + up * sin(ang)) * size * (1.0 + 0.8 * burst / 10.0)
				_glow_at(p, 0.08, CORE, 1.0 - burst / 10.0)


## The gathering: arcs leaping up from the ground round the caster into the javelin, a tether from the raised palm, motes
## spiralling in, bolts from the sky from Lv 2, and a pulse as each level is reached.
func _draw_gather(t: float) -> void:
	if t < AIM + 4.0 or t >= HOLD + 4.0:
		return
	var jv := javelin(t)
	if jv.is_empty():
		return
	var tail: Vector3 = jv[0]
	var tip: Vector3 = jv[1]
	var c := (tail + tip) * 0.5
	var pr := progress(t)
	var lv := reached(t)
	# the tether: from the raised palm up into the javelin
	var hand: Vector3 = PALM + Vector3(0.0, 0.04, 0.0)
	_bolt(t, floorf(t / 10.0) * 10.0, 10.0, hand, tail.lerp(tip, 0.35), floorf(t / 10.0) * 3.3, 0.016, 1, 0.25)
	# arcs from the ground and, from Lv 2, the sky
	var slots := 6 + int(12.0 * pr)
	for slot in range(slots):
		var cycle := 16.0 + 18.0 * _h(slot * 1.3)
		var local := t - AIM + _h(slot * 7.1) * cycle
		var n := floorf(local / cycle)
		var age := fmod(local, cycle)
		var key := slot * 31.0 + n * 7.0
		var born := t - age
		if born < AIM + 4.0 or born >= HOLD:
			continue
		var to := tail.lerp(tip, lerpf(0.08, 0.62, _h(key + 1.0))) # into the shaft, clear of the head
		var from: Vector3
		if reached(born) >= 1 and _h(key + 2.0) < 0.3:
			from = Vector3(J0.x + (_h(key + 3.0) - 0.5) * 3.0, 7.0, (_h(key + 4.0) - 0.5) * 3.0)
			_bolt(t, born, 8.0, from, to, key, 0.03, 2, 0.18)
		else:
			var ang := _h(key + 5.0) * TAU
			from = Vector3(cos(ang), 0.0, sin(ang)) * lerpf(1.1, 2.6, _h(key + 6.0)) + Vector3(0.0, 0.02, 0.0)
			_bolt(t, born, 8.0, from, to, key, 0.02, 1, 0.22)
			if age < 8.0:
				_glow_at(from + Vector3(0.0, 0.05, 0.0), 0.45, HALO, 0.5 * (1.0 - age / 8.0))
	# motes spiralling in
	for j in range(12 + int(20.0 * pr)):
		var cycle := 36.0 + 20.0 * _h(j * 3.7)
		var u := fmod(t + _h(j * 1.9) * cycle, cycle) / cycle
		var ang := _h(j * 4.3) * TAU + u * 4.0
		var r := 1.6 * (1.0 - u)
		var p := c + Vector3(cos(ang) * r, (_h(j * 2.9) - 0.5) * 1.4 * (1.0 - u), sin(ang) * r)
		_glow_at(p, 0.06 + 0.04 * u, CORE.lerp(HALO, 0.5), 0.9 * sin(PI * u))
	# a level reached: a ring of light round the javelin, a flash and a burst of arcs
	for k in range(level + 1):
		var at := AIM + float(STEPS[k])
		var a := t - at
		if a < 0.0 or a > 26.0:
			continue
		var side := D.cross(Vector3.UP).normalized()
		var up := side.cross(D).normalized()
		var ring := PackedVector3Array()
		var rr := lerpf(0.2, 1.1 + 0.4 * k, 1.0 - pow(1.0 - a / 26.0, 2.0))
		for i in range(41):
			var ang := i * TAU / 40.0
			ring.append(c + (side * cos(ang) + up * sin(ang)) * rr * (0.94 + 0.12 * _h(floorf(a / 2.0) + i)))
		_ribbon(ring, 0.03, 1.0 - a / 26.0, 0.8)
		_glow_at(c, 1.4 + 0.4 * k, CORE, 0.7 * exp(-a / 5.0))
		for j in range(5 + 2 * k):
			var ang := j * TAU / (5 + 2 * k) + k
			var out := c + (side * cos(ang) + up * sin(ang)) * (0.9 + 0.4 * k) + D * (_h(j + k * 9.0) - 0.5) * 0.8
			_bolt(t, at, 9.0, c, out, j * 5.0 + k * 50.0, 0.022, 1, 0.25)


## The throw: a straight trail of light from where it left to where it is, a bolt spiralling round it, short branches.
func _draw_flight(t: float) -> void:
	if t < THROW or t > HIT + 26.0:
		return
	var jv := javelin(minf(t, HIT))
	if jv.is_empty():
		return
	var start := launch_point()
	var now: Vector3 = jv[0]
	var fade := 1.0 - smoothstep(HIT, HIT + 26.0, t)
	var pts := PackedVector3Array()
	var ks := PackedFloat32Array()
	for i in range(13):
		var u := i / 12.0
		pts.append(start.lerp(now, u))
		ks.append(fade * (0.25 + 0.75 * u))
	var w := javelin_width(HOLD)
	_ribbon(pts, w * 0.5, ks, 0.6)
	var dir := (now - start).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var up := side.cross(dir).normalized()
	var helix := PackedVector3Array()
	var shape := floorf(t / 2.0)
	var span := start.distance_to(now)
	for i in range(maxi(int(span * 6.0), 2)):
		var u := float(i) / maxf(span * 6.0 - 1.0, 1.0)
		var ang := u * span * 7.0 + shape
		helix.append(start.lerp(now, u) + (side * cos(ang) + up * sin(ang)) * (0.07 + 0.04 * _h(shape + i)))
	_ribbon(helix, w * 0.2, 0.8 * fade, 0.3)
	for j in range(5):
		var u := (j + 0.5) / 5.0
		var born := THROW + u * float(spec["flight"])
		var p := start.lerp(TARGET, u)
		var out := p + (side * (_h(j * 3.0) - 0.5) * 2.0 + up * (_h(j * 5.0) - 0.3)).normalized() * 0.6
		_bolt(t, born, 6.0, p, out, j * 9.0 + 3.0, 0.014, 0, 0.3)
	if t < HIT:
		_glow_at(now.lerp(jv[1], 0.5), 1.6, HALO, 0.6)


## The thunder: the sky answers the javelin, the ground discharges, cracks burn in, rings and sparks fly.
func _draw_impact(t: float) -> void:
	if t < HIT:
		return
	var a := t - HIT
	var rad: float = spec["radius"]
	var big: float = 1.0 + 0.35 * level
	var jv := javelin(t)
	var stuck: Vector3 = jv[0] if not jv.is_empty() else TARGET + Vector3.UP * 0.5
	# light: a dome over the strike, a white core, a pool on the ground, a column into the sky
	_glow_at(TARGET + Vector3(0.0, 0.5, 0.0), 1.5 * rad, HALO, 0.55 * exp(-a / 8.0))
	_glow_at(TARGET + Vector3(0.0, 0.35, 0.0), 0.6 * rad, CORE, 0.8 * exp(-a / 4.0))
	_glow_at(TARGET + Vector3(0.0, 0.05, 0.0), 1.3 * rad, HALO, 0.22 * exp(-a / 40.0))
	_column_at(TARGET + Vector3(0.0, 3.5, 0.0), 0.6 * big, 8.0, HALO, 0.5 * exp(-a / 12.0))
	_column_at(TARGET + Vector3(0.0, 3.5, 0.0), 0.2 * big, 8.0, CORE, 0.7 * exp(-a / 7.0))
	# the sky bolts stacked onto the javelin, and the ring round it
	var sky: Array = spec["sky"]
	for j in range(sky.size()):
		var at := HIT + float(sky[j])
		var top := stuck + Vector3((_h(j * 3.3) - 0.5) * 1.2, 9.0, (_h(j * 4.4) - 0.5) * 1.2)
		_bolt(t, at, 14.0, top, stuck, 100.0 + j * 17.0, 0.11 + 0.035 * level, 3, 0.14, false, 0.7)
		if t >= at and t < at + 10.0:
			_glow_at(stuck, 1.2 + 0.4 * level, CORE, 0.6 * (1.0 - (t - at) / 10.0))
	for j in range(int(spec["ring"])):
		var at := HIT + 6.0 + j * 2.5
		var ang := j * TAU / float(spec["ring"]) + 0.4
		var ground := TARGET + Vector3(cos(ang), 0.0, sin(ang)) * rad * 0.62
		_bolt(t, at, 11.0, ground + Vector3((_h(j) - 0.5) * 1.0, 8.5, (_h(j * 2.0) - 0.5) * 1.0), ground, 200.0 + j * 11.0, 0.08, 2, 0.15, false, 0.4)
		if t >= at and t < at + 12.0:
			_glow_at(ground + Vector3(0.0, 0.1, 0.0), 1.0, HALO, 0.5 * (1.0 - (t - at) / 12.0))
	# the ground discharging: bolts racing out along it to the impact radius, a second wave from Lv 2
	var arcs := int(spec["arcs"])
	for wave in range(1 if level == 0 else 2):
		for j in range(arcs):
			var ang := (j + 0.5 * wave + 0.3 * _h(j * 1.7)) * TAU / arcs
			var reach := rad * lerpf(0.7, 1.05, _h(j * 2.9 + wave)) * (1.0 - 0.3 * wave)
			var from := TARGET + Vector3(cos(ang), 0.0, sin(ang)) * 0.15
			var to := TARGET + Vector3(cos(ang), 0.0, sin(ang)) * reach
			_bolt(t, HIT + 1.0 + 3.0 * _h(j * 3.7) + 16.0 * wave, 20.0, from, to, 300.0 + j * 7.0 + wave * 70.0, 0.05, 2, 0.2, true, 0.5, 6.0)
	# fulgurite cracks burning into the ground: white, then lemon, cooling
	for j in range(int(spec["cracks"])):
		var ang := (j + 0.4 * _h(j * 5.3)) * TAU / float(spec["cracks"])
		var reach := rad * lerpf(0.4, 0.95, _h(j * 6.1))
		var crack := _path(TARGET, TARGET + Vector3(cos(ang), 0.0, sin(ang)) * reach, 500.0 + j, 0.25, true)
		var keep := maxi(2, int(crack.size() * clampf((a + 1.0) / 7.0, 0.0, 1.0)))
		var heat := exp(-a / 14.0)
		var k := (0.25 + 0.75 * exp(-a / 50.0)) * (1.0 - smoothstep(END - HIT - 40.0, END - HIT, a))
		_ribbon(crack.slice(0, keep), 0.018, k, heat, true)
	# shock rings: a fast white one and a wide lemon one
	for ring in [[14.0, rad + 0.5, 0.05, 1.0, 0.9], [30.0, rad * 1.6, 0.08, 0.6, 0.2]]:
		var life: float = ring[0]
		if a >= life:
			continue
		var k := 1.0 - pow(1.0 - a / life, 2.0)
		var rr := lerpf(0.3, float(ring[1]), k)
		var pts := PackedVector3Array()
		var shape := floorf(a / 2.0)
		for i in range(65):
			var ang := i * TAU / 64.0
			pts.append(TARGET + Vector3(cos(ang), 0.0, sin(ang)) * rr * (0.95 + 0.1 * _h(shape * 7.0 + i)))
		_ribbon(pts, float(ring[2]), float(ring[3]) * (1.0 - a / life), float(ring[4]), true)
	# sparks flung out
	for j in range(int(spec["sparks"])):
		var s := (a - 1.0 - 2.0 * _h(j * 0.9)) / 60.0
		if s < 0.0 or s > 1.0:
			continue
		var ang := _h(j * 1.3) * TAU
		var v := Vector3(cos(ang) * lerpf(2.0, 7.0, _h(j * 2.1)), lerpf(2.0, 7.5, _h(j * 3.1)), sin(ang) * lerpf(2.0, 7.0, _h(j * 2.1)))
		var p := TARGET + Vector3(0.0, 0.2, 0.0) + v * s - Vector3.UP * 0.5 * 9.8 * s * s
		if p.y > 0.0:
			_glow_at(p, 0.08, CORE.lerp(HALO, s * 1.5), (1.0 - s) * 1.2)
	# dust rolling out with the wide ring
	for j in range(int(spec["dust"])):
		var age := (a - 2.0 - 3.0 * _h(j * 2.2)) / 80.0
		var ang := j * TAU / float(spec["dust"]) + _h(j) * 0.4
		var r := rad * (0.5 + 0.7 * sqrt(maxf(age, 0.0)))
		_puff_at(TARGET + Vector3(cos(ang) * r, 0.2 + 0.4 * age, sin(ang) * r), lerpf(0.5, 1.0, _h(j * 3.0)) * (0.7 + 0.15 * level), age, _h(j * 4.0))
	# the javelin breaking up into sparks
	if a > 80.0 and a < 125.0 and not jv.is_empty():
		var u := (a - 80.0) / 45.0
		for j in range(24):
			var p: Vector3 = (jv[0] as Vector3).lerp(jv[1], _h(j * 1.7)) + Vector3(_h(j * 2.3) - 0.5, _h(j * 3.1), _h(j * 4.7) - 0.5) * 1.2 * u
			_glow_at(p, 0.07, CORE.lerp(HALO, u), (1.0 - u) * 0.9)
	# static crawling over the cracks as they cool
	if a > 20.0 and a < 170.0:
		for slot in range(3 + level):
			var cycle := 12.0 + 6.0 * _h(slot * 2.0)
			var n := floorf((a + _h(slot * 3.0) * cycle) / cycle)
			var born := HIT + n * cycle - _h(slot * 3.0) * cycle
			var key := slot * 41.0 + n * 9.0
			var ang := _h(key) * TAU
			var r0 := rad * lerpf(0.2, 0.8, _h(key + 1.0))
			var from := TARGET + Vector3(cos(ang), 0.0, sin(ang)) * r0
			var to := from + Vector3(cos(ang + 1.6), 0.0, sin(ang + 1.6)) * lerpf(0.3, 0.8, _h(key + 2.0))
			var fade := 1.0 - smoothstep(100.0, 170.0, a)
			if fade > 0.0:
				_bolt(t, born, 6.0, from, to, key, 0.012 * fade + 0.004, 1, 0.3, true)


## The thunder's central body (review 3): one massive trunk of lightning from the sky down through the javelin into the
## ground, striking with the impact and holding (24, 32, 40 ticks by level) before it flickers out. Thick and steady,
## barely jagged, re-shaped every 3 ticks; strands of lightning braid round it, flaring out at its foot; its foot burns.
func trunk(t: float) -> float:
	var a := t - HIT
	var hold := float([24.0, 32.0, 40.0][level])
	if a < 0.0 or a > hold + 14.0:
		return 0.0
	return (1.0 - smoothstep(hold, hold + 14.0, a)) * (0.82 + 0.18 * _flicker(fmod(a, 9.0), 9.0))


func _draw_trunk(t: float) -> void:
	if t < HIT:
		return
	var a := t - HIT
	var k := trunk(t)
	if k <= 0.0:
		return
	var top := TARGET + Vector3(-0.35, 11.0, 0.25)
	var foot := TARGET + Vector3(0.0, 0.02, 0.0)
	var width := float([0.16, 0.23, 0.32][level]) * (1.0 + 0.7 * exp(-a / 4.0)) * (0.55 + 0.45 * k)
	var shape := floorf(a / 3.0)
	var trunk := _path(top, foot, 900.0 + shape, 0.045)
	_ribbon(trunk, width, k, 1.0)
	var r := RandomNumberGenerator.new()
	r.seed = int(shape) * 13 + 7
	for i in range(2 + level): # short branches off it
		var j := r.randi_range(trunk.size() / 6, trunk.size() * 3 / 4)
		var p := trunk[j]
		var out := p + Vector3(r.randf_range(-1.0, 1.0), r.randf_range(-0.9, -0.2), r.randf_range(-1.0, 1.0)) * r.randf_range(0.8, 1.8)
		_ribbon(_path(p, out, 950.0 + shape * 5.0 + i, 0.25), width * 0.3, k * 0.8, 0.6)
	# strands braided round it, flaring out at its foot
	var n := 3 + level
	for j in range(n):
		var strand := PackedVector3Array()
		var m := trunk.size()
		for i in range(m):
			var u := float(i) / float(m - 1) # 0 top, 1 foot
			var ang := a * 0.35 * (1.0 if j % 2 == 0 else -1.0) + j * TAU / n + u * 7.0
			var rad := (0.18 + 0.12 * level) * sin(PI * minf(u * 1.6, 1.0)) + 0.9 * pow(u, 6.0) * (0.6 + 0.2 * level)
			rad *= 0.8 + 0.4 * _h(shape * 3.0 + i + j * 11.0)
			strand.append(trunk[i] + Vector3(cos(ang), 0.0, sin(ang)) * rad)
		_ribbon(strand, 0.035 + 0.01 * level, k * (0.5 + 0.5 * _flicker(fmod(a + j * 2.0, 7.0), 7.0)), 0.5)
	# its foot burning, its light up the column
	_glow_at(foot + Vector3(0.0, 0.15, 0.0), 1.6 + 0.5 * level, CORE, 0.85 * k)
	_glow_at(foot + Vector3(0.0, 0.1, 0.0), 3.0 + 0.8 * level, HALO, 0.4 * k)
	_column_at(TARGET + Vector3(0.0, 5.0, 0.0), width * 7.0, 11.0, HALO, 0.35 * k)


## The ground shattering up (review 3): rings of slabs of the ground burst up out of it round the strike (one ring for
## Lv 1, two for Lv 2, three for Lv 3, the ring nearest the javelin first, the shock running outward), heaved up and
## tipped outward like a buckled crater rim, hot lemon veins in them cooling; they shudder, settle part way over the
## aftermath and sink away at the end. Rock debris is flung out tumbling and lands round them.
func _place_shatter() -> void:
	_slab_specs.clear()
	_debris_specs.clear()
	var r := RandomNumberGenerator.new()
	r.seed = 4406 + level
	var rings := [[7, 0.8, 0.42, 0.75, 0.95], [10, 1.6, 0.48, 0.5, 0.7], [13, 2.45, 0.52, 0.3, 0.5]]
	for ring in range(level + 1):
		var spec_r: Array = rings[ring]
		var count: int = spec_r[0]
		for i in range(count):
			var ang := (i + r.randf_range(-0.25, 0.25)) * TAU / count + ring * 0.37
			var radial := Vector3(cos(ang), 0.0, sin(ang))
			_slab_specs.append({"at": TARGET + radial * float(spec_r[1]) * r.randf_range(0.9, 1.12),
					"radial": radial, "size": float(spec_r[2]) * r.randf_range(0.8, 1.2),
					"rise": float(spec_r[3]) * r.randf_range(0.75, 1.25) * (0.8 + 0.2 * level),
					"tilt": float(spec_r[4]) * r.randf_range(0.75, 1.2), "yaw": r.randf_range(-0.35, 0.35),
					"born": HIT + 1.0 + ring * 2.5 + r.randf() * 1.5, "seed": r.randf(), "ring": ring})
	for i in range([10, 18, 28][level]):
		var ang := r.randf() * TAU
		var radial := Vector3(cos(ang), 0.0, sin(ang))
		_debris_specs.append({"from": TARGET + radial * r.randf_range(0.2, 0.9) + Vector3(0.0, 0.1, 0.0),
				"v": radial * r.randf_range(2.0, 5.5) + Vector3.UP * r.randf_range(3.0, 7.5),
				"size": r.randf_range(0.06, 0.15), "born": HIT + 1.0 + r.randf() * 4.0, "seed": r.randf(),
				"axis": Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized(),
				"spin": r.randf_range(0.2, 0.5)})


func _draw_shatter(t: float) -> void:
	var count := 0
	for b in _slab_specs:
		var age := t - float(b["born"])
		if age < 0.0:
			continue
		var x := clampf(age / 7.0, 0.0, 1.0)
		var e := 1.0 + 2.4 * pow(x - 1.0, 3.0) + 1.4 * pow(x - 1.0, 2.0) # bursts up, overshoots, settles
		var settle := smoothstep(110.0, 190.0, t - HIT)
		var sink := smoothstep(END - 60.0, END, t)
		var size: float = b["size"]
		var height := lerpf(-0.6 * size, float(b["rise"]) * (1.0 - 0.7 * settle), e) - sink * (float(b["rise"]) + size)
		var tilt := float(b["tilt"]) * e * (1.0 - 0.4 * settle)
		var shudder := 0.04 * exp(-age / 10.0) * sin(age * 2.7 + float(b["seed"]) * 20.0)
		var radial: Vector3 = b["radial"]
		var basis := Basis(Vector3.UP.cross(radial).normalized(), tilt + shudder) * Basis(Vector3.UP, float(b["yaw"]) - atan2(radial.z, radial.x))
		basis = basis * Basis().scaled(Vector3(1.0, 0.5, 1.4) * size / ROCK_R) # thick plates, long along the ring
		var at: Vector3 = b["at"]
		_slabs.set_instance_transform(count, Transform3D(basis, at + Vector3.UP * height))
		_slabs.set_instance_custom_data(count, Color(0.0, clampf((t - HIT) / 150.0, 0.0, 1.0), float(b["seed"]), 1.0))
		count += 1
	_slabs.visible_instance_count = count
	count = 0
	for d in _debris_specs:
		var s := (t - float(d["born"])) / 60.0
		if s < 0.0:
			continue
		var v: Vector3 = d["v"]
		var from: Vector3 = d["from"]
		var size: float = d["size"]
		var land := (v.y + sqrt(v.y * v.y + 2.0 * G * (from.y - size * 0.5))) / G
		var p: Vector3
		var turn: float
		if s < land:
			p = from + v * s - Vector3.UP * 0.5 * G * s * s
			turn = s * 60.0 * float(d["spin"])
		else:
			var roll := 1.0 - exp(-(s - land) * 6.0)
			p = from + Vector3(v.x, 0.0, v.z) * (land + 0.12 * roll)
			p.y = size * 0.4
			turn = land * 60.0 * float(d["spin"]) + roll * 2.0
		p.y -= smoothstep(END - 60.0, END, t) * size * 2.0
		_debris.set_instance_transform(count, Transform3D(Basis(d["axis"], turn).scaled(Vector3.ONE * size / ROCK_R), p))
		_debris.set_instance_custom_data(count, Color(0.0, clampf((t - HIT) / 90.0, 0.0, 1.0), float(d["seed"]), 1.0))
		count += 1
	_debris.visible_instance_count = count


## The enemies: a bolt from the ground discharge jumps to each one inside the impact radius (game: those the strike
## hit, where they stood; their electrocuted look is left out).
func _draw_zaps(t: float) -> void:
	if t < HIT:
		return
	for i in range(enemies.size()):
		var at: Vector3 = enemies[i]
		var te := zapped(i)
		var dir := (at - TARGET).normalized()
		_bolt(t, te, 12.0, TARGET + dir * 0.3 + Vector3(0.0, 0.05, 0.0), at + Vector3(0.0, MID, 0.0), 600.0 + i * 13.0, 0.042, 1, 0.22, false, 0.5)


func _lights(t: float) -> void:
	var jv := javelin(t)
	_charge_lamp.light_energy = 0.0
	if not jv.is_empty() and t < HIT:
		_charge_lamp.position = ((jv[0] as Vector3) + (jv[1] as Vector3)) * 0.5
		_charge_lamp.light_energy = (0.6 + 2.2 * progress(t)) * (0.8 + 0.2 * sin(t * 1.7))
	var f := 0.0
	if t >= HIT:
		var a := t - HIT
		f = 6.0 * exp(-a / 8.0)
		for s in spec["sky"]:
			var b := a - float(s)
			if b >= 0.0:
				f += 5.0 * exp(-b / 4.0)
	for k in range(level + 1):
		var b := t - AIM - float(STEPS[k])
		if b >= 0.0 and b < 20.0:
			f = maxf(f, 3.0 * exp(-b / 5.0))
			_flash_lamp.position = J0
	if t >= HIT:
		_flash_lamp.position = TARGET + Vector3(0.0, 1.2, 0.0)
		f += 3.0 * trunk(t) # the trunk keeps the ground lit while it holds
	_flash_lamp.light_energy = f


func sample(t: float) -> void:
	_n.glow = 0
	_n.dust = 0
	_n.circle = 0
	_rv.clear()
	_ruv.clear()
	_rc.clear()
	_ri.clear()
	_draw_gather(t)
	_draw_circles(t)
	_draw_javelin(t)
	_draw_flight(t)
	_draw_impact(t)
	_draw_trunk(t)
	_draw_shatter(t)
	_draw_zaps(t)
	_bolts.clear_surfaces()
	if not _ri.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _rv
		arrays[Mesh.ARRAY_TEX_UV] = _ruv
		arrays[Mesh.ARRAY_COLOR] = _rc
		arrays[Mesh.ARRAY_INDEX] = _ri
		_bolts.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var a := t - HIT
	_scorch.set_shader_parameter("amount", 0.0 if a < 0.0 else smoothstep(0.0, 4.0, a) * (1.0 - smoothstep(END - 40.0, END, t)))
	_scorch.set_shader_parameter("heat", 0.0 if a < 0.0 else exp(-a / 60.0))
	_glows.visible_instance_count = _n.glow
	_circles.visible_instance_count = _n.circle
	_puffs.visible_instance_count = _n.dust
	_lights(t)


# ---------------------------------------------------------------- camera and frame

## The camera's size over its rest size: creeping in as the charge builds, pulled back for the throw, punched in at the
## impact and kicked out past rest. Lv 3 only: the smaller levels hold the camera still.
func zoom(t: float) -> float:
	if not spec["big"]:
		return 1.0
	if t < HOLD:
		return 1.0 - 0.07 * progress(t) - 0.05 * smoothstep(HOLD - COMPRESS, HOLD, t)
	if t < HIT:
		return lerpf(0.88, 0.97, smoothstep(HOLD, HIT, t))
	var a := t - HIT
	return 1.05 - 0.05 * smoothstep(20.0, 140.0, a) - 0.16 * exp(-a / 4.0)


## Where the speed lines and colour split centre (world).
func focus(t: float) -> Vector3:
	if t < HIT:
		var jv := javelin(t)
		if not jv.is_empty():
			return jv[1]
		return J0
	return TARGET + Vector3(0.0, 0.4, 0.0)


## What post.gdshader draws over the frame at effect tick t (raw: clip ticks, for the impact frames in the freeze).
## Speed lines are Lv 3's only, like its impact frames and zoom.
func post(t: float, raw: float) -> Dictionary:
	var out := _frame(t, raw)
	if not spec["big"]:
		out.lines = 0.0
	return out


func _frame(t: float, raw: float) -> Dictionary:
	var out := {"dark": 0.0, "tint": 0.0, "lines": 0.0, "clear": 0.22, "seed": floorf(raw / 3.0), "split": 0.0,
			"flash": 0.0, "impact": 0.0, "vignette": 0.25}
	for k in range(level + 1):
		var b := t - AIM - float(STEPS[k])
		if b >= 0.0 and b < 20.0:
			out.flash = maxf(out.flash, 0.12 * exp(-b / 4.0))
	if t < HOLD:
		var g := progress(t)
		var k := smoothstep(HOLD - COMPRESS, HOLD, t)
		out.dark = 0.3 * g + 0.12 * k # the storm gathering
		out.tint = 0.1 * g
		out.lines = 0.3 * k
		out.clear = lerpf(0.34, 0.2, k)
		out.vignette = 0.25 + 0.15 * g + 0.2 * k
		out.split = 0.005 * k
		return out
	if t < HIT:
		var k := smoothstep(HOLD, HIT, t)
		out.dark = lerpf(0.3 * progress(HOLD) + 0.12, 0.2, k)
		out.lines = 0.85 if t >= THROW else 0.6
		out.clear = lerpf(0.2, 0.12, k)
		out.vignette = 0.5
		out.split = 0.006 + 0.014 * k
		return out
	var freeze: float = spec["freeze"]
	var g := raw - HIT
	if g < freeze and not spec["big"]:
		# the smaller levels: a hitstop on a flash, no impact frames
		out.flash = 0.5 - 0.06 * g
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
	out.flash = 0.6 * exp(-a / 5.0)
	for s in spec["sky"]: # each sky bolt lights the frame again
		var b := a - float(s)
		if b > 0.0:
			out.flash = maxf(out.flash, 0.3 * exp(-b / 3.0))
	out.flash = maxf(out.flash, 0.1 * trunk(t)) # the trunk's light, flickering
	out.split = 0.025 * exp(-a / 10.0)
	out.lines = 0.9 * exp(-a / 14.0)
	out.tint = 0.2 * exp(-a / 40.0)
	out.dark = 0.15 * exp(-a / 30.0)
	out.clear = 0.1 + 0.2 * smoothstep(0.0, 20.0, a)
	out.vignette = 0.25
	return out


# ---------------------------------------------------------------- enemies

## When the ground discharge jumps to enemy i (effect ticks): the nearer, the sooner.
func zapped(i: int) -> float:
	var at: Vector3 = enemies[i]
	var dist := Vector2(at.x - TARGET.x, at.z - TARGET.z).length()
	return HIT + 2.0 + 8.0 * dist / float(spec["radius"])


# ---------------------------------------------------------------- game: driven by the cast

func update(s: Dictionary) -> void:
	freeze = 0.0
	_big = s.big
	if eye == null:
		eye = get_viewport().get_camera_3d()
	if _start_tick < 0.0:
		_start_tick = float(s.tick) - float(s.t)
	var t := float(s.tick) - _start_tick + AIM
	_t = t
	if _cancelled:
		_fizzle(t)
		return
	var field: Dictionary = s.field
	if not _released:
		position = at(s.caster)
		rotation.y = -Vector2(s.aim).angle()
		var point: Vector2 = s.get("aim_point", s.caster)
		if point.distance_to(s.caster) < PX: # no point aim yet: at the lab's crowd distance down the aim
			point = Vector2(s.caster) + Vector2(s.aim) * 6.4 * PX
		_aim_at(to_local(at(point)))
		if int(s.level) > 0: # released: the level action's windup is the lab's wind-up
			_released = true
			set_level(int(s.level) - 1)
			HOLD = t - (float(s.t) if String(s.action).begins_with("lightning_") else 0.0)
		else: # charging: the release is always just ahead; full at Lv 3, then held compressed
			HOLD = maxf(AIM + float(STEPS[2]), t + 1.0)
		THROW = HOLD + WIND
		HIT = THROW + float(spec["flight"])
		END = HIT + AFTER
	if not field.is_empty() and _hit_raw < 0.0:
		_aim_at(to_local(at(field.pos)))
		THROW = t - float(field.age)
		HIT = THROW + float(spec["flight"])
		END = HIT + AFTER
	if float(s.field_gone) >= 0.0 and _hit_raw < 0.0:
		_hit_raw = s.raw
		HIT = float(s.field_gone) - _start_tick + AIM
		END = HIT + AFTER
		if _big:
			freeze = float(spec["freeze"])
		_place_shatter() # game: round where it struck, from the strike's tick (the lab places it at set_level)
		var rad: float = spec["radius"]
		for e: Vector2 in s.enemies:
			var p := to_local(at(e))
			if Vector2(p.x - TARGET.x, p.z - TARGET.z).length() < rad:
				enemies.append(Vector3(p.x, 0.0, p.z))
	# raw: the lab's clip ticks, which run on through the freeze (none without Big hits)
	var raw := t
	if t >= HIT and _hit_raw >= 0.0:
		raw = HIT + (float(s.raw) - _hit_raw) if _big else t + float(spec["freeze"])
	sample(t)
	var st := post(t, raw)
	if not _big: # game: the flash and the impact frames are Big hits
		st.flash = 0.0
		st.impact = 0.0
	for k in ["tint", "lines", "clear", "seed", "flash", "impact", "vignette"]:
		screen[k] = st[k]
	screen.p_dark = st.dark
	screen.p_split = st.split
	screen.focus = uv(to_global(focus(t)))
	screen.zoom = zoom(t) if _big else 1.0
	shake = sqrt(_amp(t, raw) * SHAKE_PX / MAX_SHAKE_PX)


## shake()'s amplitude (game: the camera's trauma is set from it; the jitter is feedback's).
func _amp(t: float, raw: float) -> float:
	var big: float = spec["shake"]
	var amp := 0.003 + 0.01 * progress(t) * (1.0 if t < HOLD else 0.0) + 0.02 * smoothstep(HOLD - COMPRESS, HOLD, t) * (1.0 if t < HOLD else 0.0)
	for k in range(level + 1): # a jolt as each level is reached
		var b := t - AIM - float(STEPS[k])
		if b >= 0.0:
			amp += 0.035 * exp(-b / 6.0)
	if t >= THROW and t < HIT:
		amp += 0.03
	if t >= HIT:
		var a := t - HIT
		amp = big * exp(-a / 12.0) + 0.004
		for s in spec["sky"]: # an aftershock as each sky bolt lands
			amp += big * 0.25 * exp(-pow(a - float(s), 2.0) / 6.0)
		amp += big * 0.18 * trunk(t) # the trunk's rumble while it holds
		if raw < HIT + float(spec["freeze"]):
			amp = big * 0.6
	return amp


## game: the charge ended with no throw: the javelin breaks up into sparks (the lab's break-up, sooner).
func cancel() -> void:
	if _released or _cancelled:
		return
	_cancelled = true
	_cancel_t = maxf(_t, 0.0)
	_fizzle(_cancel_t)


func _fizzle(t: float) -> void:
	_n.glow = 0
	_n.dust = 0
	_n.circle = 0
	_bolts.clear_surfaces()
	var u := (t - _cancel_t) / 45.0
	var jv := javelin(_cancel_t)
	if u < 1.0 and not jv.is_empty():
		for j in range(24):
			var p: Vector3 = (jv[0] as Vector3).lerp(jv[1], _h(j * 1.7)) + Vector3(_h(j * 2.3) - 0.5, _h(j * 3.1), _h(j * 4.7) - 0.5) * 1.2 * u
			_glow_at(p, 0.07, CORE.lerp(HALO, u), (1.0 - u) * 0.9)
	_glows.visible_instance_count = _n.glow
	_circles.visible_instance_count = 0
	_puffs.visible_instance_count = 0
	_charge_lamp.light_energy = 0.0
	_flash_lamp.light_energy = 0.0
	screen = NEUTRAL.duplicate()
	shake = 0.0


func finished() -> bool:
	if _cancelled:
		return _t > _cancel_t + 45.0
	return _t >= END


func level_drawn() -> int:
	return reached(_t) + 1


func length_now() -> float:
	return javelin_length(_t)


func zapped_count() -> int:
	return enemies.size()


func strike_position() -> Vector3:
	return to_global(TARGET)
