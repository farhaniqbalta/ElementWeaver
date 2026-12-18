extends Node3D
## The fusions' effects (M6.4f): one effect per fused field (magma seam, steam, mud trench), driven by
## the live records. A reaction's transform keeps the field's key and restarts its age, and consumes
## the other field on the same tick: the fusion is the key seen under a fusion def, and where the two
## touched is the consumed field nearest it. Positions are game px; effects advance on game ticks.

const STRIDE := 14 # phenomena record, snapshot-v9.md
const VERB_VENT := 0 # the core's manipulate event for fire_vent names the source it ended
const FRESH := 10.0 # ticks: a fused field younger than this fused now (frames step at most 10 ticks)
const NEAR := 64.0 # px past the two fields' extents a partner may lie
const RESIDUE_AT := 4.0 # px: the vent's wet ground is spawned where the steam was
const EFFECTS := {
	"magma_seam": preload("res://vfx/fusion/magma.gd"),
	"steam": preload("res://vfx/fusion/steam.gd"),
	"mud_trench": preload("res://vfx/fusion/mud.gd"),
}

var effects: Dictionary = EFFECTS # name -> effect script (tests swap in a recorder)
var shake := 0.0 # impulses the effects started; main takes them for the camera
var cost := 0 # µs the last update took
## key -> {fx, born (tick its age was 0), pos, vented, ended, residue (wet_ground key or null)}
var live := {}
var _last := {} # last frame's records: key -> {name, pos, age, extent}


func update(records: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float) -> void:
	var started := Time.get_ticks_usec()
	var now := floorf(tick)
	var frac := tick - now
	var cur := {}
	for o in range(0, records.size(), STRIDE):
		cur[Vector2i(int(records[o]), int(records[o + 1]))] = {"name": names.get(int(records[o + 2]), ""),
			"pos": Vector2(records[o + 4], records[o + 5]), "prev": Vector2(records[o + 6], records[o + 7]),
			"extent": records[o + 8], "remaining": records[o + 9], "age": records[o + 10],
			"angle": records[o + 12], "width": records[o + 13]}
	for m in player.get("manips", []):
		var e: Dictionary = live.get(m.source, {})
		if m.verb == VERB_VENT and not e.is_empty() and not e.vented:
			e.vented = true
			_call(e, "vent", [now - e.born])
	for e in live.values():
		e.fx.spent = 0
	var used := {}
	for key in cur:
		var r: Dictionary = cur[key]
		if not effects.has(r.name):
			continue
		if not live.has(key):
			_begin(key, r, cur, used)
		var e: Dictionary = live[key]
		e.born = now - r.age
		e.pos = r.pos
		_call(e, "follow", [r.prev.lerp(r.pos, frac), r.age + frac])
	for key in live.keys():
		var e: Dictionary = live[key]
		if not e.ended and not effects.has(cur.get(key, {}).get("name", "")):
			e.ended = true
			_call(e, "end", [now - e.born])
		if e.ended:
			_call(e, "follow", [e.pos, tick - e.born])
	for key in cur:
		if cur[key].name == "wet_ground" and not _last.has(key):
			for e in live.values():
				if e.vented and e.ended and e.residue == null and e.pos.distance_to(cur[key].pos) <= RESIDUE_AT:
					e.residue = key
					break
	for key in live.keys():
		var e: Dictionary = live[key]
		if e.residue != null and cur.has(e.residue):
			var r: Dictionary = cur[e.residue]
			_call(e, "residue", [r.age + frac, r.remaining])
		shake += e.fx.shake
		e.fx.shake = 0.0
		if e.ended and e.fx.finished():
			e.fx.free()
			live.erase(key)
	_last = cur
	cost = Time.get_ticks_usec() - started


## A fused field first seen: if it is fresh, the consumed field nearest it is what it fused with.
func _begin(key: Vector2i, r: Dictionary, cur: Dictionary, used: Dictionary) -> void:
	var line: bool = r.width > 0.0
	var dir := Vector2.from_angle(r.angle)
	var contact: Vector2 = r.pos
	var other_first := false
	var before := 0.0
	if r.age < FRESH:
		var best := INF
		var partner := Vector2i(-1, -1)
		for k in _last:
			var p: Dictionary = _last[k]
			if cur.has(k) or used.has(k) or effects.has(p.name) or k == key:
				continue
			var on: Vector2 = _on(r.pos, dir, r.extent if line else 0.0, p.pos)
			var d: float = on.distance_to(p.pos)
			if d < best and d <= (0.0 if line else r.extent) + r.width + p.extent + NEAR:
				best = d
				partner = k
				contact = on if line else p.pos
		if partner.x >= 0:
			used[partner] = true
			before = _last[partner].age
			other_first = not _last.has(key) or before > _last[key].age # a fault that fused as it ruptured: the partner was there
	var fx: Node3D = effects[r.name].new()
	add_child(fx)
	live[key] = {"fx": fx, "born": 0.0, "pos": r.pos, "vented": false, "ended": false, "residue": null}
	_call(live[key], "begin", [r.pos, r.angle, line, r.extent, r.width, contact, other_first, before, r.age])


## The point of a line (`half` px each side of `at` along `dir`; 0: a point) nearest `p`.
static func _on(at: Vector2, dir: Vector2, half: float, p: Vector2) -> Vector2:
	return at + dir * clampf((p - at).dot(dir), -half, half)


func _call(e: Dictionary, method: String, args: Array) -> void:
	var t := Time.get_ticks_usec()
	e.fx.callv(method, args)
	e.fx.spent += Time.get_ticks_usec() - t


func count() -> int:
	return live.size()


func dissipating() -> int:
	var n := 0
	for e in live.values():
		n += int(e.ended)
	return n


func reset() -> void:
	for e in live.values():
		e.fx.free()
	live.clear()
	_last.clear()
	shake = 0.0
