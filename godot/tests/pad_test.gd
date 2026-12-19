extends SceneTree
## Touch pad behaviour, headless (M6): the swap button and the orb Replace buttons.

const VIEW := Vector2(1366, 1024)

var ok := true
var finished := 0 # checks that ran to the end: a script error aborts one silently


func _initialize() -> void:
	_check_swap()
	_check_offer()
	_check_cancelled()
	_check_stale_replacement()
	_check_two_fingers_on_a_slot()
	_check_simple()
	await _check_toolbar()
	_expect(finished == 7, "every check ran to the end")
	print("PAD %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


## A set-up pad plus the list its signals are recorded into.
func _make_pad() -> Array:
	var pad = load("res://action_pad.gd").new()
	root.add_child(pad)
	pad.setup(PackedStringArray(["strike", "control", "manipulate", "dodge", "ultimate"]), VIEW)
	pad.set_elements(PackedStringArray(["fire", "water"]), 0)
	var got: Array = []
	pad.slot_pressed.connect(func(slot: int, _aim: Vector2) -> void: got.append(["slot", slot]))
	pad.swap_pressed.connect(func() -> void: got.append(["swap"]))
	return [pad, got]


func _touch(pad, pos: Vector2, pressed: bool, finger := 0) -> bool:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = pos
	e.pressed = pressed
	return pad.handle_input(e)


func _check_swap() -> void:
	var made := _make_pad()
	var pad = made[0]
	var got: Array = made[1]
	_expect(_touch(pad, pad.swap_center, true), "swap touch is consumed")
	_expect(got == [["swap"]], "swap fires on touch-down (%s)" % [got])
	_touch(pad, pad.swap_center, false)
	_expect(got == [["swap"]], "release adds nothing (%s)" % [got])
	got.clear()
	_touch(pad, pad.centers[0], true, 1)
	_expect(got == [["slot", 0]], "strike is not a swap (%s)" % [got])
	for i in pad.centers.size():
		_expect(pad.swap_center.distance_to(pad.centers[i]) >= pad.radii[i] + pad.swap_radius, "swap clears slot %d" % i)
	finished += 1


func _check_offer() -> void:
	var made := _make_pad()
	var pad = made[0]
	var got: Array = made[1]
	pad.offer_chosen.connect(func(serial: int, index: int) -> void: got.append(["offer", serial, index]))
	var early := Vector2(VIEW.x / 2.0 + 120.0, VIEW.y - 60.0) # where the second button will be
	var outside := Vector2(VIEW.x / 2.0 + 120.0, VIEW.y - 400.0)
	pad.set_offer({})
	_expect(pad.offer_rects.is_empty(), "no offer, no buttons")
	_expect(not _touch(pad, early, true), "no offer: the touch is not consumed")
	pad.set_offer({"serial": 7, "element": "earth"})
	_touch(pad, early, false)
	_expect(got.is_empty(), "a finger already down can't accept (%s)" % [got])
	_expect(pad.offer_rects.size() == 2, "one button per carried element")
	for r in pad.offer_rects:
		_expect(r.position.x >= VIEW.x / 2.0, "button outside the joystick half (%s)" % r)
		for i in pad.centers.size():
			_expect(r.position.distance_to(pad.centers[i]) > pad.radii[i] and r.end.x < pad.centers[i].x - pad.radii[i], "button clears slot %d" % i)
	var a: Vector2 = pad.offer_rects[0].get_center()
	var b: Vector2 = pad.offer_rects[1].get_center()
	_expect(early.distance_to(b) < 80.0 and pad.offer_rects[1].has_point(early), "test point sits on the second button")
	_expect(_touch(pad, b, true), "button touch is consumed")
	_expect(got.is_empty(), "nothing on touch-down")
	_touch(pad, b, false)
	_expect(got == [["offer", 7, 1]], "release on the button accepts it (%s)" % [got])
	got.clear()
	_touch(pad, outside, true)
	_touch(pad, b, false)
	_touch(pad, b, true)
	_touch(pad, outside, false)
	_touch(pad, a, true)
	_touch(pad, b, false)
	_expect(got.is_empty(), "down and up must be on the same button (%s)" % [got])
	_touch(pad, a, true)
	pad.set_offer({"serial": 8, "element": "air"})
	_touch(pad, a, false)
	_expect(got.is_empty(), "a different orb under the finger is not accepted (%s)" % [got])
	_touch(pad, a, true)
	pad.clear()
	_touch(pad, a, false)
	_expect(got.is_empty(), "cleared input accepts nothing (%s)" % [got])
	_touch(pad, a, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = outside
	_expect(pad.handle_input(drag), "a drag from a button never reaches the joystick")
	_touch(pad, outside, false)
	pad.set_elements(PackedStringArray(["fire"]), 0)
	pad.set_offer({"serial": 8, "element": "air"})
	_expect(pad.offer_rects.size() == 1, "one element, one button")
	pad.set_offer({})
	_expect(pad.offer_rects.is_empty() and not _touch(pad, a, true), "buttons go away with the offer")
	finished += 1


## A touch the system cancels (Control Center swipe, call banner) acts on nothing, but
## still lets go of a held button.
func _check_cancelled() -> void:
	var made := _make_pad()
	var pad = made[0]
	var got: Array = made[1]
	pad.offer_chosen.connect(func(serial: int, index: int) -> void: got.append(["offer", serial, index]))
	pad.slot_released.connect(func(slot: int) -> void: got.append(["released", slot]))
	pad.set_offer({"serial": 7, "element": "earth"})
	var button: Vector2 = pad.offer_rects[0].get_center()
	_touch(pad, button, true)
	_expect(_cancel(pad, button), "cancelled button touch is consumed")
	_expect(got.is_empty(), "a cancelled touch accepts no orb (%s)" % [got])
	_touch(pad, button, false)
	_expect(got.is_empty(), "and leaves nothing armed (%s)" % [got])
	_touch(pad, pad.centers[1], true) # Control fires on release
	_cancel(pad, pad.centers[1])
	_expect(got == [["released", 1]], "a cancelled release-mode touch casts nothing (%s)" % [got])
	got.clear()
	_touch(pad, pad.centers[0], true) # Strike fires on touch-down and is held
	_cancel(pad, pad.centers[0])
	_expect(got == [["slot", 0], ["released", 0]], "a cancelled held Strike is let go (%s)" % [got])
	# M6.5a: a charge spell presses on touch-down; a cancelled touch is not a choice, so it
	# cancels the charge instead of letting go (which would cast it).
	got.clear()
	pad.gesture["control"] = "charge"
	pad.slot_cancelled.connect(func(slot: int) -> void: got.append(["cancelled", slot]))
	_touch(pad, pad.centers[1], true)
	_expect(got == [["slot", 1]], "a charge presses on touch-down (%s)" % [got])
	_cancel(pad, pad.centers[1])
	_expect(got == [["slot", 1], ["cancelled", 1]], "a cancelled charge is cancelled, not cast (%s)" % [got])
	got.clear()
	_touch(pad, pad.centers[1], true)
	_touch(pad, pad.centers[1], false)
	_expect(got == [["slot", 1], ["released", 1]], "a lifted charge is let go: it casts (%s)" % [got])
	finished += 1


func _cancel(pad, pos: Vector2, finger := 0) -> bool:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = pos
	e.pressed = false
	e.canceled = true
	return pad.handle_input(e)


## A resting finger chose "replace Fire". If that element changes underneath it (another
## orb taken with a second finger) and the first orb is offered again, lifting must not
## replace whatever now sits there.
func _check_stale_replacement() -> void:
	var made := _make_pad()
	var pad = made[0]
	var got: Array = made[1]
	pad.offer_chosen.connect(func(serial: int, index: int) -> void: got.append(["offer", serial, index]))
	pad.set_offer({"serial": 7, "element": "earth"})
	var button: Vector2 = pad.offer_rects[0].get_center()
	_touch(pad, button, true)
	pad.set_offer({"serial": 8, "element": "air"}) # a nearer orb, taken meanwhile
	pad.set_elements(PackedStringArray(["air", "water"]), 0)
	pad.set_offer({"serial": 7, "element": "earth"})
	_touch(pad, button, false)
	_expect(got.is_empty(), "a gesture made for Fire replaces nothing else (%s)" % [got])
	pad.set_elements(PackedStringArray(["fire", "water"]), 0)
	pad.set_offer({"serial": 7, "element": "earth"})
	_touch(pad, button, true)
	pad.set_elements(PackedStringArray(["fire", "air"]), 1) # only the other element
	pad.set_offer({"serial": 7, "element": "earth"})
	_touch(pad, button, false)
	_expect(got == [["offer", 7, 0]], "the choice stands while its element is unchanged (%s)" % [got])
	finished += 1


## The core holds one bit per slot, so a second finger lifting must not let go of a slot
## the first finger still holds.
func _check_two_fingers_on_a_slot() -> void:
	for cancelled in [false, true]:
		var made := _make_pad()
		var pad = made[0]
		var got: Array = made[1]
		pad.slot_released.connect(func(slot: int) -> void: got.append(["released", slot]))
		_touch(pad, pad.centers[0], true, 0)
		_touch(pad, pad.centers[0], true, 1)
		if cancelled:
			_cancel(pad, pad.centers[0], 1)
		else:
			_touch(pad, pad.centers[0], false, 1)
		_expect(got == [["slot", 0], ["slot", 0]], "slot still held (cancelled %s): %s" % [cancelled, got])
		_touch(pad, pad.centers[0], false, 0)
		_expect(got == [["slot", 0], ["slot", 0], ["released", 0]], "last finger releases once: %s" % [got])
	finished += 1


## M6.4e: Ranged and Heavy exist only with Simple off, and never overlap another button.
func _check_simple() -> void:
	var pad = load("res://action_pad.gd").new()
	root.add_child(pad)
	pad.setup(PackedStringArray(["strike", "control", "manipulate", "dodge", "ultimate", "ranged", "heavy"]), VIEW)
	pad.set_elements(PackedStringArray(["fire", "water"]), 0)
	pad.set_offer({"serial": 7, "element": "earth"})
	var got: Array = []
	pad.slot_pressed.connect(func(slot: int, _aim: Vector2) -> void: got.append(["slot", slot]))
	pad.slot_released.connect(func(slot: int) -> void: got.append(["released", slot]))
	pad.set_simple(true)
	for slot in [5, 6]:
		_expect(not _touch(pad, pad.centers[slot], true), "slot %d is not touchable with Simple on" % slot)
		_touch(pad, pad.centers[slot], false)
	_expect(got.is_empty(), "hidden buttons do nothing (%s)" % [got])
	pad.set_simple(false)
	for slot in [5, 6]:
		got.clear()
		_touch(pad, pad.centers[slot], true)
		_touch(pad, pad.centers[slot], false)
		_expect(got == [["slot", slot], ["released", slot]], "slot %d presses on touch-down (%s)" % [slot, got])
		for i in pad.centers.size():
			_expect(i == slot or pad.centers[slot].distance_to(pad.centers[i]) >= pad.radii[slot] + pad.radii[i], "slot %d clears slot %d" % [slot, i])
		_expect(pad.centers[slot].distance_to(pad.swap_center) >= pad.radii[slot] + pad.swap_radius, "slot %d clears swap" % slot)
		for r in pad.offer_rects:
			var near: Vector2 = pad.centers[slot].clamp(r.position, r.end)
			_expect(pad.centers[slot].distance_to(near) >= pad.radii[slot], "slot %d clears the orb buttons" % slot)
	got.clear()
	_touch(pad, pad.centers[5], true)
	pad.set_simple(true)
	_touch(pad, pad.centers[5], false)
	_expect(got == [["slot", 5], ["released", 5]], "a held Ranged is let go once when it disappears (%s)" % [got])
	finished += 1


## Every dev toolbar button is on screen, and none sits under the debug text.
func _check_toolbar() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var bottom := 0.0
	for b in main.hold_button.get_parent().get_children():
		var r: Rect2 = b.get_global_rect()
		_expect(r.position.x >= 0.0 and r.end.x <= VIEW.x, "toolbar button on screen: %s %s" % [b.text, r])
		bottom = maxf(bottom, r.end.y)
	_expect(main.label.position.y >= bottom, "debug text below the toolbar (%d < %d)" % [main.label.position.y, bottom])
	main.queue_free()
	finished += 1


func _expect(cond: bool, what: String) -> void:
	if not cond:
		printerr("PAD FAIL: ", what)
		ok = false
