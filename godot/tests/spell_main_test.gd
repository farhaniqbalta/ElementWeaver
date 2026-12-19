extends SceneTree
## M6.5b: the spell effects through the real main scene (sandbox, dev build), headless, run with
## --fixed-fps 60. A recorder stands in for Void's effect here (the real effects have their own checks):
## its field's placeholder is hidden; a freeze it asks for holds the game only with Big hits on, and
## never drops the player's held charge; its screen numbers reach the screen pass, which hides at rest.

const STUB := preload("res://tests/spell_stub.gd")

var main
var ok := true
var done := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	for i in 1200: # the effects warm-up pauses the sim
		if main.water_view == null or not main.water_view.warming:
			break
		await process_frame
	await _check_freeze_and_screen()
	_expect(done == 1, "every check ran (%d)" % done)
	print("SPELL MAIN %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _check_freeze_and_screen() -> void:
	main.set_simple(false)
	_expect(not main.big_hits, "a test script starts with Big hits off")
	_expect(main._vfx_hides("void") and main._vfx_hides("lightning_fly_3") and main._vfx_hides("scorch_2"), "the spells' placeholders are hidden")
	var spells = main.water_view.spells
	spells.effects = {"void": STUB}
	var control := Array(main.pad.slot_names).find("control")
	var manipulate := Array(main.pad.slot_names).find("manipulate")
	main.sim.submit_slot_press(control, Vector2.RIGHT)
	await _frames(2)
	main.sim.submit_slot_release(control)
	for i in 30:
		if spells.count() > 0:
			break
		await process_frame
	if not _expect(spells.count() == 1, "casting Void makes its effect (%d)" % spells.count()):
		return
	var fx = spells.live[0].fx
	# the screen pass shows the effect's numbers, and hides at rest
	_expect(not main.screen_pass.visible, "the screen pass hides at rest")
	fx.want_dark = 0.5
	await _frames(2)
	_expect(main.screen_pass.visible and is_equal_approx(main.screen_pass.material.get_shader_parameter("dark"), 0.5), "the screen pass draws the effect's darkening")
	fx.want_dark = 0.0
	await _frames(2)
	_expect(not main.screen_pass.visible, "the screen pass hides again")
	# Big hits off: no freeze
	var t0: int = main.sim.tick()
	fx.want_freeze = 10.0
	await _frames(1)
	fx.want_freeze = 0.0
	await _frames(5)
	_expect(main.sim.tick() - t0 >= 5, "Big hits off: the game runs on (%d ticks)" % (main.sim.tick() - t0))
	await _frames(40) # Void's recovery
	# Big hits on: the game holds, and a held charge stays held through it
	main.big_hits = true
	main.sim.submit_slot_press(manipulate, Vector2.RIGHT)
	await _frames(5)
	_expect(_action() == "water_sphere", "the sphere charges (%s)" % _action())
	fx.want_freeze = 10.0
	await _frames(1)
	fx.want_freeze = 0.0
	var t1: int = main.sim.tick()
	await _frames(8)
	_expect(main.sim.tick() == t1, "Big hits on: the game holds (%d ticks ran)" % (main.sim.tick() - t1))
	await _frames(6)
	_expect(main.sim.tick() > t1, "the game runs again after the freeze")
	_expect(_action() == "water_sphere", "the charge is still held after the freeze (%s)" % _action())
	main.sim.submit_slot_release(manipulate)
	# a world change ends a freeze and clears the screen
	fx.want_freeze = 30.0
	fx.want_dark = 0.5
	await _frames(1)
	main._stop()
	await _frames(2)
	_expect(main.freeze_left == 0.0 and spells.count() == 0 and not main.screen_pass.visible, "a world change ends the freeze and clears the screen")
	done += 1


func _action() -> String:
	var ints: PackedInt32Array = main.last_ints
	for o in range(0, ints.size(), main.INT_STRIDE):
		if Vector2i(ints[o], ints[o + 1]) == main.player_key:
			return main.sim.action_name(ints[o + 6]) if ints[o + 6] >= 0 else ""
	return ""


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("SPELL MAIN FAIL: ", what)
		ok = false
	return cond
