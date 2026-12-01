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
		_check_follow_then_stay, _check_end_before_active, _check_end_after_active, _check_restarted_action, _check_idle, _check_real_strike,
		_check_crater_spawns_one, _check_height_order, _check_real_cataclysm, _check_switch, _check_real_fire]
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


func _phenomenon(name: String) -> int:
	var d := 0
	while not sim.phenomenon_info(d).is_empty():
		if sim.phenomenon_info(d).name == name:
			return d
		d += 1
	_expect(false, "no phenomenon called " + name)
	return -1


## One frame in which these fields appear. Each: [phenomenon name, position, angle, index].
func _spawn_fields(layer, specs: Array) -> void:
	var events := PackedInt32Array()
	var buffer := PackedFloat32Array()
	for spec in specs:
		var def := _phenomenon(spec[0])
		var at: Vector2 = spec[1]
		events.append_array(PackedInt32Array([6, spec[3], 0, -1, -1, -1, -1, def]))
		buffer.append_array(PackedFloat32Array([spec[3], 0, def, 0, at.x, at.y, at.x, at.y, 30, 20, 0, 0, spec[2], 0]))
	layer.update_frame(1.0 / 60.0, events, PackedInt32Array(), PackedFloat32Array(), buffer)


func _check_crater_spawns_one() -> void:
	var made := _make_layer()
	var layer = made[0]
	_spawn_fields(layer, [["cataclysm", Vector2(500, 500), 0.0, 1], ["fault_line", Vector2(620, 500), PI / 2, 2]])
	_expect(layer.eruptions.is_empty(), "a source or a fault line is not an eruption")
	_spawn_fields(layer, [["crater", Vector2(620, 500), 0.0, 3]])
	_expect(layer.eruptions.size() == 1, "a crater is one eruption (%d)" % layer.eruptions.size())
	_expect(layer.eruptions[0].position.is_equal_approx(layer.to_world(Vector2(620, 500))), "where the crater is")
	_expect(layer.rendering(), "and the layer renders it")
	layer.reset()
	_expect(layer.eruptions.is_empty() and layer.stage.get_child_count() == 0, "reset drops it")
	made[1].free()
	finished += 1


func _check_height_order() -> void:
	var made := _make_layer()
	var layer = made[0]
	_spawn_fields(layer, [["crater", Vector2(620, 500), 0.0, 1]])
	_expect(is_equal_approx(layer.eruptions[0].order, 0.32), "unknown cast: middle height")
	_spawn_fields(layer, [["cataclysm", Vector2(500, 500), 0.0, 2]])
	_spawn_fields(layer, [["crater", Vector2(620, 500), 0.0, 3], ["crater", Vector2(1280, 500), 0.0, 4]])
	_expect(is_equal_approx(layer.eruptions[1].order, 0.0) and is_equal_approx(layer.eruptions[2].order, 1.0),
		"first and last along the path (%s, %s)" % [layer.eruptions[1].order, layer.eruptions[2].order])
	_spawn_fields(layer, [["cataclysm", Vector2(500, 500), PI / 2, 5]])
	_spawn_fields(layer, [["crater", Vector2(500, 1280), PI / 2, 6]])
	_expect(is_equal_approx(layer.eruptions[3].order, 1.0), "the path turns with the aim (%s)" % layer.eruptions[3].order)
	_spawn_fields(layer, [["cataclysm", Vector2(500, 900), 0.0, 7]])
	_spawn_fields(layer, [["crater", Vector2(1280, 500), 0.0, 8]])
	_expect(is_equal_approx(layer.eruptions[4].order, 1.0), "an overlapping cast does not steal an earlier cast's eruption (%s)" % layer.eruptions[4].order)
	made[1].free()
	finished += 1


## Several casts from the real benchmark workload (it casts the Earth ultimate every 12 s).
func _check_real_cataclysm() -> void:
	var made := _make_layer()
	var layer = made[0]
	var crater := _phenomenon("crater")
	sim.start_workload("ult500_ea", 42)
	var craters := 0
	var seen := {}
	var orders := []
	for i in 2400:
		sim.advance(1.0 / 60.0)
		var events: PackedInt32Array = sim.drain_events()
		for e in range(0, events.size(), 8):
			craters += int(events[e] == 6 and events[e + 7] == crater)
		layer.update_frame(1.0 / 60.0, events, sim.entity_ints(), sim.entity_floats(), sim.phenomena_buffer())
		for node in layer.eruptions:
			if not seen.has(node.get_instance_id()):
				seen[node.get_instance_id()] = true
				orders.append(node.order)
	_expect(craters > 10 and seen.size() == craters, "one eruption per crater (%d of %d)" % [seen.size(), craters])
	_expect(orders.count(0.32) == 0, "every crater finds its cast (%d did not)" % orders.count(0.32))
	_expect(orders.max() >= 0.99 and orders.min() <= 0.01, "heights span the path (%s to %s)" % [orders.min(), orders.max()])
	made[1].free()
	finished += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _viewports(node: Node) -> int:
	return node.find_children("*", "SubViewport", true, false).size()


## The developer switch on the real main scene, plus the benchmark options.
func _check_switch() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(2)
	_expect(main.earth_layer == null and _viewports(main) == 0, "off by default, with no 3D nodes")
	_expect(main.earth_button != null and main.earth_button.text == "VFX: Off", "the dev toolbar has the switch")
	main.earth_button.pressed.emit()
	var layer: Node2D = main.earth_layer
	_expect(layer != null and main.earth_button.text == "VFX: On", "the button turns it on")
	_expect(layer.show_behind_parent, "below telegraphs and HUD")
	var discs: Array = main.get_children().filter(func(c: Node) -> bool: return c is MultiMeshInstance2D)
	_expect(discs.size() == 2 and discs.all(func(c: Node) -> bool: return c.get_index() < layer.get_index()), "above the discs")
	main.sim.set_player_elements(PackedStringArray(["earth", "air"]))
	main._stop()
	await _frames(3)
	await _strike(main)
	_expect(layer.beats.size() == 1 and layer.rendering(), "a Strike in the running game shows a beat")
	main._restart()
	_expect(layer.beats.is_empty() and layer.eruptions.is_empty() and layer.stage.get_child_count() == 0, "restart clears effects")
	await _frames(3)
	await _strike(main)
	main.earth_button.pressed.emit()
	_expect(main.earth_layer == null and main.earth_button.text == "VFX: Off", "and off again, mid-effect")
	await _frames(2)
	_expect(_viewports(main) == 0, "leaving no 3D nodes")
	main._set_earth_vfx(true)
	main.bench_mode = "horde"
	main.bench_only = PackedStringArray(["horde500_ea", "ult500_ea"])
	main._start_bench()
	var names: Array = main.bench_phases.map(func(p: Array) -> String: return p[0])
	_expect(names.size() == 6 and names.all(func(n: String) -> bool: return n in main.bench_only), "bench-only filters workloads (%s)" % [names])
	_expect(" earth_vfx=on" in main.bench_lines[0], "the header says the effects were on")
	main.free()
	finished += 1


## Fire Strikes in the running game: a beat, then the finisher's wave and heat patch.
func _check_real_fire() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(2)
	main.set_process(false)
	main.sim.set_player_elements(PackedStringArray(["fire", "water"]))
	main._stop()
	var layer = load(LAYER).new()
	layer.setup(main.sim)
	main.add_child(layer)
	var strike := -1
	for i in main.sim.slot_count():
		if main.sim.slot_name(i) == "strike":
			strike = i
	var seen := {"stages": {}, "waves": 0, "patches": 0, "fire": false}
	for t in 110:
		if t in [0, 10, 22]:
			main.sim.submit_slot_press(strike, Vector2.RIGHT)
			main.sim.submit_slot_release(strike)
		main.sim.advance(1.0 / 60.0)
		layer.update_frame(1.0 / 60.0, main.sim.drain_events(), main.sim.entity_ints(), main.sim.entity_floats(), main.sim.phenomena_buffer())
		for cast in layer._live.casts:
			seen.stages[cast.stage] = true
		seen.waves = maxi(seen.waves, layer._live.waves.size())
		seen.patches = maxi(seen.patches, layer._live.patches.size())
		seen.fire = seen.fire or layer.fire != null
	_expect(seen.stages.size() == 3, "all three Fire Strikes were seen (%s)" % [seen.stages.keys()])
	_expect(seen.waves == 1 and seen.patches == 1, "the finisher leaves one wave and one heat patch (%d, %d)" % [seen.waves, seen.patches])
	_expect(seen.fire and layer.rendering(), "the flames are drawn")
	layer.reset()
	_expect(layer.fire == null and layer.stage.get_child_count() == 0, "reset clears them")
	main.free()
	finished += 1


func _strike(main) -> void:
	for i in main.sim.slot_count():
		if main.sim.slot_name(i) == "strike":
			main._on_slot_pressed(i, Vector2.RIGHT)
			main._on_slot_released(i)
	await _frames(4)


func _expect(cond: bool, what: String) -> void:
	if not cond:
		ok = false
		print("  FAIL: %s" % what)
