extends SceneTree
## Water VFX in the real main scene (sandbox), headless, run with --fixed-fps 60:
## 1. The overlay camera follows the 2D camera in the same frame while the player moves.
## 2. The basic combo's water anchors to the player's record and keeps the last known
##    spot when the player is gone (death), never the world origin.
## 3. The tide_crest placeholder shows exactly when the breaker does not.
## 4. A world change clears every water effect.

var main
var ok := true


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	if main.sim.player_elements()[main.sim.player_active_element()] != "water": # loadout index
		main.sim.submit_cycle_element()
	await _frames(2)
	await _check_camera()
	await _check_combo()
	await _check_world_change()
	print("WATER MAIN %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("WATER MAIN FAIL: ", what)
		ok = false
	return cond


func _slot(name: String) -> int:
	for i in main.sim.slot_count():
		if main.sim.slot_name(i) == name:
			return i
	return -1


func _check_camera() -> void:
	var worst := 0.0
	for i in 40:
		main.joy_vec = Vector2(1, 0.3).normalized() # main submits its own move every frame
		await process_frame
		# What this frame draws: the canvas transform once the camera has applied this frame's
		# scroll, times main's own view transform (the isometric one). The ground point drawn at
		# the screen centre must project there through the overlay camera too.
		main.camera.force_update_scroll()
		var mid: Vector2 = main.get_viewport_rect().size / 2.0
		var drawn: Vector2 = (main.get_viewport().get_canvas_transform() * main.transform).affine_inverse() * mid
		worst = maxf(worst, main.water_view.project(drawn).distance_to(mid))
	main.joy_vec = Vector2.ZERO
	_expect(worst < 1.0, "overlay camera lags the 2D camera by %.1f px" % worst)


func _check_combo() -> void:
	var strike := _slot("strike")
	var crest_ok := true
	var saw_breaker := false
	for f in 140:
		if f in [0, 13, 26]:
			main.sim.submit_slot_press(strike, Vector2(1, 0))
		if f in [2, 15, 28]:
			main.sim.submit_slot_release(strike)
		await process_frame
		var shown: bool = main.water_view.breaker_visible()
		saw_breaker = saw_breaker or shown
		if main.crest_hidden != shown:
			crest_ok = false
	_expect(saw_breaker, "the combo reached the breaker")
	_expect(crest_ok, "tide_crest placeholder hidden exactly while the breaker shows")
	# A fresh strike, then the player's record disappears mid-dissolve.
	main.sim.submit_slot_press(strike, Vector2(1, 0))
	await _frames(2)
	main.sim.submit_slot_release(strike)
	await _frames(4)
	var fx: Node3D = main.water_view.fx
	if not _expect(fx != null, "strike 1 shows water"):
		return
	# The anchor is the player's record, not another position source.
	var o := -1
	for r in main.last_ints.size() / main.INT_STRIDE:
		if Vector2i(main.last_ints[r * main.INT_STRIDE], main.last_ints[r * main.INT_STRIDE + 1]) == main.player_key:
			o = r * main.FLOAT_STRIDE
	main.last_floats[o] = 1500.0
	main.last_floats[o + 1] = 900.0
	main.last_floats[o + 2] = 1500.0
	main.last_floats[o + 3] = 900.0
	main._update_water(1.0 / 60.0)
	_expect(Vector2(fx.position.x, fx.position.z).distance_to(Vector2(1500, 900) / 64.0) < 0.05, "water anchored to the player's record (%s)" % fx.position)
	main.last_ints = PackedInt32Array()
	main.last_floats = PackedFloat32Array()
	main._update_water(1.0 / 60.0)
	_expect(Vector2(fx.position.x, fx.position.z).distance_to(Vector2(1500, 900) / 64.0) < 0.05, "player gone: water stays at the last spot (%s)" % fx.position)
	await _frames(2)


func _check_world_change() -> void:
	main.sim.submit_slot_press(_slot("strike"), Vector2(1, 0))
	main.sim.submit_slot_press(_slot("control"), Vector2(0.5, 0))
	await _frames(20)
	_expect(main.water_view.effect_count() + main.water_view.field_count() > 0, "effects live before the restart")
	main.sim.start_sandbox(main.MAP, 7)
	main._after_world_change()
	_expect(main.water_view.effect_count() == 0 and main.water_view.field_count() == 0, "world change clears the water (%d, %d)" % [main.water_view.effect_count(), main.water_view.field_count()])
