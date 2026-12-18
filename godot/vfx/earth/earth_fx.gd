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
const SHOTS := preload("res://vfx/ranged/earth_shots.gd")
const PX := 64.0
const LAB := 40.0 # px per unit of the lab's Earth 07-16 effects
const STRIDE := 14 # phenomena record, snapshot-v9.md
const BASTION_LEAD := 10.0 # the lab fractures 10 ticks before the rise, when the field appears
const FAULT_LEAD := 6.0 # the lab's fracture front starts at 6
const CATACLYSM_TAIL := 60.0 # its last spikes finish this long after the field
const MONUMENT_TAIL := 120.0 # the collapse and trail fade after the wall ends
const LEAP_TAIL := 60.0 # the landing ring settles
const TIMING := preload("res://vfx/action_timing.gd") # windups and active ends from the pack
const LEAP_RADIUS := 70.0
# Basic combo: lab effect and key beats [lab tick, game moment]: "w" the strike's windup (its
# contact), "e" its active end, both read from the pack when the strike starts.
const STRIKES := {
	"earth_strike_1": [1, preload("res://vfx/earth/stone_fist.gd"), [[32, "e"]]],
	"earth_strike_2": [2, preload("res://vfx/earth/mountain_sweep.gd"), [[10, "w"], [56, "e"]]],
	"earth_strike_3": [3, preload("res://vfx/earth/tectonic_overturn.gd"), [[12, "w"], [42, "e"]]],
}


## The leap lands (its hit's first tick) at the dodge's windup, where its lunge ends.
static func leap_land() -> int:
	return TIMING.windup("earth_dodge")

## key -> {node, kind, def, lab (lab tick), ended (tick or -1), last (tick)}
var effects := {}
# The player's current action instance: the core's serial (contract v9) names it.
var _act := {"start": 0.0, "serial": -1}
var _heavy_serial := -1 # the heavy instance whose monument was raised
var _now := -1 # the player's current instance, for dissipating()
var _leap_key := "" # the current dodge's leap, until it lands
var shots: Node3D = SHOTS.new() # the ranged combo (Earth 21)
var lab_root := Node3D.new() # lab-unit space for Monument and Leap: 1 unit = 40 px


func _ready() -> void:
	lab_root.scale = Vector3.ONE * (LAB / PX)
	add_child(lab_root)
	add_child(shots)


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
	_now = player.serial
	var seen := {}
	if player.serial >= 0 and player.serial != _act.serial:
		_act = {"start": floorf(tick) - player.t, "serial": player.serial}
	var spawned: Dictionary = player.spawned
	shots.update(fields, names, player, tick)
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
				# Only the player's E05 rupture (spawned by its action); Cataclysm's seams are
				# the same phenomenon, emitted by a field.
				if e.is_empty() and spawned.get(key, {}).get("mine", false):
					e = _add(key, _fault(pos, Vector2.from_angle(angle), fields[o + 8] * 2.0), "fault", def)
				if not e.is_empty():
					seen[key] = true
					e.lab = age + frac + FAULT_LEAD
			"cataclysm":
				if e.is_empty():
					e = _add(key, _place(CATACLYSM.new(), pos, _turn(Vector2.from_angle(angle)), false), "cataclysm", def)
				seen[key] = true
				e.node.sample(age + frac)
			"monument", "monument_wall":
				# The core settles by ending the monument and spawning the wall it names as its
				# parent: the wall takes over that monument's stone.
				var parent: Vector2i = spawned.get(key, {}).get("parent", Vector2i(-1, -1))
				if e.is_empty() and name == "monument_wall" and effects.get(parent, {}).get("kind") == "monument":
					e = effects[parent]
					effects.erase(parent)
					effects[key] = e
				if e.is_empty():
					if name == "monument" and effects.has("heavy") and spawned.get(key, {}).get("mine", false): # the heavy's raised monument becomes this one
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
	for key in effects.keys():
		var e: Dictionary = effects[key]
		if e.kind == "strike":
			# Its own action's tick while that action runs (held by hitstop), then game time.
			if e.serial == player.serial:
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
		if player.serial != _heavy_serial and player.t <= TIMING.windup("earth_strike_heavy"):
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
	e.beats = [[0, 0]]
	for b in spec[2]:
		e.beats.append([b[0], TIMING.windup(player.action) if b[1] == "w" else TIMING.active_end(player.action)])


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
		if player.t >= leap_land():
			return
		var leap: Node3D = LEAP.new()
		lab_root.add_child(leap)
		leap.leap_start(player.pos / LAB, player.aim)
		effects[key] = {"node": leap, "kind": "leap", "def": -1, "lab": 0.0, "ended": -1.0, "last": tick}
		_leap_key = key
	var e: Dictionary = effects[key]
	if e.ended >= 0.0:
		return
	if player.t < leap_land():
		e.node.rider(player.pos / LAB, (player.t + 1.0) / leap_land())
	else:
		e.node.land(player.pos / LAB, LEAP_RADIUS / LAB)
		e.ended = tick


func reset() -> void:
	shots.reset()
	for key in effects.keys():
		_drop(key)
	_act = {"start": 0.0, "serial": -1}
	_heavy_serial = -1
	_leap_key = ""


func count() -> int:
	return effects.size() + shots.count()


## Effects playing out after their field or action ended (diagnostics).
func dissipating() -> int:
	var n: int = shots.dissipating()
	for e in effects.values():
		n += 1 if e.ended >= 0.0 or (e.kind == "strike" and e.serial != _now) else 0
	return n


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

