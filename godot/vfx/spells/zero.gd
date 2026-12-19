extends "res://vfx/spells/spell_effect.gd"
## M6.5d · Absolute Zero: Ice 01 · Absolute Zero from the lab (lab/spikes/ice-01-absolute-zero/zero_fx.gd at 8101e31, approved),
## ported beat for beat; everything below the game section is the lab's code, unchanged except where marked "game:".
## game: the effect tick is the cast's own tick until the slam (the action's windup, 44), then 44 + the field's age;
## the field is the core's hold (the enemies stop as the front reaches them, on the same curve) and its shatter burst
## (field age 100 = tick 144). This node sits where the cast began, turned so +X runs toward the crowd (the centroid
## of the enemies in reach, or the aim), so the lab's layout holds; the field spawns under it at the slam. The
## lab's stage parts the effect needs are here too: its full-screen pass (post.gdshader: the cold, the frozen pane,
## the cracks, the impact frames, the ring) and the pane's pieces, drawn on main's spell screen layer under the HUD;
## the floor freezing (frost_ground) on the ground layer under the actors; the enemies' snow white is reported as
## `snow` (the jellies take it). Left out (non-goals): the lab's crowd (enemy(): walking in, thrown down at the
## shatter, lying under the snow; the core moves the enemies), its light (every material here is unshaded and the
## game's world is not lit by the overlay) and the caster's poses (body() is kept only for palms(): where the cold
## gathers). Shells grow on each enemy the ice holds, where it stands. 1 unit = the lab's metre = 64 game px.
## The lab's timeline (Ice 01: "It will freeze the entire screen for several seconds"):
##   cast (0-44): the caster draws the cold into the palms and raises them high; the warmth drains out of the world and
##       diamond dust glitters into being in the air; the enemies keep walking in;
##   slam (44): both palms slam down onto the floor: a burst of frost and a flash;
##   freeze (44-94): a sheet of ice races out from the palms across the whole floor, ragged, frost fingers ahead of it,
##       ice spikes bursting up where it passes, cold mist rolling off its edge; whatever it reaches stops dead: the
##       enemies locked mid-step in crystals of ice, the dust and the mist hanging still in the air; the frame itself
##       freezes over, frost creeping in from its edges like a window in winter;
##   frozen (94-128, a moment): nothing moves; a glint of light sweeps over the ice and across the frozen pane; the
##       caster rises and holds one open hand out to the crowd (the owner: "just a quick effect");
##   crack (128-144): the hand closes into a fist and the pane cracks across, in three blows, from the crowd outward;
##   shatter (144): impact frames and a freeze, then the frozen frame breaks and falls away in pieces toward the camera,
##       every crystal bursts into shards and powder snow, a refraction ring races out, the enemies are thrown down;
##   snow (144-444, 5 s): a wave of snow rolls out from the crowd and buries the ice, the whole field, the sky and the
##       enemies snow white, snow falling; the enemies lie still under it (the owner: "freezing snow effect should be
##       longer");
##   thaw (444-534): the snow melts away in patches, the night and the colour come back, the snowfall stops and the
##       enemies get up (the owner: "the white snow effect gradually backs normal").
## Everything is planned up front and placed by formula, so sample(t) can draw any tick (60 per second). Frame: +X
## toward the crowd, origin at the caster's feet, 1 unit = 1 m = 100 px. Things the ice reaches keep their own clock
## (_local), which stops when the front passes them and runs again at the shatter.

const HERE := "res://vfx/spells/zero/"
const ORIGIN := Vector3.ZERO # where the palms strike the floor; the ice spreads from here (game: this node, the field)
var CROWD := Vector3(4.6, 0.0, 0.0) # game: set at the cast, along +X (the node is turned toward the crowd)
const SLAM := 44.0
const SPREAD := 50.0 # ticks for the front to run REACH metres
const REACH := 20.0
const STILL := SLAM + SPREAD
const CRACK := 128.0 # the fist closes, a moment after the field is frozen
const BLOWS := [0.0, 6.0, 11.0] # ticks after CRACK: the pane cracks further on each blow
const SHATTER := 144.0
const HOLD := 6.0 # clip ticks frozen at the shatter
const SNOW := 300.0 # ticks of snow after the shatter (5 s)
const THAW := 90.0 # ticks for the snow to melt away and the world to come back
const AFTER := SNOW + THAW + 30.0
const GROW := 7.0 # ticks for a crystal to grow
const MID := 0.4
const LIE := 0.13
const G := 9.8
const MAX_SHARD := 2600
const MAX_MIST := 2200
const MAX_MOTE := 4800
const GUARD := [0.0, 0.0, Vector3(0.2, 0.4, 0.2), Vector3(0.2, 0.42, -0.2), 1.0] # twist, lean, right palm, left palm, squash

var eye: Camera3D
var enemies: Array[Vector2] = [] # game: metres (x, z) in this frame: the enemies in reach at the cast (the floor's crystals
		# keep clear of them), then at the shatter (the shells burst there)
var body_keys: Array = []
var _rng := RandomNumberGenerator.new()
var _spikes: Array[Dictionary] = [] # crystals growing out of the floor
var _shards: Array[Dictionary] = []
var _mists: Array[Dictionary] = []
var _motes: Array[Dictionary] = []
var _mm_spike: MultiMesh
var _mm_shard: MultiMesh
var _mm_mist: MultiMesh
var _mm_mote: MultiMesh
var _ice := ShaderMaterial.new() # every crystal shares it
var _shells: Array[MeshInstance3D] = []
var _ground := ShaderMaterial.new()
var _shaders: Array[ShaderMaterial] = []


func _ready() -> void:
	_rng.seed = 101
	ground = true # game: the floor freezes under the actors
	_build_body()
	_ice.shader = load(HERE + "ice.gdshader")
	_ice.render_priority = 2
	_shaders.append(_ice)
	_build_ground()
	_mm_spike = _mm(_crystal_mesh(), _ice, 900, 1)
	_mm_shard = _mm(_shard_mesh(), _ice, MAX_SHARD, 1)
	var mist := ShaderMaterial.new()
	mist.shader = load(HERE + "mist.gdshader")
	_shaders.append(mist)
	_mm_mist = _mm(_quad(), mist, MAX_MIST, 1)
	var mote := ShaderMaterial.new()
	mote.shader = load(HERE + "mote.gdshader")
	mote.render_priority = 4
	_mm_mote = _mm(_quad(), mote, MAX_MOTE, 1)
	# game: _plan() at the first update, once the crowd is known; shells are made as the enemies freeze

# ---------------------------------------------------------------- game: driven by the cast and the field

const GROUND := preload("res://vfx/water/layers.gd").GROUND
const MAX_SHAKE_PX := 14.0 # feedback.gd max_shake_px: its offset is trauma² times this
const SHAKE_PX := 0.67 * 1.2 * 64.0 # the lab shake's typical offset per unit of amplitude, in game px

var _held: Array[Vector3] = [] # the held enemies' feet, metres in this frame
var _planned := false
var _shatter_raw := -1.0
var _t := -1.0
var _big := true
var _cancelled := false
var _host: Node # main's spell screen layer (the lab stage's post and glass layers), null in a bare test
var _cover := ColorRect.new()
var _post := ShaderMaterial.new()
var _shard_skin := ShaderMaterial.new()
var _pieces: Array[Polygon2D] = []
var _centres: Array[Vector2] = []
var _crack_at := Vector2(0.5, 0.5)


func update(s: Dictionary) -> void:
	_big = s.big
	freeze = 0.0
	if eye == null:
		eye = get_viewport().get_camera_3d()
	var field: Dictionary = s.field
	if _cancelled or (field.is_empty() and s.action != "absolute_zero"):
		visible = false
		_cover.visible = false
		return
	visible = true
	if not _planned:
		_place(s)
	var t := minf(float(s.t), SLAM - 0.01) if field.is_empty() else SLAM + float(field.age)
	if not field.is_empty():
		position = at(field.pos) # the field spawns where the caster stood at the slam (it may have moved a little)
		if _pieces.is_empty():
			_build_glass()
	if t >= SHATTER and _shatter_raw < 0.0:
		_shatter_raw = s.raw
		if _big:
			freeze = HOLD
		enemies = _in_reach(s.enemies)
		_plan_shatter()
	_t = t
	# raw: the lab's clip ticks, which run on through the freeze (none without Big hits)
	var raw := t
	if t >= SHATTER:
		raw = SHATTER + (float(s.raw) - _shatter_raw) if _big else t + HOLD
	_held.clear()
	for e in _in_reach(s.enemies):
		var p := Vector3(e.x, 0.0, e.y)
		if t >= reached(p):
			_held.append(p)
	var frame := global_transform.affine_inverse()
	_ice.set_shader_parameter("to_fx", Projection(frame))
	_ground.set_shader_parameter("to_fx", Projection(frame))
	sample(t)
	screen.zoom = zoom(t) if _big else 1.0
	shake = sqrt(_amp(t, raw) * SHAKE_PX / MAX_SHAKE_PX)
	snow = snowfall(t)
	_draw_post(t, raw)
	_draw_glass(t)


## At the cast: stand on the caster, turned toward the enemies in reach (their centroid) or along the aim; plan it all.
func _place(s: Dictionary) -> void:
	_planned = true
	position = at(s.caster)
	var sum := Vector2.ZERO
	var n := 0
	for e: Vector2 in s.enemies:
		if e.distance_to(s.caster) <= REACH * PX:
			sum += e
			n += 1
	var to: Vector2 = (sum / n - s.caster) if n > 0 else Vector2(s.aim) * 4.6 * PX
	if to.length() < 1.0:
		to = Vector2.RIGHT * 4.6 * PX
	basis = Basis(Vector3.UP, atan2(-to.y, to.x))
	CROWD = Vector3(clampf(to.length() / PX, 3.0, 10.0), 0.0, 0.0)
	_ground.set_shader_parameter("snow_at", Vector2(CROWD.x - ORIGIN.x, CROWD.z - ORIGIN.z))
	enemies = _in_reach(s.enemies)
	_plan_cast()
	_plan_ice()
	_host = get_tree().get_first_node_in_group("spell_screen") if is_inside_tree() else null
	if _host != null:
		_post.shader = load(HERE + "post.gdshader")
		_cover.material = _post
		_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		back_buffer(_host)
		_host.add_child(_cover)
		_shard_skin.shader = load(HERE + "shard.gdshader")


## The game enemies (px) within the ice's reach, as metres (x, z) in this frame.
func _in_reach(px: PackedVector2Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for e in px:
		var p := to_local(at(e))
		if Vector2(p.x, p.z).length() <= REACH:
			out.append(Vector2(p.x, p.z))
	return out


func cancel() -> void:
	_cancelled = true
	_cover.visible = false
	for piece in _pieces:
		piece.visible = false


func finished() -> bool:
	return _cancelled or _t >= finish()


func _exit_tree() -> void:
	super()
	if is_instance_valid(_cover):
		_cover.queue_free() # game: freed with or without a host (a bare test)
	for piece in _pieces:
		if is_instance_valid(piece):
			piece.queue_free()


# The lab stage's _draw_post, _draw_glass and _build_glass (game: on main's spell screen layer; the crack centre is the
# crowd on the camera at the slam).
func _draw_post(t: float, raw: float) -> void:
	if _host == null:
		return
	_cover.visible = true
	var frame := _cover.get_viewport_rect().size
	_post.set_shader_parameter("aspect", frame.x / frame.y)
	var state: Dictionary = post(t, raw)
	if not _big: # game: the impact frames and the flashes are Big hits
		state.impact = 0.0
		state.flash = 0.0
	_post.set_shader_parameter("centre", _crack_at)
	_post.set_shader_parameter("clock", t / 60.0)
	var one := unit(to_global(CROWD))
	for key: String in state:
		var value: float = state[key]
		_post.set_shader_parameter(key, value * one if key == "ring" else value)
	_shard_skin.set_shader_parameter("cold", float(state.cold) * 0.6)


## The pieces of the frozen frame, once it breaks: each carried, turned and grown toward the camera from where it was.
func _draw_glass(t: float) -> void:
	if _host == null:
		return
	var frame := _cover.get_viewport_rect().size
	var aspect := frame.x / frame.y
	for i in range(_pieces.size()):
		var piece := _pieces[i]
		var state: Array = glass_piece(i, _centres[i], _crack_at, aspect, t)
		piece.visible = not state.is_empty() and float(state[4]) > 0.002
		if not piece.visible:
			continue
		piece.position = (_centres[i] + (state[0] as Vector2)) * frame
		piece.rotation = state[1]
		piece.scale = Vector2.ONE * float(state[2])
		piece.modulate = Color(1, 1, state[3], state[4])


## The crack centre (the crowd on the camera) and the frozen frame's pieces round it.
func _build_glass() -> void:
	if _host == null:
		return
	var frame := _cover.get_viewport_rect().size
	var aspect := frame.x / frame.y
	_crack_at = uv(to_global(CROWD + Vector3.UP * 0.4)).clamp(Vector2(0.15, 0.15), Vector2(0.85, 0.85))
	var made: Array = glass_cells(_crack_at, aspect)
	var sites: Array = made[0]
	_post.set_shader_parameter("sites", PackedVector2Array(sites))
	_post.set_shader_parameter("crack_at", _crack_at)
	_shard_skin.set_shader_parameter("sites", PackedVector2Array(sites))
	_shard_skin.set_shader_parameter("crack_at", _crack_at)
	_shard_skin.set_shader_parameter("aspect", aspect)
	_shard_skin.set_shader_parameter("frost", 1.0)
	_shard_skin.set_shader_parameter("glaze", 0.24)
	for cell: PackedVector2Array in made[1]:
		if cell.size() < 3:
			continue
		var c := Vector2.ZERO
		for p in cell:
			c += p
		c /= cell.size()
		var piece := Polygon2D.new()
		var points := PackedVector2Array()
		var colours := PackedColorArray()
		for p in cell:
			points.append((p - c) * frame)
			colours.append(Color(p.x, p.y, 1.0, 1.0))
		piece.polygon = points
		piece.vertex_colors = colours
		piece.material = _shard_skin
		piece.visible = false
		if _pieces.is_empty():
			back_buffer(_host) # the pane's pieces read the frame with the post's frost on it
		_host.add_child(piece)
		_pieces.append(piece)
		_centres.append(c)


func finish() -> float:
	return SHATTER + AFTER


func warp(raw: float) -> float:
	if raw < SHATTER:
		return raw
	if raw < SHATTER + HOLD:
		return SHATTER
	return raw - HOLD


func unwarp(t: float) -> float:
	return t if t <= SHATTER else t + HOLD


func phase(t: float) -> String:
	if t < SLAM:
		return "cast"
	if t < STILL:
		return "freeze"
	if t < CRACK:
		return "frozen"
	if t < SHATTER:
		return "crack"
	if t < SHATTER + 50.0:
		return "shatter"
	if t < SHATTER + SNOW:
		return "snow"
	if t < SHATTER + SNOW + THAW:
		return "thaw"
	return "aftermath"


## Still beats for capture.gd: [effect tick, extra clip ticks] (the impact frame is one tick into the freeze).
func stills() -> Array:
	return [[30.0, 0.0], [SLAM + 5.0, 0.0], [SLAM + 22.0, 0.0], [STILL + 16.0, 0.0], [CRACK + 13.0, 0.0], [SHATTER, 1.0],
			[SHATTER + 12.0, 0.0], [SHATTER + 160.0, 0.0], [SHATTER + SNOW + THAW * 0.5, 0.0]]


# ---------------------------------------------------------------- time and the front

## How far (m) the ice front has run `a` ticks after the slam.
func front(a: float) -> float:
	if a <= 0.0:
		return 0.0
	return 0.3 + REACH * pow(a / SPREAD, 1.3)


## The tick the front reaches a point (horizontal distance from ORIGIN).
func reached(p: Vector3) -> float:
	var d := Vector2(p.x - ORIGIN.x, p.z - ORIGIN.z).length()
	return SLAM + SPREAD * pow(maxf(d - 0.3, 0.0) / REACH, 1.0 / 1.3)


## A thing's own clock at tick t: it stops when the ice reaches it (at `frozen`) and runs again from the shatter.
func _local(t: float, frozen: float) -> float:
	if t < frozen:
		return t
	if t < SHATTER:
		return frozen
	return frozen + t - SHATTER


## How hard the pane is cracking at tick t: 1 on each blow, dying away.
func blow(t: float) -> float:
	var k := 0.0
	for b: float in BLOWS:
		var a := t - CRACK - b
		if a >= 0.0 and t < SHATTER:
			k = maxf(k, exp(-a / 3.0))
	return k


## How far (frame heights) the cracks have run from the crowd at tick t: a jump on each blow.
func crack_reach(t: float) -> float:
	if t < CRACK:
		return 0.0
	var r := 0.0
	var reach := [0.16, 0.55, 2.2]
	for i in range(BLOWS.size()):
		var a: float = t - CRACK - BLOWS[i]
		if a >= 0.0:
			r = lerpf(0.0 if i == 0 else reach[i - 1], reach[i], 1.0 - pow(1.0 - minf(a / 4.0, 1.0), 3.0))
	return r


## game: the lab's shake(t, raw) amplitude; the camera's trauma is set from it, the jitter is feedback's.
func _amp(t: float, raw: float) -> float:
	var amp := 0.004 * smoothstep(8.0, SLAM, t) * float(t < SLAM)
	if t >= SLAM and t < STILL:
		amp = 0.16 * exp(-(t - SLAM) / 5.0) + 0.02 * (1.0 - smoothstep(SLAM, STILL, t))
	# frozen: nothing moves, not even the camera
	if t >= CRACK and t < SHATTER:
		amp = 0.07 * blow(t) + 0.006
	if t >= SHATTER:
		var a := t - SHATTER
		amp = 0.09 if raw < SHATTER + HOLD else 0.32 * exp(-a / 9.0) + 0.01 * exp(-a / 40.0)
	return amp


## The camera's size over its rest size: a push in on the cast, a kick at the slam, pulled back to take in the frozen
## field, a slow creep in while all is still, a kick at the shatter.
func zoom(t: float) -> float:
	var z := 1.0 - 0.05 * smoothstep(0.0, SLAM, t)
	if t >= SLAM:
		z = lerpf(0.95, 1.14, smoothstep(SLAM, STILL + 10.0, t)) - 0.05 * exp(-(t - SLAM) / 5.0)
	if t >= STILL + 10.0:
		z = lerpf(1.14, 1.04, smoothstep(STILL + 10.0, SHATTER, t))
	if t >= SHATTER:
		z = lerpf(1.04, 1.12, smoothstep(SHATTER, SHATTER + 60.0, t)) - 0.08 * exp(-(t - SHATTER) / 6.0)
		z = lerpf(z, 1.0, smoothstep(SHATTER + SNOW, SHATTER + SNOW + THAW, t))
	return z


func windiness(t: float) -> float:
	var w := 0.3 * smoothstep(0.0, SLAM, t)
	if t >= SLAM:
		w = 0.9 * exp(-(t - SLAM) / 12.0) + 0.15
	if t >= SHATTER:
		w = 1.0 * exp(-(t - SHATTER) / 20.0) + 0.15
	return w


## What post.gdshader draws at effect tick t (raw: clip ticks, for the impact frames inside the freeze). ring is in
## metres at CROWD; the stage turns it into screen units.
func post(t: float, raw: float) -> Dictionary:
	var out := {"cold": 0.35 * smoothstep(0.0, SLAM, t), "dark": 0.25 * smoothstep(0.0, SLAM, t), "frost": 0.0, "glaze": 0.0, "sheen": -3.0,
			"crack": 0.0, "pane_on": 1.0, "ring": 0.0, "ring_amp": 0.0, "split": 0.0, "flash": 0.0, "impact": 0.0}
	if t >= SLAM:
		var a := t - SLAM
		out.cold = lerpf(0.35, 0.9, smoothstep(0.0, SPREAD, a))
		out.dark = lerpf(0.25, 0.35, smoothstep(0.0, SPREAD, a))
		out.frost = 0.85 * (1.0 - pow(1.0 - smoothstep(4.0, SPREAD + 24.0, a), 2.0)) + 0.15 * smoothstep(SPREAD, CRACK - SLAM, a)
		out.glaze = 0.16 * smoothstep(10.0, SPREAD + 10.0, a) + 0.08 * smoothstep(SPREAD, CRACK - SLAM, a)
		out.sheen = lerpf(-0.6, 2.6, smoothstep(STILL - 20.0, CRACK + 6.0, t))
		out.flash = 0.45 * exp(-a / 4.0)
	if t >= CRACK:
		out.crack = crack_reach(t)
		out.flash = 0.18 * blow(t)
		out.split = 0.004 * blow(t)
	if t < SHATTER:
		return out
	var f := raw - SHATTER
	if f < HOLD:
		out.impact = 1.0 if f < 2.0 or (f >= 4.0 and f < 6.0) else 0.0
		out.flash = 0.0 if f < 4.0 else 0.6
		out.split = 0.02
		return out
	var a2 := t - SHATTER
	out.pane_on = 0.0
	out.frost = 0.0
	out.glaze = 0.0
	var back := smoothstep(SNOW, SNOW + THAW, a2) # the world coming back
	out.cold = lerpf(0.9, 0.22, smoothstep(0.0, 70.0, a2)) * (1.0 - back)
	out.dark = lerpf(0.35, 0.15, smoothstep(0.0, 70.0, a2)) * (1.0 - back)
	out.flash = 0.8 * exp(-a2 / 5.0)
	out.ring = 0.3 + 7.0 * (1.0 - exp(-a2 / 12.0))
	out.ring_amp = 0.06 * exp(-a2 / 14.0)
	out.split = 0.018 * exp(-a2 / 10.0)
	return out


# ---------------------------------------------------------------- the frozen screen breaking

## The pieces the frozen frame breaks into: Voronoi cells of seeded sites round `at` (screen UV), clipped to the
## frame. Returns [sites (36, screen UV), cells: Array of PackedVector2Array (screen UV)]. aspect: width over height.
func glass_cells(at: Vector2, aspect: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var k := Vector2(aspect, 1.0)
	var sites: Array[Vector2] = []
	for i in range(36):
		var s: Vector2
		if i < 9:
			s = at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.02, 0.13) / k
		elif i < 20:
			s = at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.14, 0.42) / k
		else:
			s = Vector2(rng.randf(), rng.randf())
		sites.append(Vector2(clampf(s.x, 0.01, 0.99), clampf(s.y, 0.01, 0.99)))
	var cells: Array = []
	for i in range(sites.size()):
		var poly := PackedVector2Array([Vector2(0, 0), Vector2(aspect, 0), Vector2(aspect, 1), Vector2(0, 1)])
		var a := sites[i] * k
		for j in range(sites.size()):
			if j != i:
				var b := sites[j] * k
				poly = _clip(poly, (a + b) * 0.5, (b - a).normalized())
		var uv := PackedVector2Array()
		for p in poly:
			uv.append(p / k)
		cells.append(uv)
	return [sites, cells]


# The part of a convex polygon on the near side of the line through m with normal n.
static func _clip(poly: PackedVector2Array, m: Vector2, n: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(poly.size()):
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		var dp := (p - m).dot(n)
		var dq := (q - m).dot(n)
		if dp <= 0.0:
			out.append(p)
		if (dp < 0.0) != (dq < 0.0):
			out.append(p + (q - p) * dp / (dp - dq))
	return out


## Piece i of the frozen frame (centre `c`, screen UV) at tick t, the crack centre `at`: [offset (UV), turn, scale,
## glint, fade], or [] while it is still in the pane.
func glass_piece(i: int, c: Vector2, at: Vector2, aspect: float, t: float) -> Array:
	if t < SHATTER:
		return []
	var k := Vector2(aspect, 1.0)
	var d := (c - at) * k
	var s := (t - SHATTER) / 60.0 - 0.1 * d.length()
	if s <= 0.0:
		return [Vector2.ZERO, 0.0, 1.0, 0.0, 1.0]
	var out := d.normalized() if d.length() > 0.001 else Vector2.UP
	var h1 := _hash(i, 3)
	var h2 := _hash(i, 5)
	var speed := 0.5 + 0.9 * h1 + 0.6 * exp(-d.length() * 4.0)
	var off := (out * speed * s + Vector2(0.0, 1.6) * s * s) / k
	var turn := (h2 - 0.5) * 5.0 * s
	var grow := 1.0 + (0.6 + 1.4 * _hash(i, 7)) * s
	var glint := 0.5 + 0.5 * sin(turn * 3.0 + h1 * 6.0)
	return [off, turn, grow, glint, 1.0 - smoothstep(0.3, 0.75, s)]


# ---------------------------------------------------------------- enemies

# game: the lab's crowd (_place_enemies, _walk, frozen_at, enemy) is left out: the core moves the enemies and holds
# them; the shells grow on _held (each held enemy's feet, metres in this frame).


# ---------------------------------------------------------------- planning

func _spike(at: Vector3, born: float, height: float, radius: float, lean: float, yaw: float) -> void:
	_spikes.append({"at": at, "born": born, "h": height, "r": radius, "lean": lean, "yaw": yaw, "seed": _rng.randf()})


func _shard(born: float, p0: Vector3, v0: Vector3, size: float, life: float) -> void:
	_shards.append({"born": born, "p0": p0, "v0": v0, "s": size, "life": life, "axis": _unit(), "spin": _rng.randf_range(4.0, 14.0),
			"seed": _rng.randf()})


## A puff of mist, frozen `still` ticks after its birth until the shatter (still < 0: never frozen).
func _mist(born: float, p0: Vector3, v0: Vector3, life: float, s: float, still: float) -> void:
	_mists.append({"born": born, "p0": p0, "v0": v0, "life": life, "s": s, "still": still, "seed": _rng.randf()})


## A mote of diamond dust or glitter: drag k, fall g (m/s²), frozen at tick `frozen` until the shatter. k 0 is the
## diamond dust drifting in the air, k < 0 a snowflake falling after the shatter.
func _mote(born: float, p0: Vector3, v0: Vector3, k: float, g: float, life: float, size: float, frozen: float) -> void:
	_motes.append({"born": born, "p0": p0, "v0": v0, "k": k, "g": g, "life": life, "s": size, "frozen": frozen, "seed": _rng.randf()})


func _unit() -> Vector3:
	return Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()


func _plan() -> void:
	_plan_cast()
	_plan_ice()
	_plan_shatter()


## The cold drawn into the palms, diamond dust glittering into being all through the air, then the burst of frost at
## the slam.
func _plan_cast() -> void:
	for ti in range(0, int(SLAM) - 2):
		var t := float(ti)
		var k := t / SLAM
		var at := palms(minf(t + 14.0, SLAM - 4.0))
		for j in range(int(3.0 + 6.0 * k)):
			var dir := _unit()
			var r := _rng.randf_range(0.5, 0.9)
			var life := minf(_rng.randf_range(0.3, 0.45), (SLAM - t) / 60.0)
			_mote(t + _rng.randf(), at + dir * r, -dir * r / life * 1.6 + dir.cross(Vector3.UP).normalized() * 1.2, 1.6, 0.0, life,
					0.06, 1e9)
		if ti % 2 == 0:
			var dir := _unit()
			_mist(t, at + dir * 0.6, -dir * 1.2, 0.5, _rng.randf_range(0.18, 0.28), -1.0)
	# diamond dust all through the air, appearing as the cold comes, drifting; frozen where the ice reaches under it
	for i in range(650):
		var p := Vector3(_rng.randf_range(-4.0, 15.0), _rng.randf_range(0.15, 3.6), _rng.randf_range(-9.0, 6.0))
		var born := _rng.randf_range(-20.0, SLAM)
		var v := Vector3(0.18, -0.08, 0.06) + _unit() * 0.1
		var drift := p + v * maxf(reached(p) - born, 0.0) / 60.0
		_mote(born, p, v, 0.0, 0.0, 60.0, _rng.randf_range(0.035, 0.07), reached(drift))
	# the slam: frost bursting out from the palms
	var hit := ORIGIN + Vector3.UP * 0.08
	for i in range(160):
		var ang := _rng.randf() * TAU
		var out := Vector3(cos(ang), 0.0, sin(ang))
		var v := out * _rng.randf_range(2.0, 7.0) + Vector3.UP * _rng.randf_range(0.5, 3.5)
		_mote(SLAM + _rng.randf_range(0.0, 3.0), hit, v, 2.4, -2.0, _rng.randf_range(0.5, 1.0), _rng.randf_range(0.06, 0.1),
				SLAM + _rng.randf_range(10.0, 16.0))
	for i in range(36):
		var ang := TAU * (i + _rng.randf()) / 36.0
		var out := Vector3(cos(ang), 0.0, sin(ang))
		_mist(SLAM + _rng.randf_range(0.0, 2.0), hit + out * 0.3, out * _rng.randf_range(3.0, 5.0) + Vector3.UP * 0.6, 1.6,
				_rng.randf_range(0.5, 0.8), _rng.randf_range(12.0, 18.0))
	# crystals bursting up round the palms
	for i in range(14):
		var ang := TAU * (i + _rng.randf()) / 14.0
		var r := _rng.randf_range(0.25, 0.6)
		_spike(ORIGIN + Vector3(cos(ang) * r, 0.0, sin(ang) * r), SLAM + _rng.randf_range(0.0, 3.0), _rng.randf_range(0.25, 0.55),
				_rng.randf_range(0.04, 0.07), _rng.randf_range(0.4, 0.9), ang)


## The ice running out over the floor: spikes bursting up where it passes, tall spires round the crowd, mist rolling
## off its edge and freezing, glitter kicked up at its edge.
func _plan_ice() -> void:
	var tries := 0
	while _spikes.size() < 300 and tries < 6000:
		tries += 1
		var p := Vector3(_rng.randf_range(-3.0, 15.0), 0.0, _rng.randf_range(-8.5, 5.5))
		var d := Vector2(p.x - ORIGIN.x, p.z - ORIGIN.z).length()
		if d < 0.7 or _rng.randf() > 1.3 - d / 14.0:
			continue
		var clear := true
		for e in enemies:
			clear = clear and Vector2(p.x, p.z).distance_to(e) > 0.8 # game: enemies in metres
		if not clear:
			continue
		var out := Vector2(p.x - ORIGIN.x, p.z - ORIGIN.z).angle()
		var big := 1.0 + 0.5 * smoothstep(1.0, 6.0, d) - 0.25 * exp(-pow(Vector2(p.x - CROWD.x, p.z - CROWD.z).length() / 2.5, 2.0))
		for j in range(_rng.randi_range(2, 4)):
			var o := Vector3(_rng.randf_range(-0.12, 0.12), 0.0, _rng.randf_range(-0.12, 0.12))
			_spike(p + o, reached(p) + _rng.randf_range(0.0, 2.0), _rng.randf_range(0.18, 0.55) * big, _rng.randf_range(0.035, 0.07) * big,
					_rng.randf_range(0.25, 0.75), out + _rng.randf_range(-0.7, 0.7))
	# spires round the crowd, leaning out
	for i in range(7):
		var ang := TAU * (i + 0.5 * _rng.randf()) / 7.0
		var r := _rng.randf_range(3.6, 4.4)
		var p := CROWD + Vector3(cos(ang) * r, 0.0, sin(ang) * r * 0.75)
		var born := reached(p)
		_spike(p, born, _rng.randf_range(1.6, 2.6), _rng.randf_range(0.16, 0.24), _rng.randf_range(0.12, 0.3), ang)
		for j in range(3):
			var o := Vector3(_rng.randf_range(-0.3, 0.3), 0.0, _rng.randf_range(-0.3, 0.3))
			_spike(p + o, born + 2.0, _rng.randf_range(0.6, 1.2), _rng.randf_range(0.08, 0.13), _rng.randf_range(0.35, 0.7),
					ang + _rng.randf_range(-1.2, 1.2))
	# mist and glitter rolling off the edge, freezing in the air just behind it
	for ti in range(int(SLAM), int(STILL + 30.0)):
		var a := float(ti) - SLAM
		var r := front(a)
		for j in range(14):
			var ang := _rng.randf() * TAU
			var out := Vector3(cos(ang), 0.0, sin(ang))
			var p := ORIGIN + out * r
			if p.x < -5.0 or p.x > 16.0 or p.z < -10.0 or p.z > 7.0:
				continue
			if j < 7:
				_mist(float(ti) + _rng.randf(), p + Vector3.UP * 0.15, out * _rng.randf_range(1.0, 2.5) + Vector3.UP * _rng.randf_range(0.3, 0.9),
						_rng.randf_range(2.0, 3.0), _rng.randf_range(0.45, 0.85), _rng.randf_range(10.0, 16.0))
			else:
				var v := out * _rng.randf_range(0.5, 2.0) + Vector3.UP * _rng.randf_range(1.0, 3.0)
				_mote(float(ti) + _rng.randf(), p + Vector3.UP * 0.05, v, 2.0, -1.5, _rng.randf_range(0.6, 1.2), _rng.randf_range(0.05, 0.09),
						float(ti) + _rng.randf_range(8.0, 14.0))


## The shatter: every crystal bursts into shards, glitter and ice dust, thrown out from the caster's side.
func _plan_shatter() -> void:
	var s := SHATTER
	for i in range(enemies.size()):
		var feet := Vector3(enemies[i].x, 0.0, enemies[i].y) # game: where the core holds it
		var away := (feet - ORIGIN)
		away.y = 0.0
		away = away.normalized()
		for j in range(46):
			var p := feet + Vector3(_rng.randf_range(-0.28, 0.28), _rng.randf_range(0.05, 0.95), _rng.randf_range(-0.28, 0.28))
			var v := (p - feet - Vector3.UP * 0.4).normalized() * _rng.randf_range(2.0, 5.5) + away * _rng.randf_range(1.0, 3.0) + Vector3.UP * _rng.randf_range(1.0, 3.5)
			_shard(s + _rng.randf_range(0.0, 2.0), p, v, _rng.randf_range(0.05, 0.13), _rng.randf_range(0.6, 1.1))
		for j in range(50):
			var p := feet + Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(0.1, 1.0), _rng.randf_range(-0.3, 0.3))
			_mote(s + _rng.randf_range(0.0, 4.0), p, _unit() * _rng.randf_range(1.5, 5.0) + away * 1.5 + Vector3.UP * 1.5, 1.8, -3.0,
					_rng.randf_range(0.6, 1.4), _rng.randf_range(0.05, 0.1), -1.0)
		# the shell bursts into powder snow
		for j in range(16):
			_mist(s + _rng.randf_range(0.0, 4.0), feet + Vector3.UP * _rng.randf_range(0.1, 0.9), _unit() * _rng.randf_range(1.5, 3.5) + away * 1.5 + Vector3.UP * 0.8,
					_rng.randf_range(1.4, 2.2), _rng.randf_range(0.6, 1.2), -1.0)
	for sp in _spikes:
		var top: Vector3 = sp.at + _spike_axis(sp) * float(sp.h)
		var away: Vector3 = sp.at - ORIGIN
		away.y = 0.0
		away = away.normalized()
		var n := clampi(int(float(sp.h) * 6.0), 1, 14)
		for j in range(n):
			var p: Vector3 = (sp.at as Vector3).lerp(top, _rng.randf())
			var v := _unit() * _rng.randf_range(1.0, 3.5) + away * _rng.randf_range(0.5, 2.5) + Vector3.UP * _rng.randf_range(1.5, 4.0)
			_shard(s + _rng.randf_range(0.0, 3.0), p, v, float(sp.r) * _rng.randf_range(0.9, 1.6), _rng.randf_range(0.5, 1.0))
		if float(sp.h) > 0.4 and _rng.randf() < 0.6:
			_mist(s + _rng.randf_range(0.0, 4.0), (sp.at as Vector3).lerp(top, 0.5), _unit() * 1.5 + away + Vector3.UP * 0.6,
					_rng.randf_range(1.2, 2.0), float(sp.h) * _rng.randf_range(0.9, 1.4), -1.0)
		if float(sp.h) > 1.0:
			for j in range(10):
				_mist(s + _rng.randf_range(0.0, 5.0), (sp.at as Vector3).lerp(top, _rng.randf()), _unit() * 2.0 + away + Vector3.UP,
						_rng.randf_range(1.5, 2.4), _rng.randf_range(0.8, 1.4), -1.0)
			for j in range(40):
				var p: Vector3 = (sp.at as Vector3).lerp(top, _rng.randf())
				_mote(s + _rng.randf_range(0.0, 4.0), p, _unit() * _rng.randf_range(1.5, 4.0) + away + Vector3.UP, 1.8, -3.0,
						_rng.randf_range(0.6, 1.4), _rng.randf_range(0.05, 0.1), -1.0)
	# powder snow hanging over the field after
	for i in range(160):
		var p := Vector3(_rng.randf_range(-1.0, 11.0), _rng.randf_range(0.1, 0.7), _rng.randf_range(-5.0, 4.0))
		_mist(s + _rng.randf_range(0.0, 24.0), p, _unit() * 0.6 + Vector3.UP * 0.3, _rng.randf_range(2.0, 3.0), _rng.randf_range(0.7, 1.3), -1.0)
	# snow falling over everything
	for i in range(1500):
		var p := Vector3(_rng.randf_range(-5.0, 16.0), _rng.randf_range(0.0, 5.0), _rng.randf_range(-10.0, 7.0))
		var v := Vector3(0.12, -_rng.randf_range(0.5, 0.9), 0.04)
		_mote(s + _rng.randf_range(0.0, 12.0), p, v, -1.0, 0.0, 60.0, _rng.randf_range(0.05, 0.1), -1.0)


func _spike_axis(sp: Dictionary) -> Vector3:
	var yaw: float = sp.yaw
	var lean: float = sp.lean
	return (Vector3.UP * cos(lean) + Vector3(cos(yaw), 0.0, sin(yaw)) * sin(lean)).normalized()


# ---------------------------------------------------------------- drawing

func _draw_ice(t: float) -> void:
	var n := 0
	for sp in _spikes:
		var age: float = t - float(sp.born)
		if age < 0.0 or t >= SHATTER:
			continue
		var u := minf(age / GROW, 1.0)
		var grow := 1.0 - pow(1.0 - u, 3.0) + 0.12 * sin(PI * u)
		var up := _spike_axis(sp)
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		var basis := Basis(side, up, side.cross(up)).rotated(up, float(sp.seed) * TAU)
		var r: float = sp.r
		basis = Basis(basis.x * r * (0.6 + 0.4 * grow), basis.y * float(sp.h) * grow, basis.z * r * (0.6 + 0.4 * grow))
		_mm_spike.set_instance_transform(n, Transform3D(basis, sp.at - up * 0.04))
		_mm_spike.set_instance_color(n, Color(1, 1, 1, 1))
		_mm_spike.set_instance_custom_data(n, Color(sp.seed, 0, 0, 0))
		n += 1
	_mm_spike.visible_instance_count = n
	var m := 0
	for sh in _shards:
		var age: float = (t - float(sh.born)) / 60.0
		var life: float = sh.life
		if age < 0.0 or age >= life or m >= MAX_SHARD:
			continue
		var p0: Vector3 = sh.p0
		var v0: Vector3 = sh.v0
		var sz: float = sh.s
		# thrown, falling, skidding to a stop on the ice
		var land := (v0.y + sqrt(v0.y * v0.y + 2.0 * G * maxf(p0.y - sz * 0.3, 0.0))) / G
		var p: Vector3
		var spin: float = sh.spin
		if age < land:
			p = p0 + v0 * age + Vector3.DOWN * 0.5 * G * age * age
		else:
			var flat := Vector3(v0.x, 0.0, v0.z)
			var slide := (1.0 - exp(-(age - land) * 4.0)) / 4.0
			p = p0 + flat * (land + 0.5 * slide)
			p.y = sz * 0.3
			spin *= exp(-(age - land) * 3.0)
		var turn := spin * minf(age, land + 0.3)
		var basis := Basis(sh.axis, turn).scaled(Vector3.ONE * sz)
		_mm_shard.set_instance_transform(m, Transform3D(basis, p))
		_mm_shard.set_instance_color(m, Color(1, 1, 1, 1.0 - smoothstep(life - 0.5, life, age)))
		_mm_shard.set_instance_custom_data(m, Color(sh.seed, 0, 0, 0))
		m += 1
	_mm_shard.visible_instance_count = m


func _draw_air(t: float) -> void:
	var m := 0
	for mi in _mists:
		var still: float = mi.still
		var born: float = mi.born
		var at := _local(t, born + still) if still >= 0.0 else t
		var age := (at - born) / 60.0
		var life: float = mi.life
		if t < born or age >= life or m >= MAX_MIST:
			continue
		var p0: Vector3 = mi.p0
		var v0: Vector3 = mi.v0
		var e := exp(-1.4 * age)
		var p := p0 + v0 * (1.0 - e) / 1.4
		# blown out by the shatter
		if still >= 0.0 and t >= SHATTER:
			var away := p - ORIGIN
			away.y = 0.0
			p += away.normalized() * 1.2 * (1.0 - exp(-(t - SHATTER) / 20.0))
		p.y = maxf(p.y, 0.15)
		var u := age / life
		var sc: float = float(mi.s) * (1.0 + 0.8 * u)
		_mm_mist.set_instance_transform(m, Transform3D(Basis(Vector3.RIGHT * sc * 1.4, Vector3.UP * sc * 0.8, Vector3.BACK), p))
		_mm_mist.set_instance_color(m, Color(1, 1, 1, minf(age / 0.12, 1.0) * pow(1.0 - u, 1.3) * 0.9))
		_mm_mist.set_instance_custom_data(m, Color(0.25 + 0.5 * u, at / 60.0, mi.seed, 0))
		m += 1
	_mm_mist.visible_instance_count = m
	var n := 0
	for mo in _motes:
		var born: float = mo.born
		var frozen: float = mo.frozen
		var at := _local(t, frozen) if frozen >= 0.0 else t
		var age := (at - born) / 60.0
		var life: float = mo.life
		if t < born or age < 0.0 or age >= life or n >= MAX_MOTE:
			continue
		var p0: Vector3 = mo.p0
		var v0: Vector3 = mo.v0
		var k: float = mo.k
		var p: Vector3
		if k < 0.0:
			# a snowflake, swaying as it falls; wrapped so the snow never runs out
			p = p0 + v0 * age + Vector3(sin(age * 1.3 + float(mo.seed) * 20.0), 0.0, cos(age * 1.1 + float(mo.seed) * 13.0)) * 0.18
			p.y = 0.03 + fposmod(p.y - 0.03, 5.0)
		elif k == 0.0:
			p = p0 + v0 * age + Vector3(sin(age * 0.9 + float(mo.seed) * 20.0), 0.0, cos(age * 0.7 + float(mo.seed) * 13.0)) * 0.06
			# the diamond dust in the air: wrapped so it never runs out
			p.y = 0.15 + fposmod(p.y - 0.15, 3.5)
		else:
			var e := exp(-k * age)
			p = p0 + v0 * (1.0 - e) / k + Vector3.UP * float(mo.g) / k * (age - (1.0 - e) / k)
		p.y = maxf(p.y, 0.03)
		var u := age / life
		var fade := 1.0
		if k < 0.0:
			fade = smoothstep(born, born + 20.0, t) * 0.8 * (1.0 - smoothstep(SHATTER + SNOW, SHATTER + SNOW + THAW * 0.8, t))
		elif k == 0.0:
			fade = smoothstep(born, born + 30.0, t) * (0.45 + 0.3 * smoothstep(SLAM, STILL, t)) * (1.0 - smoothstep(SHATTER, SHATTER + 40.0, t))
		else:
			fade = 1.0 - u
		var held := frozen >= 0.0 and t >= frozen and t < SHATTER
		var tw := 0.5 + 0.5 * sin(t * 0.21 + float(mo.seed) * 40.0)
		var glint := pow(tw, 10.0) * (1.4 if held else 0.5)
		var sz: float = mo.s * (1.0 + 2.2 * glint)
		_mm_mote.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * sz * 3.0), p))
		_mm_mote.set_instance_color(n, Color(1, 1, 1, fade * (0.7 + 0.6 * glint)))
		_mm_mote.set_instance_custom_data(n, Color(0, glint, 1.0 if k < 0.0 else 0.0, 0))
		n += 1
	_mm_mote.visible_instance_count = n


## game: a shell on each enemy the ice holds, grown from when the front reached it (made as more freeze).
func _draw_shells(t: float) -> void:
	while _shells.size() < _held.size():
		_shells.append(_shell(_shells.size()))
	for i in range(_shells.size()):
		var shell := _shells[i]
		if i >= _held.size() or t >= SHATTER:
			shell.visible = false
			continue
		var f := reached(_held[i])
		shell.visible = true
		var u := minf((t - f) / GROW, 1.0)
		var grow := 1.0 - pow(1.0 - u, 3.0) + 0.1 * sin(PI * u)
		shell.transform = Transform3D(Basis(Vector3.UP, _hash(i, 9) * TAU).scaled(Vector3(grow, grow, grow)), _held[i])


func _draw_ground(t: float) -> void:
	_ground.set_shader_parameter("front", front(t - SLAM))
	var sweep := lerpf(-6.0, 22.0, smoothstep(SLAM + 30.0, CRACK + 10.0, t))
	_ground.set_shader_parameter("sheen", sweep)
	_ground.set_shader_parameter("burst", 0.0 if t < SHATTER else exp(-(t - SHATTER) / 18.0))
	# after the shatter a wave of snow rolls out from the crowd and buries the ice
	var sa := t - SHATTER
	_ground.set_shader_parameter("snow_r", 0.0 if sa < 0.0 else 70.0 * pow(minf(sa / 60.0, 1.0), 1.4))
	_ground.set_shader_parameter("thaw", smoothstep(SNOW, SNOW + THAW, sa))
	_ice.set_shader_parameter("sheen", sweep)
	_ice.set_shader_parameter("crackle", smoothstep(CRACK, SHATTER, t) if t < SHATTER else 0.0)
	_ice.set_shader_parameter("flash", 0.5 * blow(t) + (0.6 * exp(-(t - SHATTER) / 6.0) if t >= SHATTER else 0.0))
	# game: the lab's light is left out (see the header)


## How far the world has turned to snow after the shatter (0..1): the stage turns the sky pale with it.
func snowfall(t: float) -> float:
	return smoothstep(SHATTER + 4.0, SHATTER + 60.0, t) * (1.0 - smoothstep(SHATTER + SNOW, SHATTER + SNOW + THAW, t))


## The light a palm gives off (the stage's palm orbs): the cold gathering, the slam, the fist closing.
func hand_glow(t: float) -> float:
	var g := 0.6 + 2.0 * smoothstep(4.0, SLAM, t) * float(t < SLAM + 8.0)
	if t >= SLAM:
		g = maxf(g, 0.6 + 2.5 * exp(-(t - SLAM) / 8.0))
	if t >= CRACK - 20.0 and t < SHATTER + 20.0:
		g = maxf(g, 0.6 + 1.6 * smoothstep(CRACK - 20.0, CRACK, t) + 2.0 * blow(t))
	return g


# ---------------------------------------------------------------- sample

func sample(t: float) -> void:
	for m in _shaders:
		m.set_shader_parameter("clock", t / 60.0)
	_draw_ice(t)
	_draw_air(t)
	_draw_shells(t)
	_draw_ground(t)


func _hash(key: int, salt: int) -> float:
	return fposmod(sin(key * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


# ---------------------------------------------------------------- meshes and nodes

func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(170.0, 170.0)
	_ground.shader = load(HERE + "frost_ground.gdshader")
	_ground.render_priority = -8
	_ground.set_shader_parameter("origin", Vector2(ORIGIN.x, ORIGIN.z))
	_shaders.append(_ground) # game: snow_at is set at _plan, once the crowd is known
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = _ground
	node.position = ORIGIN + Vector3.UP * 0.012
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = GROUND # game: on the floor, under the actors
	add_child(node)


## A shell of ice for each enemy: a block of clear ice round it with crystals jutting out of it (game: shell i, made as
## it is needed).
func _shell(i: int) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_crystal_into(st, Transform3D(Basis.from_scale(Vector3(0.27, 1.02, 0.27)), Vector3(0, -0.02, 0)), 7, 0.82)
	for j in range(7):
		var ang := TAU * (j + _hash(i * 7 + j, 11)) / 7.0
		var lean := 0.4 + 0.6 * _hash(i * 7 + j, 12)
		var up := (Vector3.UP * cos(lean) + Vector3(cos(ang), 0.0, sin(ang)) * sin(lean)).normalized()
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		var r := 0.05 + 0.05 * _hash(i * 7 + j, 13)
		var h := 0.3 + 0.45 * _hash(i * 7 + j, 14)
		var at := Vector3(cos(ang) * 0.18, 0.05 + 0.5 * _hash(i * 7 + j, 15), sin(ang) * 0.18)
		_crystal_into(st, Transform3D(Basis(side * r, up * h, side.cross(up) * r), at), 6, 0.7)
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = _ice
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)
	return node


## A crystal of unit radius and height into st: a prism of `sides` faces up to `body`, then a point.
func _crystal_into(st: SurfaceTool, xf: Transform3D, sides: int, body: float) -> void:
	var ring: Array[Vector3] = []
	var cap: Array[Vector3] = []
	for k in range(sides):
		var a := TAU * k / sides
		var wob := 1.0 + 0.12 * sin(a * 3.0 + body * 7.0)
		ring.append(xf * Vector3(cos(a) * wob, 0.0, sin(a) * wob))
		cap.append(xf * Vector3(cos(a) * wob * 0.92, body, sin(a) * wob * 0.92))
	var tip := xf * Vector3(0.08, 1.0, -0.05)
	for k in range(sides):
		var k2 := (k + 1) % sides
		for v in [ring[k], cap[k2], cap[k], ring[k], ring[k2], cap[k2], cap[k], cap[k2], tip]:
			st.add_vertex(v)


func _crystal_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_crystal_into(st, Transform3D.IDENTITY, 6, 0.72)
	st.generate_normals()
	return st.commit()


## A shard: an uneven double point.
func _shard_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid := [Vector3(0.5, 0.0, 0.1), Vector3(-0.1, 0.05, 0.45), Vector3(-0.45, -0.05, -0.05), Vector3(0.05, 0.0, -0.4)]
	var top := Vector3(0.1, 0.9, 0.05)
	var bottom := Vector3(-0.05, -0.55, 0.0)
	for k in range(4):
		var a: Vector3 = mid[k]
		var b: Vector3 = mid[(k + 1) % 4]
		for v in [a, top, b, a, b, bottom]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _quad() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	return quad


func _mm(mesh: Mesh, mat: Material, count: int, layer: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 30, 60))
	node.layers = layer
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mm


# ---------------------------------------------------------------- the caster

## Where the palms are, between them.
func palms(t: float) -> Vector3:
	var pose := body(t)
	return (pose[2] + pose[3]) * 0.5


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


## The caster at tick t: [torso twist, forward lean (radians), right palm, left palm, squash].
func body(t: float) -> Array:
	var out := _keyed(body_keys, clampf(t, 0.0, body_keys[-1][0]))
	var strain := smoothstep(10.0, SLAM, t) * float(t < SLAM) + smoothstep(CRACK - 24.0, CRACK, t) * float(t < CRACK)
	var jitter := Vector3(sin(t * 2.3), sin(t * 3.1 + 1.0), sin(t * 2.7 + 2.0)) * 0.007 * strain
	out[2] += jitter
	out[3] -= jitter
	return out


## Key poses: the palms drawn in to the chest, raised high, slammed down onto the floor and held there while the ice
## runs out; then rising, one open hand held out to the frozen crowd, closing into a fist and pulled back.
func _build_body() -> void:
	body_keys = [[0.0] + GUARD,
		[12.0, 0.0, 0.02, Vector3(0.2, 0.55, 0.1), Vector3(0.2, 0.56, -0.1), 0.96], # drawn in
		[32.0, 0.0, -0.14, Vector3(0.16, 1.12, 0.2), Vector3(0.16, 1.13, -0.2), 1.08], # raised high
		[SLAM - 4.0, 0.0, -0.18, Vector3(0.14, 1.18, 0.18), Vector3(0.14, 1.19, -0.18), 1.1],
		[SLAM, 0.0, 0.5, Vector3(0.44, 0.06, 0.14), Vector3(0.44, 0.07, -0.14), 0.76], # slammed down
		[SLAM + 22.0, 0.0, 0.46, Vector3(0.44, 0.07, 0.16), Vector3(0.44, 0.08, -0.16), 0.8], # held on the ice
		[STILL - 8.0, 0.0, 0.14, Vector3(0.3, 0.42, 0.18), Vector3(0.28, 0.43, -0.18), 0.95], # rising
		[CRACK - 14.0, 0.0, 0.08, Vector3(0.58, 0.72, 0.1), Vector3(0.12, 0.48, -0.2), 1.0], # an open hand to the crowd
		[CRACK - 4.0, 0.0, 0.1, Vector3(0.6, 0.74, 0.1), Vector3(0.12, 0.47, -0.2), 0.98],
		[CRACK, 0.0, 0.02, Vector3(0.5, 0.72, 0.07), Vector3(0.12, 0.47, -0.2), 1.02], # the fist closes
		[SHATTER, 0.0, -0.12, Vector3(0.34, 0.7, 0.08), Vector3(0.1, 0.46, -0.21), 1.04], # pulled back: break
		[SHATTER + 60.0] + GUARD]
