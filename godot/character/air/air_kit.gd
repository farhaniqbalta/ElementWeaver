extends RefCounted
## Air moveset at natural timing (owner, 2026-12-10: Water, then Earth, then Air), following
## ElementWeaver/docs/presentation/animation/air.md: Baguazhang-inspired circular stepping, relaxed open palms,
## hips initiate turns, torso follows, hands show the direction of force; compact pivots, no full spins.
##   Combo A01 Wind Sweep -> A02 Air Dome -> A03 Spiral Gale (twice, A03 recovering into A01),
##   A04 Wandering Cyclone, A05 Carry, A06 Tempest, AH01 Heaven's Breath (in, loop, out),
##   AD01 Whirling Sphere (mount, ride loop, dismount). The root moves only for AD01 (stage).

const A := preload("res://character/air/pose_anim.gd")
const PoseRig := preload("res://character/pose_rig.gd")

const TICK := A.TICK
const G := A.GROUND

# Light staggered stance, left foot forward, relaxed open palms: the lead palm up front, the rear one low.
const GUARD := {
	"hips": Vector3(0.02, -0.12, 0.0), "hip_yaw": -15.0, "chest_yaw": -5.0, "lean": 3.0,
	"foot_l": Vector3(0.14, G, 0.24), "foot_yaw_l": -10.0,
	"foot_r": Vector3(-0.15, G, -0.2), "foot_yaw_r": -35.0, "heel_r": 0.0,
	"hand_l": Vector3(0.15, 1.25, 0.38), "elbow_l": Vector3(0.4, 0.95, 0.1),
	"finger_l": Vector3(-0.1, 1, 0.3), "palm_l": Vector3(-0.5, 0, 0.8), "fist_l": 0.0,
	"hand_r": Vector3(-0.05, 1.08, 0.24), "elbow_r": Vector3(-0.34, 0.9, -0.05),
	"finger_r": Vector3(0.3, 0.6, 1), "palm_r": Vector3(0.5, -0.2, 0.6), "fist_r": 0.0,
}

# --- A01 Wind Sweep: yield the lead palm in, waist-led pivot left with the right palm across the torso,
# then the hips carry the open right palm laterally outward, left to right; soft follow-through. -----------
const A01 := [
	[0, GUARD, "stop"],
	[8, {"hips": Vector3(-0.03, -0.15, -0.04), "hip_yaw": -5.0, "chest_yaw": 0.0, "lean": 2.0,
		"hand_l": Vector3(0.1, 1.15, 0.18), "palm_l": Vector3(-0.8, 0, 0.3),
		"hand_r": Vector3(-0.1, 1.05, 0.2)}, "flow"],
	[16, {"hips": Vector3(0.04, -0.15, 0.0), "hip_yaw": 25.0, "chest_yaw": 20.0, "heel_r": 10.0,
		"hand_r": Vector3(0.25, 1.2, 0.32), "elbow_r": Vector3(-0.1, 1.0, 0.2), "finger_r": Vector3(0.3, 1, 0.2), "palm_r": Vector3(0.3, 0, 1),
		"hand_l": Vector3(0.06, 1.1, 0.15), "finger_l": Vector3(-0.3, 1, 0.3), "palm_l": Vector3(-0.8, 0, 0.3)}, "flow"],
	[24, {"hips": Vector3(-0.04, -0.13, 0.03), "hip_yaw": -40.0, "chest_yaw": -30.0, "lean": 5.0, "heel_r": 0.0,
		"hand_r": Vector3(-0.65, 1.3, 0.35), "elbow_r": Vector3(-0.5, 1.05, 0.1), "finger_r": Vector3(-0.6, 0.8, 0.3), "palm_r": Vector3(-1, 0, 0.3),
		"hand_l": Vector3(0.12, 1.12, 0.2)}, "flow"],
	[30, {"hip_yaw": -48.0, "chest_yaw": -35.0, "hand_r": Vector3(-0.68, 1.26, 0.12)}, "stop"],
	[56, GUARD, "stop"],
]
const A01_TO_A02 := 30
const A01_SWEEP := [17, 27] # this spike's strike window

# --- A02 Air Dome: both palms gather to the waist, compact pivot, rise and open outward and upward. -------
const A02 := [
	[6, {"hips": Vector3(0.0, -0.18, 0.0), "hip_yaw": -20.0, "chest_yaw": -10.0, "lean": 4.0,
		"hand_l": Vector3(0.18, 0.98, 0.22), "elbow_l": Vector3(0.42, 0.95, 0.0), "finger_l": Vector3(-0.3, 0.2, 1), "palm_l": Vector3(-0.4, 0.7, 0.2),
		"hand_r": Vector3(-0.18, 0.98, 0.22), "elbow_r": Vector3(-0.42, 0.95, 0.0), "finger_r": Vector3(0.3, 0.2, 1), "palm_r": Vector3(0.4, 0.7, 0.2)}, "flow"],
	[14, {"hips": Vector3(0.0, -0.19, 0.0), "hip_yaw": 5.0, "chest_yaw": 10.0,
		"hand_l": Vector3(0.22, 1.02, 0.3), "hand_r": Vector3(-0.1, 1.02, 0.3)}, "flow"],
	[22, {"hips": Vector3(0.0, -0.06, 0.0), "hip_yaw": -10.0, "chest_yaw": -3.0, "lean": -3.0,
		"hand_l": Vector3(0.6, 1.55, 0.3), "elbow_l": Vector3(0.55, 1.2, 0.0), "finger_l": Vector3(0.3, 1, 0.2), "palm_l": Vector3(1, 0.25, 0.3),
		"hand_r": Vector3(-0.6, 1.55, 0.3), "elbow_r": Vector3(-0.55, 1.2, 0.0), "finger_r": Vector3(-0.3, 1, 0.2), "palm_r": Vector3(-1, 0.25, 0.3)}, "stop"],
	[28, {"hand_l": Vector3(0.61, 1.54, 0.29), "hand_r": Vector3(-0.61, 1.54, 0.29)}, "stop"],
	[38, {"hips": Vector3(0.0, -0.13, 0.0), "lean": 2.0, "hip_yaw": -15.0,
		"hand_l": Vector3(0.0, 1.08, 0.25), "elbow_l": Vector3(0.35, 0.95, 0.05), "finger_l": Vector3(-0.8, 0.3, 0.4), "palm_l": Vector3(-0.3, 0.3, 0.6),
		"hand_r": Vector3(-0.35, 1.3, 0.2), "elbow_r": Vector3(-0.5, 1.0, -0.05), "finger_r": Vector3(-0.2, 1, 0.3), "palm_r": Vector3(-0.3, 0, 1)}, "flow"],
	[60, GUARD, "stop"],
]
const A02_TO_A03 := 38
const A02_EXPAND := [20, 26]

# --- A03 Spiral Gale: coil the waist right with a turning step of the rear foot, unwind toward the aim
# with the lead palm circling forward, release one open palm forward, finish the turn, step back. ----------
const A03 := [
	[6, {"hips": Vector3(-0.05, -0.17, -0.04), "hip_yaw": -45.0, "chest_yaw": -40.0, "lean": 4.0,
		"foot_r": Vector3(-0.2, 0.12, -0.27), "heel_r": 0.0,
		"hand_l": Vector3(-0.05, 1.12, 0.14), "elbow_l": Vector3(0.3, 1.0, 0.1), "finger_l": Vector3(-0.6, 0.6, 0.3), "palm_l": Vector3(-1, 0, 0.2),
		"hand_r": Vector3(-0.35, 1.15, -0.05), "elbow_r": Vector3(-0.45, 0.95, -0.2)}, "flow"],
	[10, {"foot_r": Vector3(-0.22, G, -0.3), "foot_yaw_r": -55.0}, "flow"],
	[18, {"hips": Vector3(0.0, -0.15, 0.02), "hip_yaw": -10.0, "chest_yaw": 0.0,
		"hand_l": Vector3(0.12, 1.25, 0.42), "elbow_l": Vector3(0.38, 1.0, 0.15), "finger_l": Vector3(0, 1, 0.2), "palm_l": Vector3(-0.3, 0.2, 0.8)}, "flow"],
	[24, {"hips": Vector3(0.02, -0.13, 0.08), "hip_yaw": 15.0, "chest_yaw": 15.0, "lean": 8.0, "heel_r": 15.0,
		"hand_l": Vector3(0.08, 1.35, 0.78), "elbow_l": Vector3(0.32, 1.1, 0.45), "finger_l": Vector3(0, 0.9, 0.4), "palm_l": Vector3(0, 0, 1),
		"hand_r": Vector3(-0.42, 1.1, -0.25), "elbow_r": Vector3(-0.45, 1.0, -0.15), "finger_r": Vector3(-0.3, 0.3, -1), "palm_r": Vector3(-0.3, -0.6, -0.4)}, "stop"],
	[30, {"hip_yaw": 20.0, "hand_l": Vector3(0.1, 1.33, 0.74)}, "stop"],
	[44, {"hips": Vector3(0.02, -0.13, 0.02), "hip_yaw": -10.0, "chest_yaw": -4.0, "lean": 3.0, "heel_r": 0.0,
		"foot_r": Vector3(-0.17, 0.12, -0.24),
		"hand_l": Vector3(0.14, 1.22, 0.4), "palm_l": Vector3(-0.5, 0, 0.8), "finger_l": GUARD.finger_l,
		"hand_r": Vector3(-0.08, 1.08, 0.22), "palm_r": GUARD.palm_r, "finger_r": GUARD.finger_r, "elbow_r": GUARD.elbow_r}, "flow"],
	[50, {"foot_r": GUARD.foot_r, "foot_yaw_r": GUARD.foot_yaw_r}, "flow"],
	[66, GUARD, "stop"],
]
const A03_TO_A01 := 52 # the second round's A01 starts from A03's recovery, feet planted
const A03_RELEASE := 22

# --- A04 Wandering Cyclone: one palm lowers, the other curves in, opposed palms roll around a vertical
# axis with a compact circle step, the upper palm rises, a gentle outward guide releases it. ---------------
const A04 := [
	[0, GUARD, "stop"],
	[8, {"hips": Vector3(-0.02, -0.15, -0.03), "hip_yaw": -10.0,
		"hand_l": Vector3(0.15, 0.95, 0.3), "finger_l": Vector3(0, 0, 1), "palm_l": Vector3(0, -1, 0.2),
		"hand_r": Vector3(-0.02, 1.2, 0.25), "finger_r": Vector3(0.6, 0.3, 0.6), "palm_r": Vector3(0.2, 0.3, 1)}, "flow"],
	[12, {"foot_l": Vector3(0.16, 0.1, 0.22), "palm_l": Vector3(-1, 0, 0.3)}, "flow"],
	[18, {"foot_l": Vector3(0.19, G, 0.19), "foot_yaw_l": 5.0, "hips": Vector3(0.02, -0.16, 0.0), "hip_yaw": 0.0, "chest_yaw": 0.0,
		"hand_r": Vector3(0.05, 1.35, 0.42), "elbow_r": Vector3(-0.3, 1.05, 0.15), "finger_r": Vector3(0.4, 0, 1), "palm_r": Vector3(0, -1, 0),
		"hand_l": Vector3(0.05, 0.95, 0.42), "elbow_l": Vector3(0.38, 0.95, 0.1), "finger_l": Vector3(-0.4, 0, 1), "palm_l": Vector3(0, 1, 0)}, "flow"],
	[26, {"hip_yaw": 12.0, "chest_yaw": 10.0,
		"hand_r": Vector3(0.12, 1.5, 0.45), "elbow_r": Vector3(-0.25, 1.15, 0.2),
		"hand_l": Vector3(0.22, 0.98, 0.32)}, "flow"],
	[34, {"hips": Vector3(0.02, -0.13, 0.04), "hip_yaw": 0.0, "chest_yaw": 0.0, "lean": 4.0,
		"hand_r": Vector3(0.0, 1.3, 0.66), "elbow_r": Vector3(-0.32, 1.05, 0.3), "finger_r": Vector3(0, 1, 0.3), "palm_r": Vector3(0, 0, 1),
		"hand_l": Vector3(0.22, 1.05, 0.3), "palm_l": Vector3(-0.3, 0.5, 0.5), "finger_l": Vector3(-0.3, 0.5, 1)}, "stop"],
	[40, {"hand_r": Vector3(0.0, 1.29, 0.65)}, "stop"],
	[60, GUARD, "stop"],
]
const A04_RELEASE := 34

# --- A05 Carry: turn to the moving current with an open palm, connect with a small inward curve, follow it,
# pivot the waist and sweep it toward the destination, open the palm and let it go. ------------------------
const A05 := [
	[0, GUARD, "stop"],
	[8, {"hip_yaw": -35.0, "chest_yaw": -20.0, "hips": Vector3(0.0, -0.13, 0.0),
		"hand_r": Vector3(-0.35, 1.3, 0.5), "elbow_r": Vector3(-0.5, 1.05, 0.15), "finger_r": Vector3(-0.3, 1, 0.3), "palm_r": Vector3(-0.3, 0, 1),
		"hand_l": Vector3(0.1, 1.12, 0.22)}, "flow"],
	[16, {"hand_r": Vector3(-0.25, 1.26, 0.4), "palm_r": Vector3(-0.1, 0, 1)}, "flow"],
	[24, {"hip_yaw": -10.0, "chest_yaw": -5.0, "hand_r": Vector3(-0.05, 1.25, 0.5), "palm_r": Vector3(0.3, 0, 1)}, "flow"],
	[32, {"hip_yaw": 15.0, "chest_yaw": 12.0, "lean": 5.0, "hips": Vector3(0.03, -0.13, 0.02),
		"hand_r": Vector3(0.25, 1.25, 0.55), "elbow_r": Vector3(-0.2, 1.05, 0.25), "finger_r": Vector3(0.4, 1, 0.3), "palm_r": Vector3(0.6, 0, 0.8)}, "flow"],
	[38, {"hand_r": Vector3(0.3, 1.28, 0.7), "finger_r": Vector3(0.2, 1, 0.3), "palm_r": Vector3(0.3, 0, 1)}, "stop"],
	[44, {"hand_r": Vector3(0.3, 1.27, 0.69)}, "stop"],
	[64, GUARD, "stop"],
]
const A05_CONNECT := 16
const A05_RELEASE := 37

# --- A06 Tempest: gather low, a broad circle step, alternating high and low palm sweeps that accelerate,
# a final commanding sweep toward the target area, then a relaxed step back to guard. -----------------------
static func a06_keys() -> Array:
	var hi := func(s: String, x: float, z: float) -> Dictionary:
		return {"hand_" + s: Vector3(x, 1.62, z), "finger_" + s: Vector3(signf(x), 1, 0.2), "palm_" + s: Vector3(0, 0.3, 1)}
	var lo := func(s: String, x: float, z: float) -> Dictionary:
		return {"hand_" + s: Vector3(x, 0.92, z), "finger_" + s: Vector3(signf(x) * 0.5, -0.2, 1), "palm_" + s: Vector3(0, -1, 0.2)}
	var k := [[0, GUARD, "stop"],
		[10, {"hips": Vector3(0.0, -0.2, -0.02), "hip_yaw": -10.0, "chest_yaw": 0.0, "lean": 6.0,
			"hand_l": Vector3(0.2, 0.98, 0.25), "palm_l": Vector3(-0.3, 0.6, 0.4), "finger_l": Vector3(-0.3, 0.2, 1),
			"hand_r": Vector3(-0.2, 0.98, 0.22), "palm_r": Vector3(0.3, 0.6, 0.4), "finger_r": Vector3(0.3, 0.2, 1)}, "flow"],
		[14, {"foot_r": Vector3(-0.24, 0.12, -0.12)}, "flow"],
		[20, {"foot_r": Vector3(-0.3, G, 0.0), "foot_yaw_r": -10.0, "hips": Vector3(0.0, -0.18, 0.0), "hip_yaw": 25.0, "chest_yaw": 15.0}.merged(hi.call("l", 0.42, 0.3)).merged(lo.call("r", -0.28, 0.35)), "flow"],
		[30, {"hip_yaw": -25.0, "chest_yaw": -15.0}.merged(hi.call("r", -0.45, 0.3)).merged(lo.call("l", 0.3, 0.35)), "flow"],
		[38, {"hip_yaw": 18.0, "chest_yaw": 12.0}.merged(hi.call("l", 0.4, 0.38)).merged(lo.call("r", -0.25, 0.35)), "flow"],
		[44, {"hip_yaw": -18.0, "chest_yaw": -12.0}.merged(hi.call("r", -0.42, 0.36)).merged(lo.call("l", 0.25, 0.35)), "flow"],
		[54, {"hips": Vector3(0.0, -0.15, 0.06), "hip_yaw": 5.0, "chest_yaw": 8.0, "lean": 8.0,
			"hand_r": Vector3(-0.08, 1.45, 0.78), "elbow_r": Vector3(-0.4, 1.15, 0.4), "finger_r": Vector3(0, 0.6, 1), "palm_r": Vector3(0, -0.4, 1),
			"hand_l": Vector3(0.48, 1.2, -0.08), "elbow_l": Vector3(0.5, 1.0, -0.05), "finger_l": Vector3(1, 0.2, -0.3), "palm_l": Vector3(0, -1, 0)}, "stop"],
		[62, {"hand_r": Vector3(-0.08, 1.44, 0.77)}, "stop"],
		[76, {"hips": Vector3(0.02, -0.13, 0.0), "hip_yaw": -12.0, "chest_yaw": -4.0, "lean": 3.0, "foot_r": Vector3(-0.22, 0.12, -0.12),
			"hand_l": Vector3(0.14, 1.2, 0.36), "palm_l": GUARD.palm_l, "finger_l": GUARD.finger_l, "elbow_l": GUARD.elbow_l,
			"hand_r": Vector3(-0.06, 1.1, 0.25), "palm_r": GUARD.palm_r, "finger_r": GUARD.finger_r, "elbow_r": GUARD.elbow_r}, "flow"],
		[82, {"foot_r": GUARD.foot_r, "foot_yaw_r": GUARD.foot_yaw_r}, "flow"],
		[100, GUARD, "stop"]]
	return k
const A06_COMMAND := 52

# --- AH01 Heaven's Breath: yield, broad rounded gather, both palms open forward and outward as the torrent
# releases; sustain with continuous rounded palm changes and subtle waist turns; recover. -------------------
const AH01_LOOP_TICKS := 60


static func breath_at(sec: float) -> Dictionary:
	var p: Dictionary = A.DEFAULTS.duplicate()
	p.merge(GUARD, true)
	var th := sec * TAU / (AH01_LOOP_TICKS * TICK)
	p.hips = Vector3(0.02 + 0.03 * sin(th), -0.15, 0.03)
	p.hip_yaw = -6.0 + 8.0 * sin(th)
	p.chest_yaw = -2.0 + 6.0 * sin(th)
	p.lean = 5.0
	for s in ["l", "r"]:
		var sign := 1.0 if s == "l" else -1.0
		var ph := th + (0.0 if s == "l" else PI) # each palm draws a rounded circle, half a turn apart
		p["hand_" + s] = Vector3(sign * (0.3 + 0.08 * cos(ph)), 1.3 + 0.12 * sin(ph), 0.5 + 0.06 * cos(ph))
		p["elbow_" + s] = Vector3(sign * 0.5, 1.0, 0.15)
		p["palm_" + s] = Vector3(sign * 0.35, 0.0, 1.0)
		p["finger_" + s] = Vector3(sign * 0.3, 1.0, 0.25 * sin(ph))
		p["fist_" + s] = 0.0
	return p


static func _slope_of(f: Callable, sec: float) -> Dictionary:
	var a: Dictionary = f.call(sec)
	var b: Dictionary = f.call(sec + 0.5 * TICK)
	var out := {}
	for k in a:
		if a[k] is float or a[k] is Vector3:
			out[k] = (b[k] - a[k]) * 2.0
	return out


static func ah01_in_keys() -> Array:
	return [
		[0, GUARD, "stop"],
		[8, {"hips": Vector3(0.0, -0.16, -0.03), "hip_yaw": -10.0,
			"hand_l": Vector3(0.25, 1.0, 0.25), "finger_l": Vector3(0, 0.2, 1), "palm_l": Vector3(-0.3, 0.6, 0.2),
			"hand_r": Vector3(-0.25, 1.0, 0.2), "finger_r": Vector3(0, 0.2, 1), "palm_r": Vector3(0.3, 0.6, 0.2)}, "flow"],
		[16, {"hips": Vector3(0.0, -0.14, 0.0), "hip_yaw": 0.0, "chest_yaw": 0.0,
			"hand_l": Vector3(0.52, 1.42, 0.15), "elbow_l": Vector3(0.55, 1.1, -0.05), "finger_l": Vector3(0.3, 1, 0.2), "palm_l": Vector3(-0.3, 0, 1),
			"hand_r": Vector3(-0.52, 1.42, 0.15), "elbow_r": Vector3(-0.55, 1.1, -0.05), "finger_r": Vector3(-0.3, 1, 0.2), "palm_r": Vector3(0.3, 0, 1)}, "flow"],
		[26, breath_at(0.0), "flow", _slope_of(breath_at, 0.0)],
	]


static func ah01_out_keys() -> Array:
	return [
		[0, breath_at(0.0), "flow", _slope_of(breath_at, 0.0)],
		[12, {"hips": Vector3(0.02, -0.14, 0.01), "hip_yaw": -12.0,
			"hand_l": Vector3(0.22, 1.08, 0.3), "palm_l": Vector3(-0.3, -0.5, 0.5),
			"hand_r": Vector3(-0.15, 1.02, 0.25), "palm_r": Vector3(0.3, -0.5, 0.5)}, "flow"],
		[30, GUARD, "stop"],
	]
const AH01_RELEASE := 22 # the torrent forms as the palms open

# --- AD01 Whirling Sphere: a compact circular palm gathers air under him, he mounts into a compact crouch
# atop the spinning sphere, rides (loops while held, leaning to steer), dismounts straight into the guard.
# The core: lunge 420 px/s from tick 0, ridden while held, 6 recovery ticks after release.
const AD01_SPEED := 0.07 # m per tick
const AD01_HEIGHT := 0.55 # the rider's feet sit on the sphere's top
const AD01_RIDE_TICKS := 40
const AD01_LEAD := {"hips": 1.0, "hip_yaw": 1.0, "chest_yaw": 0.5, "lean": 0.5, "tilt": 0.5}
const RIDE := {"hips": Vector3(0.0, -0.44, -0.04), "hip_yaw": -10.0, "chest_yaw": 0.0, "lean": 20.0, "tilt": 0.0,
	"foot_l": Vector3(0.11, G, 0.08), "foot_yaw_l": 0.0, "foot_r": Vector3(-0.11, G, -0.05), "foot_yaw_r": -15.0, "heel_r": 0.0,
	"hand_l": Vector3(0.48, 0.92, 0.25), "elbow_l": Vector3(0.45, 0.95, 0.0), "finger_l": Vector3(1, 0, 0.4), "palm_l": Vector3(0, -1, 0.1), "fist_l": 0.0,
	"hand_r": Vector3(-0.48, 0.92, 0.2), "elbow_r": Vector3(-0.45, 0.95, -0.05), "finger_r": Vector3(-1, 0, 0.4), "palm_r": Vector3(0, -1, 0.1), "fist_r": 0.0}


static func ride_at(sec: float) -> Dictionary:
	var p: Dictionary = A.DEFAULTS.duplicate()
	p.merge(GUARD, true)
	p.merge(RIDE, true)
	var th := sec * TAU / (AD01_RIDE_TICKS * TICK)
	p.hips += Vector3(0, 0.012 * sin(2.0 * th), 0)
	p.tilt = 3.0 * sin(th)
	p.hand_l += Vector3(0, 0.04 * sin(th), 0)
	p.hand_r += Vector3(0, -0.04 * sin(th), 0)
	return p


static func ad01_mount_keys() -> Array:
	return [
		[0, GUARD, "stop"],
		[3, {"hips": Vector3(0.0, -0.2, 0.0), "hand_r": Vector3(-0.12, 0.95, 0.3), "palm_r": Vector3(0, -1, 0.2), "finger_r": Vector3(0.6, 0, 1),
			"hand_l": Vector3(0.2, 1.05, 0.3), "palm_l": Vector3(0, -1, 0.2), "finger_l": Vector3(-0.6, 0, 1)}, "flow"],
		[10, ride_at(0.0), "flow", _slope_of(ride_at, 0.0)],
	]


static func ad01_dismount_keys() -> Array:
	return [
		[0, ride_at(0.0), "flow", _slope_of(ride_at, 0.0)],
		[6, {"hips": Vector3(0.0, -0.28, 0.0), "lean": 8.0, "foot_l": Vector3(0.14, G, 0.2), "foot_r": Vector3(-0.15, G, -0.16),
			"hand_l": Vector3(0.3, 1.05, 0.3), "hand_r": Vector3(-0.3, 1.0, 0.25)}, "flow"],
		[24, GUARD, "stop"],
	]


## Visual root height (m) and forward lean (degrees) for the AD01 clips at a tick.
static func ad01_lift(clip: String, t: float) -> Vector2:
	match clip:
		"ad01_mount":
			return Vector2(AD01_HEIGHT * smoothstep(0.0, 7.0, t), 10.0 * smoothstep(0.0, 7.0, t))
		"ad01_ride":
			return Vector2(AD01_HEIGHT + 0.015 * sin(t * TAU / 20.0), 10.0)
		"ad01_dismount":
			return Vector2(AD01_HEIGHT * (1.0 - smoothstep(0.0, 6.0, t)), 10.0 * (1.0 - smoothstep(0.0, 8.0, t)))
	return Vector2.ZERO


## name -> [keys, length in ticks, lead]. A02 and A03 start from the pose and velocity of the clip they cancel.
static func clips() -> Dictionary:
	var a02: Array = A._entry(A01, A01_TO_A02) + A02
	var a03: Array = A._entry(a02, A02_TO_A03) + A03
	# A03 -> A01: the yield key is a full pose, so A01 is the same clip from there whatever it came from.
	var a01r: Array = A._entry(a03, A03_TO_A01) + [[A01[1][0], GUARD.merged(A01[1][1], true), "flow"]] + A01.slice(2)
	return {"a01_wind_sweep": [A01, 56, A.LEAD], "a01_from_a03": [a01r, 56, A.LEAD], "a02_air_dome": [a02, 60, A.LEAD],
		"a03_spiral_gale": [a03, 66, A.LEAD], "a04_wandering_cyclone": [A04, 60, A.LEAD], "a05_carry": [A05, 64, A.LEAD],
		"a06_tempest": [a06_keys(), 100, A.LEAD], "ah01_in": [ah01_in_keys(), 26, A.LEAD], "ah01_out": [ah01_out_keys(), 30, A.LEAD],
		"ad01_mount": [ad01_mount_keys(), 10, AD01_LEAD], "ad01_dismount": [ad01_dismount_keys(), 24, AD01_LEAD]}


static func guard_at(sec: float) -> Dictionary:
	var p: Dictionary = A.DEFAULTS.duplicate()
	p.merge(GUARD, true)
	var s := sin(sec * TAU / 2.0)
	p.hips += Vector3(0, 0.008 * s, 0)
	p.hand_l += Vector3(0, 0.012 * s, 0.006 * s)
	p.hand_r += Vector3(0, 0.008 * s, 0)
	p.lean += 0.6 * s
	return p


const LOOPS := {"guard": 120, "ah01_loop": AH01_LOOP_TICKS, "ad01_ride": AD01_RIDE_TICKS}


## Pose of any clip at a tick; for stills and the motion check.
static func pose(clip: String, tick: float) -> Dictionary:
	match clip:
		"guard":
			return guard_at(tick * TICK)
		"ah01_loop":
			return breath_at(tick * TICK)
		"ad01_ride":
			return ride_at(tick * TICK)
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
	lib.add_animation("ah01_loop", A._bake(rig, track_root, AH01_LOOP_TICKS * TICK, breath_at, true))
	lib.add_animation("ad01_ride", A._bake(rig, track_root, AD01_RIDE_TICKS * TICK, ride_at, true))
	skeleton.reset_bone_poses()
	return lib
