extends SceneTree
## M6.4a/M6.4d: the player's 3D character (the wanderer) in the real main scene (sandbox, headless, --fixed-fps 60).

var main
var ok := true


func _initialize() -> void:
	var off = load("res://main.tscn").instantiate()
	off.character_model = false
	off.enemy_model = false
	root.add_child(off)
	await _frames(2)
	_expect(off.character_view == null, "--no-character mounts no character layer")
	off.free()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	for i in 1200: # the effects warm-up pauses the sim; uncached shaders (a fresh build) make it long
		if main.water_view == null or not main.water_view.warming:
			break
		await process_frame
	main.sim.set_player_elements(PackedStringArray(["fire", "water"]))
	main._stop()
	await _frames(3)
	var v = main.character_view
	_expect(v != null and v.available, "the character layer mounts and the hero is built")
	if v == null:
		_done()
		return
	_expect(v.current_move == "", "idle hovers (%s)" % v.current_move)
	_expect(main.pawn_material.get_shader_parameter("hidden_body") >= 0, "the player's disc body is hidden")
	_expect(_robe(v).is_equal_approx(_rgb(main.pad.ELEMENT_COLORS.fire)), "the robe glows Fire (%s)" % _robe(v))
	main.sim.submit_slot_press(_slot("strike"), Vector2(1, 0))
	await _frames(2)
	main.sim.submit_slot_release(_slot("strike"))
	var move := ""
	for i in 8:
		await process_frame
		if v.current_move != "":
			move = v.current_move
	_expect(move == "strike", "a strike plays the strike move (%s)" % move)
	await _frames(90)
	_expect(v.current_move == "", "back to the hover after the strike (%s)" % v.current_move)
	# A held heavy: the core pins its action tick, the channel ticks keep the hands gathering.
	main.sim.submit_slot_press(_slot("strike"), Vector2(1, 0))
	await _frames(60)
	var at0: Vector3 = v.hero.hands[0][0].position
	await _frames(10)
	_expect(v.current_move == "heavy", "a held heavy gathers (%s)" % v.current_move)
	_expect(not v.hero.hands[0][0].position.is_equal_approx(at0), "the held pose keeps moving")
	main.sim.submit_slot_release(_slot("strike"))
	await _frames(90)
	_expect(v.current_move == "", "the release ends the heavy (%s)" % v.current_move)
	# A swap turns the robe to the new element.
	main.sim.submit_cycle_element()
	await _frames(4)
	_expect(_robe(v).is_equal_approx(_rgb(main.pad.ELEMENT_COLORS.water)), "a swap turns the robe Water (%s)" % _robe(v))
	_expect(main.hero_swap_at > 0.0, "the swap starts the swap gesture")
	# A world change forgets the old world's reaction clocks.
	main._stop()
	_expect(main.hero_swap_at < 0.0 and main.hero_hit_at < 0.0 and main.hero_element == -1, "a world change resets the hero's clocks")
	v.set_shown(false)
	_expect(v.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "a hidden character renders nothing")
	await _frames(2)
	_expect(v.visible and v.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "shown again while the player lives")
	# The view's visibility changes only when the player appears or goes, not every frame.
	var changes := [0]
	v.visibility_changed.connect(func() -> void: changes[0] += 1)
	await _frames(30)
	_expect(changes[0] == 0, "a living player's view is not toggled each frame (%d changes in 30 frames)" % changes[0])
	var key: Vector2i = main.player_key
	main.player_key = Vector2i(-1, -1) # as if the player's entity were gone
	await _frames(5)
	_expect(not v.visible and v.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED and changes[0] == 1,
		"without the player the view hides once and stops rendering (%d changes)" % changes[0])
	main.player_key = key
	await _frames(5)
	_expect(v.visible and v.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS and changes[0] == 2,
		"with the player back it shows once and renders again (%d changes)" % changes[0])
	_done()


func _slot(name: String) -> int:
	for i in main.sim.slot_count():
		if main.sim.slot_name(i) == name:
			return i
	return -1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _expect(cond: bool, what: String) -> void:
	if not cond:
		ok = false
		printerr("CHARACTER MAIN FAIL: ", what)


func _robe(v) -> Vector3:
	return v.hero.robe_mat.get_shader_parameter("element")


func _rgb(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


func _done() -> void:
	print("CHARACTER MAIN %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)
