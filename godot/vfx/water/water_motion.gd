extends Node3D
## Water 13 and 14 follow the player's action and the bridge's live field IDs.

const RAGING := preload("res://vfx/water/raging/raging_current.gd")
const SKI := preload("res://vfx/water/ski/water_ski.gd")
const PX := 64.0
const FIELD_STRIDE := 14
# The core's field end reasons (contract v9) that splash: a hit, used up, broken by a wall.
const SPLASH := [1, 3, 5]

var raging: Node3D
var ski: Node3D
var _bolts := {}
var _pools := {}
var _heavy := -1 # the heavy instance (the core's serial) channelling, -1 none
var _dodge := -1
var _previous_tick := -1.0


func update(records: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float, drawn: Dictionary) -> void:
	var dt := maxf(0.0, tick - _previous_tick) if _previous_tick >= 0.0 else 0.0
	_previous_tick = tick
	if raging != null:
		raging.advance(dt)
	if ski != null:
		ski.advance(dt)

	var frac := tick - floorf(tick)
	var at: Vector2 = player.prev.lerp(player.pos, frac) / PX
	var aim: Vector2 = player.aim
	var heavy: bool = player.action == "water_strike_heavy" and player.phase in [1, 2]
	if heavy:
		_ensure_raging()
		if player.serial != _heavy:
			raging.channel_start(at, aim)
		raging.follow(at, aim)
		_heavy = player.serial
	elif _heavy >= 0:
		raging.channel_end()
		_heavy = -1

	var dodge: bool = player.action == "water_dodge" and player.phase == 2 # gliding (the last tick reports 0)
	if dodge:
		_ensure_ski()
		if player.serial != _dodge:
			ski.dodge_start(at, aim)
		ski.rider(at, (player.pos - player.prev) / PX, dt)
		_dodge = player.serial
	elif _dodge >= 0:
		ski.dodge_end()
		_dodge = -1

	var active_bolts := {}
	var active_pools := {}
	for o in range(0, records.size(), FIELD_STRIDE):
		var name: String = names.get(int(records[o + 2]), "")
		if name != "water_bolt" and name != "ski_pool":
			continue
		var key := Vector2i(int(records[o]), int(records[o + 1]))
		var pos := Vector2(records[o + 4], records[o + 5]) / PX
		var prev := Vector2(records[o + 6], records[o + 7]) / PX
		var age := records[o + 10]
		if name == "water_bolt":
			_ensure_raging()
			var vel := pos - prev
			if vel.is_zero_approx():
				vel = Vector2.from_angle(records[o + 12]) * (600.0 / 60.0 / PX)
			if not _bolts.has(key):
				raging.bolt_emitted(key, pos, vel)
			raging.bolt_moved(key, prev.lerp(pos, frac), vel, maxf(0.0, age - 1.0 + frac))
			active_bolts[key] = true
		elif not drawn.has(key):
			_ensure_ski()
			if not _pools.has(key):
				ski.pool_spawned(key, pos, records[o + 8] / PX, age, age + records[o + 9])
			ski.pool_moved(key, prev.lerp(pos, frac))
			active_pools[key] = true

	# A bolt gone from the records splashes where the core ended it, when it hit; else it fades.
	for key in _bolts:
		if active_bolts.has(key):
			continue
		var end: Dictionary = player.ended.get(key, {})
		if end.get("reason", -1) in SPLASH:
			raging.bolt_hit(key, end.pos / PX)
		else:
			raging.bolt_expired(key)
	for key in _pools:
		if not active_pools.has(key):
			ski.pool_removed(key, drawn.has(key))
	_bolts = active_bolts
	_pools = active_pools


func has_ground() -> bool:
	return ski != null and ski.has_ground()


func has_airborne() -> bool:
	return (raging != null and raging.is_live()) or (ski != null and ski.has_spray())


func _ensure_raging() -> void:
	if raging == null:
		raging = RAGING.new()
		add_child(raging)


func _ensure_ski() -> void:
	if ski == null:
		ski = SKI.new()
		add_child(ski)
