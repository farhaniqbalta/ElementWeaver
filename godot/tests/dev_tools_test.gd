extends SceneTree
## M6.5: the dev tools are hidden by default (the element chooser stays); Settings shows a "Dev tools" toggle that shows them, and it is saved.

var main
var ok := true


func _initialize() -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")
	var before = cfg.get_value("accessibility", "dev_tools", null)
	cfg.set_value("accessibility", "dev_tools", null) # erase: a first run
	cfg.save("user://settings.cfg")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_expect(not main.dev_box.visible and not main.label.visible, "a first run hides the dev tools and the debug text")
	_expect(not main.settings_box.visible, "the settings are folded away")
	_expect(main.pair_button.is_visible_in_tree() and main.settings_button.is_visible_in_tree(), "the element chooser and Settings stay on screen")
	main.settings_button.pressed.emit()
	_expect(main.settings_box.visible, "Settings opens them")
	_expect(main.dev_button.text == "Dev tools: off", "the toggle says off (%s)" % main.dev_button.text)
	main.dev_button.pressed.emit()
	_expect(main.dev_box.visible and main.label.visible and main.dev_button.text == "Dev tools: on", "the toggle shows them")
	_expect(main._load_setting("dev_tools", 0.0) == 1.0, "it is saved")
	main.dev_button.pressed.emit()
	_expect(not main.dev_box.visible and not main.label.visible, "and hides them again")
	cfg.load("user://settings.cfg")
	cfg.set_value("accessibility", "dev_tools", before)
	cfg.save("user://settings.cfg")
	print("DEV TOOLS %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _expect(cond: bool, what: String) -> void:
	if not cond:
		printerr("DEV TOOLS FAIL: ", what)
		ok = false
