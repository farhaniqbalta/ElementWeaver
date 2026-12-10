extends RefCounted
## Chooses the player's clip and clip time from the snapshot (M6.4a). Pure logic, no nodes.
## Time is the core's own action tick / 60: the tick holds during hit-stop, so the pose does too.
## state: {action: String ("" none), phase: 0-3, t: action_tick, speed: px/s, dir: forward|back|left|right
## (dodges), serial: action instance, element: String (the dodge shared by fire and neutral is "dodge")}.

const TICK := 1.0 / 60.0
const GUARD := "guard"
const LOCOMOTION_CLIP := "run"
const LOCOMOTION_SPEED_MIN := 25.0 # px/s

## action name -> clip (single clip played from the action's first tick).
const SINGLE := {
	"fire_strike_1": "f01_flame_fist", "fire_strike_2": "f02_flame_sweep", "fire_strike_3": "f03_twin_inferno",
	"fire_patch": "f04_flame_rampart", "fire_vent": "f05_vent", "ult_fire": "f06_solar_inferno",
	"water_strike_1": "w01_rising_current", "water_strike_2": "w02_ebbing_current", "water_strike_3": "w03_breaking_tide",
	"water_surge": "w04_rising_spring", "water_draw": "w05_draw", "ult_water": "w06_torrential_dominion",
	"earth_strike_1": "e01_stone_fist", "earth_strike_2": "e02_mountain_sweep", "earth_strike_3": "e03_tectonic_overturn",
	"earth_shock": "e04_stone_bastion", "earth_fault": "e05_fault", "ult_earth": "e06_cataclysm",
	"earth_strike_heavy": "eh01_monument_drive",
	"air_strike_1": "a01_wind_sweep", "air_strike_2": "a02_air_dome", "air_strike_3": "a03_spiral_gale",
	"air_crosswind": "a04_wandering_cyclone", "air_carry": "a05_carry", "ult_air": "a06_tempest",
}
## Dodges play one clip per direction relative to the facing: prefix + "_" + dir.
const DODGES := {"dodge": "fd01", "water_dodge": "wd01", "earth_dodge": "ed01"}
## Held actions: [in, loop, out, in ticks, loop ticks]; the loop plays while active, the out clip from recovery.
const CHANNELS := {
	"fire_strike_heavy": ["fh01_in", "fh01_loop", "fh01_out", 24, 60],
	"water_strike_heavy": ["wh01_in", "wh01_loop", "wh01_out", 24, 60],
	"air_strike_heavy": ["ah01_in", "ah01_loop", "ah01_out", 26, 60],
	"air_dodge": ["ad01_mount", "ad01_ride", "ad01_dismount", 10, 40],
}
## Strike 1 straight after strike 3 starts from the chain's end pose where a kit made one.
const AFTER_END := {"earth_strike_1": ["earth_strike_3", "e01_from_e03"], "air_strike_1": ["air_strike_3", "a01_from_a03"]}

var _serial := -1
var _recovery_from := 0
var _last_action := ""
var _last_ended := ""


## Which of a dodge's four clips: the lunge's direction against the facing (character-left is
## (sin f, -cos f) on the ground plane).
static func dodge_dir(vel: Vector2, facing: float) -> String:
	if vel.length_squared() < 1.0:
		return "forward"
	var fwd := Vector2.from_angle(facing)
	var c := vel.normalized().dot(fwd)
	if c >= 0.7071:
		return "forward"
	if c <= -0.7071:
		return "back"
	return "left" if vel.dot(Vector2(sin(facing), -cos(facing))) > 0.0 else "right"


func pick(s: Dictionary) -> Dictionary:
	var action: String = s.action
	if action == "":
		if _last_action != "":
			_last_ended = _last_action
			_last_action = ""
		_serial = -1
		var moving: bool = s.speed >= LOCOMOTION_SPEED_MIN
		return {"clip": LOCOMOTION_CLIP if moving else GUARD, "seconds": 0.0}
	if s.serial != _serial:
		_serial = s.serial
		_recovery_from = 0
		if action != _last_action:
			_last_ended = _last_action if _last_action != "" else _last_ended
		_last_action = action
	var t: int = s.t
	if CHANNELS.has(action):
		var c: Array = CHANNELS[action]
		if s.phase == 3:
			if _recovery_from == 0:
				_recovery_from = maxi(t, 1)
			return {"clip": c[2], "seconds": (t - _recovery_from) * TICK}
		if t < c[3]:
			return {"clip": c[0], "seconds": t * TICK}
		return {"clip": c[1], "seconds": fposmod((t - c[3]) * TICK, c[4] * TICK)}
	if DODGES.has(action):
		return {"clip": "%s_%s" % [DODGES[action], s.dir if s.dir != "" else "forward"], "seconds": t * TICK}
	if AFTER_END.has(action) and _last_ended == AFTER_END[action][0]:
		return {"clip": AFTER_END[action][1], "seconds": t * TICK}
	return {"clip": SINGLE.get(action, GUARD), "seconds": t * TICK if SINGLE.has(action) else 0.0}
