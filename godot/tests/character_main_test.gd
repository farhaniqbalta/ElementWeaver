extends SceneTree
## M6.4a: the player's 3D character in the real main scene (sandbox, headless, --fixed-fps 60).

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
	_expect(v != null and v.available, "the character layer mounts and the rig loads")
	if v == null:
		_done()
		return
	_expect(v.current_clip == "guard", "idle is the guard pose (%s)" % v.current_clip)
	_expect(main.pawn_material.get_shader_parameter("hidden_body") >= 0, "the player's disc body is hidden")
	main.sim.submit_slot_press(_slot("strike"), Vector2(1, 0))
	await _frames(2)
	main.sim.submit_slot_release(_slot("strike"))
	var clip := ""
	for i in 8:
		await process_frame
		if v.current_clip.begins_with("f0"):
			clip = v.current_clip
	_expect(clip == "f01_flame_fist", "a strike plays Flame Fist (%s)" % clip)
	await _frames(90)
	_expect(v.current_clip == "guard", "back to guard after the chain window (%s)" % v.current_clip)
	# A held heavy (Dragon's Breath): the core pins its action tick, the channel clock keeps the
	# loop moving; the release plays the out clip.
	main.sim.submit_slot_press(_slot("strike"), Vector2(1, 0))
	await _frames(100)
	var at0: float = v._player.current_animation_position
	await _frames(10)
	_expect(v.current_clip == "fh01_loop", "a held heavy loops (%s)" % v.current_clip)
	_expect(not is_equal_approx(v._player.current_animation_position, at0), "the held loop keeps moving (%.3f)" % at0)
	main.sim.submit_slot_release(_slot("strike"))
	var out := false
	for i in 12:
		await process_frame
		out = out or v.current_clip == "fh01_out"
	_expect(out, "the release plays the out clip")
	# A world change forgets the old world's animation state.
	main._stop()
	_expect(main.anim_logic._serial == -1 and main.anim_logic._last_ended == "" and main.character_serial == -1, "a world change resets the animation state")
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


func _done() -> void:
	print("CHARACTER MAIN %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)
