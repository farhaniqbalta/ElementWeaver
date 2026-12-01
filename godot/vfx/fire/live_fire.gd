extends RefCounted
## The live game, shaped like the Fire 08 spike's fixture sim (same lists and fields), so that
## fire_cast.gd can draw it unchanged. Filled from events and snapshots by earth_layer.gd.
## Positions are game px. A strike's flame clock is its action tick, so hitstop holds it; once
## the action ends or is cancelled the cast runs on by the game tick.

const HAND_AHEAD := 14.0 # the game has no caster: flames start a little ahead of the actor
const HAND_HIGH := 24.0
const MAX_HITS := 12
const INT_STRIDE := 12
const FLOAT_STRIDE := 11

var tick := 0
var action := {} # the cast being charged or thrown (fire_cast.gd shows its windup)
var casts: Array[Dictionary] = []
var waves: Array[Dictionary] = []
var patches: Array[Dictionary] = []
var hits: Array[Dictionary] = []
var dodges: Array[Dictionary] = [] # the spike's dodge burst is not used
var _live := {} # actor -> its cast while the action runs


func alive() -> bool:
	return not (casts.is_empty() and waves.is_empty() and patches.is_empty() and hits.is_empty())


func strike_started(actor: Vector2i, stage: int, action_id: int, windup: int, active: int) -> void:
	_end(actor)
	var cast := {"stage": stage, "start": tick, "aim": 0.0, "held": 0, "origin": Vector2.ZERO, "hand": Vector3.ZERO,
		"hit": {}, "windup": windup, "active": active, "action": action_id}
	casts.append(cast)
	_live[actor] = cast


## A fire wave field: the spike's wave sits 130 px ahead of the caster and moves 8 px a tick.
func wave_spawned(at: Vector2, angle: float, age: int) -> void:
	var forward := Vector2.from_angle(angle)
	waves.append({"start": tick - age, "from": at - forward * (130.0 + 8.0 * age), "aim": angle, "hit": {}})


func patch_spawned(id: Vector2i, at: Vector2, age: int) -> void:
	patches.append({"id": id, "start": tick - age, "at": at})


func patch_ended(id: Vector2i) -> void:
	patches = patches.filter(func(p: Dictionary) -> bool: return p.id != id)


## An impact flare where a strike of `owner` landed.
func damaged(owner: Vector2i, target_index: int, at: Vector2) -> void:
	if not _live.has(owner) or hits.size() >= MAX_HITS:
		return
	hits.append({"tick": tick, "index": target_index, "at": at, "aim": _live[owner].aim, "stage": _live[owner].stage})


## Follow each running strike from this frame's snapshot, then drop what has played out.
func follow(rows: Dictionary, ints: PackedInt32Array, floats: PackedFloat32Array) -> void:
	for actor: Vector2i in _live.keys():
		var cast: Dictionary = _live[actor]
		var row: int = rows.get(actor, -1)
		var o := row * INT_STRIDE
		if row < 0 or ints[o + 6] != cast.action:
			_end(actor)
			continue
		var l: int = ints[o + 8]
		cast.held = maxi(0, tick - cast.start - l) # ticks spent frozen
		if l >= cast.windup and not cast.has("release"):
			cast.release = cast.start + cast.windup
		if l <= cast.windup + cast.active:
			var f := row * FLOAT_STRIDE
			var aim := Vector2(floats[f + 8], floats[f + 9])
			if aim != Vector2.ZERO:
				cast.aim = aim.angle()
			cast.origin = Vector2(floats[f], floats[f + 1])
			var hand: Vector2 = cast.origin + Vector2.from_angle(cast.aim) * HAND_AHEAD
			cast.hand = Vector3(hand.x, hand.y, HAND_HIGH)
		action = {"cast": cast, "stage": cast.stage, "l": l}
	casts = casts.filter(func(c: Dictionary) -> bool:
		return (c.has("release") and tick - c.release - c.held <= 40) or (not c.has("release") and c in _live.values()))
	waves = waves.filter(func(w: Dictionary) -> bool: return tick - w.start <= 60)
	patches = patches.filter(func(p: Dictionary) -> bool: return tick - p.start <= 440)
	hits = hits.filter(func(h: Dictionary) -> bool: return tick - h.tick <= 22)


func clear_live() -> void:
	_live.clear()
	action = {}


func _end(actor: Vector2i) -> void:
	if _live.has(actor):
		if action.get("cast") == _live[actor]:
			action = {}
		_live.erase(actor)
