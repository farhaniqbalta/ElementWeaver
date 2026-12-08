extends RefCounted
## One Fire 14 combo move (F01 fireball, F02 roundhouse sweep, F03 twin fireballs fusing): the lab
## stage's _pose and _emit for that move (fire-15-sunforge-abilities/stage.gd), on a move clock
## from the action's own ticks, in the cast's frame (lab: caster at the origin facing +X, metres).
## The lab's lead-ins are compressed onto the game's windups; the commit lands on the first active tick.

const AT := [0.0, 0.95, 2.05] # the stage's commit times (F01, F02, F03)
const WINDUP := [4, 4, 6]
const LEAD := [0.22, 0.25, 0.3]
const F01_HIT := 5.9 # metres past the fist the F01 ball aims at: it blooms 160 px from the caster
const F03_HIT := 5.5
const MERGE := Vector3(2.05, 1.2, 0.0) # where the F03 twins fuse
const DONE := 1.2 # seconds after the commit: emission is over

var n: int
var frame: Transform3D
var flame: Node3D
var twins: Array = [] # F03's ball dicts
var _prev := 0.0 # the previous tick's clock
var _prev_foot_ang := 99.0


func _init(move: int, at: Transform3D, fire: Node3D, gt: float) -> void:
	n = move
	frame = at
	flame = fire
	_prev = clock(gt - 1.0)


func clock(gt: float) -> float:
	var w: float = WINDUP[n - 1]
	return lerpf(-LEAD[n - 1], 0.0, gt / w) if gt < w else (gt - w) / 60.0


func done() -> bool:
	return _prev > DONE


## One game tick of the move at its own tick gt.
func tick(gt: float) -> void:
	var c := clock(gt)
	var pct: float = AT[n - 1] + _prev
	var ct: float = AT[n - 1] + c
	_prev = c
	match n:
		1: _f01(pct, ct)
		2: _f02(ct)
		3: _f03(pct, ct)


func _w(p: Vector3) -> Vector3:
	return frame * p


func _v(v: Vector3) -> Vector3:
	return frame.basis * v


static func _win(a: float, b: float, x: float) -> float:
	return clampf((x - a) / (b - a), 0.0, 1.0)


static func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


func _f01(pct: float, ct: float) -> void:
	var F01: float = AT[0]
	var ext := _ease_out(_win(F01 - 0.06, F01 + 0.03, ct)) * (1.0 - _win(F01 + 0.22, F01 + 0.45, ct))
	var ld := _win(F01 - 0.25, F01 - 0.06, ct) * (1.0 - _win(F01 - 0.06, F01, ct))
	var fist := Vector3(0.32, 1.3, -0.22).lerp(Vector3(0.82, 1.32, -0.12), ext) + Vector3(-0.08, 0, 0) * ld
	if ct > F01 - 0.22 and ct < F01: # fist-local ignition
		flame.puff(_w(fist), _v(Vector3(0.6, 0.3, 0)), 3.0, 0.08, 0.22, 1.0, 0.3, 0.6, 0.55, 0.15)
	if pct < F01 and ct >= F01: # one fireball from the lead fist, with a flash on release
		flame.muzzle(_w(fist + Vector3(0.15, 0, 0)), 1.0)
		var src := fist + Vector3(0.2, 0, 0)
		flame.launch(frame, src, (flame.ground_target(src, F01_HIT) - src).normalized() * flame.ball_speed * flame.reach, 1.0)


## Roundhouse path of the right foot: from the right-rear (+Z) across the front to the left (-Z), low.
static func _foot_arc(u: float) -> Vector3:
	var a := lerpf(deg_to_rad(115.0), deg_to_rad(-55.0), u)
	return Vector3(cos(a) * 0.95, 0.72 - 0.08 * sin(PI * u), sin(a) * 0.95)


func _f02(ct: float) -> void:
	var F02: float = AT[1]
	var rng: RandomNumberGenerator = flame.rng
	var foot := Vector3(-0.3, 0.08, 0.3).lerp(Vector3(-0.1, 0.65, 0.55), _win(F02 - 0.3, F02 - 0.05, ct))
	if ct > F02 - 0.05:
		foot = _foot_arc(_ease_out(_win(F02 - 0.05, F02 + 0.22, ct)))
	var plant := _win(F02 + 0.3, F02 + 0.55, ct)
	if plant > 0.0:
		foot = _foot_arc(1.0).lerp(Vector3(0.35, 0.08, -0.1), plant)
	if ct > F02 - 0.25 and ct < F02 - 0.05: # leg-local ignition while chambering
		flame.puff(_w(foot), _v(Vector3(0, 0.4, 0)), 3.0, 0.08, 0.24, 1.0, 0.3, 0.55, 0.5, 0.15)
	# A thick low body follows the foot through the forward arc, lobes thrown outward and along the
	# sweep, and a crest along its outer edge that rolls outward and over like a breaking wave.
	if ct >= F02 - 0.03 and ct < F02 + 0.24:
		var ang := atan2(foot.z, foot.x)
		# by arc travelled, not by time, so the slowing end of the kick doesn't pile up a blob
		var travel := clampf(absf(angle_difference(_prev_foot_ang, ang)) / 0.19, 0.0, 1.6) if _prev_foot_ang < 9.0 else 0.0
		_prev_foot_ang = ang
		if ang < deg_to_rad(80.0) and travel > 0.05:
			var out := Vector3(foot.x, 0, foot.z).normalized()
			var tang := Vector3(out.z, 0, -out.x)
			var sw: float = flame.sweep_width
			for i in int(round(10 * flame.intensity * travel)):
				var sp := rng.randf_range(5.0, 11.0) * sw
				var v := out * sp + tang * rng.randf_range(1.5, 4.0) + Vector3(0, rng.randf_range(-0.1, 0.5), 0)
				var bp: Dictionary = flame.puff(_w(foot + out * 0.15), _v(v), 2.5, 0.4, rng.randf_range(1.4, 2.2), 1.0, rng.randf_range(0.8, 1.1), 1.0, 0.95, 0.3, 0.3)
				if not bp.is_empty(): # only the fast outer lobes curl up; the inner body stays low
					bp["lift"] = flame.curl_lift * pow(sp / (11.0 * sw), 2.0) * rng.randf_range(0.8, 1.2)
					bp.life += 0.35 * pow(sp / (11.0 * sw), 2.0)
			for j in int(round(3 * travel)):
				flame.crest_puff(frame, ang + rng.randf_range(-0.05, 0.05), TAU * j / 3.0 + rng.randf_range(-0.3, 0.3))
	elif ct >= F02 + 0.24:
		_prev_foot_ang = 99.0


func _f03(pct: float, ct: float) -> void:
	var F03: float = AT[2]
	var drive := _ease_out(_win(F03 - 0.04, F03 + 0.1, ct))
	var back := _win(F03 + 0.3, F03 + 0.6, ct)
	for side in [-1.0, 1.0]:
		var palm := Vector3(0.15, 1.15, 0.55 * side).lerp(Vector3(0.75, 1.2, 0.42 * side), drive).lerp(Vector3(0.25, 1.15, 0.25 * side), back)
		if ct > F03 - 0.3 and ct < F03: # twin palm ignitions
			flame.puff(_w(palm), _v(Vector3(0.4, 0.4, 0)), 3.0, 0.08, 0.25, 1.0, 0.3, 0.6, 0.55, 0.15)
		if pct < F03 + 0.02 and ct >= F03 + 0.02: # each palm fires; they converge ahead of the hands and fuse
			var src := palm + Vector3(0.15, 0, 0)
			flame.muzzle(_w(src), 0.75)
			var b: Dictionary = flame.launch(frame, src, (MERGE - src).normalized() * flame.ball_speed * 0.8, 0.75)
			b["twin"] = MERGE
			b["ahead"] = F03_HIT
			twins.append(b)


## The fused ball once the twins have met, else empty.
func fused() -> Dictionary:
	for b in twins:
		if not b.has("twin") and flame.balls.has(b):
			return b
	return {}
