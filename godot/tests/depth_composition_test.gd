extends SceneTree
## Rendered depth regression for the raised VFX layer (PR #27). Run with the dev bridge and a real renderer:
## godot --path godot --fixed-fps 60 --resolution 1280x960 -s res://tests/depth_composition_test.gd
## Each case renders the same frame with and without an effect and compares pixels:
## 1. A pawn in front of a raised effect (solid and see-through boxes: base camera, zoomed in, mid-shake;
##    the real Stone Bastion: base camera) stays visible; one behind it is covered.
##    A lifted pawn (the Earth jump) rises while its shadow stays on the ground.
## 2. Fire behind a map wall does not draw over the wall's top face; fire above the wall still shows.

var game
var ok := true


func _initialize() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.sim or not game.sim.has_debug_commands() or DisplayServer.get_name() == "headless":
		printerr("DEPTH FAIL: needs the dev bridge and a real renderer")
		quit(1)
		return
	game._stop()
	await process_frame
	game.set_process(false)
	await _check_pawns()
	await _check_fire_behind_wall()
	print("DEPTH %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


## --out=<dir>: keeps each compared frame as a PNG.
func _save(image: Image, name: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			image.save_png(arg.trim_prefix("--out=").path_join(name + ".png"))


func _expect(cond: bool, what: String) -> void:
	if not cond:
		printerr("DEPTH FAIL: ", what)
		ok = false


## A ground point at least 200 px from every collider and from the player.
func _open_ground() -> Vector2:
	var size: Vector2 = game.sim.world_size()
	for y in range(300, int(size.y) - 300, 50):
		for x in range(300, int(size.x) - 300, 50):
			var p := Vector2(x, y)
			if p.distance_to(game.sim.player_position()) < 250.0:
				continue
			var clear := true
			for c in game.colliders:
				var near: Vector2 = p.clamp(c.min, c.max) if c.shape == "aabb" else c.center
				var r: float = 0.0 if c.shape == "aabb" else c.radius
				clear = clear and p.distance_to(near) - r > 200.0
			if clear:
				return p
	return Vector2(-1, -1)


## Frames the camera on a ground point (the game's own process is off), then renders.
func _render(at: Vector2, zoom: float, shake: Vector2) -> Image:
	game.camera.zoom = Vector2(zoom, zoom)
	game.camera.offset = shake
	game.camera.position = game.transform * at
	game.camera.force_update_scroll()
	var view = game.water_view
	view.sync_camera(root.get_canvas_transform() * game.transform, root.get_visible_rect().size, root.size)
	view.show_pawns(game.mm.buffer, game.MM_STRIDE)
	view.rect.show()
	view.viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.fire.flame.draw() # its camera follows the overlay's
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


## Screen pixel of a point given in the isometric view's own space (main's local space).
func _pixel(view_point: Vector2, image: Image) -> Vector2i:
	var scale := Vector2(image.get_size()) / root.get_visible_rect().size
	return Vector2i((root.get_canvas_transform() * view_point * scale).round())


static func _same(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.06


## A raised box (an effect stand-in): solid or see-through, centred on a ground point.
func _box(at: Vector2, solid: bool) -> MeshInstance3D:
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(80, 220, 80) / game.water_view.PX
	box.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.1, 0.3, 1.0) if solid else Color(0.1, 1.0, 0.3, 0.85)
	if not solid:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box.material_override = m
	game.water_view.viewport.add_child(box)
	box.position = Vector3(at.x, 110, at.y) / game.water_view.PX
	return box


func _check_pawns() -> void:
	var g := _open_ground()
	_expect(g.x >= 0.0, "an open patch of ground for the pawn check")
	# Same screen column (x - y equal): one pawn ahead of the box, one behind it.
	var front := g + Vector2(60, 60)
	var behind := g - Vector2(60, 60)
	for p in [front, behind]:
		game.sim.debug_spawn("swarm", p)
	game.sim.advance(1.0 / 60.0 + 0.0001)
	var buffer: PackedFloat32Array = game.sim.transform_buffer()
	game.mm.instance_count = buffer.size() / game.MM_STRIDE
	game.mm.buffer = buffer
	await _check_lift(g, front)
	var effects := {"solid": _box.bind(g, true), "see-through": _box.bind(g, false), "Stone Bastion": _bastion.bind(g)}
	for camera in [[1.2, Vector2.ZERO, "base"], [1.6, Vector2.ZERO, "zoomed"], [1.2, Vector2(9, -6), "shaking"]]:
		for kind in effects:
			if kind == "Stone Bastion" and camera[2] != "base":
				continue
			var plain := await _render(g, camera[0], camera[1])
			var effect: Node3D = effects[kind].call()
			var with := await _render(g, camera[0], camera[1])
			effect.free()
			_save(with, "%s-%s" % [camera[2], kind])
			# 20 view px above each foot: the pawn's head.
			var head_front := _pixel(game.transform * front + Vector2(0, -20), with)
			var head_behind := _pixel(game.transform * behind + Vector2(0, -20), with)
			_expect(_same(with.get_pixelv(head_front), plain.get_pixelv(head_front)),
				"%s, %s: the pawn in front of the effect stays visible (%s, was %s)" % [camera[2], kind, with.get_pixelv(head_front), plain.get_pixelv(head_front)])
			_expect(not _same(with.get_pixelv(head_behind), plain.get_pixelv(head_behind)),
				"%s, %s: the pawn behind the effect is covered" % [camera[2], kind])


func _check_lift(g: Vector2, foot: Vector2) -> void:
	var i := 0
	while i < game.mm.instance_count - 1 and game.mm.get_instance_transform_2d(i).origin.distance_to(foot) > 2.0:
		i += 1
	var d: float = game.mm.get_instance_transform_2d(i).x.length()
	var plain := await _render(g, 1.6, Vector2.ZERO)
	game.pawn_material.set_shader_parameter("lifted", i)
	game.pawn_material.set_shader_parameter("lift", 50.0)
	var up := await _render(g, 1.6, Vector2.ZERO)
	game.pawn_material.set_shader_parameter("lifted", -1)
	_save(up, "lifted")
	var shadow := _pixel(game.transform * foot + Vector2(0, 0.14 * d), up)
	var head := _pixel(game.transform * foot + Vector2(0, -0.76 * d - 50.0), up)
	_expect(_same(up.get_pixelv(shadow), plain.get_pixelv(shadow)), "the lifted pawn's shadow stays on the ground")
	_expect(not _same(up.get_pixelv(head), plain.get_pixelv(head)), "the lifted pawn's head is 50 px higher")


## The real Stone Bastion, standing (past its rise), running across the screen column through at.
func _bastion(at: Vector2) -> Node3D:
	var wall: Node3D = game.water_view.EARTH.BASTION.new()
	wall.wall_z = 0.0
	game.water_view.earth.add_child(game.water_view.earth._place(wall, at, PI / 4.0, true))
	wall._age = 1.5
	return wall


func _check_fire_behind_wall() -> void:
	var wall: Dictionary = {}
	for c in game.colliders:
		if c.enabled and c.shape == "aabb" and c.max.x - c.min.x > 150.0:
			wall = c
			break
	_expect(not wall.is_empty(), "a long map wall for the fire check")
	if wall.is_empty():
		return
	var mid: float = (wall.min.x + wall.max.x) / 2.0
	var at := Vector2(mid, wall.max.y)
	var plain := await _render(at, 1.2, Vector2.ZERO)
	# A sheet of still flame just behind the wall, rising past its top.
	var flame: Node3D = game.water_view.fire.flame
	for x in range(int(mid) - 200, int(mid) + 200, 14):
		for y in range(int(wall.min.y) - 70, int(wall.min.y) - 10, 15):
			for h in [0.3, 0.7, 1.1, 1.5]:
				var p: Vector3 = flame.to_local(Vector3(x, 0, y) / game.water_view.PX + Vector3(0, h, 0))
				flame.puff(p, Vector3.ZERO, 0.0, 0.6, 0.6, 1.0, 10.0, 1.0, 1.0, 0.0, 0.0).age = 0.1 # flames fade in over their first 0.04 s
	var with := await _render(at, 1.2, Vector2.ZERO)
	_save(with, "fire")
	var covered := 0
	var above := 0
	var samples := 0
	for dx in range(-80, 81, 20):
		# The wall's top face: every ray through it meets the wall before anything behind it.
		for t in [0.25, 0.5, 0.75]:
			var top: Vector2 = game.transform * Vector2(mid + dx, lerpf(wall.max.y, wall.min.y, t)) + Vector2(0, -game.WALL_HEIGHT)
			var px := _pixel(top, with)
			covered += int(not _same(with.get_pixelv(px), plain.get_pixelv(px)))
			samples += 1
		var over := _pixel(game.transform * Vector2(mid + dx, wall.min.y) + Vector2(0, -game.WALL_HEIGHT - 45), with)
		above += int(not _same(with.get_pixelv(over), plain.get_pixelv(over)))
	_expect(above > 0, "fire above the wall shows (%d of 9)" % above)
	_expect(covered == 0, "fire behind the wall stays off its top face (%d of %d pixels changed)" % [covered, samples])
	flame.clear()
	flame.draw()
