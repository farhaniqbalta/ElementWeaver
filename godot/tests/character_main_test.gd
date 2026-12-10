extends SceneTree
## M6.4a: the player's 3D character in the real main scene (sandbox, headless, --fixed-fps 60).

var main
var ok := true


func _initialize() -> void:
	var off = load("res://main.tscn").instantiate()
	off.character_model = false
	root.add_child(off)
	await _frames(2)
	_expect(off.character_view == null, "--no-character mounts no character layer")
	off.free()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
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
