extends Node3D
## Air VFX in the game: the lab's Air 05 Silk Veil combo and Air 06/07/08 Living Current kit,
## heavy and dodge, driven by the player's action record and the live field records, on game
## time (pause holds them). Lives in water_view's 3D overlay: 1 overlay unit = 64 px; Air
## nodes sit under air_root, in lab units (1 = 100 px), +X the aim.

const VEIL := preload("res://vfx/air/silk_veil/silk_veil.gd")
const BREATH := preload("res://vfx/air/heavens_breath/heavens_breath.gd")
const SPHERE := preload("res://vfx/air/whirling_sphere/whirling_sphere.gd")
const CURRENT := preload("res://vfx/air/current/living_current.gd")
const STRIDE := 14 # phenomena record, snapshot-v8.md
const PX := 64.0
const LAB := 100.0 # px per unit of the lab's Air effects
const HEIGHT_SCALE := 0.60 # the lab shapes are too tall over the isometric pawns
const VEIL_FIT := [0.72, 0.82, 0.65] # sweep, dome, gale in the live arena
const STRIKES := {"air_strike_1": 0, "air_strike_2": 1, "air_strike_3": 2}
const WINDUP := [3, 3, 5] # the strikes' first active tick: the veil's release
const COMMIT := 8 # air_strike_heavy windup: the torrent commits
# The core's wind stops when Active ends (heaven_breath is attached: sync_attached ends it;
# the dodge's lunge stops), though the action runs on through recovery. Held, the core pins
# the channel just before (heavy 13, dodge 9).
const RELEASE := {"breath": 14, "sphere": 10}
const FIELDS := {"cyclone": 0, "tempest": 2} # living_current move per field
const FIELD_ART_RADIUS := {"cyclone": 100.0, "tempest": 420.0} # lab footprint in px
# Carry (air_carry, manipulate.rs carry_targets): the pack's mobile on_carry fields within
# select_range of the caster inside the aim's 90-degree sector, nearest first.
const CARRYABLE := ["heat_patch", "wake", "fire_wave", "tide_crest", "gale_column", "steam", "ember_patch", "rain_pool", "spit_bolt"]
const CARRY_RANGE := 300.0
const CARRY_WINDUP := 4 # its active tick: the capture
const TRAIL_STEP := 3 # ticks between the link trail's 16 points (the lab's 0.05 s)

## key -> {node, kind, last (tick), ...}
var effects := {}
# The player's current action instance. Hitstop freezes the action's own tick while the
# game's runs on, so a new instance is a new action or a tick that went back.
var _act := {"action": "", "t": -1, "start": 0.0, "serial": 0}
var air_root := Node3D.new()


func _ready() -> void:
	air_root.scale = Vector3(1.0, HEIGHT_SCALE, 1.0) * (LAB / PX)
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
	_carry(player, fresh)
	var seen := {}
	var carryable := {} # key -> position of every field Carry could take
	for r in fields.size() / STRIDE:
		var o := r * STRIDE
		var key := Vector2i(int(fields[o]), int(fields[o + 1]))
		var def := int(fields[o + 2])
		var name: String = names.get(def, "")
		var pos := Vector2(fields[o + 4], fields[o + 5])
		if name in CARRYABLE:
			carryable[key] = pos
		if not FIELDS.has(name):
			continue
		var e: Dictionary = effects.get(key, {})
		if not e.is_empty() and e.def != def:
			_drop(key) # a transform keeps the id
			e = {}
		if e.is_empty():
			var node: Node3D = CURRENT.new()
			node.move = FIELDS[name]
			var fit: float = fields[o + 8] / FIELD_ART_RADIUS[name]
			node.scale = Vector3(fit, 1.0, fit)
			air_root.add_child(node)
			e = {"node": node, "kind": "field", "def": def, "last": tick, "ended": -1.0, "t": 0.0, "age": 0.0}
			effects[key] = e
		seen[key] = true
		e.node.position = _lab(pos)
		e.age = fields[o + 10] + frac
		e.t = minf(e.age, e.node.BREAK[e.node.move][0]) # the body holds while the field lives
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
			"field":
				var t: float = e.t
				if not seen.has(key):
					if e.ended < 0.0:
						e.ended = tick - dt # the field's last frame
						e.t = maxf(e.t, e.node.BREAK[e.node.move][0]) # an early end jumps to the break-up
					e.age += dt
					t = e.t + tick - e.ended
				if e.node.done(t):
					_drop(key)
				else:
					e.node.palm = _local(e.node, player.pos, 0.8)
					e.node.sample(t, e.age)
			"carry":
				e.game_t = maxf(e.game_t, player.t + frac) if e.serial == _act.serial else e.game_t + dt
				var t: float = lerpf(-e.node.GATHER[1], 0.0, e.game_t / CARRY_WINDUP) if e.game_t < CARRY_WINDUP else e.game_t - CARRY_WINDUP
				if e.target == null and not e.picked and e.game_t >= CARRY_WINDUP:
					e.picked = true
					# The core captures from where the caster is now; with nothing to carry, its
					# standalone gust lands select_range along the aim (manipulate.rs).
					e.target = _carry_target(carryable, player.pos, e.aim)
					if e.target == null:
						e.history = [player.pos + e.aim * CARRY_RANGE]
				if e.target != null and carryable.has(e.target) and floorf(tick) > e.seen_tick:
					e.seen_tick = floorf(tick)
					e.history.append(carryable[e.target])
					if e.history.size() > 15 * TRAIL_STEP + 1:
						e.history.remove_at(0)
				e.trail = PackedVector3Array()
				for i in 16 if not e.history.is_empty() else 0:
					e.trail.append(_local(e.node, e.history[maxi(e.history.size() - 1 - (15 - i) * TRAIL_STEP, 0)], 0.9))
				if e.node.done(t):
					_drop(key)
				else:
					e.node.sample(t, e.game_t, Vector3.ZERO, e.trail)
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
	var fit: float = VEIL_FIT[veil.shape]
	veil.scale = Vector3(fit, 1.0, fit)
	veil.position = _lab(player.pos)
	veil.rotation.y = -player.aim.angle()
	air_root.add_child(veil)
	effects["veil:%d:%d" % [veil.shape + 1, _act.start]] = {"node": veil, "kind": "veil", "last": floorf(_act.start) + player.t,
		"serial": _act.serial, "game_t": float(player.t)}


## Heaven's Breath (the heavy's channel) or the Whirling Sphere (the dodge's ride): started on
## the action's first tick, fed while it runs, released when it ends.
func _channel(key: String, action: String, player: Dictionary, fresh: bool) -> void:
	var e: Dictionary = effects.get(key, {})
	if not e.is_empty() and (fresh or player.action != action or player.t >= RELEASE[key]):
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


## Carry's ribbon from its action's first tick, at the player along the aim; its link follows
## the field it captures on its active tick.
func _carry(player: Dictionary, fresh: bool) -> void:
	if not fresh or player.action != "air_carry":
		return
	var node: Node3D = CURRENT.new()
	node.move = 1
	node.position = _lab(player.pos)
	node.rotation.y = -player.aim.angle()
	air_root.add_child(node)
	effects["carry:%d" % _act.start] = {"node": node, "kind": "carry", "last": _act.start + player.t, "serial": _act.serial,
		"game_t": float(player.t), "aim": player.aim.normalized(), "target": null, "picked": false,
		"history": [], "seen_tick": -1.0, "trail": PackedVector3Array()}


func _carry_target(carryable: Dictionary, from: Vector2, aim: Vector2):
	var best = null
	var best_d := INF
	for key in carryable:
		var rel: Vector2 = carryable[key] - from
		var d := rel.length()
		if d <= CARRY_RANGE and d < best_d and (d < 1e-6 or rel.dot(aim) / d >= cos(PI / 4.0)):
			best = key
			best_d = d
	return best


## A game point (px) at a lab height, in an Air node's own space.
func _local(node: Node3D, p: Vector2, height: float) -> Vector3:
	return node.transform.affine_inverse() * Vector3(p.x / LAB, height, p.y / LAB)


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
