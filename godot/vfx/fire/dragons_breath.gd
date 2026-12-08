extends Node
## Rewired for the game: emits into the shared flame system (var flame, flame.gd) instead of
## extending its own copy; the driver calls advance(dt) once per game tick and steps the flame.
## FH01 Dragon's Breath, presentation only, on the approved Fire 14/15 flame (fire_flame.gd).
## One palm source feeds a continuous torrent: a bright fast core inside broad golden-orange billows that roll and
## lick as they slow, filling the 50° arc out to its 220 px edge. It grows quickly to a stable size on commit,
## stays joined to the palm, sweeps with steering (flame already thrown keeps its heading), and on channel end
## new combustion stops at once while the body burns out naturally.
## Set flame first, then channel_start, aim(palm, dir) every frame, commit, channel_end.

@export var reach := 7.3          ## metres: the hit arc's far edge (220 px at about 30 px per metre)
@export var half_angle := 25.0    ## degrees: half of the 50° arc
@export var grow_time := 0.3      ## seconds from commit to full size, then no further growth
@export var core_rate := 260.0    ## puffs per second
@export var body_rate := 420.0
@export var intensity := 1.0      ## scales every emission rate

enum { OFF, GATHER, LIVE }
var _state := OFF
var _palm := Vector3.ZERO
var _dir := Vector3.RIGHT
var _live := 0.0
var _acc := {"core": 0.0, "body": 0.0, "muzzle": 0.0, "gather": 0.0}


## Heavy windup starts: heat gathers in the palm.
func channel_start(palm: Vector3, dir: Vector3) -> void:
	_state = GATHER
	aim(palm, dir)


## Every frame while channelling: the palm position and the authoritative aim (horizontal).
func aim(palm: Vector3, dir: Vector3) -> void:
	_palm = palm
	_dir = Vector3(dir.x, 0.0, dir.z).normalized()


## Authoritative commit (end of windup): the torrent expands.
func commit() -> void:
	_state = LIVE
	_live = 0.0
	flame.fire_light.light_energy += 2.5


## Channel end (release or cancel): new combustion stops now; the thrown flame burns out by itself.
func channel_end() -> void:
	_state = OFF


var flame: Node3D # the shared flame system
var rng := RandomNumberGenerator.new()


func advance(delta: float) -> void:
	if _state == GATHER:
		_each("gather", 70.0 * delta, func():
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 1), rng.randf_range(-1, 1)).normalized()
			flame.puff(_palm + d * 0.12, d * 0.8 + _dir * 0.5, 4.0, 0.1, 0.3, 1.0, rng.randf_range(0.15, 0.25), 1.0, 0.9, 0.05, 0.5))
	elif _state == LIVE:
		_live += delta
		var k := 1.0 - pow(1.0 - clampf(_live / grow_time, 0.0, 1.0), 2.0)
		var side := _dir.cross(Vector3.UP)
		_each("muzzle", 150.0 * delta, func():
			flame.puff(_palm + _dir * 0.05, _dir * rng.randf_range(5.0, 9.0), 5.0, 0.25, 0.75, 1.4, rng.randf_range(0.14, 0.2), 1.0, 1.0, 0.02, 0.0))
		_each("core", core_rate * intensity * delta, func():
			var a := deg_to_rad(rng.randf_range(-0.4, 0.4) * half_angle)
			var d := (_dir.rotated(Vector3.UP, a) + Vector3(0, rng.randf_range(-0.1, 0.02), 0)).normalized()
			var sp := rng.randf_range(17.0, 22.0) * lerpf(0.35, 1.0, k)
			flame.puff(_palm + _dir * 0.05, d * sp, 3.2, 0.3, rng.randf_range(0.9, 1.3), 1.6, rng.randf_range(0.45, 0.6), 1.0, 0.9, 0.06, 1.0))
		_each("body", body_rate * intensity * delta, func():
			var a := deg_to_rad(rng.randf_range(-1.0, 1.0) * half_angle)
			var d := (_dir.rotated(Vector3.UP, a) + Vector3(0, rng.randf_range(-0.16, 0.04), 0)).normalized()
			var sp := rng.randf_range(15.0, 21.0) * lerpf(0.35, 1.0, k) * reach / 7.3
			var p := _palm + _dir * 0.3 + side * rng.randf_range(-0.12, 0.12)
			flame.puff(p, d * sp, 2.7, 0.4, rng.randf_range(2.0, 3.0), 1.2, rng.randf_range(0.62, 0.82), rng.randf_range(0.55, 0.85), 0.85, 0.1, 1.7))


func _each(key: String, amount: float, spawn: Callable) -> void:
	_acc[key] += amount
	while _acc[key] >= 1.0:
		_acc[key] -= 1.0
		spawn.call()
