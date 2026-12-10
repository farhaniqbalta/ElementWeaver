extends RefCounted
## Water moveset at natural timing (owner, 2026-12-10: "make water animation set"), following
## ElementWeaver/docs/presentation/animation/water.md: left foot forward, right foot rear, soft knees, open palms,
## rounded elbows, hips and waist leading. In place: the root moves only for WD01's core lunge (stage).
##   Combo W01 Rising Current -> W02 Ebbing Current -> W03 Breaking Tide, chained through the shared poses
##   P1 and P2 without holds, with the P3 -> P0 loop recovery straight into the next W01.
##   W04 Rising Spring, W05 Draw, W06 Torrential Dominion, WH01 Raging Current (in, loop, out),
##   WD01 Water Ski (forward, back, left, right).

const A := preload("res://character/water/pose_anim.gd")
const PoseRig := preload("res://character/pose_rig.gd")

const TICK := A.TICK
const G := A.GROUND

# Mobile Tai Chi guard: open lead palm forward, rear palm low at the centre line.
const GUARD := {
	"hips": Vector3(0.02, -0.16, 0.0), "hip_yaw": -15.0, "chest_yaw": -5.0, "lean": 4.0,
	"foot_l": Vector3(0.16, G, 0.27), "foot_yaw_l": -10.0,
	"foot_r": Vector3(-0.17, G, -0.22), "foot_yaw_r": -35.0, "heel_r": 0.0,
	"hand_l": Vector3(0.16, 1.2, 0.4), "elbow_l": Vector3(0.42, 0.92, 0.1),
	"finger_l": Vector3(-0.1, 1, 0.35), "palm_l": Vector3(-0.5, 0, 0.8), "fist_l": 0.05,
	"hand_r": Vector3(-0.04, 1.05, 0.28), "elbow_r": Vector3(-0.34, 0.9, -0.05),
	"finger_r": Vector3(0.3, 0.5, 1), "palm_r": Vector3(0.4, -0.4, 0.6), "fist_r": 0.05,
}

# --- Combo shared poses ---------------------------------------------------------------------------
# P0: rear-loaded, waist slightly left, both hands low left-front, right palm cupped over the left.
const P0 := {"hips": Vector3(0.0, -0.2, -0.05), "hip_yaw": 10.0, "chest_yaw": 6.0, "lean": 7.0,
	"hand_l": Vector3(0.26, 0.92, 0.3), "elbow_l": Vector3(0.45, 1.0, -0.05),
	"finger_l": Vector3(-0.2, 0, 1), "palm_l": Vector3(0, 1, 0),
	"hand_r": Vector3(0.18, 1.02, 0.34), "elbow_r": Vector3(-0.2, 1.0, 0.05),
	"finger_r": Vector3(0.3, 0, 1), "palm_r": Vector3(0, -1, 0.2)}
# Scoop: the right palm scoops up across the midline, the left supports underneath; hips start turning right.
const SCOOP := {"hips": Vector3(0.0, -0.19, 0.0), "hip_yaw": 0.0, "chest_yaw": 0.0, "lean": 5.0,
	"hand_l": Vector3(0.1, 0.98, 0.27), "elbow_l": Vector3(0.4, 0.9, 0.0),
	"finger_l": Vector3(-0.5, 0, 1), "palm_l": Vector3(0, 1, 0.2),
	"hand_r": Vector3(0.0, 1.1, 0.44), "elbow_r": Vector3(-0.3, 0.95, 0.15),
	"finger_r": Vector3(-0.6, 0.3, 0.7), "palm_r": Vector3(0, 0.7, 0.7)}
# Sweep: weight onto the left leg, the right arm arcs out to right-front, the left follows lower and closer.
const SWEEP := {"hips": Vector3(0.02, -0.18, 0.09), "hip_yaw": -25.0, "chest_yaw": -12.0, "lean": 5.0,
	"hand_l": Vector3(-0.1, 1.0, 0.35), "elbow_l": Vector3(0.25, 0.85, 0.1),
	"finger_l": Vector3(-0.3, 0, 1), "palm_l": Vector3(-0.7, 0.3, 0.5),
	"hand_r": Vector3(-0.45, 1.12, 0.45), "elbow_r": Vector3(-0.6, 0.9, 0.2),
	"finger_r": Vector3(0, 0.4, 1), "palm_r": Vector3(-1, 0, 0.3)}
# P1: right palm open right-front at waist to lower chest, left below and inside; torso turned right.
const P1 := {"hips": Vector3(0.02, -0.2, 0.12), "hip_yaw": -30.0, "chest_yaw": -14.0, "lean": 6.0,
	"hand_l": Vector3(-0.2, 0.98, 0.32), "elbow_l": Vector3(0.2, 0.85, 0.1),
	"hand_r": Vector3(-0.5, 1.08, 0.38), "elbow_r": Vector3(-0.6, 0.88, 0.15),
	"palm_r": Vector3(-1, 0, 0.1)}
# Yield: the rear knee bends as the front leg unloads; the right palm rolls inward, the left stays lower.
const YIELD := {"hips": Vector3(0.0, -0.21, -0.05), "hip_yaw": -24.0, "chest_yaw": -12.0, "lean": 4.0,
	"hand_r": Vector3(-0.45, 1.05, 0.34), "palm_r": Vector3(0.6, 0, 0.6), "finger_r": Vector3(-0.2, 0.3, 1),
	"hand_l": Vector3(-0.15, 0.95, 0.28)}
# Redirect: waist rotates right to left, the right forearm guides a rounded sweep across the front;
# the left palm opens underneath toward left-front.
const REDIRECT := {"hips": Vector3(0.0, -0.21, -0.05), "hip_yaw": 15.0, "chest_yaw": 10.0, "lean": 5.0,
	"hand_r": Vector3(0.22, 1.03, 0.46), "elbow_r": Vector3(-0.15, 0.9, 0.3),
	"finger_r": Vector3(0.3, 0.2, 1), "palm_r": Vector3(1, 0, 0.2),
	"hand_l": Vector3(0.4, 0.95, 0.3), "elbow_l": Vector3(0.5, 0.85, 0.0),
	"finger_l": Vector3(0.5, 0, 1), "palm_l": Vector3(0.6, 0.4, 0.5)}
# P2: compressed low cradle, rear-loaded, waist left; both hands low left-front, palms inward and up.
const P2 := {"hips": Vector3(0.0, -0.25, -0.08), "hip_yaw": 18.0, "chest_yaw": 10.0, "lean": 8.0,
	"hand_r": Vector3(0.14, 0.95, 0.3), "elbow_r": Vector3(-0.1, 0.88, 0.05),
	"finger_r": Vector3(0.2, 0.1, 1), "palm_r": Vector3(0.6, 0.6, 0),
	"hand_l": Vector3(0.25, 0.9, 0.32), "elbow_l": Vector3(0.42, 0.85, 0.05),
	"finger_l": Vector3(-0.1, 0, 1), "palm_l": Vector3(-0.3, 0.8, 0)}
# Release: uncoil toward the aim, hips forward onto the left leg; hands travel together, palms turning out.
const RELEASE := {"hips": Vector3(0.02, -0.2, 0.05), "hip_yaw": 0.0, "chest_yaw": 2.0, "lean": 6.0,
	"hand_l": Vector3(0.11, 1.08, 0.44), "elbow_l": Vector3(0.4, 0.9, 0.15),
	"hand_r": Vector3(-0.07, 1.08, 0.43), "elbow_r": Vector3(-0.38, 0.9, 0.12),
	"finger_l": Vector3(0, 0.6, 1), "finger_r": Vector3(0, 0.6, 1), "palm_l": Vector3(0, 0.3, 1), "palm_r": Vector3(0, 0.3, 1)}
# P3: both palms forward near chest height, elbows soft, front knee loaded, right foot supporting.
const P3 := {"hips": Vector3(0.03, -0.2, 0.14), "hip_yaw": -8.0, "chest_yaw": 5.0, "lean": 8.0, "heel_r": 10.0,
	"hand_l": Vector3(0.14, 1.24, 0.64), "elbow_l": Vector3(0.45, 0.95, 0.35),
	"hand_r": Vector3(-0.12, 1.24, 0.62), "elbow_r": Vector3(-0.43, 0.95, 0.33),
	"finger_l": Vector3(0, 1, 0.15), "finger_r": Vector3(0, 1, 0.15), "palm_l": Vector3(0, 0, 1), "palm_r": Vector3(0, 0, 1)}
# Loop recovery: elbows soften and both hands trace a downward-left curve as the weight shifts back.
const DOWNLEFT := {"hips": Vector3(0.0, -0.19, 0.03), "hip_yaw": 4.0, "chest_yaw": 4.0, "lean": 6.0, "heel_r": 0.0,
	"hand_l": Vector3(0.32, 1.04, 0.42), "elbow_l": Vector3(0.5, 0.95, 0.05),
	"hand_r": Vector3(0.14, 1.06, 0.48), "elbow_r": Vector3(-0.2, 0.95, 0.15),
	"finger_l": Vector3(0, 0.2, 1), "finger_r": Vector3(0.2, 0.2, 1), "palm_l": Vector3(0, 0.6, 0.6), "palm_r": Vector3(0, -0.6, 0.6)}

const W01_CORE := [[0, P0, "flow"], [10, SCOOP, "flow"], [18, SWEEP, "flow"], [26, P1, "flow"], [50, GUARD, "stop"]]
const W02 := [[8, YIELD, "flow"], [18, REDIRECT, "flow"], [28, P2, "flow"], [52, GUARD, "stop"]]
const W03 := [[8, RELEASE, "flow"], [16, P3, "stop"], [22, P3, "stop"], [50, GUARD, "stop"]]
const W03_LOOP := [[10, DOWNLEFT, "flow"], [20, P0, "flow"]]
const W01_TO_W02 := 38 # P1 in the standalone W01 (12 ticks of guard-to-P0 entry)
const W01L_TO_W02 := 26 # P1 in the looped W01
const W02_TO_W03 := 28 # P2
const W03_TO_LOOP := 17 # just after the push settles; no hold before circling back

# --- W04 Rising Spring: sense the ground, scoop up together, open the hands low, release. ---------------
const W04 := [
	[0, GUARD, "stop"],
	[12, {"hips": Vector3(0.02, -0.25, 0.03), "hip_yaw": -5.0, "chest_yaw": 0.0, "lean": 16.0,
		"hand_l": Vector3(0.17, 0.86, 0.46), "elbow_l": Vector3(0.45, 0.95, 0.15), "finger_l": Vector3(0, -0.3, 1), "palm_l": Vector3(0, -1, 0.3),
		"hand_r": Vector3(-0.12, 0.86, 0.44), "elbow_r": Vector3(-0.42, 0.95, 0.12), "finger_r": Vector3(0, -0.3, 1), "palm_r": Vector3(0, -1, 0.3)}, "stop"],
	[24, {"hips": Vector3(0.02, -0.14, 0.02), "lean": 5.0,
		"hand_l": Vector3(0.14, 1.12, 0.42), "finger_l": Vector3(0, 0.3, 1), "palm_l": Vector3(0, 1, 0.1),
		"hand_r": Vector3(-0.1, 1.12, 0.41), "finger_r": Vector3(0, 0.3, 1), "palm_r": Vector3(0, 1, 0.1)}, "flow"],
	[34, {"hips": Vector3(0.02, -0.19, 0.02), "lean": 8.0,
		"hand_l": Vector3(0.52, 0.98, 0.4), "elbow_l": Vector3(0.6, 0.9, 0.0), "finger_l": Vector3(0.7, 0, 0.7), "palm_l": Vector3(0.4, -0.9, 0),
		"hand_r": Vector3(-0.48, 0.98, 0.38), "elbow_r": Vector3(-0.6, 0.9, 0.0), "finger_r": Vector3(-0.7, 0, 0.7), "palm_r": Vector3(-0.4, -0.9, 0)}, "stop"],
	[40, {"hand_l": Vector3(0.53, 0.97, 0.4), "hand_r": Vector3(-0.49, 0.97, 0.38)}, "stop"],
	[62, GUARD, "stop"],
]

# --- W05 Draw: palm to the source, yield and draw it in, turn and guide it to the destination, deposit. -
const W05 := [
	[0, GUARD, "stop"],
	[12, {"hips": Vector3(0.02, -0.17, 0.03), "hip_yaw": 8.0, "chest_yaw": 10.0, "lean": 5.0,
		"hand_l": Vector3(0.34, 1.15, 0.6), "elbow_l": Vector3(0.55, 0.95, 0.3), "finger_l": Vector3(0.4, 0.2, 1), "palm_l": Vector3(0.3, -0.4, 0.8),
		"hand_r": Vector3(0.0, 1.0, 0.25)}, "stop"],
	[24, {"hips": Vector3(0.0, -0.2, -0.08), "hip_yaw": 5.0, "chest_yaw": 6.0, "lean": 0.0,
		"hand_l": Vector3(0.28, 1.2, 0.26), "elbow_l": Vector3(0.55, 0.95, -0.05), "finger_l": Vector3(0, 1, 0.3), "palm_l": Vector3(-0.2, 0.4, -0.8)}, "flow"],
	[36, {"hips": Vector3(0.0, -0.19, 0.04), "hip_yaw": -40.0, "chest_yaw": -15.0, "lean": 4.0,
		"hand_r": Vector3(-0.5, 1.12, 0.45), "elbow_r": Vector3(-0.6, 0.92, 0.2), "finger_r": Vector3(-0.3, 0.3, 1), "palm_r": Vector3(-0.7, 0, 0.7),
		"hand_l": Vector3(0.0, 1.1, 0.42), "elbow_l": Vector3(0.35, 0.92, 0.15), "finger_l": Vector3(-0.3, 0.3, 1), "palm_l": Vector3(-0.7, 0, 0.5)}, "flow"],
	[46, {"hips": Vector3(0.0, -0.22, 0.04), "lean": 8.0,
		"hand_r": Vector3(-0.45, 0.95, 0.45), "palm_r": Vector3(0, -1, 0.2), "finger_r": Vector3(-0.4, 0, 1),
		"hand_l": Vector3(-0.1, 0.95, 0.4), "palm_l": Vector3(0, -1, 0.2), "finger_l": Vector3(-0.4, 0, 1)}, "stop"],
	[52, {"hand_r": Vector3(-0.45, 0.94, 0.45), "hand_l": Vector3(-0.1, 0.94, 0.4)}, "stop"],
	[72, GUARD, "stop"],
]

# --- W06 Torrential Dominion: step wide, palms low, rise through the legs with large upward circles,
# open the arms broadly, turn the palms down and lower them with a soft knee compression; recover.
const WIDE_L := Vector3(0.26, G, 0.18)
const WIDE_R := Vector3(-0.26, G, -0.14)
static func w06_keys() -> Array:
	return [
		[0, GUARD, "stop"],
		[5, {"hips": Vector3(-0.02, -0.17, 0.0), "foot_l": Vector3(0.21, 0.14, 0.23)}, "flow"],
		[10, {"hips": Vector3(0.0, -0.21, 0.0), "hip_yaw": -8.0, "chest_yaw": 0.0, "lean": 5.0,
			"foot_l": WIDE_L, "foot_r": WIDE_R, "foot_yaw_l": -5.0, "foot_yaw_r": -25.0,
			"hand_l": Vector3(0.2, 0.92, 0.3), "elbow_l": Vector3(0.5, 1.0, 0.0), "finger_l": Vector3(0.2, 0, 1), "palm_l": Vector3(0, -1, 0.2),
			"hand_r": Vector3(-0.2, 0.92, 0.3), "elbow_r": Vector3(-0.5, 1.0, 0.0), "finger_r": Vector3(-0.2, 0, 1), "palm_r": Vector3(0, -1, 0.2)}, "flow"],
		[18, {"hips": Vector3(0.0, -0.22, 0.0)}, "stop"],
		[30, {"hips": Vector3(0.0, -0.11, 0.0), "lean": 0.0,
			"hand_l": Vector3(0.58, 1.2, 0.18), "elbow_l": Vector3(0.6, 0.9, -0.1), "finger_l": Vector3(1, 0.3, 0), "palm_l": Vector3(0.3, 1, 0),
			"hand_r": Vector3(-0.58, 1.2, 0.18), "elbow_r": Vector3(-0.6, 0.9, -0.1), "finger_r": Vector3(-1, 0.3, 0), "palm_r": Vector3(-0.3, 1, 0)}, "flow"],
		[40, {"hips": Vector3(0.0, -0.08, 0.0), "lean": -4.0,
			"hand_l": Vector3(0.26, 1.78, 0.16), "elbow_l": Vector3(0.6, 1.4, 0.0), "finger_l": Vector3(0, 1, 0), "palm_l": Vector3(-0.5, 0, 0.5),
			"hand_r": Vector3(-0.26, 1.78, 0.16), "elbow_r": Vector3(-0.6, 1.4, 0.0), "finger_r": Vector3(0, 1, 0), "palm_r": Vector3(0.5, 0, 0.5)}, "flow"],
		[50, {"hips": Vector3(0.0, -0.12, 0.0), "lean": 0.0,
			"hand_l": Vector3(0.76, 1.46, 0.2), "elbow_l": Vector3(0.6, 1.1, -0.2), "finger_l": Vector3(1, 0.3, 0.2), "palm_l": Vector3(0.2, 0, 1),
			"hand_r": Vector3(-0.76, 1.46, 0.2), "elbow_r": Vector3(-0.6, 1.1, -0.2), "finger_r": Vector3(-1, 0.3, 0.2), "palm_r": Vector3(-0.2, 0, 1)}, "stop"],
		[56, {"hand_l": Vector3(0.77, 1.47, 0.2), "hand_r": Vector3(-0.77, 1.47, 0.2)}, "stop"],
		[68, {"hips": Vector3(0.0, -0.25, 0.02), "lean": 6.0,
			"hand_l": Vector3(0.5, 1.0, 0.3), "elbow_l": Vector3(0.7, 1.1, 0.0), "finger_l": Vector3(0.6, 0, 1), "palm_l": Vector3(0, -1, 0),
			"hand_r": Vector3(-0.5, 1.0, 0.3), "elbow_r": Vector3(-0.7, 1.1, 0.0), "finger_r": Vector3(-0.6, 0, 1), "palm_r": Vector3(0, -1, 0)}, "stop"],
		[78, {"hips": Vector3(0.0, -0.25, 0.02)}, "stop"],
		[92, {"hips": Vector3(0.01, -0.18, 0.0), "foot_l": Vector3(0.21, 0.13, 0.23), "foot_r": WIDE_R.lerp(GUARD.foot_r, 0.6),
			"hand_l": Vector3(0.2, 1.1, 0.35), "hand_r": Vector3(-0.1, 1.0, 0.28)}, "flow"],
		[100, {"foot_l": GUARD.foot_l, "foot_r": GUARD.foot_r, "foot_yaw_l": GUARD.foot_yaw_l, "foot_yaw_r": GUARD.foot_yaw_r}, "flow"],
		[114, GUARD, "stop"],
	]

# --- WH01 Raging Current: Cloud Hands circles with alternating forward palm pushes, feet rooted. --------
const WH01_LOOP_TICKS := 60 # each hand pushes once per loop, so a push every 30 ticks; bolts follow the core (every 6)


## The channel loop at a time: each hand circles in front of the body at waist-chest height, half a cycle
## apart, and pushes forward once per cycle; the waist turns with the pushing hand. Exact at loop seams.
static func cloud_at(sec: float) -> Dictionary:
	var p: Dictionary = A.DEFAULTS.duplicate()
	p.merge(GUARD, true)
	var th := sec * TAU / (WH01_LOOP_TICKS * TICK)
	p.hips = Vector3(0.02 + 0.03 * sin(th), -0.2, 0.02)
	p.hip_yaw = -15.0 + 14.0 * sin(th)
	p.chest_yaw = -4.0 + 8.0 * sin(th)
	p.lean = 6.0
	for s in ["l", "r"]:
		var sign := 1.0 if s == "l" else -1.0
		var ph := th + (0.0 if s == "l" else PI)
		var push := pow(maxf(0.0, sin(ph)), 4.0)
		p["hand_" + s] = Vector3(sign * 0.1 + 0.15 * cos(ph), 1.06 + 0.09 * sin(ph) + 0.08 * push, 0.36 + 0.26 * push)
		p["elbow_" + s] = Vector3(sign * 0.45, 0.9, 0.1 + 0.2 * push)
		p["palm_" + s] = Vector3(-sign * 0.6, -0.4, 0.4).normalized().lerp(Vector3(0, 0, 1), push)
		p["finger_" + s] = Vector3(sign * 0.2, 0.3, 1).normalized().lerp(Vector3(0, 1, 0.2).normalized(), push)
		p["fist_" + s] = 0.05
	return p


## Velocity per tick of the loop at a time, so the entry and exit clips meet it without a pop.
static func _cloud_slope(sec: float) -> Dictionary:
	var a := cloud_at(sec)
	var b := cloud_at(sec + 0.5 * TICK)
	var out := {}
	for k in a:
		if a[k] is float or a[k] is Vector3:
			out[k] = (b[k] - a[k]) * 2.0
	return out


static func wh01_in_keys() -> Array:
	return [
		[0, GUARD, "stop"],
		[10, {"hips": Vector3(0.02, -0.2, 0.02), "hip_yaw": -10.0, "chest_yaw": -2.0, "lean": 6.0,
			"hand_l": Vector3(0.22, 1.0, 0.34), "elbow_l": Vector3(0.45, 0.9, 0.05), "palm_l": Vector3(-0.3, -0.6, 0.4), "finger_l": Vector3(0.1, 0.2, 1),
			"hand_r": Vector3(-0.2, 1.06, 0.34), "elbow_r": Vector3(-0.45, 0.9, 0.05), "palm_r": Vector3(0.3, -0.4, 0.5), "finger_r": Vector3(-0.1, 0.3, 1)}, "flow"],
		[24, cloud_at(0.0), "flow", _cloud_slope(0.0)],
	]


static func wh01_out_keys() -> Array:
	return [
		[0, cloud_at(0.0), "flow", _cloud_slope(0.0)],
		[12, {"hips": Vector3(0.02, -0.19, 0.02), "hip_yaw": -15.0, "chest_yaw": -4.0,
			"hand_l": Vector3(0.24, 0.98, 0.32), "hand_r": Vector3(-0.12, 0.98, 0.3),
			"palm_l": Vector3(0, -1, 0.2), "palm_r": Vector3(0, -1, 0.2)}, "flow"],
		[32, GUARD, "stop"],
	]


# --- WD01 Water Ski: gather water under the feet, ride it in a low sideways stance, yield, deposit. ------
# The core lunge: 480 px/s for 10 ticks from tick 0, easing in over the first 3 ticks. The feet ride the water,
# so they move with the root.
const WD01_TICKS := 10
const WD01_EASE := 3
const WD01_SPEED := 0.08 # m per tick
const WD01_DIRS := {"wd01_forward": Vector3(0, 0, 1), "wd01_back": Vector3(0, 0, -1),
	"wd01_left": Vector3(1, 0, 0), "wd01_right": Vector3(-1, 0, 0)}
const WD01_LEAD := {"hips": 1.0, "hip_yaw": 1.0, "chest_yaw": 0.5, "lean": 0.5, "tilt": 0.5}


## Distance travelled by the core lunge after t ticks (metres).
static func wd01_dist(t: float) -> float:
	t = clampf(t, 0.0, WD01_TICKS)
	if t <= WD01_EASE:
		return WD01_SPEED * t * t / (2.0 * WD01_EASE)
	return WD01_SPEED * (WD01_EASE / 2.0 + t - WD01_EASE)


static func wd01_keys(dir: Vector3) -> Array:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	var lean := 4.0 + d.z * 10.0
	var tilt := -d.x * 10.0
	return [
		[0, GUARD, "stop"],
		[3, {"hips": GUARD.hips + Vector3(0, -0.06, 0) + d * 0.02, "lean": 8.0,
			"hand_r": Vector3(-0.04, 0.92, 0.3), "elbow_r": Vector3(-0.35, 0.95, 0.0), "palm_r": Vector3(0, -1, 0.1), "finger_r": Vector3(0.3, 0, 1),
			"hand_l": Vector3(0.3, 1.08, 0.3), "palm_l": Vector3(0, -1, 0.3), "finger_l": Vector3(0.3, 0, 1)}, "flow"],
		[7, {"hips": GUARD.hips + Vector3(0, -0.09, 0) + d * 0.04, "hip_yaw": -40.0, "chest_yaw": -10.0, "lean": lean, "tilt": tilt,
			"foot_yaw_l": -30.0, "foot_yaw_r": -50.0,
			"hand_l": Vector3(0.42, 1.08, 0.18) + d * 0.04, "elbow_l": Vector3(0.6, 1.0, -0.1), "palm_l": Vector3(0.2, -1, 0), "finger_l": Vector3(1, 0, 0.3),
			"hand_r": Vector3(-0.36, 1.03, 0.05) + d * 0.04, "elbow_r": Vector3(-0.6, 1.0, -0.15), "palm_r": Vector3(-0.2, -1, 0), "finger_r": Vector3(-1, 0, 0.3)}, "flow"],
		[11, {"hips": GUARD.hips + Vector3(0, -0.1, 0) - d * 0.04, "lean": lean * 0.4, "tilt": tilt * 0.4,
			"hand_r": Vector3(-0.15, 1.0, 0.35) + d * 0.18, "palm_r": d, "finger_r": Vector3(0, 0.2, 1),
			"hand_l": Vector3(0.35, 1.05, 0.2)}, "flow"],
		[16, {"hips": GUARD.hips + Vector3(0, -0.06, 0), "hip_yaw": -18.0, "chest_yaw": -6.0, "lean": 5.0, "tilt": 0.0,
			"foot_yaw_l": GUARD.foot_yaw_l, "foot_yaw_r": GUARD.foot_yaw_r,
			"hand_l": GUARD.hand_l.lerp(Vector3(0.35, 1.05, 0.2), 0.4), "hand_r": GUARD.hand_r.lerp(Vector3(-0.15, 1.0, 0.35), 0.4),
			"palm_l": GUARD.palm_l, "palm_r": GUARD.palm_r, "finger_l": GUARD.finger_l, "finger_r": GUARD.finger_r,
			"elbow_l": GUARD.elbow_l, "elbow_r": GUARD.elbow_r}, "flow"],
		[34, GUARD, "stop"],
	]


static func _shift(keys: Array, dt: int) -> Array:
	var out := []
	for k in keys:
		var c: Array = k.duplicate()
		c[0] += dt
		out.append(c)
	return out


## name -> [keys, length in ticks, lead]. Chained clips start from the pose and velocity of the clip they cancel.
static func clips() -> Dictionary:
	var w01: Array = [[0, GUARD, "stop"]] + _shift(W01_CORE, 12)
	var w02: Array = A._entry(w01, W01_TO_W02) + W02
	var w03: Array = A._entry(w02, W02_TO_W03) + W03
	var loop: Array = A._entry(w03, W03_TO_LOOP) + W03_LOOP
	var w01l: Array = A._entry(loop, 20) + W01_CORE.slice(1)
	var out := {"w01_rising_current": [w01, 62, A.LEAD], "w02_ebbing_current": [w02, 52, A.LEAD],
		"w03_breaking_tide": [w03, 50, A.LEAD], "w03_loop_recovery": [loop, 20, A.LEAD], "w01_from_loop": [w01l, 50, A.LEAD],
		"w04_rising_spring": [W04, 62, A.LEAD], "w05_draw": [W05, 72, A.LEAD], "w06_torrential_dominion": [w06_keys(), 114, A.LEAD],
		"wh01_in": [wh01_in_keys(), 24, A.LEAD], "wh01_out": [wh01_out_keys(), 32, A.LEAD]}
	for n in WD01_DIRS:
		out[n] = [wd01_keys(WD01_DIRS[n]), 34, WD01_LEAD]
	return out


static func guard_at(sec: float) -> Dictionary:
	var p: Dictionary = A.DEFAULTS.duplicate()
	p.merge(GUARD, true)
	var s := sin(sec * TAU / 2.0)
	p.hips += Vector3(0, 0.008 * s, 0)
	p.hand_l += Vector3(0, 0.012 * s, 0.006 * s)
	p.hand_r += Vector3(0, 0.008 * s, 0)
	p.lean += 0.6 * s
	return p


## Pose of any clip at a tick; for stills and the motion check.
static func pose(clip: String, tick: float) -> Dictionary:
	if clip == "guard":
		return guard_at(tick * TICK)
	if clip == "wh01_loop":
		return cloud_at(tick * TICK)
	var c: Array = clips()[clip]
	var p: Dictionary = A.DEFAULTS.duplicate()
	p.merge(A._sample(c[0], A._resolve(c[0]), tick, c[2]), true)
	return p


static func build(skeleton: Skeleton3D, track_root: String) -> AnimationLibrary:
	var rig = PoseRig.new(skeleton)
	var lib := AnimationLibrary.new()
	var all := clips()
	for name in all:
		var keys: Array = all[name][0]
		var resolved := A._resolve(keys)
		var lead: Dictionary = all[name][2]
		lib.add_animation(name, A._bake(rig, track_root, all[name][1] * TICK, func(s): return A._sample(keys, resolved, s / TICK, lead), false))
	lib.add_animation("guard", A._bake(rig, track_root, 2.0, guard_at, true))
	lib.add_animation("wh01_loop", A._bake(rig, track_root, WH01_LOOP_TICKS * TICK, cloud_at, true))
	skeleton.reset_bone_poses()
	return lib
