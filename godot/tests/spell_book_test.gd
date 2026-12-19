extends SceneTree
## M6.5a: the spell buttons show Void, Water Sphere and Lightning; the dev Spell book equips any
## spell into any slot, saves the choice, and keeps it across a restart. M6.5c: the book is slots first:
## tap a slot tile, then a spell card; cards show element, point/charge and cooldown from the pack; the
## old moves sit in a collapsed section. Through the pad a charge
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

	var names := ["Void", "Water Sphere", "Lightning"]
	for i in 3:
		_expect(names[i] in main.book_tiles[i].text, "tile %d names %s (%s)" % [i, names[i], main.book_tiles[i].text])
	_expect("air · point" in main._card_text("void") and "10 s" in main._card_text("void"), "Void's card: air, point, 10 s (%s)" % main._card_text("void"))
	_expect("water · charge" in main._card_text("water_sphere") and "8 s" in main._card_text("water_sphere"), "Water Sphere's card: water, charge, 8 s (%s)" % main._card_text("water_sphere"))
	# M6.5d: five more cards, from the pack
	for a in ["absolute_zero", "pressure_beam", "fire_meteor", "boulder", "star_pillar"]:
		_expect(main.book_cards.has(a), "the book has %s" % a)
	_expect("ice" in main._card_text("absolute_zero") and "15 s" in main._card_text("absolute_zero"), "Absolute Zero's card: ice, 15 s (%s)" % main._card_text("absolute_zero"))
	_expect("earth · charge" in main._card_text("boulder"), "Gathering Boulder's card: earth, charge (%s)" % main._card_text("boulder"))
	_check_marks()

	main.book_tiles[0].pressed.emit()
	main.book_cards["lightning"].pressed.emit()
	await _frames(10) # the first frames run no ticks yet
	_expect(_bound("control") == "lightning", "tile then card puts Lightning on Control (%s)" % _bound("control"))
	_expect(main.book_cards["lightning"].button_pressed and not main.book_cards["void"].button_pressed, "the book marks the equipped spell")
	var first: String = main._card_text("lightning").get_slice("\n", 0)
	_expect(first.ends_with("U") and not "C" in first.trim_prefix("Lightning"), "Lightning's card shows it is on Ultimate too (%s)" % first)
	_check_marks()
	cfg.load("user://settings.cfg")
	var saved = cfg.get_value("dev", "spells", PackedStringArray())
	_expect(saved == PackedStringArray(["lightning", "water_sphere", "lightning"]), "the choice is saved (%s)" % saved)
	main._restart()
	await _frames(3)
	_expect(_bound("control") == "lightning", "spells survive restart (%s)" % _bound("control"))
	_expect("Lightning" in main.book_tiles[0].text, "the tile shows it after the restart (%s)" % main.book_tiles[0].text)

	# The old moves: collapsed, opened, equipped like any spell.
	_expect(not main.old_box.visible, "the old moves start collapsed")
	main.old_toggle.pressed.emit()
	_expect(main.old_box.visible, "the toggle opens the old moves")
	main.book_tiles[1].pressed.emit()
	main.book_cards["control_placeholder"].pressed.emit()
	await _frames(3)
	# an old move follows the active element (control_placeholder plays fire_patch for Fire)
	_expect(main.spells[1] == "control_placeholder" and _bound("manipulate") != "water_sphere" and "Old Control" in main.book_tiles[1].text, "an old move on Manipulate (%s, %s)" % [_bound("manipulate"), main.book_tiles[1].text.replace("\n", " / ")])
	_expect("old · " in main._card_text("control_placeholder"), "an old move's card says old (%s)" % main._card_text("control_placeholder"))
	_check_marks()
	main.book_cards["water_sphere"].pressed.emit()
	await _frames(3)

	# A real tap flips a toggle before `pressed`: a refused equip must put the marks back.
	main.book_cards["void"].set_pressed_no_signal(true)
	main._equip(main.book_slot, "no_such_spell")
	_check_marks()
	# Turning the dev tools off closes the book with them.
	main._toggle_book()
	_expect(main.spell_book.visible, "the toolbar button opens the book")
	main._set_dev_tools(false)
	_expect(not main.spell_book.visible, "turning the dev tools off closes the book")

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
	main.book_tiles[2].pressed.emit()
	main.book_cards["void"].pressed.emit()
	await _frames(3)
	_check_marks()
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


## Every tile is pressed only when selected; every card only when it is on the selected slot.
func _check_marks() -> void:
	for i in 3:
		_expect(main.book_tiles[i].button_pressed == (i == main.book_slot), "tile %d marked iff selected" % i)
	for action in main.book_cards:
		_expect(main.book_cards[action].button_pressed == (main.spells[main.book_slot] == action), "%s card marked iff on the selected slot" % action)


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
