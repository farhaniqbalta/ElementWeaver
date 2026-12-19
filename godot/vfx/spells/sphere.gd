extends "res://vfx/spells/spell_effect.gd"
## M6.5b · Water Sphere: Water 22 · Charged Water Orb from the lab (lab/spikes/water-22-charged-orb/orb_fx.gd at 8101e31,
## approved, impact variant A), one cast driven by the game; the drawing code is the lab's, unchanged except where
## marked "game:".
##   charge: the water_sphere action; the ball passes through the lab's level sizes at the game's thresholds
##       (Lv 1 at 30 ticks as the lab's tap, Lv 2 at 90, Lv 3 at 180) with the reached level's drops and gather area;
##   release: the level action's windup is the palms' swing; the ball leaves when the fly field spawns and flies for
##       its life (the lab's 38 / 46 / 56 ticks) from over the caster to where the field is;
##   impact: the field's end (its burst is the game's damage): the level's freeze (Big hits) and shake, the slam, the
##       ring wave, column, rain, spray, backwash and the rebound column; the sheet it lays fades into the game's
##       wet_ground look (drawn by the water effects where that field is).
## game: one cast (the lab plays three in a row); its frame is the caster's at the release (+x down the aim).
## Left out (non-goals): hits() (enemy reactions) and palms() (the hero has its own poses).

const SKIN := preload("res://vfx/spells/sphere/water.gdshader")
const FLOOR := preload("res://vfx/spells/sphere/floor_fx.gdshader")
const G := 12.0 # m/s², for drips and spray
const FADE := 70.0 # ticks a puddle takes to go
const WOBBLE := 24.0 # ticks per wobble loop in flight
const RING := 12 # sides of a tube
const JET_AT := 5.0 # ticks after landing that the centre column starts
const SLOSH := 36.0 # ticks of variant B's slosh wave
# per level: hold ticks, ball radius m, ball centre height m, gather radius m, drops, drop trip ticks (min, max), drop
# size m (min, max), flight ticks, splash radius lab px, wave height m, throw arc m; impact: freeze ticks, camera shake
# m, centre column height m, column ticks, rain drops, spray drops
const LEVEL := [
	{"name": "Lv 1", "hold": 30.0, "radius": 0.42, "height": 1.2, "gather": 1.3, "drops": 22, "trip": [16.0, 24.0], "drop": [0.045, 0.09], "flight": 38.0, "splash": 85.0, "wave": 0.45, "arc": 0.3, "pause": 3.0, "shake": 0.03, "jet": 0.9, "jet_t": 40.0, "rain": 10, "spray": 30},
	{"name": "Lv 2", "hold": 90.0, "radius": 0.82, "height": 1.62, "gather": 2.0, "drops": 44, "trip": [28.0, 42.0], "drop": [0.06, 0.13], "flight": 46.0, "splash": 135.0, "wave": 0.8, "arc": 0.45, "pause": 5.0, "shake": 0.07, "jet": 1.9, "jet_t": 52.0, "rain": 22, "spray": 56},
	{"name": "Lv 3", "hold": 180.0, "radius": 1.35, "height": 2.16, "gather": 2.7, "drops": 72, "trip": [34.0, 54.0], "drop": [0.07, 0.18], "flight": 56.0, "splash": 180.0, "wave": 1.25, "arc": 0.6, "pause": 8.0, "shake": 0.16, "jet": 3.4, "jet_t": 66.0, "rain": 40, "spray": 90},
]

const size_scale := 1.0
const variant := 0 # 0: A, launch and rebound column (approved); 1: B, ride the wave and slosh
## game: the charge's ball radius and gather radius (m) at the charge's ticks, through the lab's level sizes
const RADII := [[0.0, 0.42 * 0.18], [30.0, 0.42], [90.0, 0.82], [180.0, 1.35]]
const GATHERS := [[0.0, 1.3], [90.0, 2.0], [180.0, 2.7]]
const MAX_SHAKE_PX := 14.0 # feedback.gd max_shake_px: its offset is trauma² times this
const SHAKE_PX := 0.67 * 1.2 * 64.0 # shake()'s typical offset per unit of amplitude, in game px
const NEVER := 1.0e9

var casts: Array[Dictionary] = []
var finish := 0.0
var _t := -1.0 # game: effect ticks since the charge started
var _start_tick := -1.0
var _cancelled := false
var _frozen := false
var _skin: ShaderMaterial
var _floor: MeshInstance3D
var _drop_mesh: SphereMesh
var _bead_mesh: ArrayMesh # a ball of water with vertex colours (a plain sphere would read as all foam)


func _ready() -> void:
	_skin = ShaderMaterial.new()
	_skin.shader = SKIN
	_skin.set_shader_parameter("churn", 0.03)
	_drop_mesh = SphereMesh.new()
	_drop_mesh.radius = 1.0
	_drop_mesh.height = 2.0
	_drop_mesh.radial_segments = 10
	_drop_mesh.rings = 6
	_bead_mesh = _blob(Vector3.ZERO, 1.0, Vector3.UP, 1.0, 0.0, 0.0, 0.0)
	var paint := ShaderMaterial.new()
	paint.shader = FLOOR
	var plane := PlaneMesh.new()
	plane.size = Vector2(18.0, 12.0)
	_floor = _mesh_node(paint)
	_floor.mesh = plane
	_floor.position = Vector3(5.0, 0.004, 0.0)
	# game: one cast, charging until the release; its pools sized for Lv 3
	var spec: Dictionary = LEVEL[2]
	var c := {"level": 0, "name": "", "start": 0.0, "release": NEVER, "land": NEVER, "end": NEVER, "life": 50.0,
		"back_at": 35.0, "back": 20.0, "meet": 55.0, "radius": 1.35, "from": Vector3(0.02, 2.16, 0.0), "to": Vector3.ZERO,
		"splash": 85.0, "wave": 0.45, "arc": 0.3, "gather": 1.3, "hold": NEVER}
	c["ball"] = _mesh_node(_skin)
	c["wave_node"] = _mesh_node(_skin.duplicate())
	c["back_node"] = _mesh_node(_skin.duplicate())
	c["jet"] = _mesh_node(_skin)
	c["jet_tip"] = _drop_node(_bead_mesh)
	c["rebound"] = _mesh_node(_skin)
	c["rebound_tip"] = _drop_node(_bead_mesh)
	c["marks"] = []
	c["lifts"] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 22
	c["drops"] = []
	for j in range(int(spec["drops"])): # game: extra cycle ticks over the level's trip, first offset (share of a cycle), size (0-1), hash seed
		c["drops"].append([_drop_node(_bead_mesh), Vector4(rng.randf_range(4.0, 16.0), rng.randf(), rng.randf(), rng.randf_range(1.0, 99.0))])
	c["pool_rain"] = []
	for j in range(int(spec["rain"])):
		c["pool_rain"].append(_drop_node(_bead_mesh))
	c["pool_drips"] = []
	for j in range(10 + 3 * 2):
		c["pool_drips"].append(_drop_node(_bead_mesh))
	c["pool_spray"] = []
	for j in range(int(spec["spray"])):
		c["pool_spray"].append(_drop_node(_bead_mesh if j % 3 != 0 else _drop_mesh))
	c["rain"] = []
	c["drips"] = []
	c["spray"] = []
	casts.append(c)


## game: the ball leaves at tick `t` as Lv `i` + 1 (the lab's setup() for one cast).
func _release(c: Dictionary, i: int, t: float) -> void:
	var spec: Dictionary = LEVEL[i]
	var r := _charge_radius(c, t)
	c["from"] = c["from"] - Vector3(0, float(c["radius"]) - r, 0) # the ball keeps its height and size as it is flung
	c["radius"] = r
	c["level"] = i
	c["name"] = spec["name"]
	c["release"] = t
	c["land"] = t + spec["flight"]
	c["life"] = 50.0 + 10.0 * i # the main ring wave
	c["back_at"] = c["life"] * 0.7 # when the backwash starts, after landing, while the wave is still laying down
	c["back"] = 20.0 + 6.0 * i # a quick rush inward
	c["meet"] = c["back_at"] + c["back"] # when it meets at the centre
	c["end"] = c["land"] + c["meet"] + 36.0
	c["splash"] = spec["splash"] * size_scale
	c["wave"] = spec["wave"] * size_scale
	c["arc"] = spec["arc"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 22 + i
	for j in range(int(spec["rain"])): # direction, outward speed, when it breaks off, size
		c["rain"].append([c["pool_rain"][j], Vector4(rng.randf_range(0.0, TAU), rng.randf_range(0.15, 0.7), rng.randf(), rng.randf_range(0.02, 0.035 + 0.012 * i) * size_scale)])
	for j in range(10 + 3 * i): # when in the flight, direction, share of the ball's speed, size
		c["drips"].append([c["pool_drips"][j], Vector4(rng.randf_range(0.05, 0.95), rng.randf_range(0.0, TAU), rng.randf_range(0.2, 0.7), rng.randf_range(0.012, 0.022))])
	for j in range(int(spec["spray"])): # direction, outward speed, up speed; size
		var key := Vector4(rng.randf_range(0.0, TAU), rng.randf_range(0.5, 1.8), rng.randf_range(1.8, 3.4 + 0.9 * i), 0.0)
		var size := rng.randf_range(0.016, 0.03 + 0.016 * i) * size_scale
		c["spray"].append([c["pool_spray"][j], key, size])


func sample(t: float) -> void:
	_skin.set_shader_parameter("flow", t)
	for c in casts:
		_draw_gather(c, t)
		_draw_ball(c, t)
		if _cancelled: # game: a cancelled charge only drops what it held
			continue
		_draw_drips(c, t)
		_draw_wave(c, t)
		var spec: Dictionary = LEVEL[c["level"]]
		_draw_column(c, t, c["jet"], c["jet_tip"], JET_AT, float(spec["jet"]) * size_scale, spec["jet_t"], 1.0)
		_draw_rain(c, t)
		_draw_back(c, t)
		if variant == 0: # variant A: the backwash meets and throws up a smaller second column
			# it rises out of the closing ring, a quarter of the backwash before the ring meets, and is over in about 0.5 s
			_draw_column(c, t, c["rebound"], c["rebound_tip"], float(c["meet"]) - 0.25 * float(c["back"]), float(spec["jet"]) * size_scale * 0.55, 32.0, 0.75)
		else:
			_draw_column(c, t, c["rebound"], c["rebound_tip"], 1.0e9, 0.0, 1.0, 1.0)
		_draw_spray(c, t)
	_draw_floor(t)


## The ball's centre at tick t, or the landing spot after it lands.
func ball_at(c: Dictionary, t: float) -> Vector3:
	var from: Vector3 = c["from"]
	if t <= c["release"]:
		# it sits just over the palms and rises as it swells
		var lift := smoothstep(c["start"], c["start"] + 12.0, t)
		var grow: float = float(c["radius"]) - _charge_radius(c, t)
		return from + Vector3(0, 0.015 * sin(t * 0.1) - 0.08 * (1.0 - lift) - grow, 0)
	var k := clampf((t - c["release"]) / (c["land"] - c["release"]), 0.0, 1.0)
	var to: Vector3 = c["to"]
	var low: float = c["radius"] * 0.7
	var at := from.lerp(Vector3(to.x, low, to.z), k)
	at.y = lerpf(from.y, low, pow(k, 1.6)) + sin(PI * k) * float(c["arc"])
	return at


# ---------------------------------------------------------------------- charge
# Spirit-bomb gathering: each drop is reused cycle after cycle. In each cycle it lifts off a fresh spot of ground in the
# gather area, rises, and is pulled ever faster into the ball, where it is swallowed. The ground spots and curve sides
# come from a hash of the cycle, so no two trips share a path. Drops still in the air at release fall.
func _drop_trip(c: Dictionary, key: Vector4, t: float) -> Dictionary:
	var spec: Dictionary = LEVEL[c["level"]]
	var tt: float = minf(t, c["release"])
	var cycle: float = float(spec["trip"][1]) + key.x # game: the reached level's cycle (the lab bakes it per cast)
	var first: float = c["start"] + 4.0 + key.y * cycle
	if tt < first:
		return {}
	var n := floorf((tt - first) / cycle)
	var h := _h(key.w + n * 7.31)
	var fly: float = lerpf(float(spec["trip"][0]), float(spec["trip"][1]), _h(key.w * 1.7 + n * 3.1))
	if fly > cycle - 2.0:
		fly = cycle - 2.0
	var k := (tt - first - n * cycle) / fly
	if k > 1.0:
		return {}
	var ang := TAU * h + n * 2.39996
	var reach: float = lerpf(0.5, float(c["gather"]), sqrt(_h(key.w * 2.9 + n * 5.3)))
	var ground := Vector3(cos(ang) * reach, 0.0, sin(ang) * reach)
	var side := (_h(key.w * 4.1 + n * 1.9) - 0.5) * 0.8
	var at := _trip_at(c, ground, side, k, tt)
	var ahead := _trip_at(c, ground, side, minf(k + 0.03, 1.0), tt) - at
	var vel := ahead / (0.03 * fly / 60.0) if k < 0.97 else Vector3.UP
	var r := _charge_radius(c, tt)
	var size: float = lerpf(float(spec["drop"][0]), float(spec["drop"][1]), pow(key.z, 2.2)) * size_scale * smoothstep(0.0, 0.18, k) * smoothstep(r * 0.7, r * 1.02, at.distance_to(ball_at(c, tt)))
	return {"at": at, "vel": vel, "size": size, "ground": ground, "k": k}


func _trip_at(c: Dictionary, ground: Vector3, side: float, k: float, t: float) -> Vector3:
	var ball := ball_at(c, t)
	var r := _charge_radius(c, t)
	var out := Vector3(ground.x - ball.x, 0.0, ground.z - ball.z)
	out = out.normalized() if out.length() > 0.01 else Vector3.RIGHT
	var across := out.cross(Vector3.UP) * side
	var p1 := ground + Vector3(0, 0.45 + 0.25 * ball.y, 0) + across * 0.3
	var p2 := ball + out * (r + 0.55) + Vector3(0, -0.15 * r, 0) + across * (0.4 + 0.3 * r)
	var p3 := ball + out * r * 0.4
	return _bez(ground, p1, p2, p3, pow(k, 1.45))


func _draw_gather(c: Dictionary, t: float) -> void:
	var since: float = t - c["release"]
	var lifts: Array[Vector3] = []
	var in_play := int(LEVEL[c["level"]]["drops"]) # game: the reached level's drops
	for entry: Array in c["drops"]:
		var node: MeshInstance3D = entry[0]
		var key: Vector4 = entry[1]
		node.visible = false
		in_play -= 1
		if in_play < 0:
			continue
		var trip := _drop_trip(c, key, t)
		if trip.is_empty() or (since > 0.0 and since > 40.0):
			continue
		var at: Vector3 = trip["at"]
		var vel: Vector3 = trip["vel"]
		var size: float = trip["size"]
		if since > 0.0:
			var f := since / 60.0
			at += vel * 0.35 * f + Vector3(0, -0.5 * G * f * f, 0)
			vel = vel * 0.35 + Vector3(0, -G * f, 0)
			size *= 1.0 - smoothstep(20.0, 40.0, since)
		if size < 0.006 or at.y < 0.0:
			continue
		if float(trip["k"]) < 0.22 and since <= 0.0:
			lifts.append(Vector3(trip["ground"].x, trip["ground"].z, 1.0 - float(trip["k"]) / 0.22))
		# a drop stretched along its flight, thinner as it speeds up
		var speed := vel.length()
		var stretch := 1.0 + clampf(speed * 0.16, 0.0, 1.4)
		var y := vel.normalized() if speed > 0.01 else Vector3.UP
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		var thin := size / sqrt(stretch)
		node.transform = Transform3D(Basis(x * thin, y * size * stretch, z * thin), at)
		node.visible = true
	c["lifts"] = lifts


## game: through the lab's level sizes at the game's thresholds; after the release, the ball it was flung as.
func _charge_radius(c: Dictionary, t: float) -> float:
	if t >= float(c["release"]):
		return c["radius"]
	return _knots(RADII, minf(t, float(c["hold"])) - float(c["start"]))


static func _knots(knots: Array, t: float) -> float:
	for j in range(knots.size() - 1):
		if t < knots[j + 1][0]:
			return lerpf(knots[j][1], knots[j + 1][1], _out((t - knots[j][0]) / (knots[j + 1][0] - knots[j][0])))
	return knots[-1][1]


static func _h(x: float) -> float:
	var v := sin(x * 12.9898 + 4.1414) * 43758.5453
	return v - floorf(v)


# ---------------------------------------------------------------------- the ball
func _draw_ball(c: Dictionary, t: float) -> void:
	var node: MeshInstance3D = c["ball"]
	var a: float = t - c["land"]
	node.visible = t >= c["start"] and a < 10.0
	if not node.visible:
		return
	var r: float = c["radius"]
	var at := ball_at(c, t)
	var axis := Vector3.UP
	var stretch := 1.0
	var amp := 0.05
	var foam := 0.0
	if t <= c["release"]:
		# charging: grows with the hold, the water pouring in churning foam low on it
		r = _charge_radius(c, t)
		amp = 0.07
		foam = 0.55
	elif a < 0.0:
		# flight: stretched along the throw at first, then a loop of squash, stretch and bulges that settles
		var f: float = t - c["release"]
		var k: float = f / (c["land"] - c["release"])
		var ahead := ball_at(c, t + 1.0) - at
		axis = ahead.normalized() if ahead.length() > 0.0001 else Vector3.RIGHT
		stretch = 1.0 + 0.3 * exp(-f / 34.0) * cos(TAU * f / WOBBLE)
		amp = 0.05 + 0.07 * (0.5 + 0.5 * sin(f * 0.31)) * (1.0 - 0.4 * k)
		foam = 0.25
		var squash := smoothstep(0.82, 1.0, k)
		if squash > 0.0: # flattens just before it lands
			axis = axis.lerp(Vector3.UP, squash).normalized()
			stretch = lerpf(stretch, 0.6, squash)
			foam = 0.6
	else:
		# landed: held squashed flat through the freeze, then it slams down and slumps into the wave
		var k := _out(a / 10.0)
		at.y = r * 0.6 * (1.0 - k)
		stretch = lerpf(0.6, 0.25, k)
		amp = 0.1
		foam = 0.9
	node.mesh = _blob(at, r, axis, stretch, amp, t * 0.08, foam)


## A wobbling ball of water: a sphere whose surface bulges by amp, stretched by stretch along axis with its volume kept.
## Foam (vertex red) sits low on it, on the side away from the stretch axis.
func _blob(at: Vector3, r: float, axis: Vector3, stretch: float, amp: float, ph: float, foam: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lon := 28
	var lat := 16
	var side := 1.0 / sqrt(maxf(stretch, 0.05))
	for j in range(lat + 1):
		var phi := PI * j / lat
		for k in range(lon + 1):
			var th := TAU * k / lon
			var d := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var m := 1.0 + amp * (0.6 * sin(3.0 * d.x + 2.0 * d.y + ph * 6.0) + 0.4 * sin(4.0 * d.z - 3.0 * d.y + ph * 10.0) + 0.25 * sin(5.0 * d.x + 5.0 * d.z + ph * 14.0))
			var p := d * r * m
			var along := axis * p.dot(axis)
			p = along * stretch + (p - along) * side
			var n := (d + (axis * d.dot(axis)) * (1.0 / maxf(stretch, 0.05) - 1.0)).normalized()
			var low := smoothstep(-0.25, -0.85, d.y) * (0.6 + 0.4 * sin(th * 3.0 + ph * 4.0))
			st.set_color(Color(clampf(foam * low, 0.0, 1.0), 0.1 + 0.2 * (1.0 - absf(d.y)), 0, 1))
			st.set_uv(Vector2(th / TAU * 2.0 + ph * 0.4, phi / PI))
			st.set_normal(n)
			st.add_vertex(at + p)
	for j in range(lat):
		for k in range(lon):
			var p := j * (lon + 1) + k
			for q in [p, p + 1, p + lon + 1, p + 1, p + lon + 2, p + lon + 1]:
				st.add_index(q)
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	return mesh


# drips falling off the ball in flight; the first one is a bigger blob shed mid-flight
func _draw_drips(c: Dictionary, t: float) -> void:
	var flight: float = c["land"] - c["release"]
	var j := 0
	for entry: Array in c["drips"]:
		var node: MeshInstance3D = entry[0]
		var key: Vector4 = entry[1]
		var born: float = c["release"] + (0.5 if j == 0 else key.x) * flight
		var age := (t - born) / 60.0
		var from := ball_at(c, born) + Vector3(cos(key.y), -0.6, sin(key.y)) * float(c["radius"]) * 0.8
		var drift := (ball_at(c, born + 1.0) - ball_at(c, born)) * 60.0 * key.z
		var at := from + drift * age + Vector3(0, -0.5 * G * age * age, 0)
		node.visible = age > 0.0 and at.y > 0.0
		node.position = at
		var size: float = float(c["radius"]) * 0.17 if j == 0 else key.w
		node.scale = Vector3(size * 0.85, size * 1.3, size * 0.85)
		j += 1


# ---------------------------------------------------------------------- impact
# Order: a short freeze on contact (the stage holds time and shakes), the ball slams down and slumps into the ring wave,
# a column of water shoots up from the centre and collapses as rain, the wave runs out with heavy spray, then the water
# rushes back in. Variant A: the backwash meets at the centre and throws up a
# smaller second column. Variant B: it meets and sloshes back out as a smaller second wave.

## The main ring wave's front at tick t: (radius m, height m).
func wave_front(c: Dictionary, t: float) -> Vector2:
	var a: float = t - c["land"]
	if a < 0.0:
		return Vector2.ZERO
	var life: float = c["life"]
	var big: float = c["splash"] / PX
	var hw: float = c["wave"] * pow(sin(PI * clampf(a / (0.85 * life), 0.0, 1.0)), 0.8)
	return Vector2(big * lerpf(0.3, 1.0, _out(a / (0.75 * life))) * 1.02, hw)


func _draw_wave(c: Dictionary, t: float) -> void:
	var node: MeshInstance3D = c["wave_node"]
	var a: float = t - c["land"]
	var life: float = c["life"]
	var front := wave_front(c, t)
	node.visible = a >= 0.0 and front.y > 0.015
	if not node.visible:
		return
	var to: Vector3 = c["to"]
	node.mesh = _ring_mesh(Vector3(to.x, 0.0, to.z), front.x / 1.02, front.y, 1.3 + c["level"] * 1.9, a, 1.0)
	var paint := node.material_override as ShaderMaterial
	paint.set_shader_parameter("flow", t)
	paint.set_shader_parameter("churn", 0.04)
	paint.set_shader_parameter("erode", smoothstep(0.55 * life, life, a))


## A ring wave: rows from the foot to the lip, leaning outward (lean 1) or inward (lean -1), its lip uneven and curling.
func _ring_mesh(centre: Vector3, rr: float, hw: float, seed: float, a: float, lean: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 12
	var ring := 96
	for j in range(rows + 1):
		var v := float(j) / rows
		for k in range(ring + 1):
			var ang := TAU * k / ring
			var lip := 1.0 + 0.28 * sin(3.0 * ang + seed) + 0.12 * sin(7.0 * ang + seed * 2.0) + 0.06 * sin(13.0 * ang + seed * 3.0 + a * 0.08)
			var r := rr * (1.0 + lean * (0.3 * pow(v, 1.4) - 0.3)) + lean * rr * 0.08 * smoothstep(0.75, 1.0, v) * lip
			var y := hw * lip * sin(v * PI * 0.5) - hw * 0.14 * smoothstep(0.85, 1.0, v)
			st.set_color(Color(clampf(smoothstep(0.75, 1.0, v) * 0.95 + (1.0 - smoothstep(0.0, 0.18, v)) * 0.55, 0.0, 1.0), 0.08 + 0.45 * v * v, 0, 1))
			st.set_uv(Vector2(ang * 0.8, v * 0.6 + a * 0.01))
			st.set_normal(Vector3(cos(ang) * lean * (1.0 - v * 0.5), 0.45 + 0.4 * v, sin(ang) * lean * (1.0 - v * 0.5)).normalized())
			st.add_vertex(centre + Vector3(cos(ang) * r, y, sin(ang) * r))
	for j in range(rows):
		for k in range(ring):
			var p := j * (ring + 1) + k
			if lean > 0.0:
				for q in [p, p + ring + 1, p + 1, p + 1, p + ring + 1, p + ring + 2]:
					st.add_index(q)
			else:
				for q in [p, p + 1, p + ring + 1, p + 1, p + ring + 2, p + ring + 1]:
					st.add_index(q)
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	return mesh


## A column of water from the centre: it shoots up to hmax in the first third of its life, then its top falls back.
## Its tip breaks into rain at the peak.
func _draw_column(c: Dictionary, t: float, node: MeshInstance3D, tip: MeshInstance3D, a0: float, hmax: float, life: float, wide: float) -> void:
	var a: float = t - c["land"] - a0
	node.visible = false
	tip.visible = false
	if a < 0.0 or a > life:
		return
	var k := a / life
	var h := _column_top(hmax, k)
	if h < 0.04:
		return
	var r: float = float(c["radius"]) * wide
	var to: Vector3 = c["to"]
	var pts: Array[Vector3] = []
	var radii: Array[float] = []
	var paint: Array[Color] = []
	var thin := smoothstep(0.0, 0.2, k) * (1.0 - 0.7 * smoothstep(0.45, 1.0, k)) # swells in, then thins as it falls
	for q in range(15):
		var u := q / 14.0
		var sway := Vector3(sin(u * 4.0 + a * 0.2), 0, cos(u * 3.0 + a * 0.17)) * r * 0.08 * u
		pts.append(Vector3(to.x, h * u, to.z) + sway)
		var foot := 1.0 + 1.2 * pow(1.0 - smoothstep(0.0, 0.25, u), 2.0)
		var cap := sqrt(maxf(1.0 - pow(maxf(u - 0.88, 0.0) / 0.12, 2.0), 0.0))
		radii.append(maxf(r * lerpf(0.22, 0.11, u) * foot * thin * cap, 0.004))
		paint.append(Color(clampf(0.8 * smoothstep(0.7, 1.0, u) + 0.6 * (1.0 - smoothstep(0.0, 0.15, u)), 0.0, 1.0), 0.3 + 0.15 * u, 0, 1))
	node.visible = true
	node.mesh = _tube(pts, radii, paint, t)
	if k < 0.33:
		var bead := r * 0.17 * smoothstep(0.0, 0.15, k)
		tip.visible = bead > 0.004
		tip.transform = Transform3D(Basis.from_scale(Vector3(bead, bead * 1.2, bead)), pts[14] + Vector3.UP * bead * 0.6)


static func _column_top(hmax: float, k: float) -> float:
	if k < 0.33:
		return hmax * _out(k / 0.33)
	return hmax * (1.0 - pow((k - 0.33) / 0.67, 1.7))


# rain: the column's top breaking up at its peak and falling round it
func _draw_rain(c: Dictionary, t: float) -> void:
	var spec: Dictionary = LEVEL[c["level"]]
	var life: float = spec["jet_t"]
	var hmax: float = float(spec["jet"]) * size_scale
	var to: Vector3 = c["to"]
	for entry: Array in c["rain"]:
		var node: MeshInstance3D = entry[0]
		var key: Vector4 = entry[1]
		var born: float = c["land"] + JET_AT + life * (0.33 + 0.25 * key.z)
		var age := (t - born) / 60.0
		node.visible = false
		if age < 0.0:
			continue
		var dir := Vector3(cos(key.x), 0, sin(key.x))
		var from := Vector3(to.x, _column_top(hmax, 0.33 + 0.25 * key.z), to.z) + dir * float(c["radius"]) * 0.1
		var at := from + dir * key.y * sqrt(hmax) * age + Vector3(0, 0.8 * age - 0.5 * G * age * age, 0)
		if at.y <= 0.0:
			continue
		node.visible = true
		node.transform = Transform3D(Basis.from_scale(Vector3(key.w * 0.8, key.w * 1.4, key.w * 0.8)), at)
		_mark(c, at, key.w * 3.0, t)


# the backwash: once the wave has laid down, the water rushes back in as a low ring that leans inward
func _draw_back(c: Dictionary, t: float) -> void:
	var node: MeshInstance3D = c["back_node"]
	var a: float = t - c["land"]
	var big: float = c["splash"] / PX
	var to: Vector3 = c["to"]
	var centre := Vector3(to.x, 0.0, to.z)
	var seed: float = 4.1 + c["level"] * 2.3
	var k: float = (a - float(c["back_at"])) / float(c["back"])
	node.visible = false
	var paint := node.material_override as ShaderMaterial
	paint.set_shader_parameter("flow", t)
	paint.set_shader_parameter("churn", 0.05)
	if k >= 0.0 and k < 1.0:
		# it closes down onto the rebound column's foot and fades into it over its last third
		var hw: float = c["wave"] * (0.22 + 0.3 * k) * smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.65, 1.0, k))
		if hw > 0.015:
			node.visible = true
			node.mesh = _ring_mesh(centre, lerpf(big * 0.92, big * 0.17, pow(k, 1.3)), hw, seed, a, -1.0)
			paint.set_shader_parameter("erode", 0.15)
		return
	if variant != 1 or k < 1.0:
		return
	# variant B: the backwash meets and sloshes back out as a smaller wave
	var s: float = (a - float(c["meet"])) / SLOSH
	if s < 0.0 or s >= 1.0:
		return
	var hs: float = c["wave"] * 0.4 * pow(sin(PI * s), 0.8)
	if hs > 0.015:
		node.visible = true
		node.mesh = _ring_mesh(centre, lerpf(0.15, big * 0.6, _out(s)), hs, seed + 1.0, a, 1.0)
		paint.set_shader_parameter("erode", smoothstep(0.35, 1.0, s))


func _draw_spray(c: Dictionary, t: float) -> void:
	var to: Vector3 = c["to"]
	var big: float = c["splash"] / PX
	for entry: Array in c["spray"]:
		var node: MeshInstance3D = entry[0]
		var key: Vector4 = entry[1]
		var size: float = entry[2]
		var age: float = (t - c["land"] - 2.0 - fmod(key.x * 7.0, 10.0)) / 60.0
		var dir := Vector3(cos(key.x), 0, sin(key.x))
		var from := Vector3(to.x, float(c["wave"]) * 0.7, to.z) + dir * big * (0.3 + 0.2 * fmod(key.x * 3.0, 1.0))
		var at := from + dir * key.y * sqrt(big) * age + Vector3(0, key.z * age - 0.5 * G * age * age, 0)
		node.visible = age > 0.0 and at.y > 0.0
		if node.visible:
			node.transform = Transform3D(Basis.from_scale(Vector3(size * 0.85, size * 1.3, size * 0.85)), at)
			_mark(c, at, size * 3.0, t)


## A drop low enough to land soon leaves a small wet ring on the ground (the floor shows the latest few).
func _mark(c: Dictionary, at: Vector3, size: float, t: float) -> void:
	if at.y < 0.12:
		c["marks"].append(Vector4(at.x, at.z, maxf(size, 0.06), 0.8))


func _draw_floor(t: float) -> void:
	var paint := _floor.material_override as ShaderMaterial
	paint.set_shader_parameter("origin", _floor.position)
	paint.set_shader_parameter("flow", t)
	var spots := PackedVector4Array()
	var shadow := Vector4.ZERO
	var soak := Vector4.ZERO
	var ring := Vector4.ZERO
	for c in casts:
		var since: float = t - c["release"]
		var a: float = t - c["land"]
		var life: float = c["life"]
		var big: float = c["splash"] / PX
		var to: Vector3 = c["to"]
		var left := 1.0 - smoothstep(c["end"], c["end"] + FADE, t)
		if a >= 0.0 and left > 0.001:
			spots.append(Vector4(to.x, to.z, big * lerpf(0.3, 1.0, _out(a / (0.75 * life))) * (0.74 + 0.28 * smoothstep(0.6 * life, life, a)), left))
		if since <= 0.0 and t >= c["start"]:
			for lift: Vector3 in c["lifts"]:
				if spots.size() < 11:
					spots.append(Vector4(lift.x, lift.y, 0.12 + 0.06 * c["level"], lift.z * 0.8))
		if a >= 0.0:
			for mark: Vector4 in c["marks"]:
				if spots.size() < 12:
					spots.append(mark)
		c["marks"].clear()
		if t >= c["start"] - 8.0 and a < 10.0:
			var at := ball_at(c, t)
			shadow = Vector4(at.x, at.z, float(c["radius"]) * (1.3 + at.y * 0.25), 0.5 * smoothstep(c["start"], c["start"] + 20.0, t))
		var charge := smoothstep(c["start"], c["start"] + 20.0, t) * (1.0 - smoothstep(0.0, FADE, since))
		if charge > soak.w:
			soak = Vector4(0.0, 0.0, float(c["gather"]) * 1.08, charge)
		if a >= 0.0 and a < life:
			ring = Vector4(to.x, to.z, big * lerpf(0.3, 1.0, _out(a / (0.75 * life))) * 0.72, 1.0 - smoothstep(0.6 * life, life, a))
	spots.resize(12)
	paint.set_shader_parameter("puddles", spots)
	paint.set_shader_parameter("shadow", shadow)
	paint.set_shader_parameter("soak", soak)
	paint.set_shader_parameter("ring", ring)


# ---------------------------------------------------------------------- helpers
func _drop_node(mesh: Mesh) -> MeshInstance3D:
	var node := _mesh_node(_skin)
	node.mesh = mesh
	node.visible = false
	return node


static func _bez(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u: float) -> Vector3:
	var v := 1.0 - u
	return p0 * v * v * v + p1 * 3.0 * v * v * u + p2 * 3.0 * v * u * u + p3 * u * u * u


func _tube(points: Array[Vector3], radii: Array[float], paint: Array[Color], t: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := 0.0
	for j in range(points.size()):
		var ahead := points[mini(j + 1, points.size() - 1)] - points[maxi(j - 1, 0)]
		var axis := ahead.normalized() if ahead.length() > 0.0001 else Vector3.UP
		if j > 0:
			length += points[j].distance_to(points[j - 1])
		var right := axis.cross(Vector3.UP)
		if right.length() < 0.001:
			right = axis.cross(Vector3.FORWARD)
		right = right.normalized()
		var up := right.cross(axis).normalized()
		for k in range(RING + 1):
			var ang := TAU * k / RING
			var n := right * cos(ang) + up * sin(ang)
			st.set_color(paint[j])
			st.set_uv(Vector2(length * 1.4 - t * 0.02, float(k) / RING))
			st.set_normal(n)
			st.add_vertex(points[j] + n * radii[j])
	for j in range(points.size() - 1):
		for k in range(RING):
			var p := j * (RING + 1) + k
			for q in [p, p + 1, p + RING + 1, p + 1, p + RING + 2, p + RING + 1]:
				st.add_index(q)
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	return mesh


func _mesh_node(paint: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


static func _out(x: float) -> float:
	var k := clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - k, 3.0)


# ---------------------------------------------------------------------- game: driven by the cast

func update(s: Dictionary) -> void:
	freeze = 0.0
	var c: Dictionary = casts[0]
	if _start_tick < 0.0:
		_start_tick = float(s.tick) - float(s.t)
	var t := float(s.tick) - _start_tick
	_t = t
	var field: Dictionary = s.field
	if not _cancelled and c["release"] >= NEVER:
		# charging: over the caster, down its aim
		position = at(s.caster)
		rotation.y = -Vector2(s.aim).angle()
		if int(s.level) > 0 and c["hold"] >= NEVER:
			c["hold"] = t # released: the level action's windup is the palms' swing, the charge stops growing
		var held := minf(t, float(c["hold"]))
		c["level"] = (int(s.level) - 1) if int(s.level) > 0 else (2 if held >= 180.0 else (1 if held >= 90.0 else 0))
		c["gather"] = _knots(GATHERS, held) * size_scale
		if not field.is_empty():
			_release(c, maxi(int(s.level), 1) - 1, t - float(field.age))
	if not field.is_empty() and not _cancelled:
		var to := to_local(at(field.pos))
		c["to"] = Vector3(to.x, 0.0, to.z)
	if float(s.field_gone) >= 0.0 and not _frozen:
		_frozen = true
		c["land"] = float(s.field_gone) - _start_tick
		c["end"] = c["land"] + c["meet"] + 36.0
		if s.big:
			freeze = float(LEVEL[c["level"]]["pause"])
	_skin.set_shader_parameter("flow", t)
	sample(t)
	var a: float = t - float(c["land"])
	var amp := 0.0
	if not _cancelled and a >= 0.0 and a <= 45.0:
		amp = float(LEVEL[c["level"]]["shake"]) * exp(-a / 9.0) * size_scale
	shake = sqrt(amp * SHAKE_PX / MAX_SHAKE_PX)


## game: the charge ended with no throw: the drops it held fall, the ball slumps where it is into a small puddle.
func cancel() -> void:
	var c: Dictionary = casts[0]
	if _cancelled or c["release"] < NEVER:
		return
	_cancelled = true
	var t := maxf(_t, 0.0)
	var ball := ball_at(c, t)
	c["radius"] = _charge_radius(c, t)
	c["release"] = t
	c["land"] = t
	c["to"] = Vector3(ball.x, 0.0, ball.z)
	c["splash"] = float(c["radius"]) * 64.0
	c["end"] = t - 20.0


func finished() -> bool:
	return _t > float(casts[0]["end"]) + FADE


func ball_radius() -> float:
	return _charge_radius(casts[0], _t)


func ball_position() -> Vector3:
	return to_global(ball_at(casts[0], _t))


func drops_in_play() -> int:
	return int(LEVEL[casts[0]["level"]]["drops"])


## The ring wave's front now, in game px (0 when there is none).
func wave_px() -> float:
	if _cancelled or _t < float(casts[0]["land"]):
		return 0.0
	return wave_front(casts[0], _t).x * 64.0
