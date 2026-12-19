extends SceneTree
## M6.5b: the spell effects on synthetic state, headless.
## 1. Driver: one effect per cast, keyed by the action serial; a charge's level action joins its cast;
##    the landing field is the one its cast's action spawned; a charge that ends with no cast is
##    cancelled and goes when finished; freezes and screens combine; reset clears everything.

const DRIVER := preload("res://vfx/spells/spell_fx.gd")
const STUB := preload("res://tests/spell_stub.gd")
const NEUTRAL: Dictionary = preload("res://vfx/spells/spell_effect.gd").NEUTRAL
const NAMES := {0: "void", 1: "water_sphere_fly_2", 2: "wet_ground"}
var ok := true
var done := 0 # checks that ran to their end: a script error only leaves its function


func _initialize() -> void:
	await process_frame
	_check_driver()
	_expect(done == 1, "every check ran (%d)" % done)
	print("SPELL VFX %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("SPELL VFX FAIL: ", what)
		ok = false
	return cond


static func _rec(index: int, def: int, pos: Vector2, age: float) -> PackedFloat32Array:
	return PackedFloat32Array([index, 0, def, 0, pos.x, pos.y, pos.x, pos.y, 12, 30, age, 1, 0, 0])


static func _player(action: String, serial: int, t: int) -> Dictionary:
	return {"action": action, "serial": serial, "t": t, "pos": Vector2(10, 20), "aim": Vector2.RIGHT}


func _driver() -> Node3D:
	var d: Node3D = DRIVER.new()
	d.effects = {"void": STUB, "water_sphere": STUB}
	root.add_child(d)
	return d


func _fx(d: Node3D, i := 0) -> Node3D:
	return d.live[i].fx


func _check_driver() -> void:
	var none := PackedFloat32Array()
	var enemies := PackedVector2Array([Vector2(100, 0)])
	# one effect per cast serial
	var d := _driver()
	d.update(none, NAMES, _player("void", 5, 3), {}, {}, enemies, 3.0, 3.0, true)
	d.update(none, NAMES, _player("void", 5, 4), {}, {}, enemies, 4.0, 4.0, true)
	_expect(d.count() == 1, "one effect per cast (%d)" % d.count())
	var s: Dictionary = _fx(d).states[-1]
	_expect(s.action == "void" and is_equal_approx(s.t, 4.0) and s.caster == Vector2(10, 20) and s.enemies == enemies and s.big,
		"the effect hears its cast: %s" % s)
	var hole := _rec(1, 0, Vector2(200, 0), 0)
	d.update(hole, NAMES, _player("void", 5, 27), {Vector2i(1, 0): {"action": 5}}, {}, enemies, 5.0, 5.0, true)
	d.update(hole, NAMES, _player("void", 9, 0), {}, {}, enemies, 6.0, 6.0, true)
	_expect(d.count() == 2, "a new serial is a new cast (%d)" % d.count())
	_expect(STUB.cancels == 0, "a void whose field spawned is not cancelled")
	d.free()
	# a charge's level action joins it; its landing field is the one that action spawned
	d = _driver()
	d.update(none, NAMES, _player("water_sphere", 10, 50), {}, {}, enemies, 50.0, 50.0, true)
	d.update(none, NAMES, _player("water_sphere_2", 11, 0), {}, {}, enemies, 51.0, 51.0, true)
	_expect(d.count() == 1, "the level action joins its charge (%d)" % d.count())
	var fly := _rec(3, 1, Vector2(300, 0), 0)
	var wet := _rec(4, 2, Vector2(300, 0), 0)
	d.update(fly + wet, NAMES, _player("water_sphere_2", 11, 10), {Vector2i(3, 0): {"action": 11}, Vector2i(4, 0): {"action": -1}}, {}, enemies, 61.0, 61.0, true)
	s = _fx(d).states[-1]
	_expect(s.level == 2 and not s.field.is_empty() and s.field.pos == Vector2(300, 0) and s.field_gone < 0.0, "the landing field is linked: %s" % s)
	d.update(none, NAMES, _player("", -1, 0), {}, {Vector2i(3, 0): {"reason": 0, "pos": Vector2(310, 0)}}, enemies, 100.0, 100.0, true)
	s = _fx(d).states[-1]
	_expect(s.field_gone == 100.0 and s.field.pos == Vector2(310, 0) and s.action == "", "the landing field ended: %s" % s)
	_expect(not _fx(d).cancelled, "a cast is not cancelled")
	d.free()
	# a charge that ends without a cast is cancelled, then goes when finished
	d = _driver()
	d.update(none, NAMES, _player("water_sphere", 20, 30), {}, {}, enemies, 30.0, 30.0, true)
	d.update(none, NAMES, _player("dodge", 21, 0), {}, {}, enemies, 31.0, 31.0, true)
	_expect(STUB.cancels == 1, "a dodge cancels the charge (%d)" % STUB.cancels)
	_expect(d.count() == 0, "a finished effect goes (%d)" % d.count())
	d.free()
	# freezes and screens combine; they are taken fresh each frame
	d = _driver()
	d.update(hole, NAMES, _player("void", 30, 27), {Vector2i(1, 0): {"action": 30}}, {}, enemies, 1.0, 1.0, true)
	d.update(hole, NAMES, _player("water_sphere", 31, 0), {}, {}, enemies, 2.0, 2.0, true)
	_fx(d, 0).want_freeze = 3.0
	_fx(d, 0).want_dark = 0.3
	_fx(d, 1).want_freeze = 8.0
	_fx(d, 1).want_dark = 0.6
	d.update(hole, NAMES, _player("water_sphere", 31, 1), {}, {}, enemies, 3.0, 3.0, true)
	_expect(d.freeze == 8.0, "the longest freeze wins (%s)" % d.freeze)
	_expect(is_equal_approx(d.screen.dark, 0.6), "the darkest screen wins (%s)" % d.screen.dark)
	_fx(d, 0).want_freeze = 0.0
	_fx(d, 1).want_freeze = 0.0
	d.update(hole, NAMES, _player("water_sphere", 31, 2), {}, {}, enemies, 4.0, 4.0, true)
	_expect(d.freeze == 0.0, "a freeze is asked once (%s)" % d.freeze)
	# reset clears the effects and the screen
	d.shake = 0.5
	d.reset()
	_expect(d.count() == 0 and d.freeze == 0.0 and d.shake == 0.0 and d.screen == NEUTRAL, "reset clears spells and screen")
	d.free()
	done += 1
