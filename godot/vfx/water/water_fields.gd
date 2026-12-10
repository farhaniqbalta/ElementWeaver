extends Node3D
## W04 Rising Spring, W05 Draw and W06 Torrential Dominion (lab Water 10, 12, 09) driven by
## the live phenomena records: one effect per Water field, freed when the field ends.
## A field once drawn is shown by its blob from then on, never by its spring or storm.
## Presentation only; game (x, y) px -> 3D (x / 64, 0, y / 64).

const SPRING := preload("res://vfx/water/spring/spring.gd")
const BLOB := preload("res://vfx/water/draw/blob.gd")
const STORM := preload("res://vfx/water/storm/storm.gd")
const TIMING := preload("res://vfx/action_timing.gd") # windups from the pack
const PX := 64.0
const STRIDE := 14 # phenomena record, snapshot-v9.md
const DRAWABLE := ["spring_pool", "rain_pool", "flood_water", "wake", "ski_pool"]
const SETTLED := 25.0
const PULSE_END := 46.0 # the empty-Draw pulse has faded (lab: SPAWN + 40)

## key (Vector2i field id, or "ult" / "pulse") -> {node, kind, def, offset (clock - tick), landed}
var effects := {}
var drawn := {} # field ids shown by a blob
var _cast := {"serial": -1, "drew": false, "pulsed": false} # the player's current water_draw
var _ult := -1 # the ult_water instance (the core's serial) whose storm gathers
const VERB_DRAW := 1


func update(fields: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float) -> void:
	var frac := tick - floorf(tick)
	_track_cast(player)
	var seen := {}
	var pools: Array[Dictionary] = []
	for r in fields.size() / STRIDE:
		var o := r * STRIDE
		var key := Vector2i(int(fields[o]), int(fields[o + 1]))
		var def := int(fields[o + 2])
		var name: String = names.get(def, "")
		var pos := Vector2(fields[o + 4], fields[o + 5])
		var prev := Vector2(fields[o + 6], fields[o + 7])
		var radius := fields[o + 8]
		var remaining := fields[o + 9]
		var age := fields[o + 10]
		var drawing := fields[o + 11] > 0.5
		var e: Dictionary = effects.get(key, {})
		if not e.is_empty() and e.def != def: # a transform keeps the id
			_drop(key)
			e = {}
		# The core flags a drawn field on the cast tick and moves it from the next one: the blob
		# starts once it moves, so its speed is the field's real step.
		var moving := drawing and pos != prev
		# A new trip: first move, a Draw after landing, or a re-Draw that turned it mid-flight.
		var turned := false
		if moving and e.get("kind") == "blob" and not e.landed:
			turned = (pos - prev).normalized().dot((e.node.TO - e.node.FROM).normalized()) < 0.99
		if name in DRAWABLE and moving and (e.is_empty() or e.kind != "blob" or e.landed or turned):
			_drop(key)
			var blob: Node3D = BLOB.new()
			var to: Vector2 = player.aim_point if player.action == "water_draw" else pos + (pos - prev).normalized() * 300.0
			# Centred on the trip: the effect's floor plane only spans 16 x 12 units round its node.
			var mid := (prev + to) / 2.0
			blob.position = Vector3(mid.x / PX, 0.0, mid.y / PX)
			blob.FROM = prev - mid
			blob.TO = to - mid
			blob.SPEED = prev.distance_to(pos)
			blob.RADIUS = radius / PX
			blob.LIFE = remaining + 1.0
			blob.POOL_AGE = 0.0
			e = _add(key, blob, "blob", def, blob.SPAWN + 1.0 - tick)
			drawn[key] = true
		if e.get("kind") == "blob":
			e.landed = e.landed or not drawing
			if drawing: # the clock follows the distance the field has really covered
				var local := pos - Vector2(e.node.position.x, e.node.position.z) * PX
				e.offset = e.node.SPAWN + e.node.FROM.distance_to(local) / e.node.SPEED + frac - tick
			seen[key] = true
			e.node.sample(tick + e.offset)
		elif name == "spring_pool" or name == "wake":
			var start: float = SPRING.SPAWN if name == "spring_pool" else SETTLED
			if e.is_empty():
				var spring: Node3D = SPRING.new()
				spring.RADIUS = radius / PX
				spring.LIFE = start - SPRING.SPAWN + age + remaining
				e = _add(key, spring, "spring", def, 0.0)
			seen[key] = true
			e.node.position = Vector3(pos.x / PX - e.node.AT.x, 0.0, pos.y / PX - e.node.AT.y)
			e.node.sample(start + age + frac)
		elif name == "torrent":
			if e.is_empty():
				if effects.has("ult"): # the windup's storm becomes this one
					e = effects["ult"]
					effects.erase("ult")
					e.def = def
					effects[key] = e
				else:
					e = _add(key, STORM.new(), "storm", def, 0.0)
			seen[key] = true
			e.offset = e.node.SPAWN + age + frac - tick
			_place_storm(e.node, pos)
		elif name in ["rain_pool", "flood_water"] and not drawn.has(key):
			pools.append({"pos": pos, "age": age, "life": age + remaining, "radius": radius, "flood": name == "flood_water"})
	# The windup: the storm gathers over the aim point before the torrent exists.
	if player.action == "ult_water" and player.serial != _ult:
		_drop("ult") # a new instance gathers its own storm
		_ult = player.serial
		if player.t < TIMING.windup("ult_water"):
			_add("ult", STORM.new(), "storm", -1, _storm_clock(player.t) - tick)
	if effects.has("ult"):
		if player.action != "ult_water":
			_drop("ult")
		else:
			seen["ult"] = true
			effects["ult"].offset = _storm_clock(player.t + frac) - tick
			_place_storm(effects["ult"].node, player.aim_point)
	# A Draw that took no water: the lab's pulse at the aim point.
	var draw_w := TIMING.windup("water_draw") # the core decides on its first active tick
	if player.action == "water_draw" and player.t > draw_w and not _cast.drew and not _cast.pulsed:
		_cast.pulsed = true
		_drop("pulse")
		var pulse: Node3D = BLOB.new()
		pulse.empty = true
		pulse.position = Vector3(player.aim_point.x / PX, 0.0, player.aim_point.y / PX)
		pulse.TO = Vector2.ZERO
		_add("pulse", pulse, "pulse", -1, BLOB.SPAWN + player.t - draw_w - tick)
	for key in effects.keys():
		var e: Dictionary = effects[key]
		var clock: float = tick + e.offset
		if e.kind == "pulse":
			if clock > PULSE_END:
				_drop(key)
			else:
				e.node.sample(clock)
		elif e.kind == "storm":
			if not seen.has(key) and clock > e.node.END:
				_drop(key)
				continue
			_storm_pools(e.node, pools, clock)
			e.node.sample(clock)
		elif not seen.has(key):
			_drop(key)
	for key in drawn.keys():
		if not effects.has(key):
			drawn.erase(key)


func reset() -> void:
	for key in effects.keys():
		_drop(key)
	drawn.clear()
	_cast = {"serial": -1, "drew": false, "pulsed": false}
	_ult = -1


func count() -> int:
	return effects.size()


func effect_for(key) -> Node3D:
	return effects[key].node if effects.has(key) else null


func storms() -> Array:
	var out := []
	for e in effects.values():
		if e.kind == "storm":
			out.append(e.node)
	return out


## The core's Draw event (verb 1) says whether this cast took water: no empty pulse then.
func _track_cast(player: Dictionary) -> void:
	if player.action != "water_draw":
		_cast = {"serial": -1, "drew": false, "pulsed": false}
		return
	if player.serial != _cast.serial:
		_cast = {"serial": player.serial, "drew": false, "pulsed": false}
	for m in player.manips:
		if m.serial == _cast.serial and m.verb == VERB_DRAW and m.source.x >= 0:
			_cast.drew = true


func _add(key, node: Node3D, kind: String, def: int, offset: float) -> Dictionary:
	add_child(node)
	var e := {"node": node, "kind": kind, "def": def, "offset": offset, "landed": false}
	effects[key] = e
	return e


func _drop(key) -> void:
	if effects.has(key):
		effects[key].node.queue_free()
		effects.erase(key)


## Puts the storm's centre on a game point.
func _place_storm(storm: Node3D, at: Vector2) -> void:
	storm.position = Vector3(at.x / PX, 0.0, at.y / PX) - storm.centre()


## The storm's rain pools and floods are the live ones (its own schedule is replaced), in
## its centre's frame, where its floor plane sits.
func _storm_pools(storm: Node3D, pools: Array[Dictionary], clock: float) -> void:
	var c: Vector3 = storm.position + storm.centre()
	var origin := Vector2(c.x, c.z) * PX
	var kids: Array[Dictionary] = []
	for p in pools:
		kids.append({"born": clock - p.age, "at": p.pos - origin, "radius": p.radius, "life": p.life, "flood": p.flood})
	storm.children = kids


## The storm's lab clock during ult_water's windup: the lab's gathering (0 .. STORM.SPAWN)
## stretched onto the pack's windup, so the storm breaks as the torrent field appears.
static func _storm_clock(t: float) -> float:
	return t * STORM.SPAWN / maxf(TIMING.windup("ult_water"), 1.0)
