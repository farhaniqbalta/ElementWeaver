extends SceneTree
## The real main scene under several fingers at once (M6), headless, dev build, run with
## --fixed-fps 60. Stays in the sandbox: a run ending would write playtest telemetry.

const INT_STRIDE := 12

var main
var ok := true
var finished := 0 # checks that ran to the end: a script error aborts one silently


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(2)
	if not main.sim.has_debug_commands():
		_expect(false, "needs the dev build (scripts/build-bridge.sh macos --dev)")
	else:
		await _check_move_hold_and_replace()
		await _check_stale_gesture()
		await _check_pause_while_repeating()
		await _check_swap_counters()
		await _check_isometric_drag()
		_expect(finished == 5, "every check ran to the end")
	print("MAIN INPUT %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _touch(finger: int, pos: Vector2, pressed: bool, canceled := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = pos
	e.pressed = pressed
	e.canceled = canceled
	main._input(e)


func _drag(finger: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = pos
	main._input(e)


## Player action starts seen over `n` frames, read from the authoritative snapshot.
func _starts_over(n: int) -> int:
	var count := 0
	var last := _player_action()
	for i in n:
		await process_frame
		var now := _player_action()
		if now.x >= 0 and (now.x != last.x or now.y < last.y):
			count += 1
		last = now
	return count


## (action id or -1, ticks into it)
func _player_action() -> Vector2i:
	var ints: PackedInt32Array = main.sim.entity_ints()
	for o in range(0, ints.size(), INT_STRIDE):
		if Vector2i(ints[o], ints[o + 1]) == main.player_key:
			return Vector2i(ints[o + 6], ints[o + 8])
	return Vector2i(-1, 0)


func _sandbox(hold: int) -> void:
	main.sim.set_strike_hold(hold)
	main._stop()
	await _frames(5)


func _carrier(name: String, offset: Vector2) -> void:
	main.sim.debug_spawn(name, main.sim.player_position() + offset)
	await _frames(3)
	main.sim.debug_pulse(60.0, 1000)
	await _frames(3)


func _elements() -> Array:
	return Array(main.sim.player_elements())


## Joystick, a held Strike and Replace taps on three fingers.
func _check_move_hold_and_replace() -> void:
	await _sandbox(1)
	var strike: Vector2 = main.pad.centers[0]
	var stick := Vector2(300, 600)
	await _carrier("carrier_earth", Vector2(34, 0))
	_expect(main.pad.offer_rects.size() == 2, "orb offered")
	_touch(0, stick, true)
	_touch(1, strike, true)
	var button: Vector2 = main.pad.offer_rects[1].get_center()
	_touch(2, button, true)
	_touch(2, button, false, true)
	await _frames(5)
	_expect(_elements() == ["fire", "water"], "a cancelled Replace takes nothing: %s" % [_elements()])
	_touch(2, button, true)
	_touch(2, button, false)
	await _frames(5)
	_expect(_elements() == ["fire", "earth"], "Replace works while two fingers are down: %s" % [_elements()])
	_touch(3, strike, true)
	_touch(3, strike, false)
	var repeats := await _starts_over(180) # animation-length strikes (M6.4a)
	_expect(repeats >= 3, "a second finger lifting keeps the hold repeating (%d)" % repeats)
	var from: Vector2 = main.sim.player_position()
	_drag(0, stick + Vector2(-120, 0))
	await _frames(30)
	var travel: Vector2 = main.transform.basis_xform(main.sim.player_position() - from)
	_expect(travel.x < -20.0 and absf(travel.y) < 0.05, "joystick moves left on screen mid-hold: %s" % travel)
	_touch(1, strike, false)
	await _frames(40) # let the running action finish
	_expect(await _starts_over(60) == 0, "lifting the last Strike finger stops repeats")
	_touch(0, stick, false)
	finished += 1


## A finger resting on "Replace Fire" while a nearer orb replaces Fire with a second finger.
func _check_stale_gesture() -> void:
	await _sandbox(0)
	await _carrier("carrier_earth", Vector2(48, 0))
	var button: Vector2 = main.pad.offer_rects[0].get_center()
	_touch(0, button, true)
	await _carrier("carrier_air", Vector2(0, 28))
	_expect(main.sim.player_offer().get("element", "") == "air", "nearer orb offered: %s" % main.sim.player_offer())
	_touch(1, button, true)
	_touch(1, button, false)
	await _frames(5)
	_expect(_elements() == ["air", "water"], "second finger takes the nearer orb: %s" % [_elements()])
	_expect(main.sim.player_offer().get("element", "") == "earth", "first orb offered again")
	_touch(0, button, false)
	await _frames(5)
	_expect(_elements() == ["air", "water"], "the old gesture does not replace Air: %s" % [_elements()])
	finished += 1


func _check_pause_while_repeating() -> void:
	await _sandbox(1)
	var strike: Vector2 = main.pad.centers[0]
	_touch(0, strike, true)
	_expect(await _starts_over(60) >= 2, "repeating before the pause")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(5)
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _frames(40)
	_expect(await _starts_over(60) == 0, "nothing starts after resuming")
	_touch(0, strike, false)
	_expect(await _starts_over(30) == 0, "the late lift does nothing")
	finished += 1


func _check_swap_counters() -> void:
	await _sandbox(0)
	_touch(0, main.pad.swap_center, true)
	_touch(0, main.pad.swap_center, false)
	_touch(0, main.pad.swap_center, true)
	_touch(0, main.pad.swap_center, false)
	await _frames(5)
	_expect(main.tele.swap_presses == 2 and main.sim.diagnostics().swaps == 2, "two taps, two swaps (%d, %d)" % [main.tele.swap_presses, main.sim.diagnostics().swaps])
	main.sim.set_player_elements(PackedStringArray(["fire"]))
	await _sandbox(0)
	_touch(0, main.pad.swap_center, true)
	_touch(0, main.pad.swap_center, false)
	await _frames(5)
	_expect(main.tele.swap_presses == 1 and main.sim.diagnostics().swaps == 0, "a press with one element is not a swap (%d, %d)" % [main.tele.swap_presses, main.sim.diagnostics().swaps])
	main.sim.set_player_elements(PackedStringArray())
	finished += 1


func _check_isometric_drag() -> void:
	await _sandbox(0)
	var control: Vector2 = main.pad.centers[1]
	var aim_sent := [Vector2.ZERO]
	var on_press := func(_slot: int, aim: Vector2) -> void: aim_sent[0] = aim
	main.pad.slot_pressed.connect(on_press)
	_touch(1, control, true)
	_drag(1, control + Vector2(0, -60))
	var preview_aim: Vector2 = main.pad.drags()[0].aim
	_touch(1, control + Vector2(0, -60), false)
	main.pad.slot_pressed.disconnect(on_press)
	var view_aim: Vector2 = main.transform.basis_xform(preview_aim).normalized()
	_expect(view_aim.is_equal_approx(Vector2.UP), "aim preview follows the screen drag: %s" % view_aim)
	_expect(preview_aim.is_equal_approx(aim_sent[0]), "release and preview agree")
	_expect(is_equal_approx(preview_aim.length(), 0.5), "projection preserves half-range drag")
	finished += 1


func _expect(cond: bool, what: String) -> void:
	if not cond:
		printerr("MAIN INPUT FAIL: ", what)
		ok = false
