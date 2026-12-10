extends RefCounted
## Fire basic combo, Snap -> Sweep -> Unleash: F01 Flame Fist, F02 Flame Sweep, F03 Twin Inferno.
## Key poses in character space (+Z front, +X the character's left, metres, degrees) baked into clips.
## Natural timing (owner, 2026-12-09: the pack timing was too fast; it can be retuned later), in 60 Hz ticks:
##   F01 42 ticks, chained into F02 at tick 22; F02 60 ticks, chained into F03 at tick 42 (foot touching down);
##   F03 62 ticks. Each chained clip starts with the exact pose and velocity of the clip it cancels.
## In place: the root never moves. F02 lands the kicking foot forward, so the body ends right-lead,
## centred about 0.5 m ahead of the root; `step_back` (presentation only) returns to the left-lead guard.

const PoseRig := preload("res://character/pose_rig.gd")

const TICK := 1.0 / 60.0
const F01_TO_F02 := 22
const F02_TO_F03 := 42

# Values a key may leave out.
const DEFAULTS := {"tilt": 0.0, "heel_l": 0.0, "heel_r": 0.0, "free_l": 0.0, "free_r": 0.0,
	"knee_l": Vector3.ZERO, "knee_r": Vector3.ZERO, "foot_yaw_l": 0.0, "foot_yaw_r": 0.0}

# --- F01 Flame Fist (Anim 01's approved poses, re-timed) ------------------------------------------
const GUARD := {
	"hips": Vector3(0.02, -0.15, 0.0), "hip_yaw": -20.0, "chest_yaw": -8.0, "lean": 4.0,
	"foot_l": Vector3(0.16, 0.086, 0.27), "foot_yaw_l": -10.0,
	"foot_r": Vector3(-0.17, 0.086, -0.22), "foot_yaw_r": -35.0, "heel_r": 0.0,
	"hand_l": Vector3(0.14, 1.28, 0.40), "elbow_l": Vector3(0.32, 0.9, 0.1),
	"finger_l": Vector3(-0.1, 0.25, 1.0), "palm_l": Vector3(-1, 0, 0), "fist_l": 1.0,
	"hand_r": Vector3(-0.08, 1.3, 0.2), "elbow_r": Vector3(-0.3, 0.95, 0.0),
	"finger_r": Vector3(0.2, 0.5, 1.0), "palm_r": Vector3(1, 0, 0), "fist_r": 1.0,
}
const F01 := [
	[0, GUARD, "stop"],
	[8, {"hips": Vector3(0.02, -0.165, -0.02), "hip_yaw": -16.0, "chest_yaw": -6.0, "lean": 4.0,
		"hand_l": Vector3(0.13, 1.26, 0.36)}, "stop"],
	[15, {"hips": Vector3(0.05, -0.17, 0.09), "hip_yaw": -32.0, "chest_yaw": -12.0, "lean": 8.0,
		"foot_r": Vector3(-0.17, 0.14, -0.22), "heel_r": 25.0,
		"hand_l": Vector3(0.06, 1.3, 0.68), "elbow_l": Vector3(0.35, 1.0, 0.4),
		"finger_l": Vector3(0, 0, 1), "palm_l": Vector3(0, -1, 0),
		"hand_r": Vector3(-0.17, 1.05, -0.02), "elbow_r": Vector3(-0.3, 1.0, -0.6),
		"finger_r": Vector3(0, 0, 1), "palm_r": Vector3(0, 1, 0)}, "stop"],
	[19, {"hand_l": Vector3(0.06, 1.3, 0.69)}, "stop"],
	[30, {"hips": Vector3(0.03, -0.155, 0.03), "hip_yaw": -23.0, "chest_yaw": -9.0, "lean": 5.0,
		"foot_r": Vector3(-0.17, 0.09, -0.22), "heel_r": 3.0,
		"hand_l": Vector3(0.13, 1.29, 0.44), "elbow_l": Vector3(0.32, 0.92, 0.12),
		"finger_l": Vector3(-0.08, 0.2, 1.0), "palm_l": Vector3(-0.9, -0.3, 0),
		"hand_r": Vector3(-0.1, 1.25, 0.15), "elbow_r": Vector3(-0.3, 0.95, -0.05),
		"finger_r": Vector3(0.15, 0.45, 1.0), "palm_r": Vector3(1, 0.2, 0)}, "flow"],
	[42, GUARD, "stop"],
]

# --- Right-lead guard: GUARD mirrored about the new centre 0.48 m ahead -------------------------------
const GUARD_R := {
	"hips": Vector3(-0.02, -0.15, 0.48), "hip_yaw": 20.0, "chest_yaw": 8.0, "lean": 4.0, "tilt": 0.0,
	"foot_l": Vector3(0.16, 0.086, 0.27), "foot_yaw_l": 35.0, "heel_l": 0.0, "free_l": 0.0,
	"foot_r": Vector3(-0.16, 0.086, 0.72), "foot_yaw_r": 10.0, "heel_r": 0.0, "free_r": 0.0,
	"hand_r": Vector3(-0.14, 1.28, 0.88), "elbow_r": Vector3(-0.32, 0.9, 0.58),
	"finger_r": Vector3(0.1, 0.25, 1.0), "palm_r": Vector3(1, 0, 0), "fist_r": 1.0,
	"hand_l": Vector3(0.08, 1.3, 0.68), "elbow_l": Vector3(0.3, 0.95, 0.48),
	"finger_l": Vector3(-0.2, 0.5, 1.0), "palm_l": Vector3(-1, 0, 0), "fist_l": 1.0,
}

# --- F02 Flame Sweep: compact right-leg roundhouse, right to left (the pack sweeps +70 to -70 deg) -----
# During the sweep the foot runs on a ~0.85 m circle around the pelvis at waist height; the knee pole
# leads along the swing so the shin trails, then the leg is near straight at the front.
# Retract and pivot 0-8, chamber 15, the sweep 17-30, rechamber 37, plant 45, right-lead guard 60.
const F02 := [
	[8, {"hips": Vector3(0.1, -0.13, 0.16), "hip_yaw": -5.0, "chest_yaw": -4.0, "lean": 2.0, "tilt": -3.0,
		"foot_r": Vector3(-0.17, 0.15, -0.2), "heel_r": 35.0, "foot_yaw_l": 15.0,
		"hand_l": Vector3(0.12, 1.28, 0.36), "elbow_l": Vector3(0.32, 0.9, 0.1),
		"finger_l": Vector3(-0.1, 0.25, 1), "palm_l": Vector3(-1, 0, 0),
		"hand_r": Vector3(-0.12, 1.2, 0.12), "elbow_r": Vector3(-0.3, 0.9, -0.1),
		"finger_r": Vector3(0.2, 0.5, 1), "palm_r": Vector3(1, 0, 0)}, "flow"],
	[15, {"hips": Vector3(0.13, -0.11, 0.22), "hip_yaw": 30.0, "chest_yaw": 0.0, "lean": -4.0, "tilt": -8.0,
		"foot_r": Vector3(-0.3, 0.55, 0.0), "free_r": 1.0, "knee_r": Vector3(-0.25, 0.75, 0.7), "heel_r": 0.0,
		"foot_yaw_l": 45.0, "hand_l": Vector3(0.18, 1.3, 0.38),
		"hand_r": Vector3(-0.4, 1.1, -0.05), "elbow_r": Vector3(-0.5, 0.9, -0.3), "fist_r": 0.7}, "flow"],
	[19, {"foot_r": Vector3(-0.61, 0.88, 0.63), "knee_r": Vector3(0.0, 1.1, 0.96), "hip_yaw": 55.0,
		"foot_yaw_l": 60.0, "lean": -8.0, "tilt": -10.0}, "flow"],
	[23, {"foot_r": Vector3(0.13, 0.92, 1.03), "knee_r": Vector3(0.67, 1.13, 0.65), "hip_yaw": 72.0,
		"foot_yaw_l": 70.0, "lean": -12.0, "tilt": -12.0,
		"hand_r": Vector3(-0.45, 1.05, -0.3), "hand_l": Vector3(0.25, 1.28, 0.3)}, "flow"],
	[27, {"foot_r": Vector3(0.78, 0.88, 0.75), "knee_r": Vector3(0.83, 1.1, 0.04), "hip_yaw": 82.0}, "flow"],
	[30, {"foot_r": Vector3(0.88, 0.82, 0.45), "knee_r": Vector3(0.75, 1.08, -0.2), "hip_yaw": 85.0}, "flow"],
	[37, {"foot_r": Vector3(0.1, 0.45, 0.4), "knee_r": Vector3(0.1, 0.9, 0.9), "hip_yaw": 55.0,
		"lean": -4.0, "tilt": -5.0, "fist_l": 0.4, "fist_r": 0.4,
		"hand_r": Vector3(-0.44, 1.1, 0.12), "elbow_r": Vector3(-0.55, 0.9, -0.1),
		"hand_l": Vector3(0.32, 1.2, 0.34), "elbow_l": Vector3(0.45, 0.9, 0.1)}, "flow"],
	[45, {"hips": Vector3(0.02, -0.19, 0.44), "hip_yaw": 25.0, "chest_yaw": 5.0, "lean": 4.0, "tilt": 0.0,
		"foot_r": Vector3(-0.16, 0.086, 0.72), "free_r": 0.0, "foot_yaw_r": 10.0, "foot_yaw_l": 35.0,
		"hand_l": Vector3(0.42, 1.12, 0.3), "elbow_l": Vector3(0.5, 0.9, 0.0),
		"finger_l": Vector3(1, 0, 0.3), "palm_l": Vector3(0, -1, 0), "fist_l": 0.2,
		"hand_r": Vector3(-0.38, 1.15, 0.6), "elbow_r": Vector3(-0.5, 0.9, 0.35),
		"finger_r": Vector3(-1, 0, 0.5), "palm_r": Vector3(0, -1, 0), "fist_r": 0.2}, "stop"],
	[60, GUARD_R, "stop"],
]

# --- F03 Twin Inferno: both palms drive inward and forward to one convergence, no rising thrust ---------
# Absorb the landing 0-6, gather (palms up, settle) 18, drive to the peak 26, hold 31, guard 62.
const F03 := [
	[6, {"foot_r": Vector3(-0.16, 0.086, 0.72), "free_r": 0.0, "heel_r": 0.0, "foot_yaw_r": 10.0,
		"hips": Vector3(0.0, -0.2, 0.46), "hip_yaw": 18.0, "chest_yaw": 4.0, "lean": 5.0, "tilt": 0.0,
		"hand_l": Vector3(0.46, 1.14, 0.32), "elbow_l": Vector3(0.55, 0.9, 0.2),
		"finger_l": Vector3(0.6, 0.5, 0.6), "palm_l": Vector3(-0.3, 0, 1), "fist_l": 0.15,
		"hand_r": Vector3(-0.42, 1.16, 0.62), "elbow_r": Vector3(-0.55, 0.9, 0.5),
		"finger_r": Vector3(-0.6, 0.5, 0.6), "palm_r": Vector3(0.3, 0, 1), "fist_r": 0.15}, "flow"],
	[18, {"hips": Vector3(0.0, -0.19, 0.42), "hip_yaw": 5.0, "chest_yaw": 0.0, "lean": 2.0,
		"hand_l": Vector3(0.27, 1.08, 0.34), "elbow_l": Vector3(0.4, 0.95, 0.0),
		"finger_l": Vector3(0.1, 1, 0.3), "palm_l": Vector3(-0.3, 0, 1),
		"hand_r": Vector3(-0.27, 1.08, 0.44), "elbow_r": Vector3(-0.4, 0.95, 0.1),
		"finger_r": Vector3(-0.1, 1, 0.3), "palm_r": Vector3(0.3, 0, 1)}, "stop"], # palms chambered beside the ribs
	[26, {"hips": Vector3(0.0, -0.14, 0.56), "hip_yaw": 0.0, "lean": 9.0,
		"foot_l": Vector3(0.16, 0.13, 0.27), "heel_l": 22.0,
		"hand_l": Vector3(0.09, 1.18, 1.02), "elbow_l": Vector3(0.5, 0.95, 0.8), "palm_l": Vector3(-0.35, 0, 1),
		"finger_l": Vector3(0.0, 1, 0.15),
		"hand_r": Vector3(-0.09, 1.18, 1.02), "elbow_r": Vector3(-0.5, 0.95, 0.8), "palm_r": Vector3(0.35, 0, 1),
		"finger_r": Vector3(0.0, 1, 0.15)}, "stop"],
	[31, {"hand_l": Vector3(0.09, 1.18, 1.03), "hand_r": Vector3(-0.09, 1.18, 1.03)}, "stop"],
	[46, {"hips": Vector3(0.0, -0.16, 0.5), "lean": 5.0, "hip_yaw": 12.0, "chest_yaw": 4.0,
		"foot_l": Vector3(0.16, 0.086, 0.27), "heel_l": 0.0,
		"hand_r": Vector3(-0.12, 1.26, 0.86), "elbow_r": Vector3(-0.35, 0.9, 0.6),
		"finger_r": Vector3(0.05, 0.6, 1), "palm_r": Vector3(1, 0, -0.2), "fist_r": 0.7,
		"hand_l": Vector3(0.1, 1.26, 0.7), "elbow_l": Vector3(0.35, 0.92, 0.5),
		"finger_l": Vector3(-0.1, 0.7, 1), "palm_l": Vector3(-1, 0, -0.2), "fist_l": 0.7}, "flow"],
	[62, GUARD_R, "stop"],
]

# --- Step back to the left-lead guard (presentation only, so the preview can loop) -----------------
const STEP_BACK := [
	[0, GUARD_R, "stop"],
	[14, {"hips": Vector3(0.0, -0.12, 0.28), "hip_yaw": 0.0, "chest_yaw": 0.0,
		"foot_r": Vector3(-0.14, 0.18, 0.3), "foot_yaw_r": -10.0, "foot_yaw_l": 10.0,
		"hand_l": Vector3(0.12, 1.3, 0.52), "elbow_l": Vector3(0.32, 0.9, 0.3), "finger_l": Vector3(-0.1, 0.4, 1),
		"hand_r": Vector3(-0.12, 1.3, 0.52), "elbow_r": Vector3(-0.32, 0.9, 0.3), "finger_r": Vector3(0.1, 0.4, 1)}, "flow"],
	[30, GUARD, "stop"],
]

# Overlap: the hips (and the feet they drive) lead the limbs by 3 ticks, the chest by 1.5.
const LEAD := {"hips": 3.0, "hip_yaw": 3.0, "heel_r": 3.0, "heel_l": 3.0, "chest_yaw": 1.5, "lean": 1.5, "tilt": 1.5}
const GROUND := 0.086 # ankle height of a planted foot


## keys: [[tick, overrides, "stop" | "flow"]...]; each key inherits the previous one; the first fills from DEFAULTS.
static func _resolve(keys: Array) -> Array:
	var out := []
	var acc: Dictionary = DEFAULTS.duplicate()
	for k in keys:
		acc = acc.duplicate()
		acc.merge(k[1], true)
		out.append(acc)
	return out


## Slope of a parameter at key i: zero at a "stop" key, otherwise through its neighbours (Catmull-Rom).
static func _slope(keys: Array, resolved: Array, param: String, i: int):
	if keys[i][2] == "stop":
		return resolved[i][param] * 0.0
	if keys[i].size() > 3 and keys[i][3].has(param): # an entry key carries the cancelled clip's velocity
		return keys[i][3][param]
	var a := maxi(i - 1, 0)
	var b := mini(i + 1, keys.size() - 1)
	return (resolved[b][param] - resolved[a][param]) / float(keys[b][0] - keys[a][0])


## Cubic Hermite through the keys, so limbs keep moving through flowing keys and settle only at stops.
static func _sample(keys: Array, resolved: Array, tick: float, lead: Dictionary) -> Dictionary:
	var out := {}
	for param in resolved[-1]:
		var t := clampf(tick + lead.get(param, 0.0), keys[0][0], keys[-1][0])
		var i := 0
		while i < keys.size() - 2 and t > keys[i + 1][0]:
			i += 1
		var h: float = keys[i + 1][0] - keys[i][0]
		var u: float = (t - keys[i][0]) / h
		var u2: float = u * u
		var u3: float = u2 * u
		var v = resolved[i][param] * (2 * u3 - 3 * u2 + 1) + resolved[i + 1][param] * (-2 * u3 + 3 * u2) \
			+ (_slope(keys, resolved, param, i) * (u3 - 2 * u2 + u) + _slope(keys, resolved, param, i + 1) * (u3 - u2)) * h
		if param.begins_with("foot_l") or param.begins_with("foot_r"):
			if v is Vector3:
				v.y = maxf(v.y, GROUND) # curves may dip; a foot never goes into the ground
		elif param.begins_with("fist") or param.begins_with("free"):
			v = clampf(v, 0.0, 1.0)
		out[param] = v # directions are renormalised by the rig
	return out


## The previous clip's pose at the cancel tick, with its velocity per tick as the key's slope,
## so the next clip starts with the same pose and the same velocity.
static func _entry(keys: Array, at: float) -> Array:
	var r := _resolve(keys)
	var now := _sample(keys, r, at, LEAD)
	var before := _sample(keys, r, at - 0.5, LEAD)
	var slope := {}
	for param in now:
		slope[param] = (now[param] - before[param]) * 2.0
	return [[0, now, "flow", slope]]


## name -> [keys, length in ticks]. F02 and F03 start from the clip they cancel.
static func clips() -> Dictionary:
	var f02_keys: Array = _entry(F01, F01_TO_F02) + F02
	var f03_keys: Array = _entry(f02_keys, F02_TO_F03) + F03
	return {"f01_flame_fist": [F01, 42], "f02_flame_sweep": [f02_keys, 60], "f03_twin_inferno": [f03_keys, 62],
		"step_back": [STEP_BACK, 30]}


static func pose(clip: String, tick: float) -> Dictionary:
	var c: Array = clips()[clip]
	return _sample(c[0], _resolve(c[0]), tick, LEAD)


## Guard idle (left lead): a slow breath and a small bob of the lead fist.
static func guard_at(sec: float) -> Dictionary:
	var p: Dictionary = DEFAULTS.duplicate()
	p.merge(GUARD, true)
	var s := sin(sec * TAU / 2.0)
	p.hips += Vector3(0, 0.008 * s, 0)
	p.hand_l += Vector3(0, 0.012 * s, 0.006 * s)
	p.hand_r += Vector3(0, 0.008 * s, 0)
	p.lean += 0.6 * s
	return p


static func _bake(rig, track_root: String, seconds: float, sample: Callable, loop: bool) -> Animation:
	var anim := Animation.new()
	anim.length = seconds
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var sk: Skeleton3D = rig.sk
	var tracks := {}
	for bone in rig.baked_bones():
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, "%s:%s" % [track_root, bone])
		tracks[bone] = tr
	var pos := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(pos, "%s:pelvis" % track_root)
	var frames := int(round(seconds * 60.0))
	for f in frames + (0 if loop else 1):
		var sec := f / 60.0
		rig.apply(sample.call(sec))
		for bone in tracks:
			anim.rotation_track_insert_key(tracks[bone], sec, sk.get_bone_pose_rotation(sk.find_bone(bone)))
		anim.position_track_insert_key(pos, sec, sk.get_bone_pose_position(sk.find_bone("pelvis")))
	return anim


## Bakes every clip at 60 fps. track_root is the skeleton's path from the AnimationPlayer's root.
static func build(skeleton: Skeleton3D, track_root: String) -> AnimationLibrary:
	var rig = PoseRig.new(skeleton)
	var lib := AnimationLibrary.new()
	var all := clips()
	for name in all:
		var keys: Array = all[name][0]
		var resolved := _resolve(keys)
		lib.add_animation(name, _bake(rig, track_root, all[name][1] * TICK, func(s): return _sample(keys, resolved, s / TICK, LEAD), false))
	lib.add_animation("guard", _bake(rig, track_root, 2.0, guard_at, true))
	skeleton.reset_bone_poses()
	return lib
