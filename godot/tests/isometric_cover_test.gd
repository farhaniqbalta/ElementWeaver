extends SceneTree
## Rendered cover regression. Run with the dev bridge and a real renderer:
## godot --path godot --fixed-fps 60 --resolution 1280x960 -s res://tests/isometric_cover_test.gd


func _initialize() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.sim or not game.sim.has_debug_commands() or DisplayServer.get_name() == "headless":
		printerr("COVER PIXELS FAIL: needs the dev bridge and a real renderer")
		quit(1)
		return
	game._stop()
	await process_frame
	game.set_process(false)
	game.camera.offset = Vector2.ZERO
	game.camera.position = game.transform * Vector2(1380, 850)
	game.camera.force_update_scroll()

	# Same projected columns, opposite sides of the circle and of the lower wall.
	var behind := [Vector2(1415, 515), Vector2(825, 1017)]
	var in_front := [Vector2(1553, 653), Vector2(946, 1138)]
	for p in behind + in_front:
		game.sim.debug_spawn("swarm", p)
	game.sim.advance(1.0 / 60.0 + 0.0001)
	var buffer: PackedFloat32Array = game.sim.transform_buffer()
	game.mm.instance_count = buffer.size() / game.MM_STRIDE
	game.mm.buffer = buffer
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var canvas: Transform2D = root.get_canvas_transform() * game.transform
	var scale := Vector2(image.get_size()) / root.get_visible_rect().size
	var ok := true
	for p in behind + in_front:
		var at: Vector2 = (canvas * p + Vector2(0, -12)) * scale
		var color := image.get_pixelv(Vector2i(at.round()))
		var orange := color.r > color.b + 0.2
		var visible := in_front.has(p)
		print(p, " pixel ", at, " color ", color, " pawn visible ", orange, " expected ", visible)
		ok = ok and orange == visible
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			ok = image.save_png(arg.trim_prefix("--out=")) == OK and ok
	print("COVER PIXELS ", "OK" if ok else "FAIL")
	quit(0 if ok else 1)
