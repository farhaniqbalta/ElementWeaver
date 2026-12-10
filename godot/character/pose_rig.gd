extends RefCounted
## Poses the Universal Base Characters skeleton from a pose dictionary in character space
## (+Z front, +X the character's left, Y up, origin on the ground between the feet; metres, degrees).
## Arms and legs use an analytic two-bone IK that keeps each elbow and knee on its rest hinge,
## so no bone-axis angles are hand-guessed. Used offline to bake clips; nothing runs at game time.

const FRONT := Vector3(0, 0, 1) # the character faces +Z

var sk: Skeleton3D
var _b := {}          # bone name -> index
var _hinge := {}      # bone name -> hinge axis in that bone's rest local frame
var _len := {}        # upper bone name -> [upper length, lower length]
var _hand := {}       # hand bone -> [finger axis local, palm normal local]
var _pelvis_rest: Vector3


func _init(skeleton: Skeleton3D) -> void:
	sk = skeleton
	for i in sk.get_bone_count():
		_b[sk.get_bone_name(i)] = i
	_pelvis_rest = sk.get_bone_rest(_b.pelvis).origin
	# Elbows flex the forearm forward, knees flex the shin backward (anatomical, from the T-pose rest).
	for s in ["l", "r"]:
		_limb("upperarm_" + s, "lowerarm_" + s, "hand_" + s, FRONT)
		_limb("thigh_" + s, "calf_" + s, "foot_" + s, -FRONT)
		var h: String = "hand_" + s
		var g := _grest(h)
		var finger := _grest("middle_01_" + s).origin - g.origin
		var side := _grest("index_01_" + s).origin - _grest("pinky_01_" + s).origin
		var palm := finger.cross(side).normalized()
		if palm.y > 0.0: # the rest hand is palm down
			palm = -palm
		_hand[h] = [g.basis.inverse() * finger.normalized(), g.basis.inverse() * palm]


func _limb(upper: String, lower: String, end: String, flex: Vector3) -> void:
	var u := _grest(upper)
	var l := _grest(lower)
	var e := _grest(end)
	var hinge := (l.origin - u.origin).normalized().cross(flex).normalized()
	_hinge[upper] = u.basis.inverse() * hinge
	_hinge[lower] = l.basis.inverse() * hinge
	_len[upper] = [u.origin.distance_to(l.origin), l.origin.distance_to(e.origin)]


func _grest(bone: String) -> Transform3D:
	return sk.get_bone_global_rest(_b[bone])


## Global pose from the local poses. Skeleton3D's own global poses refresh only once per frame,
## so reading them between writes would see stale parents.
func _gpose(bone: String) -> Transform3D:
	return _gpose_i(_b[bone])


func _gpose_i(i: int) -> Transform3D:
	var t := sk.get_bone_pose(i)
	var p := sk.get_bone_parent(i)
	while p >= 0:
		t = sk.get_bone_pose(p) * t
		p = sk.get_bone_parent(p)
	return t


func _set_global_basis(bone: String, basis: Basis) -> void:
	var i: int = _b[bone]
	var p := sk.get_bone_parent(i)
	var parent := _gpose_i(p) if p >= 0 else Transform3D()
	sk.set_bone_pose_rotation(i, (parent.basis.inverse() * basis.orthonormalized()).get_rotation_quaternion())


## Global basis that maps two local axes (a, b) onto two global directions (ga, gb).
static func _frame(a: Vector3, b: Vector3, ga: Vector3, gb: Vector3) -> Basis:
	var b1 := (b - a * a.dot(b)).normalized()
	var gb1 := (gb - ga * ga.dot(gb)).normalized()
	var local := Basis(a.normalized(), b1, a.normalized().cross(b1))
	var world := Basis(ga.normalized(), gb1, ga.normalized().cross(gb1))
	return world * local.inverse()


func _rotate_global(bone: String, q: Quaternion) -> void:
	_set_global_basis(bone, Basis(q) * _gpose(bone).basis)


## Two-bone IK: end lands on target (clamped to reach), the middle joint swings toward pole.
func _two_bone(upper: String, lower: String, target: Vector3, pole: Vector3) -> void:
	var u := _gpose(upper).origin
	var a: float = _len[upper][0]
	var c: float = _len[upper][1]
	var to := target - u
	var d := clampf(to.length(), absf(a - c) + 0.001, (a + c) * 0.999)
	var dir := to.normalized()
	var cos_a := (a * a + d * d - c * c) / (2.0 * a * d)
	var pn := (pole - u) - dir * dir.dot(pole - u)
	pn = pn.normalized() if pn.length() > 0.0001 else Vector3.DOWN
	var mid := u + dir * a * cos_a + pn * a * sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var end := u + dir * d
	var d1 := mid - u
	var d2 := end - mid
	var hinge := d1.cross(d2 - d1.normalized() * d1.normalized().dot(d2)).normalized()
	var a_up := sk.get_bone_rest(_b[lower]).origin
	_set_global_basis(upper, _frame(a_up, _hinge[upper], d1, hinge))
	var tail := sk.get_bone_rest(sk.get_bone_children(_b[lower])[0]).origin
	_set_global_basis(lower, _frame(tail, _hinge[lower], d2, hinge))


func _hand_dir(hand: String, finger: Vector3, palm: Vector3) -> void:
	_set_global_basis(hand, _frame(_hand[hand][0], _hand[hand][1], finger, palm))


## Curls the fingers toward the palm: 0 open, 1 fist.
func _curl(side: String, amount: float) -> void:
	var palm: Vector3 = _gpose("hand_" + side).basis * _hand["hand_" + side][1]
	for f in ["index", "middle", "ring", "pinky"]:
		for j in 3:
			var bone := "%s_0%d_%s" % [f, j + 1, side]
			var t := _gpose(bone)
			var dir := (_gpose("%s_0%d_%s" % [f, j + 2, side] if j < 2 else "%s_04_leaf_%s" % [f, side]).origin - t.origin).normalized()
			var ang: float = [80.0, 95.0, 65.0][j] * amount + 6.0
			_rotate_global(bone, Quaternion(dir.cross(palm).normalized(), deg_to_rad(ang)))
	# Thumb: bend the last two joints a little, then swing the whole thumb so its tip lies over
	# the middle phalanges of the curled index and middle fingers.
	for j in [1, 2]:
		var bone := "thumb_0%d_%s" % [j + 1, side]
		var nxt := "thumb_03_" + side if j == 1 else "thumb_04_leaf_" + side
		var dir := (_gpose(nxt).origin - _gpose(bone).origin).normalized()
		_rotate_global(bone, Quaternion(dir.cross(palm).normalized(), deg_to_rad(20.0 * amount)))
	var cover := Vector3.ZERO
	for f in ["index", "middle"]:
		cover += (_gpose("%s_02_%s" % [f, side]).origin + _gpose("%s_03_%s" % [f, side]).origin) * 0.25
	cover += palm * 0.018
	var base := _gpose("thumb_01_" + side).origin
	var tip := _gpose("thumb_04_leaf_" + side).origin
	_rotate_global("thumb_01_" + side, Quaternion.IDENTITY.slerp(Quaternion((tip - base).normalized(), (cover - base).normalized()), amount))


## Applies one pose. Keys (all optional except the four limb targets):
## hips (offset from rest), hip_yaw, chest_yaw, lean, hand_l/r, elbow_l/r (pole points),
## fist_l/r, finger_l/r and palm_l/r (directions), foot_l/r (ankle points), foot_yaw_l/r, heel_l/r (deg),
## knee_l/r (pole points), free_l/r (0 planted foot, 1 foot follows the shin), tilt (deg).
func apply(p: Dictionary) -> void:
	sk.reset_bone_poses()
	# hips is in character space; the pelvis position lives in the root bone's frame (Z up, Y back).
	var root_basis := _gpose_i(sk.get_bone_parent(_b.pelvis)).basis
	sk.set_bone_pose_position(_b.pelvis, _pelvis_rest + root_basis.inverse() * p.get("hips", Vector3.ZERO))
	var hip_yaw: float = p.get("hip_yaw", 0.0)
	_rotate_global("pelvis", Quaternion(Vector3.UP, deg_to_rad(hip_yaw)))
	var chest_yaw: float = p.get("chest_yaw", 0.0)
	var lean: float = p.get("lean", 0.0)
	var tilt: float = p.get("tilt", 0.0) # positive tips the upper body toward the character's right
	var bend := Quaternion(Vector3.RIGHT, deg_to_rad(lean / 3.0)) * Quaternion(FRONT, deg_to_rad(tilt / 3.0))
	for s in ["spine_01", "spine_02", "spine_03"]:
		_rotate_global(s, Quaternion(Vector3.UP, deg_to_rad(chest_yaw / 3.0)) * bend)
	# Eyes stay on the aim line: the neck and head undo most of the body's turn, lean and tilt.
	var undo := Quaternion(Vector3.UP, deg_to_rad(-(hip_yaw + chest_yaw) * 0.5)) * (Quaternion(Vector3.RIGHT, deg_to_rad(lean * 0.5)) * Quaternion(FRONT, deg_to_rad(tilt * 0.5))).inverse()
	_rotate_global("neck_01", undo)
	_rotate_global("Head", undo)
	for s in ["l", "r"]:
		var ankle: Vector3 = p["foot_" + s]
		var yaw := Quaternion(Vector3.UP, deg_to_rad(p.get("foot_yaw_" + s, 0.0)))
		var fwd := yaw * FRONT
		# free 0: foot flat on the ground (yaw, heel lift) and the knee over the toes;
		# free 1: foot keeps its rest angle to the shin and the knee follows knee_l/r (kicks).
		var free: float = p.get("free_" + s, 0.0)
		var out := Vector3(1 if s == "l" else -1, 0, 0) # knees track slightly outward, as in a martial stance
		var auto := ankle + fwd * 0.6 + Vector3.UP * 0.45 + out * 0.2
		_two_bone("thigh_" + s, "calf_" + s, ankle, auto.lerp(p.get("knee_" + s, auto), free))
		var heel := Quaternion(fwd.cross(Vector3.UP).normalized(), deg_to_rad(-p.get("heel_" + s, 0.0)))
		var shin := _gpose("foot_" + s).basis
		_set_global_basis("foot_" + s, (Basis(heel * yaw) * _grest("foot_" + s).basis).orthonormalized().slerp(shin.orthonormalized(), free))
		var toe := _gpose("ball_" + s).basis
		_set_global_basis("ball_" + s, (Basis(yaw) * _grest("ball_" + s).basis).orthonormalized().slerp(toe.orthonormalized(), free))
		var hand: String = "hand_" + s
		_two_bone("upperarm_" + s, "lowerarm_" + s, p[hand], p.get("elbow_" + s, p[hand] + Vector3(0, -0.5, -0.3)))
		_hand_dir(hand, p.get("finger_" + s, FRONT), p.get("palm_" + s, Vector3.DOWN))
		_curl(s, p.get("fist_" + s, 0.15))


## Bone names this rig writes, for baking.
func baked_bones() -> PackedStringArray:
	var out := PackedStringArray(["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head"])
	for s in ["l", "r"]:
		out.append_array(["thigh_" + s, "calf_" + s, "foot_" + s, "ball_" + s, "upperarm_" + s, "lowerarm_" + s, "hand_" + s])
		for f in ["index", "middle", "ring", "pinky", "thumb"]:
			for j in 3:
				out.append("%s_0%d_%s" % [f, j + 1, s])
	return out
