extends SceneTree
## M6.4e step 2: the ranged effects on synthetic records, headless.
## 1. Tracker: casts and shots follow the player's action and the field records; a shot ends where
##    the core says, with its burst's radius; an interrupted cast leaves nothing.
## 2. Earth: three stones rise and orbit, each shot throws one, it flies on the record and shatters at
##    the burst's radius; the rest crumble when the combo stops; a pause holds everything.
## 3. Air: wind gathers during the cast, the stream rides its record, the ring spreads to the burst's
##    radius, a pause holds the wind, and it all dies away.
## 4. Water: water gathers in the palm, the stream's head is on the record and its tail in the hand, the
##    crown, ring and puddle are where the core ended it, as wide as the burst; then it is all gone.
## 5. Fire: fire gathers in the palm, the blast's head is on the record with a body behind it, the strike
##    bursts, scorches and throws sparks into the shared flame system, which stays drawn while it burns.

const SHOTS := "res://vfx/ranged/shots.gd"
const NAMES := {0: "fire_shot", 1: "fire_shot_big", 2: "fire_shot_burst", 3: "water_shot", 4: "water_shot_big", 5: "water_shot_burst",
	6: "earth_shot", 7: "earth_shot_big", 8: "earth_shot_burst", 9: "air_shot", 10: "air_shot_big", 11: "air_shot_burst"}
const FIRST := {"fire": 0, "water": 3, "earth": 6, "air": 9}
const AT := Vector2(600, 600)
var ok := true
var done := 0 # checks that ran to their end: a script error only leaves its function


func _initialize() -> void:
	await process_frame
	_check_tracker()
	_check_earth()
	_check_air()
	_check_water()
	_check_fire()
	_expect(done == 5, "every check ran (%d)" % done)
	print("RANGED VFX %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("RANGED VFX FAIL: ", what)
		ok = false
	return cond


func _player(action := "", t := 0, serial := -1) -> Dictionary:
	return {"action": action, "phase": 1, "t": t, "pos": AT, "prev": AT, "aim": Vector2.RIGHT, "aim_point": AT + Vector2(300, 0),
		"serial": serial, "manips": [], "spawned": {}, "ended": {}}


## One phenomena record (snapshot v9, stride 14) moving `step` px a tick along +X.
func _rec(key: Vector2i, def: int, pos: Vector2, step: float, radius: float, age: float) -> PackedFloat32Array:
	step = step if age > 0 else 0.0 # a new shot has not moved yet, as in the core
	return PackedFloat32Array([key.x, key.y, def, 0, pos.x, pos.y, pos.x - step, pos.y, radius, 40 - age, age, 0, 0.0, 0])


## Plays one whole shot: the windup, `flight` ticks at `step` px from 20 px ahead, a hit. Calls
## `each` after every tick with the tick; returns the tick it ended on.
func _shoot(fx, el: String, n: int, tick: int, w: int, flight: int, splash: float, each := Callable()) -> int:
	var action := "%s_ranged_%d" % [el, n]
	var def: int = FIRST[el] + (1 if n == 3 else 0)
	var step := 9.0 if n == 3 else 12.0
	var key := Vector2i(n, tick)
	for t in w:
		fx.update(PackedFloat32Array(), NAMES, _player(action, t, tick), float(tick + t))
		if each.is_valid():
			each.call(tick + t)
	for a in flight:
		var p := _player(action, w, tick) if a < 10 else _player()
		if a == 0:
			p.spawned = {key: {"action": tick, "parent": Vector2i(-1, -1), "mine": true}}
		fx.update(_rec(key, def, AT + Vector2(20 + step * a, 0), step, 18.0, a), NAMES, p, float(tick + w + a))
		if each.is_valid():
			each.call(tick + w + a)
	var end := tick + w + flight
	var last := _player()
	last.ended = {key: {"reason": 1, "pos": AT + Vector2(20 + step * flight, 0)}}
	var burst := PackedFloat32Array()
	if splash > 0.0:
		last.spawned = {Vector2i(90, tick): {"action": -1, "parent": key, "mine": false}}
		burst = _rec(Vector2i(90, tick), FIRST[el] + 2, AT + Vector2(20 + step * flight, 0), 0.0, splash, 0)
	fx.update(burst, NAMES, last, float(end))
	if each.is_valid():
		each.call(end)
	return end


func _check_tracker() -> void:
	var fx = load(SHOTS).new()
	fx.element = "fire"
	root.add_child(fx)
	fx.update(PackedFloat32Array(), NAMES, _player("fire_ranged_2", 3, 7), 103.0)
	_expect(fx.cast.n == 2 and is_equal_approx(fx.cast.t, 3.0) and fx.cast.w == 6, "the cast follows the action (%s)" % fx.cast)
	fx.update(PackedFloat32Array(), NAMES, _player(), 104.0)
	_expect(fx.cast.is_empty() and fx.count() == 0, "an interrupted cast leaves nothing")
	fx.update(PackedFloat32Array(), NAMES, _player("water_ranged_1", 3, 8), 105.0)
	_expect(fx.cast.is_empty(), "another element's cast is not its own")
	var end := _shoot(fx, "fire", 3, 200, 16, 20, 70.0)
	var s: Dictionary = fx.shots.values()[0]
	_expect(s.n == 3 and s.ended == float(end) and s.hit, "the shot ended on the core's tick (%s)" % s)
	_expect(s.pos.distance_to(AT + Vector2(200, 0)) < 0.01, "at the core's end position (%s)" % s.pos)
	_expect(is_equal_approx(s.splash, 70.0), "with its burst's radius (%s)" % s.splash)
	_expect(s.from.distance_to(AT + Vector2(fx.HAND, 0)) < 0.01, "from the hand (%s)" % s.from)
	_expect(fx.count() == 1 and fx.dissipating() == 1, "it dissipates")
	fx.update(PackedFloat32Array(), NAMES, _player(), end + fx.after + 1.0)
	_expect(fx.count() == 0, "then it is gone")
	# two at once, half a tick in
	var both := _rec(Vector2i(1, 0), 0, AT + Vector2(100, 0), 12, 12, 5) + _rec(Vector2i(2, 0), 0, AT + Vector2(40, 0), 12, 12, 0)
	fx.update(both, NAMES, _player(), 400.5)
	_expect(fx.shots.size() == 2, "two shots at once")
	_expect(fx.shots[Vector2i(1, 0)].pos.distance_to(AT + Vector2(94, 0)) < 0.01, "drawn between ticks (%s)" % fx.shots[Vector2i(1, 0)].pos)
	# gone without an end event (dropped frames): it fades where it was
	fx.update(PackedFloat32Array(), NAMES, _player(), 402.0)
	_expect(fx.dissipating() == 2 and not fx.shots[Vector2i(1, 0)].hit, "a lost record fades")
	fx.reset()
	_expect(fx.count() == 0, "reset clears it")
	fx.free()
	done += 1


func _game(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z) * 64.0


func _check_earth() -> void:
	var fx = load("res://vfx/ranged/earth_shots.gd").new()
	root.add_child(fx)
	var seen := {"most": 0, "off": 0.0}
	var watch := func(tick: int) -> void:
		seen.most = maxi(seen.most, fx._nodes.filter(func(n): return n.visible).size())
		for s in fx.shots.values():
			if s.ended < 0.0:
				var near := INF
				for node in fx._nodes:
					if node.visible:
						near = minf(near, _game(node).distance_to(s.pos))
				seen.off = maxf(seen.off, near)
	var end := _shoot(fx, "earth", 1, 100, 9, 18, 56.0, watch)
	_expect(seen.most == 3, "three stones (%d)" % seen.most)
	_expect(seen.off < 1.0, "the thrown stone is on its record (%.2f px off)" % seen.off)
	_expect(fx.ring.filter(func(r): return r >= 0.0).size() == 2, "two still orbit")
	_expect(fx._marks.any(func(m): return m.wave == 56.0 and m.at.distance_to(AT + Vector2(20 + 18 * 12, 0)) < 0.01), "it shatters at the core's end, 56 px wide")
	var held: Transform3D = fx._nodes[0].transform
	fx.update(PackedFloat32Array(), NAMES, _player(), float(end))
	_expect(fx._nodes[0].transform == held, "a pause holds it")
	for t in 40:
		fx.update(PackedFloat32Array(), NAMES, _player(), float(end + 1 + t))
	_expect(fx.ring.max() < 0.0, "unthrown stones crumble")
	for t in 80:
		fx.update(PackedFloat32Array(), NAMES, _player(), float(end + 41 + t))
	_expect(fx.count() == 0 and fx._bits.is_empty(), "nothing is left (%d)" % fx.count())
	# a whole combo throws all three
	var at := 1000
	for n in [1, 2, 3]:
		at = _shoot(fx, "earth", n, at, 16 if n == 3 else 9, 5, 56.0)
	_expect(fx.ring.max() < 0.0, "the combo throws all three")
	fx.reset()
	_expect(fx.count() == 0, "reset clears Earth")
	fx.free()
	done += 1


func _check_air() -> void:
	var holder := Node3D.new() # air_fx's air_root: 1 unit = 100 px, heights x 0.6
	holder.scale = Vector3(1.0, 0.6, 1.0) * (100.0 / 64.0)
	root.add_child(holder)
	var fx = load("res://vfx/ranged/air_shots.gd").new()
	holder.add_child(fx)
	var seen := {"gather": 0, "off": 0.0, "ring": 0.0, "most": 0}
	var watch := func(tick: int) -> void:
		seen.most = maxi(seen.most, fx.tracers.size())
		if not fx.cast.is_empty() and fx.cast.t < fx.cast.w:
			seen.gather = maxi(seen.gather, fx.tracers.filter(func(tr): return tr.kind == fx.CAST and tr.age > 0.0).size())
		for s in fx.shots.values():
			if s.ended < 0.0 and s.has("r"):
				seen.off = maxf(seen.off, Vector2(fx._head(s).x, fx._head(s).z).distance_to(s.pos / 100.0) * 100.0)
			elif s.ended >= 0.0 and s.hit:
				for tr in fx.tracers:
					if tr.kind == fx.RING and tr.age > 0.0:
						seen.ring = maxf(seen.ring, Vector2(tr.p.x, tr.p.z).distance_to(s.pos / 100.0) * 100.0)
	var end := _shoot(fx, "air", 3, 100, 16, 20, 100.0, watch)
	_expect(seen.gather > 5, "wind gathers during the cast (%d)" % seen.gather)
	_expect(seen.off < 0.5, "the stream rides its record (%.2f px off)" % seen.off)
	for t in 30:
		fx.update(PackedFloat32Array(), NAMES, _player(), float(end + 1 + t))
		watch.call(end + 1 + t)
	_expect(seen.ring > 70.0 and seen.ring < 160.0, "the ring spreads to the 100 px burst (%.0f px)" % seen.ring)
	var held: Vector3 = fx.tracers[0].p
	fx.update(PackedFloat32Array(), NAMES, _player(), float(end + 30.5))
	_expect(fx.tracers[0].p == held, "a pause holds the wind")
	_expect(fx._mesh.get_surface_count() == 1, "the wind is drawn")
	for t in 80:
		fx.update(PackedFloat32Array(), NAMES, _player(), float(end + 31 + t))
	_expect(fx.count() == 0 and fx._mesh.get_surface_count() == 0, "it dies away (%d)" % fx.count())
	var at := 1000 # a whole combo, then more, stays within the cap
	for n in [1, 2, 3, 1, 2, 3]:
		at = _shoot(fx, "air", n, at, 16 if n == 3 else 6, 30, 100.0 if n == 3 else 0.0, watch)
	_expect(seen.most <= fx.MAX_TRACERS, "within the cap (%d)" % seen.most)
	fx.reset()
	_expect(fx.count() == 0, "reset clears Air")
	holder.free()
	done += 1


func _check_water() -> void:
	var fx = load("res://vfx/ranged/water_shots.gd").new()
	root.add_child(fx)
	var seen := {"ball": false, "off": 0.0, "tail": 0.0, "crown": false, "ring": 0.0, "body": 0.0}
	var watch := func(tick: int) -> void:
		seen.ball = seen.ball or fx._ball.stream.visible
		for i in fx.shots.size():
			var s: Dictionary = fx.shots.values()[i]
			var set: Dictionary = fx._sets[i]
			var p: ShaderMaterial = set.stream.material_override
			if s.ended < 0.0:
				seen.body = maxf(seen.body, (p.get_shader_parameter("head") - p.get_shader_parameter("tail")) * 64.0 if set.stream.visible else 0.0)
			if s.ended < 0.0 and set.stream.visible:
				var tip: Vector3 = set.stream.transform * Vector3(p.get_shader_parameter("head"), 0, 0)
				seen.off = maxf(seen.off, Vector2(tip.x, tip.z).distance_to(s.pos / 64.0) * 64.0)
				if s.travelled < fx.BODY[s.n - 1]:
					seen.tail = maxf(seen.tail, p.get_shader_parameter("tail"))
			if s.hit and set.crown.visible:
				seen.crown = set.crown.global_position.distance_to(Vector3(s.pos.x, 0, s.pos.y) / 64.0) < 0.01
				var ring: Vector4 = set.floor.material_override.get_shader_parameter("ring")
				seen.ring = maxf(seen.ring, ring.z * 64.0)
	var end := _shoot(fx, "water", 3, 100, 16, 30, 70.0, watch)
	for t in 40:
		fx.update(PackedFloat32Array(), NAMES, _player(), float(end + 1 + t))
		watch.call(end + 1 + t)
	_expect(seen.ball, "water gathers in the palm")
	_expect(seen.off < 0.5, "the stream's head is on its record (%.2f px off)" % seen.off)
	_expect(seen.tail == 0.0, "its tail stays in the hand until it has flowed out (%.2f)" % seen.tail)
	_expect(seen.body > 150.0, "the torrent's body is drawn, about 290 px long (%.0f px)" % seen.body)
	_expect(seen.crown, "the crown is on the core's end")
	_expect(seen.ring > 60.0 and seen.ring <= 70.0, "the ring opens to the 70 px burst (%.0f px)" % seen.ring)
	var bent := {"n": 1, "reach": 300.0 / 64.0} # R01 curving onto someone 300 px ahead, as Water 20 does
	_expect(absf(fx.arc(bent, bent.reach / 2.0) + 2.0 * (0.2 + 0.07 * bent.reach)) < 0.01 and absf(fx.arc(bent, bent.reach)) < 0.01,
		"R01 bends left (%.2f) and comes back onto its line at the target (%.2f)" % [fx.arc(bent, bent.reach / 2.0), fx.arc(bent, bent.reach)])
	for t in 60:
		fx.update(PackedFloat32Array(), NAMES, _player(), float(end + 41 + t))
	_expect(fx.count() == 0 and fx._sets.all(func(set): return not set.stream.visible and not set.floor.visible), "it is all gone (%d)" % fx.count())
	fx.reset()
	fx.free()
	done += 1


func _check_fire() -> void:
	var flame = load("res://vfx/fire/flame.gd").new()
	root.add_child(flame)
	var fx = load("res://vfx/ranged/fire_shots.gd").new()
	fx.flame = flame
	root.add_child(fx)
	var seen := {"ball": 0.0, "off": 0.0, "body": 0.0, "guests": 0, "burst": false}
	var watch := func(tick: int) -> void:
		if fx._cast.visible:
			seen.ball = maxf(seen.ball, fx._cast.material_override.get_shader_parameter("gather"))
		seen.guests = maxi(seen.guests, flame.guests)
		for i in fx.shots.size():
			var s: Dictionary = fx.shots.values()[i]
			var p: ShaderMaterial = fx._blasts[i].material_override
			if s.ended < 0.0:
				var o: Vector3 = p.get_shader_parameter("origin")
				var d: Vector2 = p.get_shader_parameter("dir")
				var tip: Vector2 = Vector2(o.x, o.z) * 64.0 + d * p.get_shader_parameter("head") * 64.0
				seen.off = maxf(seen.off, tip.distance_to(s.pos))
				seen.body = maxf(seen.body, p.get_shader_parameter("body") * 64.0)
			elif p.get_shader_parameter("age") >= 0.0 and fx._blasts[i].visible:
				seen.burst = true
	var end := _shoot(fx, "fire", 3, 100, 16, 30, 70.0, watch)
	for t in 30:
		fx.update(PackedFloat32Array(), NAMES, _player(), float(end + 1 + t))
		watch.call(end + 1 + t)
	_expect(seen.ball > 0.1, "fire gathers in the palm (%.2f)" % seen.ball)
	_expect(seen.off < 0.5, "the blast's head is on its record (%.2f px off)" % seen.off)
	_expect(seen.body > 100.0, "a body of flame trails the head (%.0f px)" % seen.body)
	_expect(seen.burst, "the strike bursts")
	_expect(flame.marks.size() == 1 and flame.embers.size() >= 40, "it scorches and throws sparks (%d marks, %d sparks)" % [flame.marks.size(), flame.embers.size()])
	_expect(seen.guests > 0, "the flame buffer is kept drawing while it burns")
	for t in 60:
		fx.update(PackedFloat32Array(), NAMES, _player(), float(end + 31 + t))
	_expect(fx.count() == 0 and flame.guests == 0 and fx._blasts.all(func(b): return not b.visible), "it is all gone (%d)" % fx.count())
	fx.reset()
	fx.free()
	flame.free()
	done += 1
