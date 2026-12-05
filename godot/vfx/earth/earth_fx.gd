extends Node3D
## Earth lab effects driven by the live game (design 2026-12-05-earth-vfx): E04 Stone Bastion,
## E05 Fault, E06 Cataclysm and EH01 Monument Drive from the phenomena records. The effects
## never run their own clock: each is advanced to an age taken from the game tick, so pause
## holds them. Presentation only; game (x, y) px -> 3D (x / 64, 0, y / 64).

const BASTION := preload("res://vfx/earth/stone_bastion.gd")
const FAULT := preload("res://vfx/earth/fault.gd")
const CATACLYSM := preload("res://vfx/earth/cataclysm.gd")
const MONUMENT := preload("res://vfx/earth/monument_drive.gd")
const PX := 64.0
const LAB := 40.0 # px per unit of the lab's Earth 07-16 effects
const STRIDE := 14 # phenomena record, snapshot-v8.md
const BASTION_LEAD := 10.0 # the lab fractures 10 ticks before the rise, when the field appears
const FAULT_LEAD := 6.0 # the lab's fracture front starts at 6
const FAULT_CONE := 0.866 # an E05 rupture runs along the caster's aim (within 30 degrees)
const CATACLYSM_TAIL := 60.0 # its last spikes finish this long after the field
const MONUMENT_TAIL := 120.0 # the collapse and trail fade after the wall ends

## key -> {node, kind, def, lab (lab tick), ended (tick or -1), last (tick)}
var effects := {}
var _rejected := {} # fault_line ids that are not the player's E05 (Cataclysm's seams)
var _heavy_start := -1.0 # start tick of the heavy whose monument was raised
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
	_cast_heavy(player, tick)
	for r in fields.size() / STRIDE:
		var o := r * STRIDE
		var key := Vector2i(int(fields[o]), int(fields[o + 1]))
		var def := int(fields[o + 2])
		var name: String = names.get(def, "")
		var pos := Vector2(fields[o + 4], fields[o + 5])
		var age := fields[o + 10]
		var angle := fields[o + 12]
		var e: Dictionary = effects.get(key, {})
		if not e.is_empty() and e.def != def and not (e.kind == "monument" and name == "monument_wall"):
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
					var d := Vector2.from_angle(angle)
					if d.dot(pos - player.pos) < 0.0:
						d = -d
					if player.action == "earth_fault" and absf(d.dot(player.aim.normalized())) > FAULT_CONE:
						e = _add(key, _fault(pos, d, fields[o + 8] * 2.0), "fault", def)
					else:
						_rejected[key] = true
				if not e.is_empty():
					seen[key] = true
					e.lab = age + frac + FAULT_LEAD
			"cataclysm":
				if e.is_empty():
					e = _add(key, _place(CATACLYSM.new(), pos, _turn(Vector2.from_angle(angle)), false), "cataclysm", def)
				seen[key] = true
				e.node.sample(age + frac)
			"monument", "monument_wall":
				if e.is_empty():
					if effects.has("heavy"): # the heavy's raised monument becomes this one
						e = effects["heavy"]
						effects.erase("heavy")
						effects[key] = e
					else:
						var drive: Node3D = MONUMENT.new()
						lab_root.add_child(drive)
						drive.cast(pos / LAB, Vector2.from_angle(angle))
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
		var live: bool = seen.has(key) or key is String
		if not live and e.ended < 0.0:
			e.ended = tick
			if e.kind == "bastion" or e.kind == "fault":
				e.lab = maxf(e.lab, e.node.EXPIRE_AT) # an early end jumps to the collapse
			elif e.kind == "monument":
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
		var start: float = floorf(tick) - player.t
		if start != _heavy_start and player.t <= 12:
			_heavy_start = start
			_drop("heavy")
			var drive: Node3D = MONUMENT.new()
			lab_root.add_child(drive)
			var aim: Vector2 = player.aim.normalized()
			drive.cast((player.pos + aim * 60.0) / LAB, aim)
			effects["heavy"] = {"node": drive, "kind": "monument", "def": -1, "lab": 0.0, "ended": -1.0, "last": tick}
	elif effects.has("heavy"):
		_drop("heavy")


func reset() -> void:
	for key in effects.keys():
		_drop(key)
	_rejected.clear()
	_heavy_start = -1.0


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
	var e := {"node": node, "kind": kind, "def": def, "lab": 0.0, "ended": -1.0, "last": 0.0}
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
