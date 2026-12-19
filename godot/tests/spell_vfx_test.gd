extends SceneTree
## M6.5b: the spell effects on synthetic state, headless.
## 1. Driver: one effect per cast, keyed by the action serial; a charge's level action joins its cast;
##    the landing field is the one its cast's action spawned; a charge that ends with no cast is
##    cancelled and goes when finished; freezes and screens combine; reset clears everything.
## 2. Void (Air 12): nothing before its field; the void draws, darkens and bends the frame where the field
##    is; the wind is as dense as the lab's; at the clap (its field's end) one 10-tick freeze with the lab's
##    impact frames counted on the raw clock, then the flash and the refraction ring; Big hits off: no
##    freeze, impact frames, flash or zoom; it ends AFTER ticks after the clap.

const DRIVER := preload("res://vfx/spells/spell_fx.gd")
const STUB := preload("res://tests/spell_stub.gd")
const NEUTRAL: Dictionary = preload("res://vfx/spells/spell_effect.gd").NEUTRAL
const NAMES := {0: "void", 1: "water_sphere_fly_2", 2: "wet_ground"}
const VOID := preload("res://vfx/spells/void.gd")
var ok := true
var done := 0 # checks that ran to their end: a script error only leaves its function


func _initialize() -> void:
	await process_frame
	_check_driver()
	_check_void()
	_expect(done == 2, "every check ran (%d)" % done)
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


## A viewport with the game's overlay camera (looking down, 64 px a unit), for screen positions.
func _stage() -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(1000, 1000)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1000.0 / 64.0
	cam.rotation.x = -PI / 2.0
	cam.position = Vector3(0, 20, 0)
	view.add_child(cam)
	root.add_child(view)
	cam.current = true
	return view


static func _void_s(age: float, gone: float, raw: float, big := true, pos := Vector2.ZERO) -> Dictionary:
	var field := {} if age < 0.0 else {"pos": pos, "age": age, "remaining": maxf(186.0 - age, 0.0)}
	return {"tick": 1000.0 + age, "raw": raw, "caster": pos - Vector2(300, 0), "aim": Vector2.RIGHT,
		"action": "void" if age < 15.0 else "", "t": 26.0 + age if age < 15.0 else 0.0, "level": 0, "field": field,
		"field_gone": gone, "enemies": PackedVector2Array(), "big": big}


func _check_void() -> void:
	var view := _stage()
	var fx: Node3D = VOID.new()
	view.add_child(fx)
	var cast := _void_s(-1.0, -1.0, 10.0)
	cast.action = "void"
	cast.t = 10.0
	fx.update(cast)
	_expect(fx.screen.core == 0.0 and fx.freeze == 0.0 and fx.strokes == 0, "nothing before the field")
	fx.update(_void_s(74.0, -1.0, 100.0)) # lab tick 100
	_expect(fx.screen.core > 0.0 and fx.screen.dark > 0.6 and fx.screen.pinch > 0.2, "the void draws and darkens: %s" % fx.screen)
	_expect(fx._lines.size() == 506, "the lab's 506 wind lines are planned (%d)" % fx._lines.size())
	_expect(fx.shake > 0.2 and fx.screen.zoom < 1.0, "the camera rumbles and creeps in (%s, %s)" % [fx.shake, fx.screen.zoom])
	fx.update(_void_s(164.0, -1.0, 190.0))
	_expect(fx.strokes >= 95, "the wind thickens as the draw builds, as in the lab (%d strokes)" % fx.strokes)
	fx.update(_void_s(185.5, -1.0, 211.5)) # the crush
	_expect(fx.freeze == 0.0 and fx.screen.heat > 0.8 and fx.screen.core < 0.3 * fx.screen.lens + 0.05, "the crush: no freeze yet, the heart blazes: %s" % fx.screen)
	fx.update(_void_s(186.0, 1186.0, 212.0)) # the clap: the field is gone
	_expect(fx.freeze == 10.0, "one 10-tick freeze at the clap (%s)" % fx.freeze)
	fx.update(_void_s(186.0, 1186.0, 213.0)) # frozen: the game's clock holds, raw runs
	_expect(fx.freeze == 0.0, "the freeze is asked once (%s)" % fx.freeze)
	_expect(fx.screen.impact == 1.0, "an inverted impact frame (raw +1)")
	fx.update(_void_s(186.0, 1186.0, 216.0))
	_expect(fx.screen.impact == 0.0, "a beat of the real frame (raw +4)")
	fx.update(_void_s(186.0, 1186.0, 218.0))
	_expect(fx.screen.impact == 1.0, "inverted again (raw +6)")
	fx.update(_void_s(186.0, 1186.0, 220.0))
	_expect(fx.screen.impact == 0.0 and is_equal_approx(fx.screen.flash, 0.7), "then white (raw +8): %s" % fx.screen.flash)
	fx.update(_void_s(187.0, 1186.0, 223.0)) # the freeze is over, a = 1
	var ring0: float = fx.screen.ring
	_expect(fx.screen.flash > 0.5 and fx.shake > 0.8, "the thunderclap flashes and kicks (%s, %s)" % [fx.screen.flash, fx.shake])
	fx.update(_void_s(204.0, 1186.0, 240.0))
	_expect(fx.strokes >= 165, "the thunderclap blasts the wind out, as in the lab (%d strokes)" % fx.strokes)
	fx.update(_void_s(206.0, 1186.0, 242.0))
	_expect(fx.screen.ring > ring0 + 0.1, "the refraction ring races out (%s -> %s)" % [ring0, fx.screen.ring])
	_expect(not fx.finished(), "the aftermath plays")
	fx.update(_void_s(186.0 + 121.0, 1186.0, 400.0))
	_expect(fx.finished(), "it ends AFTER ticks after the clap")
	fx.free()
	# Big hits off: no freeze, no impact frames, no flash, no zoom; the lens and the ring still play
	fx = VOID.new()
	view.add_child(fx)
	fx.update(_void_s(74.0, -1.0, 100.0, false))
	_expect(fx.screen.zoom == 1.0 and fx.screen.dark > 0.6, "Big hits off: no creep-in, the darkening stays")
	fx.update(_void_s(186.0, 1186.0, 212.0, false))
	_expect(fx.freeze == 0.0, "Big hits off: no freeze")
	fx.update(_void_s(186.0, 1186.0, 213.0, false))
	_expect(fx.screen.impact == 0.0 and fx.screen.flash == 0.0, "Big hits off: no impact frame or flash")
	fx.update(_void_s(196.0, 1186.0, 223.0, false))
	_expect(fx.screen.ring > 0.1 and fx.screen.flash == 0.0 and fx.screen.zoom == 1.0, "Big hits off: the ring plays, no flash or kick")
	fx.free()
	# the lens is where the field is, not where the caster aimed
	var a: Node3D = VOID.new()
	var b: Node3D = VOID.new()
	view.add_child(a)
	view.add_child(b)
	a.update(_void_s(74.0, -1.0, 100.0, true, Vector2(0, 0)))
	b.update(_void_s(74.0, -1.0, 100.0, true, Vector2(0, 100)))
	_expect(b.screen.centre.y > a.screen.centre.y + 0.05 and is_equal_approx(a.screen.centre.x, b.screen.centre.x), "the lens follows the field (%s, %s)" % [a.screen.centre, b.screen.centre])
	# cancelled before its field: gone at once
	var c: Node3D = VOID.new()
	view.add_child(c)
	c.update(cast)
	c.cancel()
	_expect(c.finished(), "a Void interrupted before its field ends at once")
	view.free()
	done += 1
