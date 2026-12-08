extends Node3D
# Copied from ElementWeaver-Visual-Experiment 28683b2 (Water 08, lab/spikes/water-05-rising-current-flight); paths only.
## Water basic attack. One current body carries W01 -> W02 -> W03's release, so the seams cannot respawn;
## the breaker is a second body. sample(t) draws any tick; +X is the aim, +Z the caster's right.
## Timing and reach follow the main repo's pack.json (379642d); this is presentation only.

const PX := 64.0
const HERE := "res://vfx/water/"
const MIST := "res://spikes/air-01-pressure-dome/bake/mist.png" # AetherFX, optional
## Start of each strike in the chain, ticks. W02 falls in W01's cancel window (8-17), W03 in W02's (9-18).
const CHAIN: Array[int] = [0, 14, 28]
## The choreography (animation doc v0.5). The caster poses from it and the water anchors to it.
## [tick, torso yaw (+ = caster's right), weight (+ = onto the front leg), hip height, right palm, left palm]
## Aim frame, units: x forward, y up, z the caster's right. Left foot forward, right foot rear.
const BODY := [
	[0.0, -0.50, -0.06, 0.34, Vector3(0.24, 0.40, -0.18), Vector3(0.20, 0.32, -0.20)], # P0 low left, right above left
	[3.0, -0.25, -0.03, 0.35, Vector3(0.31, 0.47, -0.09), Vector3(0.17, 0.38, -0.11)], # scoop: left supports underneath
	[6.0, 0.05, 0.04, 0.36, Vector3(0.38, 0.52, 0.05), Vector3(0.22, 0.41, -0.03)], # sweep
	[9.0, 0.35, 0.07, 0.36, Vector3(0.32, 0.52, 0.24), Vector3(0.23, 0.41, 0.07)],
	[14.0, 0.50, 0.08, 0.36, Vector3(0.27, 0.50, 0.31), Vector3(0.22, 0.40, 0.14)], # P1: left below and inside
	[18.0, 0.32, 0.01, 0.35, Vector3(0.29, 0.49, 0.22), Vector3(0.19, 0.37, 0.06)], # yield
	[21.0, 0.00, -0.02, 0.34, Vector3(0.36, 0.48, 0.02), Vector3(0.21, 0.35, -0.11)], # redirect
	[24.0, -0.35, -0.05, 0.33, Vector3(0.31, 0.45, -0.18), Vector3(0.26, 0.31, -0.23)],
	[28.0, -0.55, -0.07, 0.31, Vector3(0.24, 0.46, -0.20), Vector3(0.27, 0.26, -0.20)], # P2 cradle
	[31.0, -0.22, 0.01, 0.34, Vector3(0.31, 0.49, -0.07), Vector3(0.31, 0.43, -0.16)], # uncoil
	[34.0, 0.00, 0.11, 0.35, Vector3(0.45, 0.58, 0.08), Vector3(0.45, 0.58, -0.08)], # P3 double palm
	[50.0, 0.00, 0.09, 0.35, Vector3(0.41, 0.55, 0.09), Vector3(0.41, 0.55, -0.09)],
	[66.0, 0.00, 0.00, 0.38, Vector3(0.24, 0.45, 0.12), Vector3(0.22, 0.43, -0.12)], # mobile guard
]
const GUARD := 12
## [first tick, phase name from the animation doc]
const PHASES := [[0, "P0 low gather"], [3, "Scoop"], [6, "Sweep"], [14, "P1 right-front"], [18, "Yield"], [21, "Redirect"],
		[28, "P2 cradle"], [31, "Release"], [34, "P3 push"], [50, "Recovery"]]
## The flying current: [tick, mass, half width, half height, five spine points tail -> head].
## Owner direction: W01 wells out of the right palm and breaks free as it gains volume (no tail left, never a
## flail); W02 and the release never touch the caster.
const KEYS := [
	[0.0, 0.35, 0.15, 0.12, [Vector3(0.27, 0.40, -0.19), Vector3(0.30, 0.39, -0.21), Vector3(0.34, 0.39, -0.23), Vector3(0.38, 0.39, -0.25), Vector3(0.43, 0.40, -0.27)]],
	[3.0, 0.8, 0.27, 0.21, [Vector3(0.31, 0.47, -0.09), Vector3(0.46, 0.46, -0.23), Vector3(0.63, 0.48, -0.40), Vector3(0.80, 0.49, -0.57), Vector3(0.96, 0.50, -0.73)]],
	[6.0, 1.0, 0.36, 0.29, [Vector3(1.22, 0.54, -0.64), Vector3(1.48, 0.55, -0.62), Vector3(1.76, 0.56, -0.52), Vector3(2.02, 0.56, -0.38), Vector3(2.26, 0.56, -0.18)]],
	[9.0, 1.0, 0.37, 0.29, [Vector3(1.55, 0.56, -0.12), Vector3(1.80, 0.57, 0.06), Vector3(1.98, 0.57, 0.28), Vector3(2.08, 0.56, 0.54), Vector3(2.08, 0.55, 0.84)]],
	[14.0, 1.0, 0.34, 0.27, [Vector3(1.82, 0.52, 0.28), Vector3(1.88, 0.53, 0.52), Vector3(1.86, 0.54, 0.76), Vector3(1.76, 0.53, 0.99), Vector3(1.58, 0.52, 1.20)]],
	[18.0, 1.1, 0.38, 0.29, [Vector3(2.22, 0.52, 0.66), Vector3(2.07, 0.53, 0.81), Vector3(1.88, 0.53, 0.88), Vector3(1.67, 0.53, 0.86), Vector3(1.48, 0.53, 0.76)]],
	[21.0, 1.15, 0.4, 0.3, [Vector3(1.88, 0.52, 0.82), Vector3(2.04, 0.52, 0.54), Vector3(2.06, 0.52, 0.24), Vector3(1.96, 0.51, -0.06), Vector3(1.78, 0.50, -0.30)]],
	[24.0, 1.15, 0.38, 0.29, [Vector3(1.80, 0.48, 0.10), Vector3(1.78, 0.47, -0.20), Vector3(1.62, 0.46, -0.47), Vector3(1.40, 0.45, -0.64), Vector3(1.12, 0.44, -0.72)]],
	[28.0, 1.1, 0.26, 0.21, [Vector3(0.70, 0.41, -0.25), Vector3(0.78, 0.40, -0.36), Vector3(0.87, 0.40, -0.47), Vector3(0.96, 0.40, -0.58), Vector3(1.04, 0.41, -0.68)]], # P2, turned across so it never folds through itself
	[31.0, 1.2, 0.34, 0.27, [Vector3(0.80, 0.49, -0.30), Vector3(0.95, 0.51, -0.21), Vector3(1.12, 0.52, -0.11), Vector3(1.30, 0.50, -0.04), Vector3(1.48, 0.47, 0.00)]],
	[34.0, 1.1, 0.55, 0.38, [Vector3(1.00, 0.50, -0.02), Vector3(1.30, 0.48, 0.00), Vector3(1.57, 0.42, 0.00), Vector3(1.83, 0.30, 0.00), Vector3(2.05, 0.14, 0.00)]],
	[39.0, 0.0, 0.75, 0.15, [Vector3(1.55, 0.15, 0.00), Vector3(1.85, 0.10, 0.00), Vector3(2.15, 0.08, 0.00), Vector3(2.40, 0.06, 0.00), Vector3(2.60, 0.05, 0.00)]],
]
## 1 while the water still wells out of the palm, 0 once it has broken free.
const HELD := [2.0, 5.5]
const SPAWN := 34.0 # tide_wave and wake: W03 start + 6 windup
const RELEASE := 40.0 # tide_wave lifetime, ticks
const ROWS := 56
const RING := 28

@export_range(1, 3) var first := 1
@export_range(1, 3) var last := 3
@export var mirrored := false ## mirror the whole phrase: matches the core's left-to-right W02 sweep

var _current: MeshInstance3D
var _breaker: MeshInstance3D
## Game overlay (seen straight down): the breaker reads by its footprint, so it is shaped
## as a crescent with tapered ends, a foam lip and a lighter, ragged back. Off = the lab look.
var top_down := false
var _floor: ShaderMaterial
var _skins: Array[ShaderMaterial] = []
var _drops: Array[Dictionary] = []
var _dots := MultiMesh.new()
var _spray: Array[Dictionary] = []


func _ready() -> void:
	scale.z = -1.0 if mirrored else 1.0
	_current = _body()
	_breaker = _body()
	var plane := PlaneMesh.new()
	plane.size = Vector2(9.0, 5.0)
	_floor = ShaderMaterial.new()
	_floor.shader = load(HERE + "floor.gdshader")
	_floor.render_priority = -8
	var ground := MeshInstance3D.new()
	ground.layers = preload("res://vfx/water/layers.gd").GROUND
	ground.mesh = plane
	ground.material_override = _floor
	ground.position = Vector3(3.5, 0.012, 0)
	add_child(ground)
	_build_drops()
	sample(start())


## Chain tick where this scene begins, and where its last strike's own motion ends.
func start() -> float:
	return CHAIN[first - 1]


func finish() -> float:
	return [30.0, 46.0, 118.0][last - 1]


## t is the chain tick.
func sample(t: float) -> void:
	var rng_t := clampf(t, 0.0, 39.0)
	_draw_current(t, rng_t)
	_draw_breaker(t)
	_draw_floor(t)
	_draw_drops(t)
	_draw_spray(t)


# [value per field] of a keyframe table at tick t: Catmull-Rom, so P1 and P2 keep their velocity.
func _keyed(table: Array, t: float) -> Array:
	var i := 0
	while i < table.size() - 2 and t >= table[i + 1][0]:
		i += 1
	var u := clampf((t - table[i][0]) / (table[i + 1][0] - table[i][0]), 0.0, 1.0)
	var k: Array = [table[maxi(i - 1, 0)], table[i], table[i + 1], table[mini(i + 2, table.size() - 1)]]
	var out := []
	for field in range(1, table[0].size()):
		if k[1][field] is Array:
			var points: Array[Vector3] = []
			for n in range(k[1][field].size()):
				points.append((k[1][field][n] as Vector3).cubic_interpolate(k[2][field][n], k[0][field][n], k[3][field][n], u))
			out.append(points)
		elif k[1][field] is Vector3:
			out.append((k[1][field] as Vector3).cubic_interpolate(k[2][field], k[0][field], k[3][field], u))
		else:
			out.append(cubic_interpolate(k[1][field], k[2][field], k[0][field], k[3][field], u))
	return out


## The caster at chain tick t: [torso yaw, weight, hip height, right palm, left palm].
## A scene that stops early relaxes into guard; a standalone entry holds the inherited pose.
func body(t: float) -> Array:
	var end: float = [14.0, 28.0, 50.0][last - 1]
	var state := _keyed(BODY, clampf(t, start(), end))
	var guard: Array = BODY[GUARD]
	var relax := smoothstep(end + 3.0, end + 18.0, t)
	for i in range(5):
		state[i] = lerp(state[i], guard[i + 1], relax)
	return state


## [mass, half width, half height, five spine points tail -> head] at chain tick t.
func pose(t: float) -> Array:
	var state := _keyed(KEYS, t)
	for i in range(3):
		state[i] = maxf(state[i], 0.0)
	var points: Array[Vector3] = state[3]
	# drawn out behind its head while it travels; compact again in the cradle
	var stretch := 1.0 + 0.4 * smoothstep(4.0, 7.0, t) * (1.0 - smoothstep(22.0, 27.0, t))
	var head := points[4]
	for i in range(4):
		points[i] = head + (points[i] - head) * stretch
	points[0] = points[0].lerp(_keyed(BODY, clampf(t, 0.0, 34.0))[3], held(t))
	return state


func held(t: float) -> float:
	return 1.0 - smoothstep(HELD[0], HELD[1], t)


func _spine(points: Array[Vector3], s: float) -> Vector3:
	var x := clampf(s, 0.0, 1.0) * 4.0
	var i := mini(int(x), 3)
	return points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, 4)], x - i)


func _draw_current(t: float, at: float) -> void:
	# standalone entry: gather an equivalent mass into the inherited pose
	var gather := 1.0 if first == 1 else smoothstep(start() - 5.0, start() + 2.0, t)
	# a chain that stops here lets the cosmetic water drop and settle
	var end: float = [14.0, 28.0, 99.0][last - 1]
	var settle := smoothstep(end + 1.0, end + 14.0, t)
	var state := pose(at)
	var mass: float = state[0] * gather
	_current.visible = mass > 0.02 and settle < 1.0 and t >= start() - 5.0
	if not _current.visible:
		return
	var grow := minf(sqrt(mass), 1.1)
	var width: float = state[1] * grow * (1.0 + settle * 0.7)
	var height: float = state[2] * grow * (1.0 - settle * 0.85)
	var points: Array[Vector3] = state[3]
	var grid: Array[PackedVector3Array] = []
	var paint: Array[PackedColorArray] = []
	for i in range(ROWS + 1):
		var s := float(i) / ROWS
		var c := _spine(points, s)
		# the falling water of a stopped chain
		c.y = lerpf(c.y, 0.03, settle * settle)
		var tangent := (_spine(points, s + 0.02) - _spine(points, s - 0.02)).normalized()
		var side := Vector3(-tangent.z, 0, tangent.x).normalized()
		var over := side.cross(tangent).normalized()
		# thin only where it still wells out of the palm; free, it is a full body with a short blunt rear
		var rear := lerpf(0.2 + 0.8 * smoothstep(0.0, 0.5, s), 0.09 + 0.91 * pow(smoothstep(0.1, 0.78, s), 1.3), held(t))
		rear *= sqrt(clampf(s / 0.12, 0.04, 1.0))
		var girth := rear * sqrt(maxf(1.0 - pow(maxf(s - 0.78, 0.0) / 0.22, 2.0), 0.0))
		girth *= 1.0 + 0.08 * sin(s * 13.0 - t * 0.55) + 0.04 * sin(s * 23.0 + t * 0.4)
		var ring := PackedVector3Array()
		var tint := PackedColorArray()
		for j in range(RING + 1):
			var a := TAU * j / RING
			var up := sin(a)
			var roll := maxf(up, 0.0) * maxf(up, 0.0) * width * 0.3 * smoothstep(0.35, 0.85, s)
			var spot := c + side * (cos(a) * width + roll) * girth + over * up * height * girth
			spot.y = maxf(spot.y, 0.012)
			# a torn, leaping ridge along the leading shoulder
			var ridge := pow(maxf(cos(a - 1.1), 0.0), 8.0) * smoothstep(0.4, 0.75, s) * (1.0 - smoothstep(0.93, 1.0, s))
			var leap := ridge * height * (0.12 + 0.4 * pow(absf(sin(s * 29.0 - t * 0.8) * sin(s * 11.0 + t * 0.3)), 0.6))
			spot += Vector3(0, leap, 0) + side * leap * 0.5
			ring.append(spot)
			var shoulder := maxf(smoothstep(0.55, 0.9, s) * maxf(cos(a - 0.9), 0.0) * 0.8, ridge * 1.15)
			var tail := (1.0 - smoothstep(0.0, 0.25, s)) * 0.3
			tint.append(Color(clampf(shoulder * 0.9 + tail + settle * 0.4, 0.0, 1.0), smoothstep(0.1, 1.0, up) * s * 0.55, 0))
		grid.append(ring)
		paint.append(tint)
	_current.mesh = _surface(grid, paint)
	var skin := _skins[0]
	skin.set_shader_parameter("flow", t)
	skin.set_shader_parameter("churn", 0.065 * grow)
	skin.set_shader_parameter("erode", settle)


## [front x, height 0..1, curl 0..1, collapse 0..1] of the breaker at chain tick t.
func wave(t: float) -> Array:
	var age := t - SPAWN
	# front = tide_wave centre (130 px + 7 px per tick) + its 52 px radius; it stops where the hits end
	var travel := (182.0 + 7.0 * clampf(age, 0.0, RELEASE)) / PX
	var front := lerpf(1.5, travel, smoothstep(-2.0, 1.0, age))
	var rise := smoothstep(-2.0, 10.0, age) * 0.97 + 0.03
	var curl := smoothstep(3.0, 22.0, age)
	var fall := smoothstep(RELEASE - 6.0, RELEASE + 16.0, age)
	return [front, rise, curl, fall]


func _draw_breaker(t: float) -> void:
	var age := t - SPAWN
	_breaker.visible = last == 3 and age > -2.0 and age < RELEASE + 28.0
	if not _breaker.visible:
		return
	var state := wave(t)
	var front: float = state[0]
	var rise: float = state[1]
	var curl: float = state[2]
	var fall: float = state[3]
	# cross-section, (x behind the front, y): back toe -> crest -> lip -> inner face -> front toe
	var swell: Array[Vector2] = [Vector2(-2.0, 0.0), Vector2(-1.6, 0.30), Vector2(-1.15, 0.78), Vector2(-0.62, 1.22), Vector2(-0.28, 1.40),
			Vector2(-0.08, 1.34), Vector2(0.02, 1.18), Vector2(0.04, 1.02), Vector2(0.03, 0.88), Vector2(0.02, 0.70), Vector2(0.0, 0.48), Vector2(0.0, 0.22), Vector2(0.05, 0.0)]
	var curled: Array[Vector2] = [Vector2(-2.25, 0.0), Vector2(-1.8, 0.55), Vector2(-1.40, 1.30), Vector2(-0.80, 1.80), Vector2(-0.15, 1.90),
			Vector2(0.62, 1.72), Vector2(0.95, 1.12), Vector2(0.62, 0.82), Vector2(0.25, 1.38), Vector2(-0.52, 1.32), Vector2(-0.82, 0.72), Vector2(-0.45, 0.22), Vector2(0.10, 0.0)]
	var broken: Array[Vector2] = [Vector2(-2.4, 0.0), Vector2(-1.9, 0.20), Vector2(-1.55, 0.34), Vector2(-1.0, 0.48), Vector2(-0.55, 0.56),
			Vector2(-0.20, 0.44), Vector2(0.02, 0.28), Vector2(0.12, 0.14), Vector2(0.08, 0.22), Vector2(-0.10, 0.28), Vector2(-0.18, 0.16), Vector2(0.0, 0.08), Vector2(0.15, 0.0)]
	var profile: Array[Vector2] = []
	for n in range(13):
		profile.append(swell[n].lerp(curled[n], curl).lerp(broken[n], fall))
	var spread := lerpf(0.45, 1.05, smoothstep(-3.0, 12.0, age)) + fall * 0.2
	var grid: Array[PackedVector3Array] = []
	var paint: Array[PackedColorArray] = []
	var flip := -1.0 if mirrored else 1.0 # the open curl always faces the camera
	for i in range(ROWS + 1):
		var s := float(i) / ROWS
		var x := s * 12.0
		var n := mini(int(x), 11)
		var ring := PackedVector3Array()
		var tint := PackedColorArray()
		var p := profile[n].cubic_interpolate(profile[n + 1], profile[maxi(n - 1, 0)], profile[mini(n + 2, 12)], x - n)
		var lip := smoothstep(0.27, 0.43, s) * (1.0 - smoothstep(0.58, 0.66, s))
		var toe := maxf(smoothstep(0.9, 1.0, s), 1.0 - smoothstep(0.0, 0.14, s))
		# columns: far tapering shoulder -> tall near side, whose open cross-section shows the curl
		for j in range(RING * 2 + 1):
			var v := float(j) / RING - 1.0
			var shoulder := 1.0 - (pow(-v, 2.0) * 0.88 if v < 0.0 else pow(v, 4.0) * 0.22)
			if top_down: # both ends taper to nothing: no cut end face
				shoulder = 1.0 - pow(absf(v), 2.4)
			var ragged := 1.0 + 0.07 * sin(v * 7.0 + t * 0.22) + 0.045 * sin(v * 17.0 - t * 0.37 + s * 9.0)
			var px := front - 0.5 * fall + p.x * (0.55 + 0.45 * rise) * (0.45 + 0.55 * shoulder) - v * 0.2 - v * v * 0.25 + 0.12 * sin(v * 5.0 + 1.3) * p.y * (1.0 - maxf(v, 0.0))
			if top_down:
				px -= 0.6 * v * v * (0.6 + 0.4 * rise) # crescent: the ends trail behind the crest
				# soft lobes on the crest and the back edge; the lab's fine jitter reads as saw teeth from above
				px += lip * curl * 0.05 * sin(v * 7.0 + t * 0.3)
				px += (1.0 - smoothstep(0.0, 0.3, s)) * (0.14 * sin(v * 5.0 + t * 0.15) + 0.06 * sin(v * 11.0 - t * 0.23))
			else:
				px += lip * curl * (0.09 * sin(v * 23.0 + t * 0.6) + 0.05 * sin(v * 41.0 - t * 0.9))
			var z := v * spread * (1.0 + 0.12 * (1.0 - s)) * flip
			ring.append(Vector3(maxf(px, 0.35), maxf(p.y, 0.0) * 1.22 * rise * shoulder * ragged + lip * curl * 0.07 * maxf(sin(v * 19.0 - t * 0.4), 0.0) + 0.02, z))
			var foam := clampf(lip * (0.35 + 0.55 * curl) + toe * 0.5 + pow(maxf(-v, 0.0), 4.0) * 0.4 + fall * 0.42, 0.0, 0.88)
			var thin := smoothstep(0.45, 0.65, s) * (1.0 - smoothstep(0.85, 1.0, s)) + smoothstep(0.22, 0.45, s) * 0.3
			if top_down:
				# from above: a bright foam lip along the leading edge, a lighter thinning back
				foam = clampf(foam * 0.6 + smoothstep(0.5, 0.72, s) * (1.0 - smoothstep(0.82, 0.95, s)) * (0.55 + 0.4 * curl) + pow(absf(v), 6.0) * 0.5, 0.0, 0.9)
				thin = clampf(thin + (1.0 - smoothstep(0.05, 0.4, s)) * 0.9, 0.0, 1.0)
			# b pins the end column so the cross-section face stays welded to it
			tint.append(Color(foam, clampf(thin * (0.55 + 0.45 * v), 0.0, 1.0), smoothstep(0.8, 1.0, v)))
		grid.append(ring)
		paint.append(tint)
	var mesh := _surface(grid, paint)
	if not top_down:
		_add_face(mesh, grid, paint)
	_breaker.mesh = mesh
	var skin := _skins[1]
	skin.set_shader_parameter("flow", t)
	skin.set_shader_parameter("churn", 0.07 + 0.10 * fall)
	skin.set_shader_parameter("base_foam", 0.78)
	skin.set_shader_parameter("erode", smoothstep(RELEASE + 6.0, RELEASE + 28.0, age))


func _draw_floor(t: float) -> void:
	var points: Array[Vector3] = pose(clampf(t, 0.0, 39.0))[3]
	var trail := PackedVector2Array()
	for i in range(12):
		var c := _spine(points, i / 11.0)
		trail.append(Vector2(c.x, c.z))
	var end: float = [14.0, 28.0, 34.0][last - 1]
	var age := t - SPAWN
	var hit := last == 3
	for item: Array in [["trail", trail], ["flow", t],
			["shade", (1.0 - smoothstep(end + 4.0, end + 14.0, t) if last < 3 else 1.0 - smoothstep(34.0, 39.0, t)) if _current.visible else 0.0],
			["front", wave(t)[0]], ["surge", smoothstep(-2.0, 4.0, age) * (1.0 - smoothstep(RELEASE + 18.0, RELEASE + 60.0, age)) if hit else 0.0],
			# the wake lives 360 ticks in the core
			["field", smoothstep(6.0, 16.0, age) * (1.0 - smoothstep(340.0, 360.0, age)) if hit else 0.0]]:
		_floor.set_shader_parameter(item[0], item[1])


func guide(arc: Vector4, disc: Vector3) -> void:
	arc.z *= signf(scale.z) # hit shapes are core truth and never mirror with the phrase
	_floor.set_shader_parameter("arc", arc)
	_floor.set_shader_parameter("disc", disc)


# bounded, seeded droplets: shed by the current's shoulder, then by the crest and the collapse
func _build_drops() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in range(70):
		var born := rng.randf_range(2.0, 33.0)
		var points: Array[Vector3] = pose(born)[3]
		var c := _spine(points, rng.randf_range(0.5, 0.95))
		var go := (c - _spine(pose(born - 1.0)[3], 0.8)).normalized()
		_drops.append({"born": born, "wave": false, "at": c + Vector3(0, -0.12, 0),
				"v": Vector3(go.x * rng.randf_range(0.3, 1.6), rng.randf_range(-0.2, 1.4), go.z * rng.randf_range(0.3, 1.6) + rng.randf_range(-0.4, 0.4)),
				"size": rng.randf_range(0.01, 0.026)})
	for i in range(320):
		var splash := i >= 170
		var born := SPAWN + (rng.randf_range(RELEASE - 4.0, RELEASE + 8.0) if splash else rng.randf_range(4.0, RELEASE))
		var v := rng.randf_range(-1.0, 1.0)
		var front: float = wave(born)[0]
		var height := (0.5 if splash else 1.8) * (1.0 - absf(v) * 0.5)
		_drops.append({"born": born, "wave": true, "at": Vector3(front - v * v * 0.85 + rng.randf_range(-0.3, 0.3), height, v * 1.05),
				"v": Vector3(rng.randf_range(0.2, 3.2 if splash else 1.8), rng.randf_range(0.8, 3.8 if splash else 2.0), v * rng.randf_range(0.2, 1.6)),
				"size": rng.randf_range(0.01, 0.036)})
	for i in range(150):
		var born := SPAWN + rng.randf_range(0.0, RELEASE + 4.0)
		var v := rng.randf_range(-0.9, 1.0)
		_drops.append({"born": born, "wave": true, "at": Vector3(wave(born)[0] - v * 0.2 - v * v * 0.25 + rng.randf_range(-0.25, 0.1), 0.06, v * 1.05),
				"v": Vector3(rng.randf_range(0.3, 1.6), rng.randf_range(0.3, 1.5), v * rng.randf_range(0.3, 1.2)),
				"size": rng.randf_range(0.025, 0.055)})
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 6
	ball.rings = 3
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.albedo_color = Color(0.62, 0.88, 0.95)
	ball.material = skin
	_dots.transform_format = MultiMesh.TRANSFORM_3D
	_dots.mesh = ball
	_dots.instance_count = _drops.size()
	var node := MultiMeshInstance3D.new()
	node.multimesh = _dots
	node.custom_aabb = AABB(Vector3(-1, -1, -4), Vector3(12, 6, 8))
	add_child(node)
	# AetherFX mist as whitewater at the collapse; the strike reads without it
	if not FileAccess.file_exists(MIST):
		push_warning("No mist bake: run air-01 bake_mist.py for the collapse spray")
		return
	var image := Image.load_from_file(ProjectSettings.globalize_path(MIST))
	image.generate_mipmaps()
	var mist := ImageTexture.create_from_image(image)
	for i in range(14):
		var sprite := Sprite3D.new()
		sprite.texture = mist
		sprite.hframes = 4
		sprite.vframes = 5
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.render_priority = 4
		add_child(sprite)
		var v := i / 6.5 - 1.0
		_spray.append({"node": sprite, "v": v, "born": SPAWN + RELEASE - 6.0 + rng.randf_range(0.0, 8.0), "size": rng.randf_range(0.8, 1.3)})


func _draw_drops(t: float) -> void:
	for i in range(_drops.size()):
		var drop := _drops[i]
		var age: float = (t - drop.born) / 60.0
		var own: bool = (last == 3) if drop.wave else (drop.born >= start() and drop.born <= [16.0, 30.0, 34.0][last - 1])
		var spot: Vector3 = drop.at + drop.v * age + Vector3(0, -4.9 * age * age, 0)
		var size: float = drop.size * (1.0 - smoothstep(0.25, 0.65, age)) if own and age >= 0.0 and spot.y > 0.0 else 0.0
		var along: Vector3 = (drop.v + Vector3(0, -9.8 * maxf(age, 0.0), 0)).normalized()
		var basis := Basis(Quaternion(Vector3.UP, along)) * Basis.from_scale(Vector3(size, size * 2.2, size))
		# a current droplet leaves a brief flat splat where it lands
		if own and not drop.wave and age > 0.0 and spot.y <= 0.0:
			var land: float = (drop.v.y + sqrt(drop.v.y * drop.v.y + 19.6 * drop.at.y)) / 9.8
			var wide: float = drop.size * 1.3 * (1.0 - smoothstep(0.0, 0.2, age - land))
			spot = drop.at + drop.v * land
			spot.y = 0.016
			basis = Basis.from_scale(Vector3(wide, 0.004 if wide > 0.0 else 0.0, wide))
		_dots.set_instance_transform(i, Transform3D(basis, spot))


func _draw_spray(t: float) -> void:
	for item in _spray:
		var node: Sprite3D = item.node
		var age: float = (t - item.born) / 24.0
		node.visible = last == 3 and age > 0.0 and age < 1.0
		if node.visible:
			node.position = Vector3(wave(item.born)[0] - item.v * item.v * 0.85 + age * 0.35, 0.25 + age * 0.4, item.v * 1.05)
			node.frame = clampi(int(3.0 + age * 11.0), 0, 14)
			node.pixel_size = (0.8 + age * 0.9) * item.size / 256.0
			node.modulate = Color(0.78, 0.94, 0.98, (1.0 - smoothstep(0.45, 1.0, age)) * 0.7)


func _body() -> MeshInstance3D:
	var skin := ShaderMaterial.new()
	skin.shader = load(HERE + "water.gdshader")
	_skins.append(skin)
	var node := MeshInstance3D.new()
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


# the breaker's near end: its cross-section as one face, deep at the back and aqua in the barrel
func _add_face(mesh: ArrayMesh, grid: Array[PackedVector3Array], paint: Array[PackedColorArray]) -> void:
	var outline := PackedVector2Array()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var out := Vector3(0, 0, -1.0 if mirrored else 1.0)
	for i in range(grid.size()):
		var p := grid[i][-1]
		if not outline.is_empty() and outline[-1].distance_to(Vector2(p.x, p.y)) < 0.004:
			continue
		outline.append(Vector2(p.x, p.y))
		points.append(p)
		normals.append(out)
		uvs.append(Vector2(p.x * 0.7, p.y * 0.5))
		var s := float(i) / ROWS
		colors.append(Color(paint[i][-1].r * 0.7, smoothstep(0.4, 0.75, s), 1.0))
	# scalloped foot: lobes spill toward the viewer, so the base is not a ruled line
	var from := outline[-1].x
	var to := outline[0].x
	for k in range(1, 24):
		var x := lerpf(from, to, k / 24.0)
		var spill := 0.04 + 0.2 * absf(sin(x * 6.5) * sin(x * 2.3 + 1.0)) * sin(PI * k / 24.0)
		outline.append(Vector2(x, 0.012))
		points.append(Vector3(x, 0.012, points[0].z + out.z * spill))
		normals.append(out)
		uvs.append(Vector2(x * 0.7, 0.0))
		colors.append(Color(0.55, 0.3, 1.0))
	var index := Geometry2D.triangulate_polygon(outline)
	if index.is_empty():
		return # a collapsing outline can self-cross; the open end is fine then
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


# smooth surface from rows of points; normals from grid neighbours
func _surface(grid: Array[PackedVector3Array], paint: Array[PackedColorArray]) -> ArrayMesh:
	var rows := grid.size()
	var cols := grid[0].size()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for i in range(rows):
		for j in range(cols):
			var along := grid[mini(i + 1, rows - 1)][j] - grid[maxi(i - 1, 0)][j]
			var across := grid[i][mini(j + 1, cols - 1)] - grid[i][maxi(j - 1, 0)]
			points.append(grid[i][j])
			normals.append(across.cross(along).normalized())
			uvs.append(Vector2(float(i) / (rows - 1) * 3.0, float(j) / (cols - 1)))
			colors.append(paint[i][j])
	for i in range(rows - 1):
		for j in range(cols - 1):
			var a := i * cols + j
			var b := a + cols
			index.append_array(PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
