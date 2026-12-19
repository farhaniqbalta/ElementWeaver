extends SceneTree
## M6.5a: the spell buttons show Void, Water Sphere and Lightning; the dev Spell book equips any
## spell into any slot, saves the choice, and keeps it across a restart. Through the pad a charge
## spell charges while held and casts on lift; Void, in any slot, casts on lift with the drag aim.
## Run headless with --fixed-fps 60.

var main
var ok := true
var slots := {}


func _initialize() -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")
	var before = cfg.get_value("dev", "spells") if cfg.has_section_key("dev", "spells") else null
	cfg.set_value("dev", "spells", PackedStringArray(["lightning", "lightning", "void"]))
	cfg.save("user://settings.cfg") # test scripts must not pick this up
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	for i in main.sim.slot_count():
		slots[main.sim.slot_name(i)] = i
	var labels: PackedStringArray = main.pad.labels
	_expect(labels[slots.control] == "Void" and labels[slots.manipulate] == "Water Sphere" and labels[slots.ultimate] == "Lightning", "default spell labels (%s)" % labels)

	main.book_buttons["lightning"][0].pressed.emit()
	await _frames(10) # the first frames run no ticks yet
	_expect(_bound("control") == "lightning", "the book puts Lightning on Control (%s)" % _bound("control"))
	_expect(main.book_buttons["lightning"][0].button_pressed and not main.book_buttons["void"][0].button_pressed, "the book marks the equipped spell")
	cfg.load("user://settings.cfg")
	var saved = cfg.get_value("dev", "spells", PackedStringArray())
	_expect(saved == PackedStringArray(["lightning", "water_sphere", "lightning"]), "the choice is saved (%s)" % saved)
	main._restart()
	await _frames(3)
	_expect(_bound("control") == "lightning", "spells survive restart (%s)" % _bound("control"))

	# Charge through the pad: held, nothing cast and no cooldown; lifted, it casts.
	_expect(main.pad.gesture["control"] == "charge", "a charge spell uses the charge gesture")
	_touch(slots.control, true)
	await _frames(130)
	_expect(main.sim.player_slot_cooldown(slots.control) == 0, "still charging after 130 ticks")
	_touch(slots.control, false)
	await _frames(5)
	_expect(main.sim.player_slot_cooldown(slots.control) > 0, "the lift casts it")
	await _frames(30) # Lightning's recovery takes no other press

	# Void on slot 3 casts on lift, aimed by the drag.
	main.book_buttons["void"][2].pressed.emit()
	await _frames(3)
	_expect(_bound("ultimate") == "void" and main.pad.gesture["ultimate"] == "release", "Void on Ultimate fires on release (%s)" % main.pad.gesture["ultimate"])
	_touch(slots.ultimate, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = main.pad.centers[slots.ultimate] + Vector2(100, 0)
	main.pad.handle_input(drag)
	await _frames(2)
	_expect(main.sim.player_slot_cooldown(slots.ultimate) == 0, "nothing cast while the finger is down")
	_touch(slots.ultimate, false, drag.position)
	await _frames(5)
	_expect(main.sim.player_slot_cooldown(slots.ultimate) > 0, "the lift casts Void")

	cfg.load("user://settings.cfg")
	if before == null:
		cfg.erase_section_key("dev", "spells")
	else:
		cfg.set_value("dev", "spells", before)
	cfg.save("user://settings.cfg")
	print("SPELL BOOK %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _bound(slot: String) -> String:
	return main.sim.action_name(main.sim.player_slot_action(slots[slot]))


func _touch(slot: int, down: bool, at := Vector2.INF) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = down
	e.position = main.pad.centers[slot] if at == Vector2.INF else at
	main.pad.handle_input(e)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _expect(cond: bool, what: String) -> void:
	if not cond:
		printerr("SPELL BOOK FAIL: ", what)
		ok = false
