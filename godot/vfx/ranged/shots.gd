extends Node3D
## The ranged combo of one element (M6.4e): follows the player's casts and the live shot records, for
## the element's effect (a script that extends this) to draw. The core decides everything: a shot's
## head is its record, it ends where the core ended it, and its splash is the burst field it left.
## Positions are game px; effects advance on game ticks, so a pause holds them.

const STRIDE := 14 # phenomena record, snapshot-v9.md
const TIMING := preload("res://vfx/action_timing.gd") # windups from the pack
const SPAWN := 20.0 # px ahead of the caster a shot appears (the pack's output offset)
const HAND := 20.0 # px ahead of the caster its drawing leaves from: the casting palm
const BY_ITSELF := [0, 1, 2] # end reasons that leave the burst: ran out, hit, blocked
const STRUCK := [1, 2]
const MAX_STEP := 10 # ticks stepped in one frame at most

var element := ""
var after := 60.0 # ticks a shot's aftermath is drawn
var cast := {} # the running cast {n (1-3), serial, t (its tick), w (windup), at, aim}; empty: none
## key -> {n, from, dir, pos, travelled (px from `from`), step (px a tick), radius, born, ended (tick, -1 live), hit, splash}
var shots := {}
var now := 0.0 # sim tick + fraction
var cost := 0 # µs the last update took (diagnostics: the 2 ms budget)
var _n_of := {} # cast serial -> its n


func update(records: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float) -> void:
	var started := Time.get_ticks_usec()
	var ticks := clampi(int(floorf(tick) - floorf(now)), 0, MAX_STEP)
	now = tick
	var frac := tick - floorf(tick)
	_follow_cast(player, frac)
	var live := {}
	var bursts := {} # the shot that left it -> radius
	for o in range(0, records.size(), STRIDE):
		var name: String = names.get(int(records[o + 2]), "")
		if not name.begins_with(element + "_shot"):
			continue
		var key := Vector2i(int(records[o]), int(records[o + 1]))
		if name.ends_with("_burst"):
			bursts[player.spawned.get(key, {}).get("parent")] = records[o + 8]
			continue
		live[key] = true
		var pos := Vector2(records[o + 4], records[o + 5])
		var prev := Vector2(records[o + 6], records[o + 7])
		if not shots.has(key):
			var dir := Vector2.from_angle(records[o + 12])
			var step := pos.distance_to(prev)
			var age := records[o + 10]
			shots[key] = {"n": _n_of.get(player.spawned.get(key, {}).get("action"), 3 if name.ends_with("_big") else 1),
				"from": pos - dir * (step * age + SPAWN - HAND), "dir": dir, "step": step, "radius": records[o + 8],
				"born": floorf(tick) - age, "ended": -1.0, "hit": false, "splash": 0.0,
				"target": player.get("target", 0.0) - HAND} # px from `from` to where it should first touch someone; <= 0: unknown
			_place(shots[key], pos)
			_fired(shots[key])
		if shots[key].step == 0.0: # its first record may be before it moved
			shots[key].step = pos.distance_to(prev)
		_place(shots[key], prev.lerp(pos, frac))
	for key in shots.keys():
		var s: Dictionary = shots[key]
		if s.ended < 0.0 and not live.has(key):
			var end: Dictionary = player.ended.get(key, {})
			s.ended = floorf(tick)
			s.splash = bursts.get(key, 0.0)
			s.hit = end.get("reason", -1) in STRUCK or (s.splash > 0.0 and end.get("reason", -1) in BY_ITSELF)
			if end.has("pos"):
				_place(s, end.pos)
			if s.hit:
				_landed(s)
		elif s.ended >= 0.0 and tick - s.ended > after:
			shots.erase(key)
	_draw(ticks)
	cost = Time.get_ticks_usec() - started


func _place(s: Dictionary, pos: Vector2) -> void:
	s.travelled = (pos - s.from).dot(s.dir)
	s.pos = pos
	if s.travelled < 0.0: # between ticks, just before it appeared
		s.travelled = 0.0
		s.pos = s.from


func _follow_cast(player: Dictionary, frac: float) -> void:
	if player.serial < 0 or not player.action.begins_with(element + "_ranged_"):
		cast = {}
		return
	var fresh: bool = cast.get("serial", -1) != player.serial
	cast = {"n": int(player.action.right(1)), "serial": player.serial, "t": player.t + frac, "w": TIMING.windup(player.action),
		"at": player.prev.lerp(player.pos, frac), "aim": player.aim.normalized()}
	if fresh:
		if shots.is_empty():
			_n_of.clear()
		_n_of[player.serial] = cast.n
		_cast_started()


## For the element's effect. _draw runs once a frame, `ticks` whole game ticks after the last one.
func _cast_started() -> void:
	pass


func _fired(_s: Dictionary) -> void:
	pass


func _landed(_s: Dictionary) -> void:
	pass


func _draw(_ticks: int) -> void:
	pass


## How far the running cast's windup is, 0 to 1; -1 with none or once it has fired.
func gather() -> float:
	return -1.0 if cast.is_empty() or cast.t >= cast.w else cast.t / cast.w


func reset() -> void:
	cast = {}
	shots.clear()
	_n_of.clear()


func count() -> int:
	return shots.size() + int(not cast.is_empty())


func dissipating() -> int:
	return shots.values().filter(func(s): return s.ended >= 0.0).size()


## A cast's or shot's frame in this node's units (`unit` px each): +X along dir, +Z the caster's right.
static func frame(at: Vector2, dir: Vector2, unit := 64.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -dir.angle()), Vector3(at.x / unit, 0.0, at.y / unit))
