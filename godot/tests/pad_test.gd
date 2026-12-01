extends SceneTree
## Touch pad behaviour, headless (M6): the swap button and the orb Replace buttons.

const VIEW := Vector2(1366, 1024)

var ok := true
var finished := 0 # checks that ran to the end: a script error aborts one silently


func _initialize() -> void:
	_check_swap()
	_expect(finished == 1, "every check ran to the end")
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


func _expect(cond: bool, what: String) -> void:
	if not cond:
		printerr("PAD FAIL: ", what)
		ok = false
