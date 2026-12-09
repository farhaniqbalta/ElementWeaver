extends SceneTree
## M6.3 Arena 04 integration: activation policy, map identity, switching, inactive cost, the
## visual rim vs the simulation's boundary, prop colliders, camera alignment, bounded ambience.
## godot --headless --path godot --fixed-fps 60 -s res://tests/arena_test.gd

var failed := false


func check(ok: bool, what: String) -> void:
	printerr(("ok   " if ok else "FAIL ") + what)
	failed = failed or not ok


func _initialize() -> void:
	# 1. Default policy: no flag, no arena; the first fixture and the map are the graybox's.
	var plain = load("res://main.tscn").instantiate()
	root.add_child(plain)
	await process_frame
	check(not plain.ARENA_ON and plain.arena_view == null, "default: the arena is off and not mounted")
	check(plain.sim.map_name() == "graybox", "default: starts on the graybox map")
	check(plain.fixtures.size() == 5 and not "bench_meadow_swarm" in plain.fixtures and not plain.fixture.contains("meadow"), "default: the first fixture is not a meadow one (%s)" % plain.fixture)
	plain.queue_free()
	await process_frame

	# 2. Opt-in: the flag mounts the layer and starts the meadow fixture.
	var game = load("res://main.tscn").instantiate()
	game.ARENA_ON = true
	game.MAP = "meadow"
	root.add_child(game)
	for i in 8:
		await process_frame
	var view = game.arena_view
	check(view != null and view.active, "--arena: layer mounted and active on the meadow")
	check(game.sim.map_name() == "meadow" and game.fixture == "bench_meadow_swarm", "--arena: meadow map, meadow swarm fixture")
	check(not game.arena.visible and not game.cover.visible, "--arena: the 2D floor and cover are not drawn")
	check(game.pillar_height == view.PILLAR_HEIGHT, "--arena: ruin columns use the arena pillar height")
	check(view.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS and view.stage.is_processing(), "--arena: the 3D layer renders and animates")

	# 3. The visual rim contains the simulation's boundary, a little inside it.
	var rim: PackedVector2Array = view.stage.outline
	var boundary: PackedVector2Array = game.sim.map_boundary()
	check(boundary.size() == 180, "boundary has 180 points")
	var poly_m := PackedVector2Array()
	for b in boundary:
		poly_m.append(b / 100.0)
	var worst_in := INF
	var worst_out := 0.0
	var all_inside := true
	for b in boundary:
		var m := b / 100.0
		all_inside = all_inside and Geometry2D.is_point_in_polygon(m, rim)
		var d := INF
		for i in rim.size():
			var a := rim[i]
			var c := rim[(i + 1) % rim.size()]
			d = minf(d, m.distance_to(Geometry2D.get_closest_point_to_segment(m, a, c)))
		worst_in = minf(worst_in, d)
		worst_out = maxf(worst_out, d)
	check(all_inside, "every boundary point is inside the drawn rim")
	check(worst_in >= 0.6 and worst_out <= 4.0, "boundary sits %.2f-%.2f m inside the rim (want 0.6-4)" % [worst_in, worst_out])

	# 4. Prop colliders come from the stage's solids (no drift between picture and simulation).
	var props := []
	for c in game.sim.map_colliders():
		props.append(c)
	var matched := 0
	for s in view.stage.solids:
		if not _well_inside(s[0], poly_m):
			continue
		for c in props:
			if c.shape == "circle" and (c.center / 100.0).distance_to(s[0]) < 0.02 and absf(c.radius / 100.0 - s[1]) < 0.02:
				matched += 1
				break
	var expected := 0
	for s in view.stage.solids:
		expected += 1 if _well_inside(s[0], poly_m) else 0
	check(props.size() == expected and matched == expected and expected > 15, "pack colliders match the stage's %d solid props (%d matched, %d in pack)" % [expected, matched, props.size()])

	# 5. Camera alignment: ground points land where the 2D world puts them.
	var canvas: Transform2D = root.get_canvas_transform() * game.transform
	var worst := 0.0
	for p in [Vector2(3600, 2400), Vector2(3800, 2500), Vector2(3300, 2250), Vector2(4000, 2100)]:
		worst = maxf(worst, (canvas * p).distance_to(view.project(p)))
	check(worst < 0.75, "3D camera matches the 2D ground transform (worst %.3f logical px)" % worst)

	# 6. Map switching: the graybox gets its own floor, cover and an idle layer.
	var before: Transform3D = view.stage.cam.transform
	game._start_fixture("small_swarm")
	for i in 5:
		await process_frame
	check(game.sim.map_name() == "graybox" and not view.active, "graybox fixture: the layer is inactive")
	check(game.arena.visible and game.cover.visible and game.pillar_height == game.PILLAR_HEIGHT, "graybox fixture: 2D floor, cover and pillar height restored")
	check(view.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED and not view.stage.is_processing() and not view.surface.visible, "graybox fixture: no 3D rendering, animation or drawing")
	check(view.stage.cam.transform == before, "graybox fixture: the camera is not synced")
	game._start_fixture("bench_meadow_swarm")
	for i in 5:
		await process_frame
	check(view.active and game.sim.map_name() == "meadow" and not game.arena.visible, "back on the meadow: layer active again")

	# 7. Ambience is bounded however long the game runs.
	var stage = view.stage
	var spot: Vector2 = stage.player
	for i in 36000: # an hour at 0.1 s
		stage._process(0.1)
	var bounded := true
	for p in stage.petals:
		bounded = bounded and absf(p.position.x - spot.x) <= stage.PETAL_HALF + 0.5 and absf(p.position.z - spot.y) <= stage.PETAL_HALF + 0.5 and p.position.y >= 0.0 and p.position.y <= 2.3
	check(bounded and stage.petals.size() > 0, "petals stay in their box after an hour (%d petals)" % stage.petals.size())
	var drifted := true
	for i in stage.drift.size():
		drifted = drifted and absf(stage.drift[i].position.x - stage.drift_home[i]) <= stage.DRIFT_SWAY + 0.01
	check(drifted, "drifting objects stay within their sway")

	print("ARENA ", "FAIL" if failed else "OK")
	quit(1 if failed else 0)


static func _well_inside(p: Vector2, poly: PackedVector2Array) -> bool: # same rule as arena/export_map.gd
	if not Geometry2D.is_point_in_polygon(p, poly):
		return false
	for i in poly.size():
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])) < 0.1:
			return false
	return true
