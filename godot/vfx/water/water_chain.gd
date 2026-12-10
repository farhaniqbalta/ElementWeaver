extends RefCounted
## Turns the player's current action into the Water 08 effect's chain clock (presentation
## only). Each strike runs the lab timeline from its CHAIN start, clocked by the strike's
## own action tick, so hitstop pauses it. While the next strike is still possible the
## clock holds at the next stage's start; when the chain stops (another action, none,
## death), `last` becomes the last stage that ran and the clock runs on in game ticks
## until the lab's own ending.

const CHAIN: Array[float] = [0.0, 14.0, 28.0]
const FINISH: Array[float] = [30.0, 46.0, 118.0]
const NAMES := ["water_strike_1", "water_strike_2", "water_strike_3"]
## Each stage's contact in the lab timeline (ticks after its CHAIN start): the lead-in is
## stretched onto the strike's windup from the pack, so the lab's contact lands on the core's.
const LAB_CONTACT: Array[float] = [4.0, 4.0, 6.0]
const TIMING := preload("res://vfx/action_timing.gd")

var _active := false
var _stage := 0 # 1..3 while a strike of this chain runs; 0 once the chain stopped
var _last := 3
var _first := 1
var _clock := 0.0
var _serial := -1 # the strike instance (the core's serial) running
var _aim := Vector2.RIGHT
var _stopped_at := 0.0 # game tick when the chain stopped
var _stopped_clock := 0.0


## action: the player's current action name ("" for none); t: tick within it; tick: game
## tick including the frame's fraction; aim: the action's aim; serial: the core's instance id.
func step(action: String, t: int, tick: float, aim: Vector2, serial: int) -> Dictionary:
	var n := NAMES.find(action) + 1
	var started := false
	var frac := tick - floorf(tick)
	if n > 0:
		var fresh := not _active or _stage == 0 or n < _stage or (n == _stage and serial != _serial)
		if fresh:
			_active = true
			started = true
			_first = n
			_last = 3
			_stage = n
			_aim = aim
			_clock = CHAIN[n - 1]
		elif n > _stage:
			_stage = n
			_aim = aim
		if aim != Vector2.ZERO:
			_aim = aim # the core re-aims only during windup, so this follows the hit shapes
		var target := CHAIN[n - 1] + lab_time(n, t + frac)
		if n < 3:
			target = minf(target, CHAIN[n]) # wait at the next stage's start
		_clock = maxf(_clock, target) # never back, even through hitstop's repeated tick
		_serial = serial
	elif _active:
		if _stage > 0:
			_last = _stage
			_stage = 0
			_stopped_at = tick
			_stopped_clock = _clock
		_clock = _stopped_clock + (tick - _stopped_at)
		if _clock >= FINISH[_last - 1]:
			_active = false
	return {"active": _active, "clock": _clock, "last": _last, "first": _first, "aim": _aim, "started": started}


## Lab ticks into stage n at the strike's action tick `at`: the lead-in scaled onto the pack's
## windup, then the lab's own pace.
static func lab_time(n: int, at: float) -> float:
	var w := float(TIMING.windup(NAMES[n - 1]))
	var c := LAB_CONTACT[n - 1]
	return at * c / w if w > 0.0 and at < w else c + at - w
