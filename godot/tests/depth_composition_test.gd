extends SceneTree
## Rendered depth regression for the raised VFX layer (PR #27). Run with the dev bridge and a real renderer:
## godot --path godot --fixed-fps 60 --resolution 1280x960 -s res://tests/depth_composition_test.gd
## Each case renders the same frame with and without an effect and compares pixels:
## 1. A pawn in front of a raised effect (solid and see-through boxes: base camera, zoomed in, mid-shake;
##    the real Stone Bastion: base camera) stays visible; one behind it is covered.
##    A lifted pawn (the Earth jump) rises while its shadow stays on the ground.
## 2. Fire behind a map wall does not draw over the wall's top face; fire above the wall still shows.
## 3. The player's 3D character (M6.4a): hidden by a wall or pillar in front of it, only its part above
##    the cover shows; a raised effect behind it stays behind it, one in front of it covers it.
## 4. The enemies as astral jellies (M6.4b), in the same character view: a wall or pillar in front hides a
##    jelly; an effect behind it stays behind it (the pawn stand-ins), one in front covers it.
## With -- --arena (the meadow map) only the character and jelly checks run: cases 1 and 2 are graybox-framed.

var game
var ok := true
var _char_at := Vector2(-1, -1) # where _render stands the 3D character; x < 0: not drawn
var _jellies_on := false # _render draws the jelly layer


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
	game.pawn_material.set_shader_parameter("hidden_body", -1) # main's last frame hid the player's disc slot: a spawn may reuse it
	if not game.ARENA_ON:
		await _check_pawns()
		await _check_fire_behind_wall()
	await _check_character()
	await _check_jellies()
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
	if game.arena_view != null and game.arena_view.active: # the meadow ground is its own 3D view
		game.arena_view.sync_camera(root.get_canvas_transform() * game.transform, root.get_visible_rect().size, root.size)
	view.rect.show()
	view.viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.fire.flame.draw() # its camera follows the overlay's
	var cv = game.character_view
	if cv != null:
		cv.sync_camera(root.get_canvas_transform() * game.transform, root.get_visible_rect().size, root.size)
		cv.set_shown(_char_at.x >= 0.0 or _jellies_on)
		cv.set_player_shown(_char_at.x >= 0.0)
		if cv.enemies != null:
			cv.enemies.visible = _jellies_on
		if _char_at.x >= 0.0:
			cv.place(_char_at, PI / 2.0) # facing the camera (+y)
			cv.show_hero(preload("res://character/hero_pose.gd").pose({}), Color(1.0, 0.45, 0.15), 0.0)
		view.show_character(cv.viewport.get_texture() if _char_at.x >= 0.0 else null, _char_at)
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
	# These check the 2D pawn discs: show them even for the archetypes the jelly layer draws.
	var colors := PackedColorArray()
	for i in game.sim.archetype_count():
		colors.append(game.ARCHETYPE_COLORS.get(game.sim.archetype_name(i), Color.WHITE))
	game.sim.set_archetype_colors(colors)
	var g := _open_ground()
	_expect(g.x >= 0.0, "an open patch of ground for the pawn check")
	# Same screen column (x - y equal): one pawn ahead of the box, one behind it.
	var front := g + Vector2(60, 60)
	var behind := g - Vector2(60, 60)
	for p in [front, behind]:
		_expect(game.sim.debug_spawn("swarm", p), "a swarm spawns at %s" % p)
	game.sim.set_paused(false) # main pauses the sim when the window lacks focus (a background run)
	game.sim.advance(1.0 / 60.0 + 0.0001)
	var buffer: PackedFloat32Array = game.sim.transform_buffer()
	_expect(buffer.size() / game.MM_STRIDE >= 3, "both swarms are in the world (%d pawns)" % (buffer.size() / game.MM_STRIDE))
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


## Pixels (in a box round a ground point) that differ between two renders.
func _changed(a: Image, b: Image, at: Vector2) -> Array:
	var out := []
	var foot := _pixel(game.transform * at, a)
	var scale: float = float(a.get_height()) / root.get_visible_rect().size.y * game.camera.zoom.y
	var half := int(70.0 * scale)
	for y in range(foot.y - int(150.0 * scale), foot.y + int(20.0 * scale), 2):
		for x in range(foot.x - half, foot.x + half, 2):
			if x >= 0 and y >= 0 and x < a.get_width() and y < a.get_height() and not _same(a.get_pixel(x, y), b.get_pixel(x, y)):
				out.append(Vector2i(x, y))
	return out


func _check_character() -> void:
	if game.character_view == null or not game.character_view.available:
		_expect(false, "the 3D character loads for the depth check")
		return
	# Open ground: the character draws.
	var g := _open_ground()
	_char_at = Vector2(-1, -1)
	var empty := await _render(g, 1.2, Vector2.ZERO)
	_char_at = g
	var stood := await _render(g, 1.2, Vector2.ZERO)
	_save(stood, "character")
	var body := _changed(empty, stood, g)
	_expect(body.size() > 50, "the character draws on open ground (%d pixels)" % body.size())
	# Its interior: the soft edge blends with whatever is behind it, so it is left out.
	var inside := {}
	for px in body:
		inside[px] = true
	var interior := []
	for px in body:
		var all := true
		for d in [Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, 4), Vector2i(0, -4)]:
			all = all and inside.has(px + d)
		if all:
			interior.append(px)
	body = interior
	# An effect behind it stays behind it; one in front covers it.
	for side in [["behind", -1.0], ["in front", 1.0]]:
		var box := _box(g + Vector2(60, 60) * side[1], true)
		var with := await _render(g, 1.2, Vector2.ZERO)
		box.free()
		_save(with, "character-effect-" + side[0].replace(" ", "-"))
		var hit := 0
		for px in body:
			hit += int(not _same(with.get_pixelv(px), stood.get_pixelv(px)))
		var share := float(hit) / maxf(body.size(), 1.0)
		if side[1] < 0.0:
			_expect(share < 0.05, "an effect behind the character stays behind it (%.0f%% of it covered)" % (share * 100.0))
		else:
			_expect(share > 0.5, "an effect in front of the character covers it (%.0f%%)" % (share * 100.0))
	# Behind a long wall (just past its far side): only what rises above the wall's top shows.
	var wall: Dictionary = {}
	var pillar: Dictionary = {}
	for c in game.colliders:
		if c.enabled and c.shape == "aabb" and c.max.x - c.min.x > 150.0 and wall.is_empty():
			wall = c
		elif c.enabled and c.shape != "aabb" and pillar.is_empty():
			pillar = c
	_expect(not pillar.is_empty() or not wall.is_empty(), "map cover for the character check")
	if not wall.is_empty():
		var at := Vector2((wall.min.x + wall.max.x) / 2.0, wall.min.y - 20.0)
		var pair := await _with_and_without(at, "character-behind-wall")
		# The wall's far top edge, a slanted line on screen: through two of its points.
		var e0 := Vector2(_pixel(game.transform * Vector2(at.x - 100.0, wall.min.y) + Vector2(0, -game.WALL_HEIGHT), pair[1]))
		var e1 := Vector2(_pixel(game.transform * Vector2(at.x + 100.0, wall.min.y) + Vector2(0, -game.WALL_HEIGHT), pair[1]))
		var through := 0
		var seen := _changed(pair[0], pair[1], at)
		for px in seen:
			var top := lerpf(e0.y, e1.y, (px.x - e0.x) / (e1.x - e0.x))
			through += int(px.y > top + 2.0)
		_expect(through == 0, "a wall in front of the character hides it (%d of %d drawn pixels below the wall's top)" % [through, seen.size()])
	if not pillar.is_empty():
		# Just behind a pillar (up-screen of it): nothing of the character inside the pillar's face.
		var r: float = pillar.radius
		var at: Vector2 = pillar.center - Vector2(1, 1).normalized() * (r + 14.0)
		var pair := await _with_and_without(at, "character-behind-pillar")
		var c := Vector2(_pixel(game.transform * pillar.center, pair[1]))
		var half := Vector2(_pixel(game.transform * (pillar.center + Vector2(1, -1).normalized() * r), pair[1])).distance_to(c)
		var top := Vector2(_pixel(game.transform * pillar.center + Vector2(0, -game.pillar_height), pair[1])).y
		var on_face := 0
		var seen := _changed(pair[0], pair[1], at)
		for px in seen:
			on_face += int(absf(px.x - c.x) < half - 3.0 and px.y > top + half and px.y < c.y)
		var noise := 4 if game.ARENA_ON else 0 # the meadow's foliage sways between the two renders
		_expect(on_face <= noise, "a pillar in front of the character hides it (%d of %d drawn pixels on its face)" % [on_face, seen.size()])
		var front := await _with_and_without(pillar.center + Vector2(1, 1).normalized() * (r + 14.0), "character-before-pillar")
		_expect(_changed(front[0], front[1], pillar.center + Vector2(1, 1).normalized() * (r + 14.0)).size() > 50, "in front of the pillar, the character shows")
	game.character_view.set_shown(false)
	game.water_view.show_character(null, Vector2.ZERO)


## Renders the frame round `at` without and with the character standing there: [without, with].
func _with_and_without(at: Vector2, name: String) -> Array:
	_char_at = Vector2(-1, -1)
	var empty := await _render(at, 1.2, Vector2.ZERO)
	_char_at = at
	var with := await _render(at, 1.2, Vector2.ZERO)
	_char_at = Vector2(-1, -1)
	_save(with, name)
	return [empty, with]


## Spawns a swarm at `at` and feeds the jelly layer only its row (so other jellies stay out of the
## comparison); returns false when the core would not place it there.
func _jelly_at(at: Vector2) -> bool:
	if not game.sim.debug_spawn("swarm", at):
		return false
	game.sim.set_paused(false)
	game.sim.advance(1.0 / 60.0 + 0.0001)
	var ints: PackedInt32Array = game.sim.entity_ints()
	var floats: PackedFloat32Array = game.sim.entity_floats()
	var IS: int = game.INT_STRIDE
	var FS: int = game.FLOAT_STRIDE
	var best := -1
	for i in ints.size() / IS: # the core may nudge a spawn out of cover or back onto the island
		var d := Vector2(floats[i * FS], floats[i * FS + 1]).distance_to(at)
		if d < 6.0 and game.sim.archetype_name(ints[i * IS + 2]) == "swarm":
			best = i
	if best < 0:
		return false
	game.character_view.enemies.update(ints.slice(best * IS, best * IS + IS), floats.slice(best * FS, best * FS + FS), IS, FS, 1.0,
		game.sim.tick() / 60.0, PackedInt32Array(), game.EVENT_STRIDE, game.EV_DIED, game.player_key)
	return true


## The frame round `at` without and with the jelly layer: [without, with].
func _jelly_pair(at: Vector2, name: String) -> Array:
	_jellies_on = false
	var empty := await _render(at, 1.2, Vector2.ZERO)
	_jellies_on = true
	var with := await _render(at, 1.2, Vector2.ZERO)
	_save(with, name)
	return [empty, with]


func _check_jellies() -> void:
	if game.character_view == null or game.character_view.enemies == null:
		_expect(false, "the jelly layer mounts for the depth check")
		return
	var colors := PackedColorArray() # back to the game's own: jelly kinds' discs hidden
	for i in game.sim.archetype_count():
		var c: Color = game.ARCHETYPE_COLORS.get(game.sim.archetype_name(i), Color.WHITE)
		if game.JELLY_KINDS.has(game.sim.archetype_name(i)):
			c.a = 0.0
		colors.append(c)
	game.sim.set_archetype_colors(colors)
	# Open ground near the player (on the meadow's island), clear of cover.
	var g := Vector2(-1, -1)
	for r in [220.0, 300.0, 380.0]:
		for k in 12:
			var p: Vector2 = game.sim.player_position() + Vector2.from_angle(k * TAU / 12.0) * r
			var clear := true
			for c in game.colliders:
				var near: Vector2 = p.clamp(c.min, c.max) if c.shape == "aabb" else c.center
				clear = clear and p.distance_to(near) - (0.0 if c.shape == "aabb" else c.radius) > 150.0
			if clear and g.x < 0.0 and _jelly_at(p):
				g = p
	_expect(g.x >= 0.0, "a jelly on open ground")
	var buffer: PackedFloat32Array = game.sim.transform_buffer()
	game.mm.instance_count = buffer.size() / game.MM_STRIDE
	game.mm.buffer = buffer
	var pair := await _jelly_pair(g, "jelly")
	var body := _changed(pair[0], pair[1], g)
	_expect(body.size() > 20, "the jelly draws on open ground (%d pixels)" % body.size())
	var inside := {}
	for px in body:
		inside[px] = true
	var interior := []
	for px in body:
		if inside.has(px + Vector2i(2, 0)) and inside.has(px - Vector2i(2, 0)) and inside.has(px + Vector2i(0, 2)) and inside.has(px - Vector2i(0, 2)):
			interior.append(px)
	for side in [["behind", -1.0], ["in front", 1.0]]:
		var box := _box(g + Vector2(60, 60) * side[1], true)
		var with := await _render(g, 1.2, Vector2.ZERO)
		box.free()
		_save(with, "jelly-effect-" + side[0].replace(" ", "-"))
		var hit := 0
		for px in interior:
			hit += int(not _same(with.get_pixelv(px), pair[1].get_pixelv(px)))
		var share := float(hit) / maxf(interior.size(), 1.0)
		if side[1] < 0.0:
			_expect(share < 0.05, "an effect behind a jelly stays behind it (%.0f%% of %d covered)" % [share * 100.0, interior.size()])
		else:
			_expect(share > 0.5, "an effect in front of a jelly covers it (%.0f%%)" % (share * 100.0))
	for c in game.colliders:
		if not c.enabled:
			continue
		if c.shape == "aabb" and c.max.x - c.min.x > 150.0:
			var at := Vector2((c.min.x + c.max.x) / 2.0 + 40.0, c.min.y - 16.0)
			if not _jelly_at(at):
				continue
			var p := await _jelly_pair(at, "jelly-behind-wall")
			var e0 := Vector2(_pixel(game.transform * Vector2(at.x - 100.0, c.min.y) + Vector2(0, -game.WALL_HEIGHT), p[1]))
			var e1 := Vector2(_pixel(game.transform * Vector2(at.x + 100.0, c.min.y) + Vector2(0, -game.WALL_HEIGHT), p[1]))
			var seen := _changed(p[0], p[1], at)
			var through := 0
			for px in seen:
				through += int(px.y > lerpf(e0.y, e1.y, (px.x - e0.x) / (e1.x - e0.x)) + 2.0)
			_expect(through == 0, "a wall in front of a jelly hides it (%d of %d drawn pixels below the wall's top)" % [through, seen.size()])
			var front := Vector2(at.x + 60.0, c.max.y + 16.0) # the control: the near side of the same wall
			if _jelly_at(front):
				var q := await _jelly_pair(front, "jelly-before-wall")
				_expect(_changed(q[0], q[1], front).size() > 10, "in front of the wall, the jelly shows")
			break
	for c in game.colliders:
		if c.enabled and c.shape != "aabb":
			var at: Vector2 = c.center - Vector2(1, 1).normalized() * (c.radius + 12.0)
			if not _jelly_at(at):
				continue
			var p := await _jelly_pair(at, "jelly-behind-pillar")
			var mid := Vector2(_pixel(game.transform * c.center, p[1]))
			var half := Vector2(_pixel(game.transform * (c.center + Vector2(1, -1).normalized() * c.radius), p[1])).distance_to(mid)
			var top := Vector2(_pixel(game.transform * c.center + Vector2(0, -game.pillar_height), p[1])).y
			var face := func(seen: Array) -> int:
				var n := 0
				for px in seen:
					n += int(absf(px.x - mid.x) < half - 3.0 and px.y > top + half and px.y < mid.y)
				return n
			var seen := _changed(p[0], p[1], at)
			var on_face: int = face.call(seen)
			# The meadow's foliage sways between renders: measure that on two frames without the jelly.
			_jellies_on = false
			var again := await _render(at, 1.2, Vector2.ZERO)
			var noise: int = face.call(_changed(p[0], again, at)) * 2 + (2 if game.ARENA_ON else 0)
			_expect(on_face <= noise, "a pillar in front of a jelly hides it (%d of %d drawn pixels on its face, noise %d)" % [on_face, seen.size(), noise])
			var front: Vector2 = c.center + Vector2(1, 1).normalized() * (c.radius + 12.0)
			if _jelly_at(front):
				var q := await _jelly_pair(front, "jelly-before-pillar")
				_expect(_changed(q[0], q[1], front).size() > 10, "in front of the pillar, the jelly shows")
			break
	_jellies_on = false
