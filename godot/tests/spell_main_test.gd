extends SceneTree
## M6.5b: the spell effects through the real main scene (sandbox, dev build), headless, run with
## --fixed-fps 60. A recorder stands in for Void's effect here (the real effects have their own checks):
## its field's placeholder is hidden; a freeze it asks for holds the game only with Big hits on, and
## never drops the player's held charge; its screen numbers reach the screen pass, which hides at rest.
## Then each real effect by play: Void draws where its field is, bends the frame, shakes the camera, and
## holds the game 10 ticks at its clap. Water Sphere charged to Lv 3 through the pad flies to its field, holds the
## game 8 ticks at the landing and leaves real wet ground. Lightning held to Lv 3 strikes its field, cuts to an
## inverted impact frame and holds the game 12 ticks.
## M6.5d: Absolute Zero by play: its effect is Ice 01's; an enemy in reach stops where the ice reaches it and stays
## put through the shatter and the snow; the jellies turn snow white under it.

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
	await _check_void()
	await _check_sphere()
	await _check_lightning()
	await _check_absolute_zero()
	_expect(done == 5, "every check ran (%d)" % done)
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


func _check_void() -> void:
	main._stop()
	await _frames(3)
	main.big_hits = true
	var spells = main.water_view.spells
	spells.effects = spells.EFFECTS
	var control := Array(main.pad.slot_names).find("control")
	main.sim.submit_slot_press(control, Vector2.RIGHT)
	await _frames(2)
	main.sim.submit_slot_release(control)
	var core := 0.0
	var trauma := 0.0
	for i in 150:
		await process_frame
		core = maxf(core, main.screen_pass.material.get_shader_parameter("core") if main.screen_pass.visible else 0.0)
		trauma = maxf(trauma, main.feedback.trauma)
	if not _expect(spells.count() == 1, "casting Void makes its effect (%d)" % spells.count()):
		return
	_expect(spells.live[0].fx.get_script().resource_path == "res://vfx/spells/void.gd", "the effect is Air 12's vacuum")
	_expect(spells.live[0].key != null, "it follows the void field")
	_expect(core > 0.0 and trauma > 0.1, "the void bends the frame and shakes the camera (%s, %s)" % [core, trauma])
	var held := 0
	for i in 120:
		var t0: int = main.sim.tick()
		await process_frame
		if main.sim.tick() == t0:
			held += 1
	_expect(held >= 9 and held <= 11, "the clap holds the game 10 ticks (%d frames held)" % held)
	main.big_hits = false
	done += 1


func _check_sphere() -> void:
	main._stop()
	await _frames(3)
	main.big_hits = true
	var spells = main.water_view.spells
	var manipulate := Array(main.pad.slot_names).find("manipulate")
	main.sim.submit_slot_press(manipulate, Vector2.RIGHT)
	await _frames(192)
	main.sim.submit_slot_release(manipulate)
	for i in 20:
		await process_frame
		if spells.count() > 0 and spells.live[0].key != null:
			break
	if not _expect(spells.count() == 1 and spells.live[0].key != null, "the sphere's effect follows its fly field"):
		return
	_expect(spells.live[0].fx.get_script().resource_path == "res://vfx/spells/sphere.gd" and spells.live[0].level == 3, "the effect is Water 22's orb at Lv 3")
	var held := 0
	var wet := false
	for i in 90:
		var t0: int = main.sim.tick()
		await process_frame
		if main.sim.tick() == t0:
			held += 1
		wet = wet or _has_field("wet_ground")
	_expect(held >= 7 and held <= 9, "the landing holds the game 8 ticks (%d frames held)" % held)
	_expect(wet, "the landing leaves real wet ground")
	main.big_hits = false
	done += 1


func _check_lightning() -> void:
	main._stop()
	await _frames(3)
	main.big_hits = true
	var spells = main.water_view.spells
	var ultimate := Array(main.pad.slot_names).find("ultimate")
	main.sim.submit_slot_press(ultimate, Vector2.RIGHT)
	await _frames(200)
	main.sim.submit_slot_release(ultimate)
	for i in 30:
		await process_frame
		if spells.count() > 0 and spells.live[0].key != null:
			break
	if not _expect(spells.count() == 1 and spells.live[0].key != null, "the javelin follows its fly field"):
		return
	_expect(spells.live[0].fx.get_script().resource_path == "res://vfx/spells/javelin.gd" and spells.live[0].level == 3, "the effect is Lightning 06's javelin at Lv 3")
	var held := 0
	var inverted := false
	for i in 60:
		var t0: int = main.sim.tick()
		await process_frame
		if main.sim.tick() == t0:
			held += 1
		inverted = inverted or (main.screen_pass.visible and main.screen_pass.material.get_shader_parameter("impact") > 0.0)
	_expect(held >= 11 and held <= 13, "the strike holds the game 12 ticks (%d frames held)" % held)
	_expect(inverted, "an inverted impact frame")
	_expect(_has_field("scorch_3") and main._vfx_hides("scorch_3"), "the game's scorch is there, under the javelin's own")
	main.big_hits = false
	done += 1


func _check_absolute_zero() -> void:
	main._stop()
	await _frames(3)
	main.big_hits = false
	var spells = main.water_view.spells
	spells.effects = spells.EFFECTS
	main._equip(0, "absolute_zero", false)
	var at: Vector2 = main.sim.player_position() + Vector2(300, 0)
	main.sim.call("debug_spawn", "swarm", at)
	await _frames(2)
	var control := Array(main.pad.slot_names).find("control")
	main.sim.submit_slot_press(control, Vector2.RIGHT)
	await _frames(2)
	main.sim.submit_slot_release(control)
	await _frames(44 + 30) # the slam, then the front passes 300 px (about 16 ticks)
	if not _expect(spells.count() == 1, "casting Absolute Zero makes its effect (%d)" % spells.count()):
		return
	_expect(spells.live[0].fx.get_script().resource_path == "res://vfx/spells/zero.gd", "the effect is Ice 01's")
	var held: Vector2 = _nearest(at)
	await _frames(200) # through the shatter (lab tick 144) into the snow
	_expect(_nearest(at).distance_to(held) < 0.5, "the enemy stays where the ice caught it (%s -> %s)" % [held, _nearest(at)])
	var snow: float = main.character_view.enemies.layers.values()[0].mat.get_shader_parameter("snow") if main.character_view != null else 1.0
	_expect(spells.snow > 0.8 and snow > 0.8, "the enemies turn snow white (%s, %s)" % [spells.snow, snow])
	main._equip(0, "void", false)
	done += 1


func _nearest(to: Vector2) -> Vector2:
	var best := Vector2.INF
	for e in main._enemy_positions():
		if e.distance_to(to) < best.distance_to(to):
			best = e
	return best


func _has_field(name: String) -> bool:
	var r: PackedFloat32Array = main.feedback.fields
	for o in range(0, r.size(), 14):
		if main.field_names.get(int(r[o + 2]), "") == name:
			return true
	return false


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
