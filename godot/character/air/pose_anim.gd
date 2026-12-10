extends RefCounted
## Key-pose animation helpers (copied from Anim 06 via Anim 05, originally the generic part of the Anim 04 Fire combo): key poses in character
## space (+Z front, +X the character's left, metres, degrees) joined by cubic Hermite curves that settle only
## at "stop" keys, velocity-matched entries for chained clips, and baking to Animation tracks at 60 fps.
## keys: [[tick, overrides, "stop" | "flow", optional slopes]...]; each key inherits the previous one.

const TICK := 1.0 / 60.0
const GROUND := 0.086 # ankle height of a planted foot
const DEFAULTS := {"tilt": 0.0, "heel_l": 0.0, "heel_r": 0.0, "free_l": 0.0, "free_r": 0.0,
	"knee_l": Vector3.ZERO, "knee_r": Vector3.ZERO, "foot_yaw_l": 0.0, "foot_yaw_r": 0.0}
# The hips lead the limbs and the chest follows a little behind them (ticks).
const LEAD := {"hips": 3.0, "hip_yaw": 3.0, "heel_r": 3.0, "heel_l": 3.0, "chest_yaw": 1.5, "lean": 1.5, "tilt": 1.5}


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


