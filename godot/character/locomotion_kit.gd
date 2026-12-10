extends RefCounted
## The basic run cycle (M6.4a hardening): an element-neutral jog baked as the "run" loop from one
## function of time, in the air kit's relaxed stance. Two strides per cycle, arms swinging against
## the legs, hips bouncing on each contact. Played by AnimLogic while the player moves with no action,
## its clock scaled by the move speed (AnimLogic.RUN_SPEED is the speed it is authored for).

const A := preload("res://character/air/pose_anim.gd")
const AIR := preload("res://character/air/air_kit.gd")
const PoseRig := preload("res://character/pose_rig.gd")

const CYCLE_TICKS := 40 # one left and one right stride
const STRIDE := 0.3 # metres a foot reaches ahead of and behind the hips
const LIFT := 0.16 # metres a swinging foot clears the ground


## The pose `sec` into the cycle.
static func run_at(sec: float) -> Dictionary:
	var p: Dictionary = A.DEFAULTS.duplicate()
	p.merge(AIR.GUARD, true)
	var ph := sec / (CYCLE_TICKS * A.TICK) * TAU
	var c := cos(ph)
	var s := sin(ph)
	# A foot swings forward (lifted) while its z grows, and pushes back planted.
	p.foot_l = Vector3(0.11, A.GROUND + LIFT * maxf(0.0, -s), STRIDE * c)
	p.foot_r = Vector3(-0.11, A.GROUND + LIFT * maxf(0.0, s), -STRIDE * c)
	p.foot_yaw_l = 0.0
	p.foot_yaw_r = 0.0
	p.heel_r = 0.0
	p.hips = Vector3(0.0, -0.09 + 0.025 * cos(2.0 * ph), 0.05)
	p.hip_yaw = 10.0 * c
	p.chest_yaw = -8.0 * c
	p.lean = 9.0
	# Arms against the legs: the left hand back while the left foot is ahead.
	p.hand_l = Vector3(0.17, 1.1 + 0.05 * c, 0.24 - 0.14 * c)
	p.hand_r = Vector3(-0.17, 1.1 - 0.05 * c, 0.24 + 0.14 * c)
	p.elbow_l = Vector3(0.34, 0.95, -0.1 - 0.06 * c)
	p.elbow_r = Vector3(-0.34, 0.95, -0.1 + 0.06 * c)
	p.fist_l = 0.5
	p.fist_r = 0.5
	return p


static func build(skeleton: Skeleton3D, track_root: String) -> AnimationLibrary:
	var rig = PoseRig.new(skeleton)
	var lib := AnimationLibrary.new()
	lib.add_animation("run", A._bake(rig, track_root, CYCLE_TICKS * A.TICK, run_at, true))
	skeleton.reset_bone_poses()
	return lib
