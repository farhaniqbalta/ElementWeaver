extends RefCounted
## The rest of the Fire moveset at natural timing, on top of the approved Anim 03 combo (owner: "finish all
## fire movesets"): F04 Flame Rampart, F05 Vent, F06 Solar Inferno, FH01 Dragon's Breath (entry, loop,
## release) and FD01 Flame Jet (forward, back, left, right). Same conventions as Anim 03: key poses in
## character space (+Z front, +X the character's left, metres, degrees), Hermite curves that settle only at
## "stop" keys, 60 Hz ticks, in place (the stage moves the root only for the dodge's core lunge).
## Uses Anim 03's rig, sampler and guard; build() returns the whole Fire library, combo included.

const Combo := preload("res://character/fire/fire_combo.gd")
const PoseRig := preload("res://character/pose_rig.gd")

const TICK := 1.0 / 60.0
const GUARD := Combo.GUARD
const LEAD := Combo.LEAD

# --- F04 Flame Rampart: lower with the hands near the torso, direct the fire at the spot, part the arms ---
# sideways and lift slightly to raise the curtain, relax. Curtain ignites 16-28.
const F04 := [
	[0, GUARD, "stop"],
	[10, {"hips": Vector3(0.02, -0.19, 0.0), "hip_yaw": -12.0, "chest_yaw": -4.0, "lean": 6.0,
		"hand_l": Vector3(0.08, 1.08, 0.25), "elbow_l": Vector3(0.3, 0.95, 0.05),
		"finger_l": Vector3(-0.3, 0, 1), "palm_l": Vector3(0, -1, 0.2), "fist_l": 0.2,
		"hand_r": Vector3(-0.06, 1.08, 0.22), "elbow_r": Vector3(-0.3, 0.95, 0.0),
		"finger_r": Vector3(0.3, 0, 1), "palm_r": Vector3(0, -1, 0.2), "fist_r": 0.2}, "stop"],
	[16, {"hips": Vector3(0.03, -0.17, 0.08), "hip_yaw": -5.0, "chest_yaw": 0.0, "lean": 8.0,
		"hand_l": Vector3(0.07, 1.15, 0.6), "elbow_l": Vector3(0.35, 0.95, 0.3),
		"finger_l": Vector3(0, 1, 0.2), "palm_l": Vector3(0, 0, 1), "fist_l": 0.0,
		"hand_r": Vector3(-0.08, 1.15, 0.58), "elbow_r": Vector3(-0.35, 0.95, 0.3),
		"finger_r": Vector3(0, 1, 0.2), "palm_r": Vector3(0, 0, 1), "fist_r": 0.0}, "flow"],
	[26, {"hips": Vector3(0.0, -0.14, 0.06), "hip_yaw": 0.0, "lean": 3.0,
		"hand_l": Vector3(0.55, 1.3, 0.35), "elbow_l": Vector3(0.55, 0.95, 0.15),
		"finger_l": Vector3(0.2, 1, 0), "palm_l": Vector3(0.4, 0, 1),
		"hand_r": Vector3(-0.55, 1.3, 0.33), "elbow_r": Vector3(-0.55, 0.95, 0.12),
		"finger_r": Vector3(-0.2, 1, 0), "palm_r": Vector3(-0.4, 0, 1)}, "stop"],
	[32, {"hand_l": Vector3(0.55, 1.31, 0.35), "hand_r": Vector3(-0.55, 1.31, 0.33)}, "stop"],
	[50, GUARD, "stop"],
]

# --- F05 Vent: short inward tension of the lead hand, then a sharp open-palm command at the source. ---
# The source contracts 14-18 and flares at 18.
const F05 := [
	[0, GUARD, "stop"],
	[9, {"hips": Vector3(0.01, -0.17, -0.02), "hip_yaw": -26.0, "chest_yaw": -12.0, "lean": 3.0,
		"hand_l": Vector3(0.12, 1.22, 0.22), "elbow_l": Vector3(0.32, 0.92, 0.0),
		"finger_l": Vector3(0, 0.6, 1), "palm_l": Vector3(0, 0, 1), "fist_l": 0.55}, "stop"],
	[14, {"hips": Vector3(0.04, -0.17, 0.06), "hip_yaw": -32.0, "chest_yaw": -10.0, "lean": 6.0,
		"hand_l": Vector3(0.06, 1.28, 0.66), "elbow_l": Vector3(0.35, 1.0, 0.35),
		"finger_l": Vector3(0, 1, 0.25), "palm_l": Vector3(0, 0, 1), "fist_l": 0.0}, "stop"],
	[19, {"hand_l": Vector3(0.06, 1.28, 0.67)}, "stop"],
	[40, GUARD, "stop"],
]

# --- F06 Solar Inferno: composed breath and broad hand draw, a big arm sweep with hip rotation, gather, ---
# then a planted double-palm release forward; recover while the front advances. Front launches at 60.
const F06 := [
	[0, GUARD, "stop"],
	[18, {"hips": Vector3(0.0, -0.13, -0.02), "hip_yaw": -10.0, "chest_yaw": 0.0, "lean": -2.0,
		"hand_l": Vector3(0.36, 0.98, 0.15), "elbow_l": Vector3(0.45, 1.0, -0.1),
		"finger_l": Vector3(0.4, 0, 1), "palm_l": Vector3(0, -1, 0), "fist_l": 0.1,
		"hand_r": Vector3(-0.36, 0.98, 0.05), "elbow_r": Vector3(-0.45, 1.0, -0.2),
		"finger_r": Vector3(-0.4, 0, 1), "palm_r": Vector3(0, -1, 0), "fist_r": 0.1}, "stop"],
	[30, {"hips": Vector3(0.0, -0.21, 0.0), "hip_yaw": 25.0, "chest_yaw": 15.0, "lean": 3.0,
		"hand_l": Vector3(-0.2, 1.3, 0.35), "elbow_l": Vector3(0.1, 1.0, 0.1),
		"finger_l": Vector3(-1, 0.3, 0), "palm_l": Vector3(0, 0, -1),
		"hand_r": Vector3(-0.55, 1.25, -0.15), "elbow_r": Vector3(-0.5, 1.0, 0.1),
		"finger_r": Vector3(-0.5, 0.3, -1), "palm_r": Vector3(-1, 0, 0)}, "flow"],
	[44, {"hip_yaw": -35.0, "chest_yaw": -15.0, "lean": 5.0,
		"hand_l": Vector3(0.55, 1.35, 0.15), "elbow_l": Vector3(0.5, 1.0, -0.1),
		"finger_l": Vector3(0.5, 0.3, -1), "palm_l": Vector3(1, 0, 0),
		"hand_r": Vector3(0.15, 1.3, 0.45), "elbow_r": Vector3(-0.15, 1.0, 0.25),
		"finger_r": Vector3(1, 0.3, 0), "palm_r": Vector3(0, 0, -1)}, "flow"],
	[52, {"hips": Vector3(0.0, -0.2, -0.04), "hip_yaw": -10.0, "chest_yaw": 0.0, "lean": 0.0,
		"hand_l": Vector3(0.22, 1.08, 0.1), "elbow_l": Vector3(0.4, 0.95, -0.15),
		"finger_l": Vector3(0, 1, 0.3), "palm_l": Vector3(-0.2, 0, 1), "fist_l": 0.0,
		"hand_r": Vector3(-0.22, 1.08, 0.05), "elbow_r": Vector3(-0.4, 0.95, -0.2),
		"finger_r": Vector3(0, 1, 0.3), "palm_r": Vector3(0.2, 0, 1), "fist_r": 0.0}, "stop"],
	[60, {"hips": Vector3(0.02, -0.24, 0.12), "hip_yaw": -15.0, "chest_yaw": -5.0, "lean": 10.0,
		"foot_r": Vector3(-0.17, 0.11, -0.22), "heel_r": 15.0,
		"hand_l": Vector3(0.2, 1.2, 0.6), "elbow_l": Vector3(0.45, 0.95, 0.35), "palm_l": Vector3(0, 0, 1),
		"hand_r": Vector3(-0.16, 1.2, 0.56), "elbow_r": Vector3(-0.45, 0.95, 0.3), "palm_r": Vector3(0, 0, 1)}, "stop"],
	[72, {"hand_l": Vector3(0.2, 1.2, 0.61), "hand_r": Vector3(-0.16, 1.2, 0.57)}, "stop"],
	[110, GUARD, "stop"],
]

# --- FH01 Dragon's Breath: chamber the rear palm with a hip coil, thrust it out, settle into the channel. ---
const SUSTAIN := {"hips": Vector3(0.02, -0.2, 0.08), "hip_yaw": 12.0, "chest_yaw": 6.0, "lean": 4.0,
	"foot_r": Vector3(-0.17, 0.11, -0.22), "heel_r": 18.0,
	"hand_r": Vector3(-0.04, 1.3, 0.6), "elbow_r": Vector3(-0.35, 1.0, 0.35),
	"finger_r": Vector3(0, 1, 0.15), "palm_r": Vector3(0, 0, 1), "fist_r": 0.0,
	"hand_l": Vector3(0.2, 1.12, 0.05), "elbow_l": Vector3(0.4, 0.95, -0.2),
	"finger_l": Vector3(0, 0.2, 1), "palm_l": Vector3(0, 1, 0), "fist_l": 0.6}
const FH01_IN := [
	[0, GUARD, "stop"],
	[8, {"hips": Vector3(0.0, -0.18, -0.04), "hip_yaw": -28.0, "chest_yaw": -10.0,
		"hand_r": Vector3(-0.2, 1.05, -0.12), "elbow_r": Vector3(-0.35, 1.0, -0.4),
		"finger_r": Vector3(0, 0, 1), "palm_r": Vector3(0, 1, 0), "fist_r": 0.3,
		"hand_l": Vector3(0.14, 1.28, 0.42)}, "stop"],
	[14, {"hips": Vector3(0.02, -0.18, 0.1), "hip_yaw": 14.0, "chest_yaw": 8.0, "lean": 6.0,
		"foot_r": Vector3(-0.17, 0.12, -0.22), "heel_r": 20.0,
		"hand_r": Vector3(-0.04, 1.3, 0.62), "elbow_r": Vector3(-0.35, 1.0, 0.35),
		"finger_r": Vector3(0, 1, 0.15), "palm_r": Vector3(0, 0, 1), "fist_r": 0.0,
		"hand_l": Vector3(0.2, 1.12, 0.05), "elbow_l": Vector3(0.4, 0.95, -0.2),
		"finger_l": Vector3(0, 0.2, 1), "palm_l": Vector3(0, 1, 0), "fist_l": 0.6}, "stop"],
	[24, SUSTAIN, "stop"],
]
const FH01_OUT := [
	[0, {}, "stop"], # filled with the full channel pose in clips()
	[9, {"hips": Vector3(0.02, -0.17, 0.03), "hip_yaw": -8.0, "chest_yaw": -2.0, "lean": 4.0,
		"foot_r": Vector3(-0.17, 0.086, -0.22), "heel_r": 0.0,
		"hand_r": Vector3(-0.1, 1.24, 0.28), "elbow_r": Vector3(-0.32, 0.95, 0.0),
		"finger_r": Vector3(0.15, 0.5, 1), "palm_r": Vector3(1, 0, 0), "fist_r": 0.7}, "flow"],
	[30, GUARD, "stop"],
]
const FH01_LOOP_TICKS := 60

# --- FD01 Flame Jet: palms turn opposite the dodge, two jets, lean in with both feet lifting, land. ---
# The core lunge (620 px/s for 8 ticks from tick 0) moves the root in the stage; the body never waits for it:
# the prep overlaps the lunge, the planted feet trail it until they lift, the jets cut out at tick 8.
const FD01_LUNGE_TICKS := 8
const FD01_DIST := 0.827 # 620 px/s * 8 ticks, 100 px = 1 m
const FD01_LEAD := {"hips": 1.0, "hip_yaw": 1.0, "chest_yaw": 0.5, "lean": 0.5, "tilt": 0.5} # beats are 2-3 ticks


## dir: the dodge direction in character space (+Z forward, +X the character's left).
static func fd01_keys(dir: Vector3) -> Array:
	var d := Vector3(dir.x, 0, dir.z).normalized()
	var back := -d
	var lean := d.z * 16.0
	var tilt := d.x * 14.0
	var trail := func(ticks: float) -> Vector3: return -d * FD01_DIST * ticks / FD01_LUNGE_TICKS
	var palm_y := 1.05 + back.z * 0.15 # behind the hips for a forward jet, chest high for a backward one
	var finger := Vector3(0, -1 if back.z < -0.5 else 1, 0)
	var arms := {"palm_l": back, "palm_r": back, "finger_l": finger, "finger_r": finger, "fist_l": 0.0, "fist_r": 0.0,
		"hand_l": Vector3(0.22, palm_y, 0.0) + back * 0.4, "elbow_l": Vector3(0.5, 1.0, 0.0) + back * 0.15,
		"hand_r": Vector3(-0.22, palm_y, 0.0) + back * 0.4, "elbow_r": Vector3(-0.5, 1.0, 0.0) + back * 0.15}
	var push := {"hips": GUARD.hips + Vector3(0, -0.03, 0) + d * 0.05, "hip_yaw": -14.0, "lean": lean * 0.5, "tilt": tilt * 0.5,
		"foot_l": GUARD.foot_l + trail.call(2.0), "foot_r": GUARD.foot_r + trail.call(2.0), "heel_l": 20.0, "heel_r": 25.0}
	for k in arms:
		push[k] = arms[k] if k.begins_with("fist") else GUARD[k].lerp(arms[k], 0.45)
	var air := {"hips": GUARD.hips + Vector3(0, 0.04, 0) + d * 0.04, "lean": lean, "tilt": tilt,
		"foot_l": GUARD.foot_l + Vector3(0, 0.15, 0) + trail.call(1.5), "foot_r": GUARD.foot_r + Vector3(0, 0.19, 0) + trail.call(1.5),
		"heel_l": 15.0, "heel_r": 15.0}
	air.merge(arms)
	var reach := {"hips": GUARD.hips + Vector3(0, 0.02, 0) + d * 0.02, "lean": lean * 0.6, "tilt": tilt * 0.6,
		"foot_l": GUARD.foot_l + Vector3(0, 0.08, 0) + d * 0.04, "foot_r": GUARD.foot_r + Vector3(0, 0.1, 0) + d * 0.04,
		"heel_l": 5.0, "heel_r": 5.0}
	return [
		[0, GUARD, "stop"],
		[2, push, "flow"],
		[5, air, "flow"],
		[8, reach, "flow"],
		[12, {"hips": GUARD.hips + Vector3(0, -0.1, 0), "lean": lean * 0.25 + 4.0, "tilt": tilt * 0.25,
			"foot_l": GUARD.foot_l, "foot_r": GUARD.foot_r, "heel_l": 0.0, "heel_r": 0.0,
			# arms only half-way home on landing, so they don't whip from behind the body to the guard
			"hand_l": arms.hand_l.lerp(Vector3(0.2, 1.2, 0.3), 0.5), "elbow_l": Vector3(0.4, 0.92, 0.0),
			"hand_r": arms.hand_r.lerp(Vector3(-0.12, 1.22, 0.14), 0.5), "elbow_r": Vector3(-0.4, 0.92, -0.05),
			"palm_l": Vector3(-1, 0, 0.3), "palm_r": Vector3(1, 0, 0.3), "finger_l": Vector3(0, 0.4, 1), "finger_r": Vector3(0, 0.5, 1),
			"fist_l": 0.6, "fist_r": 0.6}, "stop"],
		[30, GUARD, "stop"],
	]


static func sustain_at(sec: float) -> Dictionary:
	var p: Dictionary = Combo.DEFAULTS.duplicate()
	p.merge(GUARD, true)
	p.merge(SUSTAIN, true)
	var w := sec * TAU / (FH01_LOOP_TICKS * TICK)
	p.hips += Vector3(0.02 * sin(w), 0.01 * sin(2.0 * w), 0)
	p.hand_r += Vector3(0.01 * sin(w), 0.008 * sin(2.0 * w), 0.015 * sin(2.0 * w))
	p.lean += 1.0 * sin(2.0 * w)
	p.hip_yaw += 3.0 * sin(w)
	p.heel_l = maxf(0.0, 8.0 * sin(w + PI)) # weight rocks between the feet
	return p


const FD01_DIRS := {"fd01_forward": Vector3(0, 0, 1), "fd01_back": Vector3(0, 0, -1),
	"fd01_left": Vector3(1, 0, 0), "fd01_right": Vector3(-1, 0, 0)}


## name -> [keys, length in ticks, lead].
static func clips() -> Dictionary:
	var out := {"f04_flame_rampart": [F04, 50, LEAD], "f05_vent": [F05, 40, LEAD], "f06_solar_inferno": [F06, 110, LEAD],
		"fh01_in": [FH01_IN, 24, LEAD], "fh01_out": [[[0, sustain_at(0.0), "stop"]] + FH01_OUT.slice(1), 30, LEAD]}
	for n in FD01_DIRS:
		out[n] = [fd01_keys(FD01_DIRS[n]), 30, FD01_LEAD]
	return out


## Pose of any Fire clip (combo, kit, guard, channel loop) at a tick; for stills and the motion check.
static func pose(clip: String, tick: float) -> Dictionary:
	if clip == "guard":
		return Combo.guard_at(tick * TICK)
	if clip == "fh01_loop":
		return sustain_at(tick * TICK)
	var all := clips()
	if not all.has(clip):
		return Combo.pose(clip, tick)
	var p: Dictionary = Combo.DEFAULTS.duplicate()
	p.merge(Combo._sample(all[clip][0], Combo._resolve(all[clip][0]), tick, all[clip][2]), true)
	return p


## The whole Fire library: Anim 03's combo and guard plus this kit, baked at 60 fps.
static func build(skeleton: Skeleton3D, track_root: String) -> AnimationLibrary:
	var lib: AnimationLibrary = Combo.build(skeleton, track_root)
	var rig = PoseRig.new(skeleton)
	var all := clips()
	for name in all:
		var keys: Array = all[name][0]
		var resolved := Combo._resolve(keys)
		var lead: Dictionary = all[name][2]
		lib.add_animation(name, Combo._bake(rig, track_root, all[name][1] * TICK, func(s): return Combo._sample(keys, resolved, s / TICK, lead), false))
	lib.add_animation("fh01_loop", Combo._bake(rig, track_root, FH01_LOOP_TICKS * TICK, sustain_at, true))
	skeleton.reset_bone_poses()
	return lib
