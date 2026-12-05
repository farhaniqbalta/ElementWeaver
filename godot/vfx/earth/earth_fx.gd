extends Node3D
## Earth lab effects driven by the live game (design 2026-12-05-earth-vfx): E04 Stone Bastion,
## E05 Fault, E06 Cataclysm and EH01 Monument Drive from the phenomena records; the basic
## combo (E01-E03) and ED01 Seismic Leap from the player's action record. The effects
## never run their own clock: each is advanced to an age taken from the game tick, so pause
## holds them. Presentation only; game (x, y) px -> 3D (x / 64, 0, y / 64).

const BASTION := preload("res://vfx/earth/stone_bastion.gd")
const FAULT := preload("res://vfx/earth/fault.gd")
const CATACLYSM := preload("res://vfx/earth/cataclysm.gd")
const MONUMENT := preload("res://vfx/earth/monument_drive.gd")
const LEAP := preload("res://vfx/earth/seismic_leap.gd")
const PX := 64.0
const LAB := 40.0 # px per unit of the lab's Earth 07-16 effects
const STRIDE := 14 # phenomena record, snapshot-v8.md
const BASTION_LEAD := 10.0 # the lab fractures 10 ticks before the rise, when the field appears
const FAULT_LEAD := 6.0 # the lab's fracture front starts at 6
const FAULT_AT := 160.0 # the E05 rupture's centre along the aim: offset 20 + half of 280 (manipulate.rs)
const FAULT_NEAR := 20.0
const CATACLYSM_TAIL := 60.0 # its last spikes finish this long after the field
const MONUMENT_TAIL := 120.0 # the collapse and trail fade after the wall ends
const LEAP_TAIL := 60.0 # the landing ring settles
const LEAP_LAND := 9 # earth_dodge: lunge ticks 0-8, the landing hit's first tick
const LEAP_RADIUS := 70.0
# Basic combo: lab effect and key beats [lab tick, game tick] (pack: hits end at 13, 14, 14).
const STRIKES := {
	"earth_strike_1": [1, preload("res://vfx/earth/stone_fist.gd"), [[0, 0], [32, 13]]],
	"earth_strike_2": [2, preload("res://vfx/earth/mountain_sweep.gd"), [[0, 0], [10, 9], [56, 14]]],
	"earth_strike_3": [3, preload("res://vfx/earth/tectonic_overturn.gd"), [[0, 0], [12, 9], [42, 14]]],
}

## key -> {node, kind, def, lab (lab tick), ended (tick or -1), last (tick)}
var effects := {}
var _rejected := {} # fault_line ids that are not the player's E05 (Cataclysm's seams)
# The player's current action instance. Hitstop freezes the action's own tick while the
# game's runs on, so a new instance is a new action or a tick that went back.
var _act := {"action": "", "t": -1, "start": 0.0, "serial": 0}
var _heavy_serial := -1 # the heavy instance whose monument was raised
var _fault_serial := -1 # the earth_fault instance whose rupture is drawn
var _leap_key := "" # the current dodge's leap, until it lands
var lab_root := Node3D.new() # lab-unit space for Monument and Leap: 1 unit = 40 px


func _ready() -> void:
	lab_root.scale = Vector3.ONE * (LAB / PX)
	add_child(lab_root)


## Lab tick for a game tick through key beats [[lab, game], ...] (ascending): linear between
## beats, 1:1 before the first and after the last.
static func lab_tick(game_t: float, beats: Array) -> float:
	if game_t <= beats[0][1]:
		return beats[0][0] + game_t - beats[0][1]
	for i in range(1, beats.size()):
		if game_t <= beats[i][1]:
			var k: float = (game_t - beats[i - 1][1]) / float(beats[i][1] - beats[i - 1][1])
			return lerpf(beats[i - 1][0], beats[i][0], k)
	return beats[-1][0] + game_t - beats[-1][1]


## fields: the phenomena buffer; player: {action, t, pos, prev, aim}; tick: sim tick + fraction.
func update(fields: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float) -> void:
	var frac := tick - floorf(tick)
	var seen := {}
	if player.action != _act.action or player.t < _act.t:
		_act = {"action": player.action, "t": player.t, "start": floorf(tick) - player.t, "serial": _act.serial + 1}
	_act.t = player.t
	_cast_heavy(player, tick)
	_strike(player, tick)
	_leap(player, tick)
	for r in fields.size() / STRIDE:
		var o := r * STRIDE
		var key := Vector2i(int(fields[o]), int(fields[o + 1]))
		var def := int(fields[o + 2])
		var name: String = names.get(def, "")
		var pos := Vector2(fields[o + 4], fields[o + 5])
		var age := fields[o + 10]
		var angle := fields[o + 12]
		var e: Dictionary = effects.get(key, {})
		if not e.is_empty() and e.def != def:
			_drop(key) # a transform keeps the id
			e = {}
		match name:
			"stone_bastion":
				if e.is_empty():
					var wall: Node3D = BASTION.new()
					wall.wall_z = 0.0
					e = _add(key, _place(wall, pos, -Vector2.from_angle(angle).angle(), true), "bastion", def)
				seen[key] = true
				e.lab = age + frac + BASTION_LEAD
			"fault_line":
				if e.is_empty() and not _rejected.has(key):
					var aim: Vector2 = player.aim.normalized()
					if player.action == "earth_fault" and _act.serial != _fault_serial and pos.distance_to(player.pos + aim * FAULT_AT) < FAULT_NEAR:
						_fault_serial = _act.serial
						e = _add(key, _fault(pos, aim, fields[o + 8] * 2.0), "fault", def)
					else:
						_rejected[key] = true # Cataclysm's seams
				if not e.is_empty():
					seen[key] = true
					e.lab = age + frac + FAULT_LEAD
			"cataclysm":
				if e.is_empty():
					e = _add(key, _place(CATACLYSM.new(), pos, _turn(Vector2.from_angle(angle)), false), "cataclysm", def)
				seen[key] = true
				e.node.sample(age + frac)
			"monument", "monument_wall":
				# The core settles by ending the monument and spawning the wall in its slot (the
				# next generation): the wall takes over the stone from that key.
				var settled_from := Vector2i(key.x, key.y - 1)
				if e.is_empty() and name == "monument_wall" and effects.get(settled_from, {}).get("kind") == "monument":
					e = effects[settled_from]
					effects.erase(settled_from)
					effects[key] = e
				if e.is_empty():
					if name == "monument" and effects.has("heavy"): # the heavy's raised monument becomes this one
						e = effects["heavy"]
						effects.erase("heavy")
						effects[key] = e
					else:
						var drive: Node3D = MONUMENT.new()
						lab_root.add_child(drive)
						drive.cast(pos / LAB, Vector2.from_angle(angle - PI / 2.0)) # the field turns 90 from the aim
						e = {"node": drive, "kind": "monument", "def": def, "lab": 0.0, "ended": -1.0, "last": tick}
						effects[key] = e
					e.def = def
				seen[key] = true
				if name == "monument":
					e.node.travel(pos / LAB)
				elif e.node._state != e.node.WALL:
					e.node.settled(pos / LAB)
	for key in _rejected.keys():
		if not _still_live(fields, key):
			_rejected.erase(key)
	for key in effects.keys():
		var e: Dictionary = effects[key]
		if e.kind == "strike":
			# Its own action's tick while that action runs (held by hitstop), then game time.
			if e.serial == _act.serial:
				e.game_t = maxf(e.game_t, player.t + frac)
			else:
				e.game_t += tick - e.last
			e.last = tick
			var lab := lab_tick(e.game_t, e.beats)
			if lab > e.node.END:
				_drop(key)
			else:
				_to(e.node, lab)
			continue
		if e.kind == "leap":
			e.node.advance(maxf(tick - e.last, 0.0))
			e.last = tick
			if e.ended >= 0.0 and tick - e.ended > LEAP_TAIL:
				_drop(key)
			continue
		var live: bool = seen.has(key) or (key is String and key == "heavy")
		if not live and e.ended < 0.0:
			e.ended = tick
			if e.kind == "bastion" or e.kind == "fault":
				e.lab = maxf(e.lab, e.node.EXPIRE_AT) # an early end jumps to the collapse
			elif e.kind == "monument":
				if e.node._state != e.node.WALL: # ended in flight: it locks where it is, then fails
					e.node.settled(Vector2(e.node._pos.x, e.node._pos.z))
				e.node.expired()
		if e.kind == "bastion" or e.kind == "fault":
			var lab: float = e.lab if live else e.lab + tick - e.ended
			if lab > e.node.END:
				_drop(key)
				continue
			_to(e.node, lab)
		elif e.kind == "cataclysm" and not live and tick - e.ended > CATACLYSM_TAIL:
			_drop(key)
		elif e.kind == "monument":
			e.node.advance(maxf(tick - e.last, 0.0))
			e.last = tick
			if not live and tick - e.ended > MONUMENT_TAIL:
				_drop(key)


## The heavy raises its monument on the cast, 60 px ahead, before the field exists;
## an interrupted windup drops it.
func _cast_heavy(player: Dictionary, tick: float) -> void:
	if player.action == "earth_strike_heavy":
		if _act.serial != _heavy_serial and player.t <= 12:
			_heavy_serial = _act.serial
			_drop("heavy")
			var drive: Node3D = MONUMENT.new()
			lab_root.add_child(drive)
			var aim: Vector2 = player.aim.normalized()
			drive.cast((player.pos + aim * 60.0) / LAB, aim)
			effects["heavy"] = {"node": drive, "kind": "monument", "def": -1, "lab": 0.0, "ended": -1.0, "last": tick}
	elif effects.has("heavy"):
		_drop("heavy")


## A combo strike's effect from its action's first tick, at the player along the aim; it
## plays out even when the next strike replaces the action.
func _strike(player: Dictionary, tick: float) -> void:
	if not STRIKES.has(player.action):
		return
	var spec: Array = STRIKES[player.action]
	var key := "strike:%d:%d" % [spec[0], _act.start]
	if effects.has(key):
		return
	var fx: Node3D = spec[1].new()
	var aim: Vector2 = player.aim.normalized()
	match spec[0]:
		1:
			fx.endpoint = Vector3(0, fx.endpoint.y, -220.0 / LAB) # the hit's 40 -> 220 px travel
		2:
			var half := 130.0 * sin(PI / 4.0) / LAB # across the 90 degree sweep at the arc's middle
			fx.start_x = -half
			fx.end_x = half
			fx.lane_z = -130.0 / LAB
		3:
			fx.first_z = -50.0 / LAB # the arc's inner edge
	var e := _add(key, _place(fx, player.pos, _turn(aim), true), "strike", -1)
	e.serial = _act.serial
	e.game_t = player.t
	e.last = tick
	e.beats = spec[2]


## Seismic Leap: the planted foot and pillar on the dodge's first tick, the shadow while it
## lunges, the landing ring on the hit's first tick.
func _leap(player: Dictionary, tick: float) -> void:
	if player.action != "earth_dodge":
		if _leap_key != "" and effects.has(_leap_key) and effects[_leap_key].ended < 0.0:
			effects[_leap_key].ended = tick # cancelled before landing
		_leap_key = ""
		return
	var key := "leap:%d" % _act.start
	if not effects.has(key):
		if player.t >= LEAP_LAND:
			return
		var leap: Node3D = LEAP.new()
		lab_root.add_child(leap)
		leap.leap_start(player.pos / LAB, player.aim)
		effects[key] = {"node": leap, "kind": "leap", "def": -1, "lab": 0.0, "ended": -1.0, "last": tick}
		_leap_key = key
	var e: Dictionary = effects[key]
	if e.ended >= 0.0:
		return
	if player.t < LEAP_LAND:
		e.node.rider(player.pos / LAB, (player.t + 1.0) / LEAP_LAND)
	else:
		e.node.land(player.pos / LAB, LEAP_RADIUS / LAB)
		e.ended = tick


func reset() -> void:
	for key in effects.keys():
		_drop(key)
	_rejected.clear()
	_act = {"action": "", "t": -1, "start": 0.0, "serial": 0}
	_heavy_serial = -1
	_fault_serial = -1
	_leap_key = ""


func count() -> int:
	return effects.size()


func effect_for(key) -> Node3D:
	return effects[key].node if effects.has(key) else null


## Rotation that turns local -Z onto game direction d.
static func _turn(d: Vector2) -> float:
	return atan2(-d.x, -d.y)


## A lab effect at a game point, turned (rotation.y), scaled to lab units when `lab`.
func _place(node: Node3D, pos: Vector2, turn: float, lab: bool) -> Node3D:
	node.position = Vector3(pos.x / PX, 0.0, pos.y / PX)
	node.rotation.y = turn
	if lab:
		node.scale = Vector3.ONE * (LAB / PX)
	return node


## The Fault strip centred on the rupture, running outward along d, stretched to its length.
func _fault(pos: Vector2, d: Vector2, length: float) -> Node3D:
	var fault: Node3D = FAULT.new()
	fault.start_z = FAULT.N * FAULT.SEG / 2.0
	_place(fault, pos, _turn(d), true)
	fault.scale.z *= length / (FAULT.N * FAULT.SEG * LAB)
	return fault


func _add(key, node: Node3D, kind: String, def: int) -> Dictionary:
	add_child(node)
	node.set_process(false) # advanced by the game clock (_to)
	var e := {"node": node, "kind": kind, "def": def, "lab": 0.0, "ended": -1.0, "last": 0.0, "serial": -1, "game_t": 0.0, "beats": []}
	effects[key] = e
	return e


## Advances a lab effect (Earth 07-12: _age in seconds, _process(delta)) to a lab tick.
static func _to(node: Node3D, lab: float) -> void:
	var d: float = lab / 60.0 - node._age
	if d > 0.0:
		node._process(d)


func _drop(key) -> void:
	if effects.has(key):
		effects[key].node.queue_free()
		effects.erase(key)


static func _still_live(fields: PackedFloat32Array, key: Vector2i) -> bool:
	for r in fields.size() / STRIDE:
		if int(fields[r * STRIDE]) == key.x and int(fields[r * STRIDE + 1]) == key.y:
			return true
	return false
