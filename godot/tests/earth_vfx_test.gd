extends SceneTree
## The Earth VFX trial layer (M6.5), headless, dev build, run with --fixed-fps 60.

const LAYER := "res://vfx/earth/earth_layer.gd"
const BEAT := "res://vfx/earth/seismic_beat.gd"
const ACTOR := Vector2i(1, 0)

var ok := true
var finished := 0 # checks that ran to the end: a script error aborts one silently
var sim


func _initialize() -> void:
	sim = ClassDB.instantiate("Sim")
	var checks: Array[Callable] = [_check_alignment, _check_beat_parts, _check_beat_cues_are_its_own, _check_hitstop_holds,
		_check_follow_then_stay, _check_end_before_active, _check_end_after_active, _check_restarted_action, _check_idle, _check_real_strike]
	for check in checks:
		await check.call()
	_expect(finished == checks.size(), "every check ran to the end")
	print("EARTH VFX %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


## A layer in an empty 2D world, plus that world.
func _make_layer() -> Array:
	var world := Node2D.new()
	root.add_child(world)
	var layer = load(LAYER).new()
	layer.setup(sim)
	world.add_child(layer)
	return [layer, world]


func _nothing(layer, delta := 0.0) -> void:
	layer.update_frame(delta, PackedInt32Array(), PackedInt32Array(), PackedFloat32Array(), PackedFloat32Array())


func _check_alignment() -> void:
	var made := _make_layer()
	var layer = made[0]
	var world: Node2D = made[1]
	var camera := Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 2400
	camera.limit_bottom = 1600
	world.add_child(camera)
	await process_frame # the tree is not live yet during _initialize
	camera.make_current()
	var views := {} # distinct canvas transforms actually tested
	for size in [Vector2i(1366, 1024), Vector2i(1194, 834)]:
		root.size = size
		# An open spot with a shake offset, then a corner where the limits clamp the camera.
		for view in [[Vector2(1200, 800), Vector2(9, -6)], [Vector2.ZERO, Vector2.ZERO]]:
			camera.position = view[0]
			camera.offset = view[1]
			await process_frame
			camera.force_update_scroll()
			_nothing(layer)
			await process_frame
			var seen := world.get_viewport()
			views[seen.get_canvas_transform().origin] = true
			var centre: Vector2 = seen.get_canvas_transform().affine_inverse() * seen.get_visible_rect().get_center()
			for p in [centre, centre + Vector2(400, -300), centre + Vector2(-500, 350)]:
				var shown: Vector2 = layer.canvas_point(layer.to_world(p))
				_expect(shown.distance_to(p) <= 1.5, "ground lines up at %s %s: shown %s" % [size, p, shown])
				_expect(layer.canvas_point(layer.to_world(p) + Vector3.UP).y < shown.y - 20.0, "height shows upward")
	_expect(views.size() >= 3, "the camera really moved between cases (%s)" % [views.keys()])
	for aim in [Vector2.UP, Vector2.RIGHT, Vector2(-1, 1).normalized()]:
		var forward: Vector3 = Basis(Vector3.UP, layer.yaw_for(aim)) * Vector3.FORWARD
		_expect(forward.is_equal_approx(Vector3(aim.x, 0, aim.y)), "aim %s gives forward %s" % [aim, forward])
	world.free()
	finished += 1


func _action(name: String) -> int:
	for a in 64:
		if sim.action_name(a) == name:
			return a
	_expect(false, "no action called " + name)
	return -1


func _started(action: int) -> PackedInt32Array:
	return PackedInt32Array([4, ACTOR.x, ACTOR.y, 0, 2, -1, -1, action])


## One frame for one actor. phase: 1 windup, 2 active, 3 recovery; action -1 = idle.
func _feed(layer, action: int, phase: int, tick: int, pos := Vector2(500, 500), aim := Vector2.RIGHT, events := PackedInt32Array(), delta := 1.0 / 60.0) -> void:
	var ints := PackedInt32Array([ACTOR.x, ACTOR.y, 0, 0, 100, 100, action, phase, tick, 2, 0, 0])
	var floats := PackedFloat32Array([pos.x, pos.y, pos.x, pos.y, 0, 0, 0, 14, aim.x, aim.y, 0])
	layer.update_frame(delta, events, ints, floats, PackedFloat32Array())


## A layer with beat `n` just started.
func _with_beat(n: int) -> Array:
	var made := _make_layer()
	var action := _action("earth_strike_%d" % n)
	_feed(made[0], action, 1, 0, Vector2(500, 500), Vector2.RIGHT, _started(action))
	_expect(made[0].beats.size() == 1, "strike %d starts a beat" % n)
	return [made[0], made[1], action]


func _emitters(node: Node) -> int:
	return node.get_children().filter(func(c: Node) -> bool: return c is CPUParticles3D).size()


func _meshes(node: Node) -> int:
	return node.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D).size()


func _check_beat_parts() -> void:
	for spec in [[1, 3, 0], [2, 5, 0], [3, 14, 1]]:
		var made := _with_beat(spec[0])
		var node: Node = made[0].beats[0].node
		_expect(_emitters(node) == spec[1], "beat %d builds %d rock emitters, got %d" % [spec[0], spec[1], _emitters(node)])
		_expect(_meshes(node) == spec[2], "beat %d builds %d ring meshes, got %d" % [spec[0], spec[2], _meshes(node)])
		made[1].free()
	finished += 1


func _check_beat_cues_are_its_own() -> void:
	var made := _make_layer()
	var node = load(BEAT).new()
	node.beat = 2
	made[0].stage.add_child(node)
	_expect(is_equal_approx(node.spike_tick(1, 4), 4.0) and is_equal_approx(node.spike_tick(2, 0), 13.0) and is_equal_approx(node.spike_tick(3, 9), 34.0), "spike ticks keep the lab numbers")
	node.advance_to(node.spike_tick(2, 0))
	node.advance_to(21.0)
	_expect(_emitters(node) == 5, "beat 2 plays no burst of beat 1 (%d emitters)" % _emitters(node))
	node.advance_to(22.0)
	_expect(_emitters(node) == 15, "the eruption adds 5 bursts of dust and gravel (%d)" % _emitters(node))
	node.advance_to(60.0)
	_expect(_emitters(node) == 15, "beat 2 plays no cue of beat 3 (%d)" % _emitters(node))
	made[1].free()
	finished += 1


func _check_hitstop_holds() -> void:
	var made := _with_beat(1)
	for i in 30:
		_feed(made[0], made[2], 2, 8)
	_expect(made[0].beats.size() == 1 and is_equal_approx(made[0].beats[0].tick, 8.0), "a frozen action tick holds the beat")
	made[1].free()
	finished += 1


func _check_follow_then_stay() -> void:
	var made := _with_beat(1)
	var layer = made[0]
	var node: Node3D = layer.beats[0].node
	_feed(layer, made[2], 1, 3, Vector2(600, 520), Vector2.DOWN)
	_expect(node.position.is_equal_approx(layer.to_world(Vector2(600, 520))), "follows during windup")
	_expect(is_equal_approx(node.rotation.y, layer.yaw_for(Vector2.DOWN)), "turns with the aim")
	_feed(layer, made[2], 2, 8, Vector2(620, 530), Vector2.DOWN)
	_expect(node.position.is_equal_approx(layer.to_world(Vector2(620, 530))), "follows during active")
	_feed(layer, made[2], 3, 15, Vector2(900, 900), Vector2.UP)
	_expect(node.position.is_equal_approx(layer.to_world(Vector2(620, 530))), "stays put in recovery")
	made[1].free()
	finished += 1


func _check_end_before_active() -> void:
	var made := _with_beat(1)
	_feed(made[0], made[2], 1, 4)
	_feed(made[0], -1, 0, 0)
	_expect(made[0].beats.is_empty(), "an action that ends in windup removes its beat")
	made[1].free()
	made = _with_beat(1)
	_feed(made[0], made[2], 1, 4)
	made[0].update_frame(1.0 / 60.0, PackedInt32Array(), PackedInt32Array(), PackedFloat32Array(), PackedFloat32Array())
	_expect(made[0].beats.is_empty(), "so does an actor that disappears")
	await process_frame
	_expect(made[0].stage.get_child_count() == 0, "and nothing is left on the stage")
	made[1].free()
	finished += 1


func _check_end_after_active() -> void:
	var made := _with_beat(1)
	var layer = made[0]
	_feed(layer, made[2], 2, 12)
	_feed(layer, _action("earth_strike_2"), 1, 0) # replaced without its start event: still ends beat 1
	_expect(layer.beats.size() == 1 and not layer.beats[0].attached, "a cancel after the active phase lets the beat finish")
	var before: float = layer.beats[0].tick
	for i in 30:
		_feed(layer, -1, 0, 0)
	_expect(layer.beats.size() == 1 and is_equal_approx(layer.beats[0].tick, before + 30.0), "it runs on at 60 ticks a second")
	for i in 130:
		_feed(layer, -1, 0, 0)
	_expect(layer.beats.is_empty(), "and is freed after its tail")
	made[1].free()
	finished += 1


func _check_restarted_action() -> void:
	var made := _with_beat(1)
	var layer = made[0]
	_feed(layer, made[2], 2, 10)
	var first: Node = layer.beats[0].node
	_feed(layer, made[2], 1, 0, Vector2(500, 500), Vector2.RIGHT, _started(made[2]))
	_expect(layer.beats.size() == 2 and not layer.beats[0].attached and layer.beats[1].attached, "a restart detaches the old beat")
	_expect(layer.beats[0].node == first and layer.beats[1].node != first, "and builds a new one")
	made[1].free()
	finished += 1


func _check_idle() -> void:
	var made := _make_layer()
	_nothing(made[0])
	_expect(not made[0].rendering(), "an empty layer renders nothing")
	var action := _action("earth_strike_1")
	_feed(made[0], action, 1, 0, Vector2(500, 500), Vector2.RIGHT, _started(action))
	_expect(made[0].rendering(), "an effect turns rendering on")
	made[0].reset()
	_nothing(made[0])
	_expect(made[0].beats.is_empty() and not made[0].rendering(), "reset clears effects and rendering")
	made[1].free()
	finished += 1


## The real game's events and buffers, not hand-built ones.
func _check_real_strike() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.set_process(false) # this test drains the events itself
	main.sim.set_player_elements(PackedStringArray(["earth", "air"]))
	main._stop()
	var layer = load(LAYER).new()
	layer.setup(main.sim)
	main.add_child(layer)
	var strike := -1
	for i in main.sim.slot_count():
		if main.sim.slot_name(i) == "strike":
			strike = i
	main.sim.submit_slot_press(strike, Vector2.RIGHT)
	main.sim.submit_slot_release(strike)
	var names := []
	var most := 0
	for i in 20:
		main.sim.advance(1.0 / 60.0)
		layer.update_frame(1.0 / 60.0, main.sim.drain_events(), main.sim.entity_ints(), main.sim.entity_floats(), main.sim.phenomena_buffer())
		most = maxi(most, layer.beats.size())
		if layer.beats.size() == 1 and names.is_empty():
			names.append(main.sim.action_name(layer.beats[0].action))
	_expect(most == 1 and names == ["earth_strike_1"], "one real Strike starts one beat (%d, %s)" % [most, names])
	_expect(layer.beats.size() == 1 and layer.beats[0].tick >= 12.0, "and the beat follows it into the active phase")
	main.free()
	finished += 1


func _expect(cond: bool, what: String) -> void:
	if not cond:
		ok = false
		print("  FAIL: %s" % what)
