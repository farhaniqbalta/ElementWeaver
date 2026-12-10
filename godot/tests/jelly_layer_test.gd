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


func _frame(list: Array, clock: float, died := []) -> void:
	var r := _rows(list)
	layer.update(r[0], r[1], IS, FS, 0.0, clock, _deaths(died), ES, EV_DIED, Vector2i(0, 1))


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
