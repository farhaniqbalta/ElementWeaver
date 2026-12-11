extends SceneTree
## M6.4b hardening: the jelly layer's lifecycle on synthetic snapshot rows (headless, no renderer).
## Reset clears every record and pool; a reused entity slot is a new jelly; deaths stay in bounded
## pools; every enemy is drawn whatever the count; hitstop does not switch a hopping jelly to idle.

const LAYER := preload("res://enemy/jelly_layer.gd")
const IS := 12 # snapshot int stride (contract v9)
const FS := 11
const ES := 8
const EV_DIED := 3
const NAMES := ["player", "swarm", "bulwark"]

var ok := true
var layer
# The headless (dummy) renderer keeps no MultiMesh instance data: slot contents are checked only in a window
# (godot --path godot -s res://tests/jelly_layer_test.gd); cursors, records and counts are checked always.
var stores := DisplayServer.get_name() != "headless"


func _initialize() -> void:
	layer = LAYER.new()
	root.add_child(layer)
	await process_frame
	layer.set_archetypes(NAMES)
	_check_slot_reuse()
	_check_bounded_deaths()
	_check_reset()
	_check_capacity()
	_check_hitstop()
	_check_order()
	_check_hits()
	_check_sparks_bounded()
	print("JELLY LAYER %s%s" % ["OK" if ok else "FAIL", "" if stores else " (headless: slot data unchecked)"])
	quit(0 if ok else 1)


func _expect(cond: bool, what: String) -> void:
	if not cond:
		ok = false
		printerr("JELLY LAYER FAIL: ", what)


## Rows for entities: each {key: Vector2i, arch: int, pos, vel, hitstop}.
func _rows(list: Array) -> Array:
	var ints := PackedInt32Array()
	var floats := PackedFloat32Array()
	for e in list:
		ints.append_array([e.key.x, e.key.y, e.arch, 1, 10, 10, -1, 0, 0, 0, 0, e.get("hitstop", 0)])
		var v: Vector2 = e.get("vel", Vector2.ZERO)
		floats.append_array([e.pos.x, e.pos.y, e.pos.x, e.pos.y, v.x, v.y, 0.0, 14.0, 1.0, 0.0, 0.0])
	return [ints, floats]


func _deaths(keys: Array) -> PackedInt32Array:
	var ev := PackedInt32Array()
	for k in keys:
		ev.append_array([EV_DIED, k.x, k.y, 0, 0, 0, 0, 0])
	return ev


func _frame(list: Array, clock: float, died := [], events := PackedInt32Array()) -> void:
	var r := _rows(list)
	var ev := _deaths(died)
	ev.append_array(events)
	layer.update(r[0], r[1], IS, FS, 0.0, clock, ev, ES, EV_DIED, Vector2i(0, 1))


## A damage event (contract v9 EV_DAMAGED = 2): target, owner, credited (= owner), amount.
func _damage(target: Vector2i, owner: Vector2i, amount: int) -> PackedInt32Array:
	return PackedInt32Array([2, target.x, target.y, owner.x, owner.y, owner.x, owner.y, amount])


## The standard body buffer's slot n: [x px, z px, hit code, hit age].
func _slot(n: int) -> Array:
	var b: PackedFloat32Array = layer.layers.standard.buf
	var o: int = n * LAYER.STRIDE
	return [b[o + 3] * LAYER.PX, b[o + 11] * LAYER.PX, b[o + 18], b[o + 19]]


func _check_slot_reuse() -> void:
	var a := {"key": Vector2i(5, 1), "arch": 1, "pos": Vector2(100, 100)}
	_frame([a], 1.0)
	_frame([a], 1.1, [a.key]) # dies this frame (its row is still in the snapshot)
	var started: int = layer.dissolving
	var b := {"key": Vector2i(5, 2), "arch": 1, "pos": Vector2(400, 100)} # the same slot, a new generation
	_frame([b], 1.2)
	_frame([b], 1.3)
	_expect(started == 1 and layer.dissolving == 1, "one death, one dissolve (%d, %d)" % [started, layer.dissolving])
	_expect(layer.live == 1, "the reused slot is a live jelly (%d)" % layer.live)


func _check_bounded_deaths() -> void:
	var pool_before: int = layer.layers.standard.dmm.instance_count
	var motes_before: int = layer.motes.instance_count
	for f in 60: # 50 deaths a frame for a second: 3000
		var list := []
		var died := []
		for i in 50:
			var k := Vector2i(100 + i, 10 + f)
			list.append({"key": k, "arch": 1, "pos": Vector2(10 * i, 10 * f)})
			died.append(k)
		_frame(list, 2.0 + f / 60.0, died)
	_expect(layer.layers.standard.dmm.instance_count == pool_before and layer.motes.instance_count == motes_before,
		"mass deaths reuse the pools (%d, %d)" % [layer.layers.standard.dmm.instance_count, layer.motes.instance_count])
	_expect(layer.layers.standard.next < LAYER.DEATH_POOL, "the dissolve cursor stays in its pool")


func _check_reset() -> void:
	_frame([{"key": Vector2i(7, 1), "arch": 2, "pos": Vector2(50, 50)}], 30.0, [Vector2i(7, 1)])
	layer.reset()
	var stale := 0
	for v in layer.layers:
		var dmm: MultiMesh = layer.layers[v].dmm
		for i in dmm.instance_count:
			stale += int(dmm.get_instance_custom_data(i).g >= 3.0) # a slot in use
		_expect(layer.layers[v].next == 0 and layer.layers[v].mm.visible_instance_count == 0, "%s: cursor and bodies cleared" % v)
	for i in layer.motes.instance_count:
		stale += int(layer.motes.get_instance_custom_data(i).a >= 0.5)
	_expect(stale == 0 or not stores, "reset frees every dissolve and mote (%d left)" % stale)
	_expect(layer._last.is_empty() and layer.live == 0 and layer._next_mote == 0, "reset forgets the old world's entities")
	# The new world's clock restarts at 0: nothing of the old world may come back as it passes 30 s.
	_frame([], 0.0)
	_expect(layer.live == 0, "an empty new world draws nothing")


func _check_capacity() -> void:
	var list := []
	for i in 1500:
		list.append({"key": Vector2i(1000 + i, 1), "arch": 1, "pos": Vector2(i % 50, i / 50) * 30.0})
	_frame(list, 40.0)
	_expect(layer.live == 1500, "every enemy is drawn past the old capacity (%d of 1500)" % layer.live)
	_expect(layer.layers.standard.mm.instance_count >= 1500, "the body MultiMesh grew to the need")
	_frame(list.slice(0, 10), 40.1)
	_expect(layer.live == 10 and layer.layers.standard.mm.visible_instance_count == 10, "fewer enemies, fewer drawn")
	layer.reset()


func _check_hitstop() -> void:
	_frame([{"key": Vector2i(9, 1), "arch": 1, "pos": Vector2(0, 0), "vel": Vector2(120, 0), "hitstop": 3}], 50.0)
	var speed: float = layer.layers.standard.mm.get_instance_custom_data(0).g
	_expect(is_equal_approx(speed, 120.0) or not stores, "a hopping jelly in hitstop keeps its hop (speed %s; per-enemy freeze is M6.4c)" % speed)



## M6.4c: see-through bodies draw back to front (farther from the camera first: smaller ground x + y).
func _check_order() -> void:
	layer.reset()
	var list := [{"key": Vector2i(20, 1), "arch": 1, "pos": Vector2(200, 100)},
		{"key": Vector2i(21, 1), "arch": 1, "pos": Vector2(50, 50)},
		{"key": Vector2i(22, 1), "arch": 1, "pos": Vector2(100, 100)}]
	_frame(list, 60.0)
	var xs := [_slot(0)[0], _slot(1)[0], _slot(2)[0]]
	_expect(xs == [50.0, 100.0, 200.0], "bodies sorted back to front by x + y (%s)" % [xs])


## M6.4c: a damage event gives the jelly a hit: code = profile + push angle / TAU, age in seconds.
func _check_hits() -> void:
	layer.reset()
	var player := {"key": Vector2i(0, 1), "arch": 0, "pos": Vector2(0, 100)}
	var j := {"key": Vector2i(30, 1), "arch": 1, "pos": Vector2(100, 100)}
	_frame([player, j], 70.0, [], _damage(j.key, player.key, 12))
	var s := _slot(0)
	_expect(s[2] >= 1.0 and s[2] < 1.01 and s[3] == 0.0, "a standard hit pushes away from the attacker (+x: code 1.0, age 0; got %s, %s)" % [s[2], s[3]])
	_frame([player, j], 70.1)
	_expect(is_equal_approx(_slot(0)[3], 0.1), "the reaction ages with the clock (%s)" % _slot(0)[3])
	j.hitstop = 3
	_frame([player, j], 70.2)
	_expect(is_equal_approx(_slot(0)[3], 0.1), "hitstop holds the contact pose (age %s)" % _slot(0)[3])
	j.hitstop = 0
	_frame([player, j], 70.25, [], _damage(j.key, player.key, 40))
	_expect(_slot(0)[2] >= 2.0 and _slot(0)[3] == 0.0, "a powerful hit (J02) takes over (%s)" % _slot(0)[2])
	_frame([player, j], 70.3, [], _damage(j.key, player.key, 5))
	_expect(_slot(0)[2] >= 2.0 and _slot(0)[3] > 0.0, "a weaker hit never downgrades a live reaction (%s, %s)" % [_slot(0)[2], _slot(0)[3]])
	for f in 60: # a second of frames
		_frame([player, j], 70.3 + (f + 1) / 60.0)
	_expect(_slot(0)[2] == 0.0, "the reaction ends after its spring (%s)" % _slot(0)[2])
	var below := {"key": Vector2i(31, 1), "arch": 1, "pos": Vector2(0, 300)}
	_frame([player, below], 73.0, [], _damage(below.key, player.key, 12))
	var ang := fposmod(_slot(0)[2], 1.0) * TAU
	_expect(absf(ang - PI / 2.0) < 0.01, "pushed along +y from an attacker above (angle %.3f)" % ang)
	layer.reset()


## M6.4c: contact sparks come from the death motes' pool, capped per frame whatever the hit count.
func _check_sparks_bounded() -> void:
	layer.reset()
	var player := {"key": Vector2i(0, 1), "arch": 0, "pos": Vector2(0, 0)}
	var list := [player]
	var ev := PackedInt32Array()
	for i in 300:
		var k := Vector2i(200 + i, 1)
		list.append({"key": k, "arch": 1, "pos": Vector2(40 + i, 60)})
		ev.append_array(_damage(k, player.key, 30))
	_frame(list, 80.0, [], ev)
	var used: int = layer._next_mote
	_expect(used > 0 and used <= LAYER.MAX_SPARK_HITS * LAYER.SPARKS_STRONG, "sparks for 300 hits stay capped (%d motes)" % used)
	_expect(layer.layers.standard.mm.visible_instance_count == 300, "every hit jelly still drawn")
	layer.reset()
