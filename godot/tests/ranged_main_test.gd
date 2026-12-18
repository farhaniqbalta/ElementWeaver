extends SceneTree
## M6.4e: the ranged attack and the Simple setting through the real main scene and its touch pad
## (sandbox, dev build), headless, run with --fixed-fps 60.

const INT_STRIDE := 12

var main
var ok := true


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	for i in 1200: # the effects warm-up pauses the sim
		if main.water_view == null or not main.water_view.warming:
			break
		await process_frame
	for element in ["fire", "water", "earth", "air"]:
		await _check_element(element)
	await _check_setting()
	print("RANGED MAIN %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _check_element(element: String) -> void:
	await _world(element)
	main.set_simple(true)
	await _frames(2)
	var started := await _tap("strike")
	_expect(started == element + "_ranged_1", "Simple on: Strike shoots at 350 px (%s)" % started)
	_expect(main.character_view == null or main.character_view.current_move == "strike", "%s: the hero casts the shot" % element)
	var drawn := 0 # M6.4e step 2: the element's ranged effect follows the shot (its 2D disc is hidden by *_VFX_FIELDS)
	for i in 25:
		await process_frame
		drawn = maxi(drawn, _shots(element).shots.size())
	_expect(drawn > 0, "%s: the ranged effect draws the shot" % element)
	var lost := await _lost(45)
	_expect(lost > 0, "%s: the shot lands" % element)
	main.set_simple(false)
	await _frames(2)
	started = await _tap("strike")
	_expect(started == element + "_strike_1", "Simple off: Strike is melee (%s)" % started)
	await _frames(70)
	started = await _tap("ranged")
	_expect(started == element + "_ranged_1", "Simple off: the Ranged button shoots (%s)" % started)
	lost = await _lost(70)
	_expect(lost > 0, "%s: the Ranged button's shot lands" % element)
	started = await _tap("heavy")
	_expect(started == element + "_strike_heavy", "Simple off: the Heavy button (%s)" % started)
	await _frames(90)


## The toolbar button applies at once and is saved; the pad follows.
func _check_setting() -> void:
	var cfg := ConfigFile.new()
	cfg.load(main.SETTINGS_PATH)
	var before = cfg.get_value("accessibility", "simple_attack", null)
	main.set_simple(true)
	for on in [false, true]:
		main.simple_button.pressed.emit()
		await _frames(2)
		_expect(main.sim.simple_attack() == on and main.pad.simple == on, "the button sets Simple %s" % on)
		_expect(main.simple_button.text == ("Simple: on" if on else "Simple: off"), "its label follows (%s)" % main.simple_button.text)
		_expect(main._load_setting("simple_attack", -1.0) == (1.0 if on else 0.0), "it is saved")
	main.set_simple(false)
	main._restart()
	await _frames(3)
	_expect(not main.sim.simple_attack(), "a restart keeps it")
	cfg.load(main.SETTINGS_PATH)
	cfg.set_value("accessibility", "simple_attack", before) # null erases the key
	cfg.save(main.SETTINGS_PATH)


## A fresh sandbox holding `element`, with a dummy 350 px ahead.
func _world(element: String) -> void:
	main.sim.set_player_elements(PackedStringArray([element, "fire" if element != "fire" else "air"]))
	main._stop()
	await _frames(3)
	main.sim.call("debug_spawn", "dummy", main.sim.player_position() + Vector2(350, 0))
	await _frames(3)


func _touch(at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = pressed
	main._input(e)


## Tap the pad button for `slot`; the action it starts.
func _tap(slot: String) -> String:
	var at: Vector2 = main.pad.centers[Array(main.pad.slot_names).find(slot)]
	_touch(at, true)
	await _frames(2)
	_touch(at, false)
	for i in 10:
		await process_frame
		var a := _ints_of(main.player_key)
		if not a.is_empty() and a[6] >= 0:
			return main.sim.action_name(a[6])
	return ""


## The element's ranged effect driver in the overlay.
func _shots(element: String) -> Node3D:
	var view = main.water_view
	return {"water": view.water_shots, "earth": view.earth.shots, "air": view.air.shots, "fire": view.fire.shots}[element]


func _ints_of(key: Vector2i) -> PackedInt32Array:
	var ints: PackedInt32Array = main.sim.entity_ints()
	for o in range(0, ints.size(), INT_STRIDE):
		if Vector2i(ints[o], ints[o + 1]) == key:
			return ints.slice(o, o + INT_STRIDE)
	return PackedInt32Array()


func _dummy_health() -> int:
	var ints: PackedInt32Array = main.sim.entity_ints()
	for o in range(0, ints.size(), INT_STRIDE):
		if main.sim.archetype_name(ints[o + 2]) == "dummy":
			return ints[o + 4]
	return 0


## Health the dummy loses over `n` frames.
func _lost(n: int) -> int:
	var before := _dummy_health()
	await _frames(n)
	return before - _dummy_health()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _expect(cond: bool, what: String) -> void:
	if not cond:
		printerr("RANGED MAIN FAIL: ", what)
		ok = false
