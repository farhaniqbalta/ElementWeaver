extends RefCounted
## Earth moveset at natural timing (owner, 2026-12-10: Water, then Earth, then Air), following
## ElementWeaver/docs/presentation/animation/earth.md: original Hung Gar-inspired movement; feet establish
## force, knees compress, hips drive, shoulders and arms follow. Low, wide, closed fists unless a palm is asked.
##   Combo E01 Stone Fist -> E02 Mountain Sweep -> E03 Tectonic Overturn, E04 Stone Bastion, E05 Fault,
##   E06 Cataclysm, EH01 Monument Drive, ED01 Seismic Leap (forward, back, left, right).
## In place: the root moves only for ED01's core lunge and its visual leap height (stage).

const A := preload("res://character/earth/pose_anim.gd")
const PoseRig := preload("res://character/pose_rig.gd")

const TICK := A.TICK
const G := A.GROUND

# Low grounded guard, left foot forward, both fists up.
const GUARD := {
	"hips": Vector3(0.02, -0.2, 0.0), "hip_yaw": -20.0, "chest_yaw": -6.0, "lean": 5.0,
	"foot_l": Vector3(0.2, G, 0.28), "foot_yaw_l": -10.0,
	"foot_r": Vector3(-0.22, G, -0.24), "foot_yaw_r": -40.0, "heel_r": 0.0,
	"hand_l": Vector3(0.16, 1.22, 0.42), "elbow_l": Vector3(0.4, 0.92, 0.1),
	"finger_l": Vector3(-0.1, 0.25, 1), "palm_l": Vector3(-1, 0, 0), "fist_l": 1.0,
	"hand_r": Vector3(-0.06, 1.22, 0.2), "elbow_r": Vector3(-0.32, 0.95, 0.0),
	"finger_r": Vector3(0.2, 0.5, 1), "palm_r": Vector3(1, 0, 0), "fist_r": 1.0,
}
const WIDE_R := Vector3(-0.34, G, -0.16) # the right foot stepped out for wide, rooted stances
const STEP_R := Vector3(-0.29, 0.15, -0.21) # the right foot in the air between the two

# --- E01 Stone Fist: anchor, lead forearm hooks up, rear palm thrust on the hip drive, retract. ----------
const E01 := [
	[0, GUARD, "stop"],
	[10, {"hips": Vector3(0.02, -0.25, -0.02), "hip_yaw": -24.0,
		"hand_l": Vector3(0.2, 0.98, 0.4), "elbow_l": Vector3(0.42, 0.9, 0.1), "palm_l": Vector3(-0.6, 0, 0.4),
		"hand_r": Vector3(-0.17, 1.0, -0.02), "elbow_r": Vector3(-0.35, 1.0, -0.3), "finger_r": Vector3(0, 0.3, 1), "palm_r": Vector3(0, 1, 0.2), "fist_r": 0.0}, "stop"],
	[18, {"hips": Vector3(0.02, -0.21, 0.0),
		"hand_l": Vector3(0.14, 1.42, 0.36), "elbow_l": Vector3(0.42, 1.05, 0.25), "finger_l": Vector3(-0.3, 1, 0.2), "palm_l": Vector3(0, 0, -1)}, "flow"],
	[24, {"hips": Vector3(0.03, -0.23, 0.1), "hip_yaw": 5.0, "chest_yaw": 8.0, "lean": 9.0, "heel_r": 15.0,
		"hand_r": Vector3(-0.02, 1.28, 0.72), "elbow_r": Vector3(-0.4, 0.95, 0.3), "finger_r": Vector3(0, 1, 0.1), "palm_r": Vector3(0, 0, 1),
		"hand_l": Vector3(0.2, 1.2, 0.16), "elbow_l": Vector3(0.42, 0.92, -0.05), "finger_l": Vector3(-0.1, 0.4, 1), "palm_l": Vector3(-1, 0, 0)}, "stop"],
	[28, {"hand_r": Vector3(-0.02, 1.28, 0.71)}, "stop"],
	[52, GUARD, "stop"],
]
const E01_TO_E02 := 30
const E03_TO_E01 := 56 # the second round's E01 starts from E03's recovery, feet already planted

# --- E02 Mountain Sweep: widen and sink on the origin (left) side, hook up, whole-body sweep right, stop. ---
const E02 := [
	[5, {"foot_r": STEP_R}, "flow"],
	[11, {"hips": Vector3(0.1, -0.27, 0.02), "hip_yaw": 20.0, "chest_yaw": 15.0, "lean": 6.0, "heel_r": 0.0,
		"foot_r": WIDE_R, "foot_yaw_r": -20.0,
		"hand_l": Vector3(0.45, 0.96, 0.3), "elbow_l": Vector3(0.6, 0.95, 0.0), "finger_l": Vector3(0, 0.2, 1), "palm_l": Vector3(0, 1, 0), "fist_l": 0.3,
		"hand_r": Vector3(0.2, 1.0, 0.3), "elbow_r": Vector3(-0.2, 0.95, 0.1), "finger_r": Vector3(0.3, 0.2, 1), "palm_r": Vector3(0, 1, 0), "fist_r": 0.3}, "stop"],
	[19, {"hips": Vector3(0.06, -0.22, 0.02),
		"hand_l": Vector3(0.45, 1.3, 0.4), "elbow_l": Vector3(0.62, 0.95, 0.2), "finger_l": Vector3(0, 0.3, 1), "palm_l": Vector3(-0.3, 0.6, 0.4),
		"hand_r": Vector3(0.25, 1.15, 0.45)}, "flow"],
	[28, {"hips": Vector3(-0.1, -0.25, 0.02), "hip_yaw": -35.0, "chest_yaw": -20.0,
		"hand_r": Vector3(-0.55, 1.25, 0.35), "elbow_r": Vector3(-0.62, 0.95, 0.1), "finger_r": Vector3(0, 0.4, 1), "palm_r": Vector3(-1, 0, 0.2),
		"hand_l": Vector3(-0.2, 1.25, 0.45), "elbow_l": Vector3(0.2, 0.95, 0.3), "finger_l": Vector3(0, 0.4, 1), "palm_l": Vector3(-1, 0, 0.3)}, "stop"],
	[32, {"hips": Vector3(-0.1, -0.25, 0.02)}, "stop"],
	[46, {"hips": Vector3(-0.02, -0.21, 0.0), "foot_r": STEP_R, "hand_l": Vector3(0.12, 1.2, 0.35), "hand_r": Vector3(-0.1, 1.15, 0.25),
		"fist_l": 1.0, "fist_r": 1.0, "palm_l": Vector3(-1, 0, 0), "palm_r": Vector3(0.6, 0.8, 0)}, "flow"],
	[54, {"foot_r": GUARD.foot_r, "foot_yaw_r": GUARD.foot_yaw_r}, "flow"],
	[70, GUARD, "stop"],
]
const E02_TO_E03 := 34

# --- E03 Tectonic Overturn: fists to the waist, lift the free (left) foot, stomp, rear-hip straight punch. -
const E03 := [
	[8, {"hips": Vector3(-0.12, -0.2, -0.05), "hip_yaw": -10.0, "chest_yaw": 0.0, "lean": 4.0,
		"foot_l": Vector3(0.2, 0.3, 0.24), "free_l": 0.6, "knee_l": Vector3(0.22, 0.85, 0.6),
		"hand_l": Vector3(0.2, 1.02, 0.02), "elbow_l": Vector3(0.35, 1.0, -0.3), "finger_l": Vector3(0, 0, 1), "palm_l": Vector3(0, 1, 0), "fist_l": 1.0,
		"hand_r": Vector3(-0.22, 1.02, 0.0), "elbow_r": Vector3(-0.35, 1.0, -0.3), "finger_r": Vector3(0, 0, 1), "palm_r": Vector3(0, 1, 0), "fist_r": 1.0}, "flow"],
	[12, {"foot_l": Vector3(0.2, 0.42, 0.26), "knee_l": Vector3(0.2, 0.95, 0.6)}, "stop"],
	[16, {"hips": Vector3(0.0, -0.32, 0.02), "lean": 6.0, "foot_l": Vector3(0.22, G, 0.3), "free_l": 0.0}, "stop"],
	[22, {"hips": Vector3(0.02, -0.3, 0.08), "hip_yaw": 20.0, "chest_yaw": 10.0, "lean": 10.0, "heel_r": 20.0,
		"hand_r": Vector3(-0.02, 1.3, 0.78), "elbow_r": Vector3(-0.35, 1.0, 0.35), "finger_r": Vector3(0, 0, 1), "palm_r": Vector3(-0.5, -1, 0),
		"hand_l": Vector3(0.2, 1.02, 0.0)}, "stop"],
	[28, {"hand_r": Vector3(-0.02, 1.3, 0.77)}, "stop"],
	[44, {"hips": Vector3(0.0, -0.22, 0.02), "hip_yaw": -12.0, "chest_yaw": -4.0, "heel_r": 0.0, "foot_r": STEP_R,
		"hand_r": Vector3(-0.08, 1.18, 0.3), "palm_r": Vector3(1, 0, 0), "hand_l": Vector3(0.16, 1.15, 0.3), "palm_l": Vector3(-1, 0, 0)}, "flow"],
	[52, {"foot_r": GUARD.foot_r, "foot_yaw_r": GUARD.foot_yaw_r}, "flow"],
	[70, GUARD, "stop"],
]

# --- E04 Stone Bastion: step into a horse stance, sink, palms scoop up together, lock sharply, recover. ----
const E04 := [
	[0, GUARD, "stop"],
	[4, {"foot_r": Vector3(-0.28, 0.15, -0.1), "hips": Vector3(0.05, -0.2, 0.0)}, "flow"],
	[8, {"foot_r": Vector3(-0.3, G, 0.06), "foot_yaw_r": -10.0, "hip_yaw": -5.0}, "flow"],
	[11, {"foot_l": Vector3(0.27, 0.12, 0.2), "hips": Vector3(-0.04, -0.21, 0.04)}, "flow"],
	[14, {"foot_l": Vector3(0.3, G, 0.12), "foot_yaw_l": 10.0}, "flow"],
	[20, {"hips": Vector3(0.0, -0.33, 0.08), "hip_yaw": 0.0, "chest_yaw": 0.0, "lean": 7.0,
		"hand_l": Vector3(0.2, 0.86, 0.4), "elbow_l": Vector3(0.45, 0.95, 0.15), "finger_l": Vector3(0, 0, 1), "palm_l": Vector3(0, 1, 0), "fist_l": 0.1,
		"hand_r": Vector3(-0.2, 0.86, 0.4), "elbow_r": Vector3(-0.45, 0.95, 0.15), "finger_r": Vector3(0, 0, 1), "palm_r": Vector3(0, 1, 0), "fist_r": 0.1}, "stop"],
	[28, {"hips": Vector3(0.0, -0.2, 0.08), "hand_l": Vector3(0.22, 1.18, 0.43), "hand_r": Vector3(-0.22, 1.18, 0.43)}, "flow"],
	[31, {"hips": Vector3(0.0, -0.22, 0.08), "hand_l": Vector3(0.22, 1.38, 0.42), "hand_r": Vector3(-0.22, 1.38, 0.42),
		"finger_l": Vector3(0, 0.3, 1), "finger_r": Vector3(0, 0.3, 1)}, "stop"],
	[40, {"hand_l": Vector3(0.22, 1.37, 0.42), "hand_r": Vector3(-0.22, 1.37, 0.42)}, "stop"],
	[54, {"hips": Vector3(0.0, -0.22, 0.04), "hand_l": Vector3(0.16, 1.1, 0.38), "hand_r": Vector3(-0.1, 1.08, 0.3),
		"fist_l": 1.0, "fist_r": 1.0, "palm_l": Vector3(-1, 0, 0), "palm_r": Vector3(1, 0, 0)}, "flow"],
	[58, {"foot_l": Vector3(0.25, 0.12, 0.24), "hips": Vector3(-0.03, -0.21, 0.02)}, "flow"],
	[62, {"foot_l": GUARD.foot_l, "foot_yaw_l": GUARD.foot_yaw_l, "hip_yaw": -12.0}, "flow"],
	[66, {"foot_r": Vector3(-0.27, 0.15, -0.1), "hips": Vector3(0.04, -0.2, 0.0)}, "flow"],
	[70, {"foot_r": GUARD.foot_r, "foot_yaw_r": GUARD.foot_yaw_r}, "flow"],
	[86, GUARD, "stop"],
]

# --- E05 Fault: wide stance along the rupture, forearms together, divide outward, restrained shear. -------
const E05 := [
	[0, GUARD, "stop"],
	[4, {"foot_r": STEP_R}, "flow"],
	[9, {"foot_r": WIDE_R, "foot_yaw_r": -20.0, "hips": Vector3(0.0, -0.24, 0.0), "hip_yaw": -10.0}, "flow"],
	[17, {"hips": Vector3(0.0, -0.31, -0.02), "hip_yaw": -8.0, "chest_yaw": 0.0, "lean": 8.0,
		"hand_l": Vector3(0.06, 1.25, 0.3), "elbow_l": Vector3(0.25, 0.95, 0.25), "finger_l": Vector3(0, 1, 0.2), "palm_l": Vector3(-1, 0, 0),
		"hand_r": Vector3(-0.06, 1.25, 0.3), "elbow_r": Vector3(-0.25, 0.95, 0.25), "finger_r": Vector3(0, 1, 0.2), "palm_r": Vector3(1, 0, 0)}, "stop"],
	[22, {"hips": Vector3(0.0, -0.28, 0.0),
		"hand_l": Vector3(0.6, 1.25, 0.25), "elbow_l": Vector3(0.6, 0.95, -0.1), "palm_l": Vector3(1, 0, 0.2), "fist_l": 0.3,
		"hand_r": Vector3(-0.6, 1.25, 0.25), "elbow_r": Vector3(-0.6, 0.95, -0.1), "palm_r": Vector3(-1, 0, 0.2), "fist_r": 0.3}, "stop"],
	[29, {"hip_yaw": 12.0, "chest_yaw": -22.0,
		"hand_l": Vector3(0.55, 1.3, 0.02), "hand_r": Vector3(-0.5, 1.2, 0.45)}, "stop"],
	[35, {"hip_yaw": 12.0}, "stop"],
	[50, {"hips": Vector3(-0.02, -0.21, 0.0), "hip_yaw": -15.0, "chest_yaw": -5.0, "foot_r": STEP_R,
		"hand_l": Vector3(0.16, 1.15, 0.38), "hand_r": Vector3(-0.08, 1.12, 0.25), "fist_l": 1.0, "fist_r": 1.0,
		"palm_l": Vector3(-0.6, 0.8, 0), "palm_r": Vector3(0.6, 0.8, 0), "finger_l": GUARD.finger_l, "finger_r": GUARD.finger_r}, "flow"],
	[56, {"foot_r": GUARD.foot_r, "foot_yaw_r": GUARD.foot_yaw_r}, "flow"],
	[72, GUARD, "stop"],
]

# --- E06 Cataclysm: rooted wide stance, fists overhead, hammer down into deep knees, rise and spread. ------
const E06 := [
	[0, GUARD, "stop"],
	[4, {"foot_r": STEP_R}, "flow"],
	[10, {"foot_r": WIDE_R, "foot_yaw_r": -20.0, "hips": Vector3(0.0, -0.26, 0.0), "hip_yaw": -8.0, "chest_yaw": 0.0,
		"hand_l": Vector3(0.22, 1.0, 0.3), "hand_r": Vector3(-0.2, 1.0, 0.3)}, "flow"],
	[28, {"hips": Vector3(0.0, -0.12, -0.02), "lean": -5.0,
		"hand_l": Vector3(0.15, 1.88, 0.18), "elbow_l": Vector3(0.5, 1.5, 0.0), "finger_l": Vector3(0, 1, 0), "palm_l": Vector3(0, 0, 1),
		"hand_r": Vector3(-0.15, 1.88, 0.18), "elbow_r": Vector3(-0.5, 1.5, 0.0), "finger_r": Vector3(0, 1, 0), "palm_r": Vector3(0, 0, 1)}, "stop"],
	[36, {"hips": Vector3(0.0, -0.44, 0.05), "lean": 30.0,
		"hand_l": Vector3(0.14, 0.62, 0.6), "elbow_l": Vector3(0.45, 0.9, 0.3), "finger_l": Vector3(0, -0.2, 1), "palm_l": Vector3(0, -1, 0),
		"hand_r": Vector3(-0.14, 0.62, 0.6), "elbow_r": Vector3(-0.45, 0.9, 0.3), "finger_r": Vector3(0, -0.2, 1), "palm_r": Vector3(0, -1, 0)}, "stop"],
	[42, {"hips": Vector3(0.0, -0.44, 0.05)}, "stop"],
	[52, {"hips": Vector3(0.0, -0.2, 0.0), "lean": 4.0,
		"hand_l": Vector3(0.75, 1.3, 0.3), "elbow_l": Vector3(0.6, 1.0, -0.1), "finger_l": Vector3(1, 0.1, 0.3), "palm_l": Vector3(0, -0.5, 1), "fist_l": 0.2,
		"hand_r": Vector3(-0.75, 1.3, 0.3), "elbow_r": Vector3(-0.6, 1.0, -0.1), "finger_r": Vector3(-1, 0.1, 0.3), "palm_r": Vector3(0, -0.5, 1), "fist_r": 0.2}, "stop"],
	[60, {"hand_l": Vector3(0.75, 1.29, 0.3), "hand_r": Vector3(-0.75, 1.29, 0.3)}, "stop"],
	[76, {"hips": Vector3(-0.02, -0.21, 0.0), "hip_yaw": -15.0, "foot_r": STEP_R,
		"hand_l": Vector3(0.16, 1.15, 0.38), "hand_r": Vector3(-0.08, 1.12, 0.25), "fist_l": 1.0, "fist_r": 1.0,
		"palm_l": Vector3(-1, 0, 0), "palm_r": Vector3(1, 0, 0), "finger_l": GUARD.finger_l, "finger_r": GUARD.finger_r}, "flow"],
	[82, {"foot_r": GUARD.foot_r, "foot_yaw_r": GUARD.foot_yaw_r}, "flow"],
	[98, GUARD, "stop"],
]

# --- EH01 Monument Drive: rooted and chambered, two-arm raise, double-palm drive, release, recover. ------
const EH01 := [
	[0, GUARD, "stop"],
	[4, {"foot_r": STEP_R}, "flow"],
	[12, {"foot_r": WIDE_R, "foot_yaw_r": -20.0, "hips": Vector3(0.0, -0.31, -0.03), "hip_yaw": -8.0, "chest_yaw": 0.0, "lean": 6.0,
		"hand_l": Vector3(0.26, 1.0, 0.0), "elbow_l": Vector3(0.4, 1.0, -0.3), "finger_l": Vector3(0, 0, 1), "palm_l": Vector3(0, 1, 0), "fist_l": 0.1,
		"hand_r": Vector3(-0.26, 1.0, 0.0), "elbow_r": Vector3(-0.4, 1.0, -0.3), "finger_r": Vector3(0, 0, 1), "palm_r": Vector3(0, 1, 0), "fist_r": 0.1}, "stop"],
	[24, {"hips": Vector3(0.0, -0.17, 0.0), "lean": 0.0,
		"hand_l": Vector3(0.22, 1.36, 0.35), "elbow_l": Vector3(0.5, 1.0, 0.1), "finger_l": Vector3(0.3, 0.2, 1), "palm_l": Vector3(-0.7, 0.7, 0),
		"hand_r": Vector3(-0.22, 1.36, 0.35), "elbow_r": Vector3(-0.5, 1.0, 0.1), "finger_r": Vector3(-0.3, 0.2, 1), "palm_r": Vector3(0.7, 0.7, 0)}, "stop"],
	[32, {"hips": Vector3(0.02, -0.25, 0.14), "lean": 12.0, "heel_r": 20.0,
		"hand_l": Vector3(0.15, 1.3, 0.76), "elbow_l": Vector3(0.45, 0.95, 0.4), "finger_l": Vector3(0, 1, 0.1), "palm_l": Vector3(0, 0, 1),
		"hand_r": Vector3(-0.15, 1.3, 0.76), "elbow_r": Vector3(-0.45, 0.95, 0.4), "finger_r": Vector3(0, 1, 0.1), "palm_r": Vector3(0, 0, 1)}, "stop"],
	[38, {"hand_l": Vector3(0.15, 1.3, 0.75), "hand_r": Vector3(-0.15, 1.3, 0.75)}, "stop"],
	[52, {"hips": Vector3(-0.02, -0.21, 0.0), "hip_yaw": -15.0, "lean": 5.0, "heel_r": 0.0, "foot_r": STEP_R,
		"hand_l": Vector3(0.16, 1.15, 0.38), "hand_r": Vector3(-0.08, 1.12, 0.25), "fist_l": 1.0, "fist_r": 1.0,
		"palm_l": Vector3(-1, 0, 0), "palm_r": Vector3(1, 0, 0), "finger_l": GUARD.finger_l, "finger_r": GUARD.finger_r}, "flow"],
	[58, {"foot_r": GUARD.foot_r, "foot_yaw_r": GUARD.foot_yaw_r}, "flow"],
	[72, GUARD, "stop"],
]
const EH01_LAUNCH := 32 # the double-palm drive

# --- ED01 Seismic Leap: plant and compress, sharp upward palm (a pillar launches him), compact in the air
# with a fist chambered, low three-point landing that strikes the ground on the landing hit, rise to guard.
# The core lunge: 870 px/s for 18 ticks from tick 0, easing out over the last 4; landing hit at 18-19.
const ED01_TICKS := 18
const ED01_SPEED := 0.145 # m per tick
const ED01_HEIGHT := 0.45 # visual leap height; gameplay stays on the ground plane
const ED01_DIRS := {"ed01_forward": Vector3(0, 0, 1), "ed01_back": Vector3(0, 0, -1),
	"ed01_left": Vector3(1, 0, 0), "ed01_right": Vector3(-1, 0, 0)}
const ED01_LEAD := {"hips": 1.0, "hip_yaw": 1.0, "chest_yaw": 0.5, "lean": 0.5, "tilt": 0.5}


## Distance of the core lunge after t ticks (metres).
static func ed01_dist(t: float) -> float:
	t = clampf(t, 0.0, ED01_TICKS)
	var e := maxf(0.0, t - 14.0)
	return ED01_SPEED * (minf(t, 14.0) + e - e * e / 8.0)


## Visual height of the leap after t ticks (metres): off the pillar at 3, down on the landing at 18.
static func ed01_height(t: float) -> float:
	if t <= 3.0 or t >= 18.0:
		return 0.0
	return ED01_HEIGHT * sin(PI * (t - 3.0) / 15.0)


static func ed01_keys(dir: Vector3) -> Array:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	var lean := 6.0 + d.z * 12.0
	var tilt := -d.x * 12.0
	var trail := func(t: float) -> Vector3: return -d * ed01_dist(t)
	var air := {"hips": GUARD.hips + Vector3(0, -0.06, 0), "lean": lean, "tilt": tilt, "hip_yaw": -15.0,
		"foot_l": Vector3(0.2, 0.36, 0.14), "free_l": 0.5, "knee_l": Vector3(0.2, 0.9, 0.6),
		"foot_r": Vector3(-0.2, 0.32, -0.12), "free_r": 0.5, "knee_r": Vector3(-0.2, 0.85, 0.55),
		"hand_r": Vector3(-0.2, 1.0, -0.04), "elbow_r": Vector3(-0.35, 1.0, -0.35), "finger_r": Vector3(0, 0, 1), "palm_r": Vector3(0, 1, 0), "fist_r": 1.0,
		"hand_l": Vector3(0.38, 1.2, 0.3), "elbow_l": Vector3(0.55, 0.95, 0.1), "finger_l": Vector3(0.3, 0.3, 1), "palm_l": Vector3(0, -1, 0.2), "fist_l": 0.3}
	var tuck: Dictionary = air.duplicate()
	tuck.foot_l = Vector3(0.2, 0.42, 0.18)
	tuck.foot_r = Vector3(-0.2, 0.38, -0.06)
	tuck.hips = GUARD.hips + Vector3(0, -0.1, 0)
	return [
		[0, GUARD, "stop"],
		[2, {"hips": GUARD.hips + Vector3(0, -0.08, 0), "foot_l": GUARD.foot_l + trail.call(2.0), "foot_r": GUARD.foot_r + trail.call(2.0),
			"hand_r": Vector3(-0.13, 1.2, 0.28), "fist_r": 0.0, "palm_r": Vector3(0, 1, 0), "finger_r": Vector3(0, 0, 1)}, "flow"],
		[3, {"hips": GUARD.hips + Vector3(0, -0.02, 0), "lean": lean * 0.5, "tilt": tilt * 0.5,
			"foot_l": GUARD.foot_l + Vector3(0, 0.1, 0) + trail.call(3.0), "foot_r": GUARD.foot_r + Vector3(0, 0.06, 0) + trail.call(3.0), "heel_r": 25.0}, "flow"],
		[5, {"hand_r": Vector3(-0.16, 1.6, 0.3), "elbow_r": Vector3(-0.45, 1.2, 0.0), "finger_r": Vector3(0, 0.3, 1), "palm_r": Vector3(0, 1, 0), "fist_r": 0.0}, "flow"],
		[9, air, "flow"],
		[12, tuck, "flow"],
		[18, {"hips": Vector3(0.0, -0.45, 0.05), "hip_yaw": -10.0, "chest_yaw": 0.0, "lean": 28.0, "tilt": 0.0,
			"foot_l": GUARD.foot_l, "free_l": 0.0, "foot_r": GUARD.foot_r + Vector3(0, 0, -0.08), "free_r": 0.0, "heel_r": 30.0,
			"hand_r": Vector3(-0.12, 0.16, 0.45), "elbow_r": Vector3(-0.4, 0.6, 0.2), "finger_r": Vector3(0, -1, 0.3), "palm_r": Vector3(0, -0.3, -1), "fist_r": 1.0,
			"hand_l": Vector3(0.42, 0.95, -0.05), "elbow_l": Vector3(0.55, 0.9, -0.2), "finger_l": Vector3(1, 0, 0.3), "palm_l": Vector3(0, -1, 0), "fist_l": 0.6}, "stop"],
		[24, {"hips": Vector3(0.0, -0.45, 0.05)}, "stop"],
		[50, GUARD, "stop"],
	]


## name -> [keys, length in ticks, lead]. E02 and E03 start from the pose and velocity of the clip they cancel.
static func clips() -> Dictionary:
	var e02: Array = A._entry(E01, E01_TO_E02) + E02
	var e03: Array = A._entry(e02, E02_TO_E03) + E03
	# E03 -> E01: the anchor key is a full pose, so E01 is the same clip from there whatever it came from.
	var e01r: Array = A._entry(e03, E03_TO_E01) + [[E01[1][0], GUARD.merged(E01[1][1], true), "stop"]] + E01.slice(2)
	var out := {"e01_stone_fist": [E01, 52, A.LEAD], "e01_from_e03": [e01r, 52, A.LEAD], "e02_mountain_sweep": [e02, 70, A.LEAD], "e03_tectonic_overturn": [e03, 70, A.LEAD],
		"e04_stone_bastion": [E04, 86, A.LEAD], "e05_fault": [E05, 72, A.LEAD], "e06_cataclysm": [E06, 98, A.LEAD],
		"eh01_monument_drive": [EH01, 72, A.LEAD]}
	for n in ED01_DIRS:
		out[n] = [ed01_keys(ED01_DIRS[n]), 50, ED01_LEAD]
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
	skeleton.reset_bone_poses()
	return lib
