extends RefCounted
## The wanderer's pose from the player's snapshot state (M6.4d). Pure logic, no nodes. One shared
## move vocabulary for all elements: each move is a key table over the action's own phases
## (p 0-1 windup, 1-2 active, 2-3 recovery, from the pack's timing), so any timing plays without
## re-authoring and hit-stop holds the pose (the core freezes the action tick). Keys from the lab's
## Hero 02 cast stage (spikes/hero-02-astral-wanderer). Hand targets are hero-local: +z forward, y up.
## state: {action, phase 0-3, t (action tick), ct (channel ticks), timing {windup, active, recovery},
## speed px/s, accel px/s², time s, swap_age s, hit_age s (INF when none)}.

const BASE1 := Vector3(0.52, 0.62, 0.2)
const BASE2 := Vector3(-0.52, 0.66, 0.16)
const RUN_SPEED := 180.0 # px/s at which the glide lean is full
const CHARGES := ["water_sphere", "lightning", "boulder"] # M6.5b: held spells; their level actions (name_N) throw
const SWAP_TIME := 1.2
const FLINCH_TIME := 0.25

## Key tables: times in p; null in a list is the idle value; h2 null mirrors h1.
const MOVES := {
	"strike": {"p": [0.0, 1.0, 1.25, 2.0, 3.0],
		"h1": [null, Vector3(0.3, 0.88, -0.22), Vector3(0.14, 0.72, 0.66), Vector3(0.16, 0.68, 0.6), null],
		"lean": [0.0, -10.0, 16.0, 12.0, 0.0], "twist": [0.0, 0.0, 0.0, 0.0, 0.0],
		"squash": [null, 0.92, 1.07, 1.0, null], "glow": [null, 1.9, 3.2, 1.3, null]},
	"finisher": {"p": [0.0, 1.0, 1.25, 2.0, 3.0],
		"h1": [null, Vector3(0.36, 0.94, -0.26), Vector3(0.12, 0.74, 0.74), Vector3(0.16, 0.7, 0.64), null],
		"lean": [0.0, -12.0, 22.0, 16.0, 0.0], "twist": [0.0, -20.0, 25.0, 18.0, 0.0],
		"squash": [null, 0.9, 1.1, 1.0, null], "glow": [null, 2.2, 3.6, 1.5, null]},
	"heavy": {"p": [0.0, 1.0, 2.0, 2.3, 3.0],
		"h1": [null, Vector3(0.16, 0.78, 0.42), Vector3(0.16, 0.78, 0.42), Vector3(0.1, 0.76, 0.76), null],
		"lean": [0.0, 4.0, 4.0, 14.0, 0.0], "twist": [0.0, 0.0, 0.0, 0.0, 0.0],
		"squash": [null, 0.95, 0.95, 1.08, null], "glow": [null, 2.0, 2.0, 3.4, null]},
	"cast": {"p": [0.0, 1.0, 1.3, 2.0, 3.0],
		"h1": [null, Vector3(-0.22, 0.5, 0.34), Vector3(0.62, 0.52, 0.06), Vector3(0.6, 0.55, 0.04), null],
		"h2": [null, Vector3(-0.62, 0.44, 0.02), Vector3(0.3, 0.56, 0.48), Vector3(0.28, 0.58, 0.44), null],
		"lean": [0.0, -4.0, 9.0, 4.0, 0.0], "twist": [0.0, -24.0, 26.0, 20.0, 0.0],
		"squash": [null, 0.94, 1.05, 1.0, null], "glow": [null, 1.8, 2.8, 1.2, null]},
	"ultimate": {"p": [0.0, 1.0, 1.3, 2.0, 3.0],
		"h1": [null, Vector3(0.3, 1.15, 0.1), Vector3(0.66, 0.9, 0.3), Vector3(0.6, 0.8, 0.2), null],
		"lean": [0.0, -8.0, 10.0, 6.0, 0.0], "twist": [0.0, 0.0, 0.0, 0.0, 0.0],
		"squash": [null, 0.88, 1.12, 1.0, null], "glow": [null, 2.6, 4.0, 1.8, null]},
	"dodge": {"p": [0.0, 1.0, 1.3, 2.0, 3.0],
		"h1": [null, Vector3(0.44, 0.56, -0.1), Vector3(0.42, 0.5, -0.3), Vector3(0.44, 0.54, -0.2), null],
		"lean": [0.0, 8.0, 22.0, 18.0, 0.0], "twist": [0.0, 0.0, 0.0, 0.0, 0.0],
		"squash": [null, 0.9, 1.06, 1.0, null], "glow": [null, 1.4, 1.8, 1.2, null]},
	"ride": {"p": [0.0, 1.0, 2.0, 3.0],
		"h1": [null, Vector3(0.46, 0.5, -0.28), Vector3(0.46, 0.5, -0.28), null],
		"lean": [0.0, 20.0, 20.0, 0.0], "twist": [0.0, 0.0, 0.0, 0.0],
		"squash": [null, 0.94, 0.94, null], "glow": [null, 1.6, 1.6, null]},
}
const SWAP := {"p": [0.0, 0.35, 0.5, 0.8, 1.2],
	"h1": [null, Vector3(0.12, 0.88, 0.38), Vector3(0.1, 0.9, 0.38), Vector3(0.66, 0.8, 0.06), null],
	"h2": [null, Vector3(-0.12, 0.88, 0.38), Vector3(-0.1, 0.9, 0.38), Vector3(-0.66, 0.8, 0.06), null],
	"lean": [0.0, 0.0, 0.0, 0.0, 0.0], "twist": [0.0, 0.0, 0.0, 0.0, 0.0],
	"squash": [null, 0.95, 1.06, 1.0, null], "glow": [null, 2.4, 3.4, 1.6, null]}


## The move an action plays, or "" (none: the idle hover).
static func move_of(action: String) -> String:
	if action.begins_with("ult_") or action in ["void", "absolute_zero", "pressure_beam", "fire_meteor"]:
		return "ultimate"
	if action in CHARGES:
		return "charge"
	for c in CHARGES:
		if action.length() == c.length() + 2 and action.begins_with(c + "_") and action.right(1).is_valid_int():
			return "strike"
	if action == "air_dodge":
		return "ride"
	if action.ends_with("dodge"):
		return "dodge"
	if action.ends_with("_strike_heavy"):
		return "heavy"
	if action.ends_with("_strike_3") or action.ends_with("_ranged_3"):
		return "finisher"
	if action.ends_with("_strike_1") or action.ends_with("_strike_2") or action.ends_with("_ranged_1") or action.ends_with("_ranged_2"):
		return "strike"
	if action in ["fire_patch", "fire_vent", "water_surge", "water_draw", "earth_shock", "earth_fault", "air_crosswind", "air_carry", "star_pillar"]:
		return "cast"
	return ""


static func pose(s: Dictionary) -> Dictionary:
	var c: float = s.get("time", 0.0)
	var breath := sin(TAU * c / 1.7)
	var m := clampf(float(s.get("speed", 0.0)) / RUN_SPEED, 0.0, 1.0)
	var q := {
		"h1": BASE1 + Vector3(0.02 * breath, 0.03 * sin(TAU * c / 1.7 - 0.8), 0.0) + Vector3(-0.06, -0.06, -0.2) * m,
		"h2": BASE2 + Vector3(-0.02 * breath, 0.03 * sin(TAU * c / 1.7 - 1.3), 0.0) + Vector3(0.06, -0.06, -0.2) * m,
		"lean": m * 13.0 + clampf(float(s.get("accel", 0.0)) * 0.006, -6.0, 6.0) * m,
		"twist": 0.0, "squash": 1.0 + 0.02 * breath, "glow": 1.0 + 0.15 * sin(TAU * c / 1.1),
		"move": m, "bob": 0.035 * breath * (1.0 - 0.6 * m), "name": ""}
	var move := move_of(s.get("action", "")) if int(s.get("phase", 0)) > 0 else ""
	q.name = move
	if float(s.get("swap_age", INF)) < SWAP_TIME: # under any move: its open keys start and end at the swap pose
		_apply(q, SWAP, s.swap_age)
	if move != "":
		if move == "charge": # held: the ultimate's raise, however long the hold
			_apply(q, MOVES.ultimate, 1.0)
		else:
			_apply(q, MOVES[move], _p(s))
		if move == "heavy" and int(s.phase) == 2: # held: the hands keep gathering on the channel's ticks
			var ct := float(s.get("ct", 0))
			q.glow += 1.5 * minf(ct / 60.0, 1.0)
			var sway := Vector3(0.0, 0.03 * sin(ct * 0.2), 0.02 * sin(ct * 0.13))
			q.h1 += sway
			q.h2 += sway
	var hit := float(s.get("hit_age", INF))
	if hit < FLINCH_TIME:
		var k := 1.0 - hit / FLINCH_TIME
		q.lean -= 8.0 * k
		q.squash *= 1.0 - 0.05 * k
	return q


## The action's progress through its own phases: 0-1 windup, 1-2 active, 2-3 recovery.
static func _p(s: Dictionary) -> float:
	var tm: Dictionary = s.get("timing", {})
	var w := float(tm.get("windup", 0))
	var a := float(tm.get("active", 0))
	var r := float(tm.get("recovery", 0))
	var t := float(s.get("t", 0))
	match int(s.phase):
		1: return clampf(t / maxf(w, 1.0), 0.0, 1.0)
		2: return 1.0 + clampf((t - w) / maxf(a, 1.0), 0.0, 1.0)
		_: return 2.0 + clampf((t - w - a) / maxf(r, 1.0), 0.0, 1.0)


static func _apply(q: Dictionary, tbl: Dictionary, at: float) -> void:
	var h1: Vector3 = _track(tbl.p, tbl.h1, q.h1, at)
	var h2: Vector3 = q.h2
	if tbl.has("h2"):
		h2 = _track(tbl.p, tbl.h2, q.h2, at)
	else:
		var mirrored := []
		for v in tbl.h1:
			mirrored.append(null if v == null else Vector3(-v.x, v.y, v.z))
		h2 = _track(tbl.p, mirrored, q.h2, at)
	q.h1 = h1
	q.h2 = h2
	q.lean += _track(tbl.p, tbl.lean, 0.0, at)
	q.twist += _track(tbl.p, tbl.twist, 0.0, at)
	q.squash = _track(tbl.p, tbl.squash, q.squash, at)
	q.glow = _track(tbl.p, tbl.glow, q.glow, at)


## Keyed value at `at`, eased between neighbours; null keys take `rest`.
static func _track(times: Array, values: Array, rest: Variant, at: float) -> Variant:
	if at <= times[0]:
		return rest if values[0] == null else values[0]
	for i in times.size() - 1:
		if at <= times[i + 1]:
			var a: Variant = rest if values[i] == null else values[i]
			var b: Variant = rest if values[i + 1] == null else values[i + 1]
			var u := clampf((at - times[i]) / (times[i + 1] - times[i]), 0.0, 1.0)
			return lerp(a, b, u * u * (3.0 - 2.0 * u))
	var last: Variant = values[values.size() - 1]
	return rest if last == null else last
