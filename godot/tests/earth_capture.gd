extends SceneTree
## Evidence for the Earth VFX trial. Runs the real main scene in a window (Mobile renderer).
##   Godot --path godot --fixed-fps 60 -s res://tests/earth_capture.gd -- --probe --out=<dir>
##   Godot --path godot --fixed-fps 60 --write-movie <file.avi> -s res://tests/earth_capture.gd -- --demo

var main
var layer
var out := "user://"
var _tick := -1
var _stalled := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frame()
	await _frame()
	if "--probe" in OS.get_cmdline_user_args():
		await _probe()
	if "--demo" in OS.get_cmdline_user_args():
		await _demo()
	if "--fire" in OS.get_cmdline_user_args():
		await _fire()
	quit()


## One frame with the sim kept running: a scripted window may never have focus.
func _frame() -> void:
	await process_frame
	if main.sim:
		# Unpause only after a real stall: every set_paused call drops queued input and
		# the clock's backlog, so calling it each frame freezes the game.
		_stalled = _stalled + 1 if main.sim.tick() == _tick else 0
		_tick = main.sim.tick()
		if _stalled >= 5:
			main.sim.set_paused(false)
			_stalled = 0
	if layer:
		main.camera.force_update_scroll()
		layer.update_frame(1.0 / 60.0, PackedInt32Array(), main.last_ints, main.last_floats, PackedFloat32Array())


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := out.path_join(name + ".png")
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
	if layer:
		_report_alpha(name)


## A transparent 3D viewport can store alpha coarsely; soft fades need many distinct levels.
func _report_alpha(name: String) -> void:
	var img: Image = layer.picture().get_image()
	var levels := {}
	var partial := 0
	for y in img.get_height():
		for x in img.get_width():
			var a := roundi(img.get_pixel(x, y).a * 255.0)
			if a > 0 and a < 255:
				levels[a] = true
				partial += 1
	print("alpha %s: format=%d partly-transparent pixels=%d distinct levels=%d" % [name, img.get_format(), partial, levels.size()])


## The switch on, the real game driving it: two Strike chains, then the Ultimate in the benchmark arena.
func _demo() -> void:
	main.sim.set_player_elements(PackedStringArray(["earth", "air"]))
	main._stop()
	main._set_earth_vfx(true)
	await _wait(30)
	for aim in [Vector2.RIGHT, Vector2(-0.7, -0.7).normalized()]:
		_targets(aim, [110.0, 180.0, 210.0])
		await _wait(20)
		for step in 3:
			_press("strike", aim)
			await _wait(18)
		await _wait(75)
	# The Ultimate needs a full meter: the benchmark workload casts it for us (crowded arena).
	main.sim.start_workload("ult500_ea", 42)
	main._after_world_change()
	main.mode = "bench"
	await _wait(270)
	print("ticks run: ", main.sim.tick())


## Fire Strike chains in the running game, then the same on a crowd. Dev build.
func _fire() -> void:
	main.sim.set_player_elements(PackedStringArray(["fire", "water"]))
	main._stop()
	main._set_earth_vfx(true)
	await _wait(30)
	for aim in [Vector2.RIGHT, Vector2(-0.7, -0.7).normalized(), Vector2.DOWN]:
		_targets(aim, [110.0, 170.0, 215.0, 260.0])
		await _wait(20)
		for step in 3:
			_press("strike", aim)
			await _wait(14)
		await _wait(150)
	main.sim.start_workload("horde500_fw", 42)
	main._after_world_change()
	main.mode = "bench"
	await _wait(420)


func _wait(frames: int) -> void:
	for i in frames:
		await _frame()


func _targets(aim: Vector2, distances: Array) -> void:
	for d in distances:
		main.sim.debug_spawn("dummy", main.sim.player_position() + aim * d)


func _press(slot: String, aim: Vector2) -> void:
	for i in main.sim.slot_count():
		if main.sim.slot_name(i) == slot:
			main._on_slot_pressed(i, aim)
			main._on_slot_released(i)


class Rings extends Node2D:
	var marks: Array = [] # [position, radius]

	func _draw() -> void:
		for m in marks:
			draw_arc(m[0], m[1], 0, TAU, 64, Color(1, 1, 1), 2.0)
			draw_line(m[0] - Vector2(8, 0), m[0] + Vector2(8, 0), Color(1, 1, 1), 1.0)
			draw_line(m[0] - Vector2(0, 8), m[0] + Vector2(0, 8), Color(1, 1, 1), 1.0)


## Rock on known ground points, each with a 2D ring drawn at the same point.
func _probe() -> void:
	main._stop()
	await _frame()
	layer = load("res://vfx/earth/earth_layer.gd").new()
	layer.setup(main.sim)
	layer.show_behind_parent = true
	main.add_child(layer)
	var centre: Vector2 = main.sim.player_position()
	var rings := Rings.new()
	rings.marks = [[centre + Vector2(280, -60), 130.0], [centre + Vector2(-260, 40), 34.0], [centre + Vector2(0, -280), 34.0]]
	main.add_child(rings)
	await _frame()
	var spikes: Node3D = load("res://vfx/earth/stone_spikes.tscn").instantiate()
	spikes.position = layer.to_world(rings.marks[0][0])
	layer.stage.add_child(spikes)
	for i in [1, 2]:
		var parts: Node3D = load("res://vfx/earth/boulder_parts.tscn").instantiate()
		parts.position = layer.to_world(rings.marks[i][0]) + Vector3.UP * 0.2
		layer.stage.add_child(parts)
		for emitter in parts.get_children():
			emitter.one_shot = true
			emitter.restart()
	for step in [["probe-015", 9], ["probe-040", 15], ["probe-080", 24], ["probe-160", 48]]:
		for i in step[1]:
			await _frame()
		await _save(step[0])
