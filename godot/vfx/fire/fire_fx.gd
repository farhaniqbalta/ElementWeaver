extends Node3D
## Fire VFX in the game: every Fire move feeds one shared flame system (flame.gd, the lab's
## Fire 14/15 flame) from the player's action record and the live field records, on game
## time: the flame and every emitter step once per game tick, so a pause holds the fire.
## Lives in water_view's 3D overlay (1 unit = 64 px); Fire sits under fire_root in metres
## (30 px each), a game point (x, y) px at (x/30, h, y/30).

const FLAME := preload("res://vfx/fire/flame.gd")
const COMBO := preload("res://vfx/fire/combo.gd")
const BREATH := preload("res://vfx/fire/dragons_breath.gd")
const JET := preload("res://vfx/fire/flame_jet.gd")
const ABILITIES := preload("res://vfx/fire/abilities.gd")
const STRIDE := 14 # phenomena record, snapshot-v8.md
const PX := 64.0
const PXM := 30.0 # px per metre of the lab's fire
const STRIKES := {"fire_strike_1": 1, "fire_strike_2": 2, "fire_strike_3": 3}
const COMMIT := 8 # fire_strike_heavy windup: the torrent commits
const BREATH_END := 16 # its Active ends (windup 8 + active 8): the core's channel stops
const JET_END := 8 # the dodge's lunge_ticks
const MAX_CATCH_UP := 10 # ticks stepped in one frame at most
const MARKS := {"heat_patch": [1.7, 1.0], "ember_patch": [2.27, 0.3]} # mark size (r 56 / 75 px) and flame rate (the wake's is low)
const HOT := ["heat_patch", "ember_patch", "flame_rampart"] # what fire_vent can vent
const VENT_RANGE := 300.0 # fire_vent select_range
const VENT_AT := [5, 6] # its active ticks: the core ends the source
const STANDALONE := 0.35 # the flashover's size with nothing to vent (radius 36 px)
const PATCH_WINDUP := 6
const ULT_WINDUP := 20

## key -> {kind, ...}: "combo:<n>:<start>" {move, serial, game_t, wave}, "breath"/"jet" {node},
## field Vector2i(index, gen) {kind mark/wall/front, def, ...}, "vent:<n>"/"wall~<n>" {kind, fx}
var effects := {}
var flame: Node3D
var abilities: RefCounted
var fire_root := Node3D.new()
# The player's current action instance (Earth/Air's rule: a new action or a tick that went back).
var _act := {"action": "", "t": -1, "start": 0.0, "serial": 0}
var _last := -1.0 # the last whole game tick stepped
var _claimed := {} # fire_wave records already followed by an F03 ball
var _hot := {} # last frame's hot fields: key -> {pos, e}
var _vented := -1 # the fire_vent instance (serial) that has played
var _n := 0 # serial for released walls and vents


func _ready() -> void:
	fire_root.scale = Vector3.ONE * (PXM / PX)
	add_child(fire_root)
	flame = FLAME.new()
	fire_root.add_child(flame)
	abilities = ABILITIES.new(flame)


func bind(camera: Camera3D) -> void:
	flame.bind(camera)


## fields: the phenomena buffer; player: {action, t, pos, prev, aim, aim_point}; tick: sim tick + fraction.
func update(fields: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float) -> void:
	var now := floorf(tick)
	var ticks := 1 if _last < 0.0 else clampi(int(now - _last), 0, MAX_CATCH_UP) # the first frame is a tick of its own
	_last = now
	var fresh: bool = player.action != _act.action or player.t < _act.t
	if fresh:
		_act = {"action": player.action, "t": player.t, "start": now - player.t, "serial": _act.serial + 1}
	_act.t = player.t
	var waves := {}
	var hot := {}
	var seen := {}
	for r in fields.size() / STRIDE:
		var o := r * STRIDE
		var key := Vector2i(int(fields[o]), int(fields[o + 1]))
		var name: String = names.get(int(fields[o + 2]), "")
		var pos := Vector2(fields[o + 4], fields[o + 5])
		if name == "fire_wave":
			waves[key] = pos
		var e := _field(key, int(fields[o + 2]), name, fields.slice(o, o + STRIDE))
		if not e.is_empty():
			seen[key] = true
			if name in HOT:
				hot[key] = {"pos": pos, "e": e}
	for key in effects.keys():
		if key is Vector2i and not seen.has(key):
			_field_end(key)
	_vent(player, hot)
	_hot = hot
	if fresh and STRIKES.has(player.action):
		var move = COMBO.new(STRIKES[player.action], _frame(player.pos, player.aim), flame, player.t - 1)
		effects["combo:%d:%d" % [move.n, _act.start]] = {"kind": "combo", "move": move, "serial": _act.serial, "game_t": player.t - 1, "wave": null}
	_channel("breath", "fire_strike_heavy", BREATH_END, player, fresh)
	_channel("jet", "dodge", JET_END, player, fresh)
	for i in ticks:
		for key in effects.keys():
			var e: Dictionary = effects[key]
			match e.kind:
				"combo":
					# Its own action's tick while that action runs (held by hitstop), then game time.
					var to: float = player.t if e.serial == _act.serial else e.game_t + 1.0
					if e.game_t < to:
						e.game_t += 1.0
						e.move.tick(e.game_t)
				"breath":
					e.node.aim(_m(player.pos + player.aim.normalized() * 12.0, 1.1), Vector3(player.aim.x, 0, player.aim.y))
					e.node.advance(1.0 / 60.0)
				"wall":
					if not abilities.wall_tick(e.fx, 1.0 / 60.0) and key is String: # a live field's wall ends with its field
						effects.erase(key)
				"vent":
					if not abilities.vent_tick(e.fx, 1.0 / 60.0):
						effects.erase(key)
				"front":
					abilities.front_tick(e.fx, 1.0 / 60.0)
				"jet":
					var travel: Vector2 = player.pos - player.prev
					var dir: Vector2 = travel if travel.length() > 0.01 else player.aim
					var side: Vector2 = dir.normalized().orthogonal() * 0.28 * PXM
					e.node.jets(_m(player.pos + side, 1.0), _m(player.pos - side, 1.0), Vector3(dir.x, 0, dir.y))
					e.node.advance(1.0 / 60.0)
		_windup(player)
		flame.simulate(1.0 / 60.0)
	flame.draw()
	for key in effects.keys():
		var e: Dictionary = effects[key]
		if e.kind != "combo":
			continue
		_follow_wave(e, waves)
		if e.move.done() and e.move.fused().is_empty():
			effects.erase(key)


## F03: the fused ball follows the fire_wave its strike spawned and blooms where the wave ends.
func _follow_wave(e: Dictionary, waves: Dictionary) -> void:
	if e.move.n != 3:
		return
	if e.wave == null and not e.move.twins.is_empty():
		for key in waves:
			if not _claimed.has(key):
				e.wave = key
				_claimed[key] = true
				break
	var ball: Dictionary = e.move.fused()
	if ball.is_empty() or e.wave == null:
		return
	if waves.has(e.wave):
		ball["follow"] = _m(waves[e.wave], 1.2)
	elif ball.has("follow"):
		ball["done"] = true
		_claimed.erase(e.wave)


## Dragon's Breath (the heavy) or Flame Jet (the dodge): started on the action's first tick,
## fed every tick, cut when its Active (or lunge) ends; the thrown flame burns out by itself.
func _channel(key: String, action: String, end: int, player: Dictionary, fresh: bool) -> void:
	if effects.has(key) and (fresh or player.action != action or player.t >= end):
		var node: Node = effects[key].node
		if key == "breath":
			node.channel_end()
		else:
			node.jet_end()
		node.free()
		effects.erase(key)
	if player.action == action and fresh and player.t < end:
		var node: Node = (BREATH if key == "breath" else JET).new()
		node.flame = flame
		var dir := Vector3(player.aim.x, 0, player.aim.y)
		if key == "breath":
			node.channel_start(_m(player.pos + player.aim.normalized() * 12.0, 1.1), dir)
		else:
			var side: Vector2 = player.aim.normalized().orthogonal() * 0.28 * PXM
			node.jet_start(_m(player.pos + side, 1.0), _m(player.pos - side, 1.0), dir)
		effects[key] = {"kind": key, "node": node}
	if key == "breath" and effects.has(key) and player.t >= COMMIT and effects[key].node._state == effects[key].node.GATHER:
		effects[key].node.commit()


## A field record's effect, made on first sight and kept in step with the record; {} if Fire draws nothing for it.
func _field(key: Vector2i, def: int, name: String, r: PackedFloat32Array) -> Dictionary:
	var e: Dictionary = effects.get(key, {})
	if not e.is_empty() and e.def != def:
		_field_end(key) # a transform keeps the id
		e = {}
	var pos := Vector2(r[4], r[5])
	var age := r[10] / 60.0
	var life := (r[10] + r[9]) / 60.0
	if e.is_empty():
		if MARKS.has(name):
			var m: Dictionary = flame.mark(_m(pos, 0.0), MARKS[name][0], life, MARKS[name][1])
			m.age = age
			e = {"kind": "mark", "mark": m}
		elif name == "flame_rampart":
			var fwd := Vector2.from_angle(r[12] - PI / 2.0) # spawned turned 90 degrees from the aim
			e = {"kind": "wall", "fx": abilities.wall(_frame(pos, fwd), r[8] / PXM, age, life)}
		elif name == "inferno_front":
			e = {"kind": "front", "fx": abilities.front(r[8] / PXM)}
		else:
			return {}
		e.def = def
		effects[key] = e
	match e.kind:
		"mark":
			e.mark.p = _m(pos, 0.0)
		"front":
			var travel := pos - Vector2(r[6], r[7])
			var dir := travel if travel.length() > 0.01 else Vector2.from_angle(r[12] - PI / 2.0)
			e.fx.frame = _frame(pos, dir)
			if travel.length() > 0.01:
				e.fx.spd = travel.length() * 60.0 / PXM
	return e


## A field Fire draws has ended (or transformed): its mark and curtain burn down, its front sheds embers.
func _field_end(key: Vector2i) -> void:
	var e: Dictionary = effects[key]
	effects.erase(key)
	match e.kind:
		"mark":
			e.mark.life = minf(e.mark.life, e.mark.age + 0.6)
		"wall":
			abilities.wall_end(e.fx)
			_n += 1
			effects["wall~%d" % _n] = e
		"front":
			abilities.front_end(e.fx)


## fire_vent: the hot field the core ends on the vent's active tick flashes over where it was;
## with none by the end of Active, a small flashover at the aim point (the core's standalone).
func _vent(player: Dictionary, hot: Dictionary) -> void:
	if player.action != "fire_vent" or _vented == _act.serial or player.t < VENT_AT[0]:
		return
	for key in _hot:
		var was: Dictionary = _hot[key]
		# The core measures select_range from the caster, or from the aim point under Select S2.
		if hot.has(key) or minf(was.pos.distance_to(player.pos), was.pos.distance_to(player.aim_point)) > VENT_RANGE:
			continue
		var on_wall: bool = was.e.kind == "wall"
		var frame: Transform3D = was.e.fx.frame if on_wall else _frame(was.pos, was.pos - player.pos)
		if was.e.kind == "mark":
			was.e.mark["quiet"] = 0.24 # the source holds its breath before the flashover
		_add_vent(abilities.vent(frame, on_wall))
		return
	if player.t > VENT_AT[1]:
		_add_vent(abilities.vent(_frame(player.aim_point, player.aim), false, STANDALONE))


func _add_vent(v: Dictionary) -> void:
	_vented = _act.serial
	_n += 1
	effects["vent:%d" % _n] = {"kind": "vent", "fx": v}


## F04 and F06 windups around the player, the stage's lead-ins compressed onto the game's windups.
func _windup(player: Dictionary) -> void:
	var frame := _frame(player.pos, player.aim)
	if player.action == "fire_patch" and player.t < PATCH_WINDUP:
		abilities.f04_windup(frame, abilities.A04 - 0.35 + 0.35 * player.t / PATCH_WINDUP)
	elif player.action == "ult_fire" and player.t <= ULT_WINDUP:
		abilities.f06_windup(frame, abilities.A06 + 1.3 * (player.t - 1) / ULT_WINDUP, abilities.A06 + 1.3 * player.t / ULT_WINDUP)


## A game point (px) at a height (m), in fire_root's metres.
func _m(p: Vector2, height: float) -> Vector3:
	return Vector3(p.x / PXM, height, p.y / PXM)


## A cast's frame: at the caster, +X along the aim.
func _frame(pos: Vector2, aim: Vector2) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -aim.angle()), _m(pos, 0.0))


func reset() -> void:
	for key in effects.keys():
		if effects[key].has("node"):
			effects[key].node.free()
	effects.clear()
	_claimed.clear()
	_hot.clear()
	_vented = -1
	flame.clear()
	_act = {"action": "", "t": -1, "start": 0.0, "serial": 0}
	_last = -1.0


func count() -> int:
	return effects.size() + (1 if flame.live() else 0)
