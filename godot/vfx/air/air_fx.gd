extends Node3D
## Air VFX in the game: the lab's Air 05 Silk Veil combo and Air 06/07/08 Living Current kit,
## heavy and dodge, driven by the player's action record and the live field records, on game
## time (pause holds them). Lives in water_view's 3D overlay: 1 overlay unit = 64 px; Air
## nodes sit under air_root, in lab units (1 = 100 px), +X the aim.

const VEIL := preload("res://vfx/air/silk_veil/silk_veil.gd")
const BREATH := preload("res://vfx/air/heavens_breath/heavens_breath.gd")
const SPHERE := preload("res://vfx/air/whirling_sphere/whirling_sphere.gd")
const PX := 64.0
const LAB := 100.0 # px per unit of the lab's Air effects
const STRIKES := {"air_strike_1": 0, "air_strike_2": 1, "air_strike_3": 2}
const WINDUP := [3, 3, 5] # the strikes' first active tick: the veil's release
const COMMIT := 8 # air_strike_heavy windup: the torrent commits

## key -> {node, kind, last (tick), ...}
var effects := {}
# The player's current action instance. Hitstop freezes the action's own tick while the
# game's runs on, so a new instance is a new action or a tick that went back.
var _act := {"action": "", "t": -1, "start": 0.0, "serial": 0}
var air_root := Node3D.new()


func _ready() -> void:
	air_root.scale = Vector3.ONE * (LAB / PX)
	add_child(air_root)


## fields: the phenomena buffer; player: {action, t, pos, prev, aim}; tick: sim tick + fraction.
func update(fields: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float) -> void:
	var frac := tick - floorf(tick)
	var fresh: bool = player.action != _act.action or player.t < _act.t
	if fresh:
		_act = {"action": player.action, "t": player.t, "start": floorf(tick) - player.t, "serial": _act.serial + 1}
	_act.t = player.t
	_strike(player, fresh)
	_channel("breath", "air_strike_heavy", player, fresh)
	_channel("sphere", "air_dodge", player, fresh)
	for key in effects.keys():
		var e: Dictionary = effects[key]
		var dt := maxf(tick - e.last, 0.0)
		e.last = tick
		match e.kind:
			"veil":
				# Its own action's tick while that action runs (held by hitstop), then game time.
				e.game_t = maxf(e.game_t, player.t + frac) if e.serial == _act.serial else e.game_t + dt
				var w: float = WINDUP[e.node.shape]
				var life: float = lerpf(-e.node.GATHER[e.node.shape], 0.0, e.game_t / w) if e.game_t < w else (e.game_t - w) / 60.0
				if e.node.done(life):
					_drop(key)
				else:
					e.node.sample(life, tick / 60.0)
			"breath", "sphere":
				e.node.advance(dt)
				if e.node.idle():
					_drop(key)


## A combo strike's veil from its action's first tick, at the player along the aim; it plays
## out even when the next strike replaces the action.
func _strike(player: Dictionary, fresh: bool) -> void:
	if not fresh or not STRIKES.has(player.action):
		return
	var veil: Node3D = VEIL.new()
	veil.shape = STRIKES[player.action]
	veil.position = _lab(player.pos)
	veil.rotation.y = -player.aim.angle()
	air_root.add_child(veil)
	effects["veil:%d:%d" % [veil.shape + 1, _act.start]] = {"node": veil, "kind": "veil", "last": floorf(_act.start) + player.t,
		"serial": _act.serial, "game_t": float(player.t)}


## Heaven's Breath (the heavy's channel) or the Whirling Sphere (the dodge's ride): started on
## the action's first tick, fed while it runs, released when it ends.
func _channel(key: String, action: String, player: Dictionary, fresh: bool) -> void:
	var e: Dictionary = effects.get(key, {})
	if not e.is_empty() and (fresh or player.action != action):
		effects.erase(key) # released: it disperses on its own, under a key of its own
		effects["%s~%d" % [key, _act.serial]] = e
		if key == "breath":
			e.node.channel_end()
		else:
			e.node.ride_end()
		e = {}
	if player.action != action:
		return
	var at := Vector2(player.pos.x, player.pos.y) / LAB
	if e.is_empty():
		if not fresh:
			return # joined mid-action (a world just started): nothing to attach to
		var node: Node3D = (BREATH if key == "breath" else SPHERE).new()
		air_root.add_child(node)
		if key == "breath":
			node.channel_start(at, player.aim)
		else:
			node.ride_start(at, player.aim)
		e = {"node": node, "kind": key, "last": _act.start + player.t}
		effects[key] = e
	if key == "breath":
		e.node.follow(at, player.aim)
		if player.t >= COMMIT and e.node._state == e.node.GATHER:
			e.node.commit()
	else:
		e.node.ride(at, (player.pos - player.prev) / LAB)


func _lab(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y) / LAB


func _drop(key) -> void:
	effects[key].node.queue_free()
	effects.erase(key)


func reset() -> void:
	for key in effects.keys():
		_drop(key)
	_act = {"action": "", "t": -1, "start": 0.0, "serial": 0}


func count() -> int:
	return effects.size()


func effect_for(key) -> Node3D:
	return effects[key].node if effects.has(key) else null
