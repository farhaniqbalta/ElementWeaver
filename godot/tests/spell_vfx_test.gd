extends SceneTree
## M6.5b: the spell effects on synthetic state, headless.
## 1. Driver: one effect per cast, keyed by the action serial; a charge's level action joins its cast;
##    the landing field is the one its cast's action spawned; a charge that ends with no cast is
##    cancelled and goes when finished; freezes and screens combine; reset clears everything.
## 2. Void (Air 12): nothing before its field; the void draws, darkens and bends the frame where the field
##    is; the wind is as dense as the lab's; at the clap (its field's end) one 10-tick freeze with the lab's
##    impact frames counted on the raw clock, then the flash and the refraction ring; Big hits off: no
##    freeze, impact frames, flash or zoom; it ends AFTER ticks after the clap.
## 3. Water Sphere (Water 22, variant A): the charged ball passes through the lab's level sizes at the game's
##    thresholds with the lab's drop counts; it flies from the caster to where its fly field is (not the aim);
##    the landing freezes 3 / 5 / 8 ticks (Big hits) and its wave runs out to the burst's radius; a cancelled
##    charge throws nothing and goes.
## 4. Lightning (Lightning 06): the javelin grows through the lab's levels (drawn at 60 / 120 / 190 ticks of the
##    hold) to the lab's lengths; it strikes where its fly field is, with a ground bolt to each enemy inside the
##    strike radius; freezes 3 / 5 / 12 (Big hits), impact frames at Lv 3 only; ends AFTER ticks later. With a
##    Void at once, the driver keeps the darkest of each and the longest freeze.
## 5. Absolute Zero (Ice 01, M6.5d): the cast draws before the field (dust, no pane); from the slam the front runs as
##    the lab's (the core's hold curve) and a shell grows on each enemy it reaches, none beyond; the frozen pane
##    and its pieces on the spell screen layer; one 6-tick freeze at the shatter (Big hits), then the snow (the
##    enemies turn white) and the thaw; it stays at the field when the caster walks off; it ends after the thaw.
## 6. Fire Meteor (Fire 23, look B): the cast's fire before the field; the fireball falls onto the field (not the aim)
##    and bursts there at 200 with an 8-tick freeze and impact frames (Big hits only); its tongues go into the flame
##    buffer (kept drawing while it lives); the burning sky on the spell screen layer; it ends AFTER ticks later.
## 7. Star Pillar (Fire 24, look B): the star forms in the palms before the field; it drifts out to the field (not the
##    aim) and touches down at HIT; the pillar erupts at 192 with a 6-tick freeze, burns 120 ticks, then lifts away.
## 8. Pressure Beam (Water 23): the ball charges over the caster and follows it; at the ignition (92) the line is fixed
##    from where the caster stood through the field, and stays when the caster walks off; freezes 5 then 12 (the
##    detonation, with impact frames), Big hits only; it ends AFTER ticks after the detonation.
## 9. Gathering Boulder (Earth 24): the boulder's radius is the lab's level sizes at charge ticks 60 / 120 / 190
##    (0.6 / 1.0 / 1.45 m); it forms over the aim point (in range) and follows it while charging; the release's level
##    picks the freeze at the drop's burst (3 / 5 / 12) and Lv 3 alone has impact frames; it ends AFTER ticks later.

const DRIVER := preload("res://vfx/spells/spell_fx.gd")
const STUB := preload("res://tests/spell_stub.gd")
const NEUTRAL: Dictionary = preload("res://vfx/spells/spell_effect.gd").NEUTRAL
const NAMES := {0: "void", 1: "water_sphere_fly_2", 2: "wet_ground"}
const VOID := preload("res://vfx/spells/void.gd")
const SPHERE := preload("res://vfx/spells/sphere.gd")
const JAVELIN := preload("res://vfx/spells/javelin.gd")
const ZERO := preload("res://vfx/spells/zero.gd")
const METEOR := preload("res://vfx/spells/meteor.gd")
const PILLAR := preload("res://vfx/spells/pillar.gd")
const BEAM := preload("res://vfx/spells/beam.gd")
const BOULDER := preload("res://vfx/spells/boulder.gd")
var ok := true
var done := 0 # checks that ran to their end: a script error only leaves its function


func _initialize() -> void:
	await process_frame
	_check_driver()
	_check_void()
	_check_sphere()
	_check_javelin()
	_check_zero()
	_check_meteor()
	_check_pillar()
	_check_beam()
	_check_boulder()
	_expect(done == 9, "every check ran (%d)" % done)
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


static func _sphere_s(tick: float, action: String, t: float, level: int, field: Dictionary, gone := -1.0, big := true) -> Dictionary:
	return {"tick": tick, "raw": tick, "caster": Vector2.ZERO, "aim": Vector2.RIGHT, "action": action, "t": t, "level": level,
		"field": field, "field_gone": gone, "enemies": PackedVector2Array(), "big": big}


## Charges to `level`, throws at `target` (px) and lands; returns the effect and the freeze its landing asked for.
func _sphere_cast(view: Node, level: int, target: Vector2, big := true) -> Array:
	var fx: Node3D = SPHERE.new()
	view.add_child(fx)
	var hold: float = [10.0, 90.0, 180.0][level - 1]
	for t in range(0, int(hold) + 1, 5):
		fx.update(_sphere_s(100.0 + t, "water_sphere", t, 0, {}))
	var released := 100.0 + hold
	for t in 7:
		fx.update(_sphere_s(released + t, "water_sphere_%d" % level, t, level, {}))
	var flight: float = [38.0, 46.0, 56.0][level - 1]
	var spawn := released + 6.0
	for age in range(0, int(flight)):
		fx.update(_sphere_s(spawn + age, "", 0, level, {"pos": target, "age": float(age), "remaining": flight - age}))
	fx.update(_sphere_s(spawn + flight, "", 0, level, {"pos": target, "age": flight, "remaining": 0.0}, spawn + flight, big))
	return [fx, fx.freeze, spawn + flight]


func _check_sphere() -> void:
	var view := _stage()
	var fx: Node3D = SPHERE.new()
	view.add_child(fx)
	var want := {30: [0.42, 22], 90: [0.82, 44], 180: [1.35, 72]}
	for t in range(0, 200):
		fx.update(_sphere_s(100.0 + t, "water_sphere", t, 0, {}))
		if want.has(t):
			_expect(absf(fx.ball_radius() - want[t][0]) <= want[t][0] * 0.02, "charge %d: the lab's ball (%s, want %s)" % [t, fx.ball_radius(), want[t][0]])
			_expect(fx.drops_in_play() == want[t][1], "charge %d: the lab's %d drops (%d)" % [t, want[t][1], fx.drops_in_play()])
	fx.free()
	# it flies from the caster to its field, not along the aim
	var target := Vector2(320, 60)
	fx = SPHERE.new()
	view.add_child(fx)
	for t in range(0, 181, 5):
		fx.update(_sphere_s(100.0 + t, "water_sphere", t, 0, {}))
	fx.update(_sphere_s(281.0, "water_sphere_3", 0, 3, {}))
	fx.update(_sphere_s(287.0, "", 0, 3, {"pos": target, "age": 0.0, "remaining": 56.0}))
	fx.update(_sphere_s(315.0, "", 0, 3, {"pos": target, "age": 28.0, "remaining": 28.0}))
	var mid: Vector3 = fx.ball_position()
	var half := target * 0.5 / 64.0
	_expect(Vector2(mid.x, mid.z).distance_to(half) < 0.1, "mid-flight it is halfway to its field (%s, want %s)" % [Vector2(mid.x, mid.z), half])
	fx.free()
	# the landing: freezes by level, the wave out to the burst's radius, gone after the backwash and the puddle's fade
	for level in [1, 2, 3]:
		var run := _sphere_cast(view, level, Vector2(250, 0))
		fx = run[0]
		_expect(run[1] == [3.0, 5.0, 8.0][level - 1], "Lv %d lands with a %s-tick freeze (%s)" % [level, [3, 5, 8][level - 1], run[1]])
		var splash: float = [85.0, 135.0, 180.0][level - 1]
		var widest := 0.0
		var landed: float = run[2]
		var t := landed
		while not fx.finished() and t < landed + 400.0:
			t += 1.0
			fx.update(_sphere_s(t, "", 0, level, {"pos": Vector2(250, 0), "age": t - landed + 56.0, "remaining": 0.0}, landed))
			widest = maxf(widest, fx.wave_px())
		_expect(widest >= splash and widest <= splash * 1.05, "Lv %d's wave runs out to %s px (%s)" % [level, splash, widest])
		_expect(fx.finished() and t > landed + 100.0, "Lv %d ends after its backwash and the puddle's fade (%s ticks)" % [level, t - landed])
		fx.free()
	var off := _sphere_cast(view, 3, Vector2(250, 0), false)
	_expect(off[1] == 0.0, "Big hits off: no freeze")
	off[0].free()
	# a cancelled charge throws nothing and goes
	fx = SPHERE.new()
	view.add_child(fx)
	for t in range(0, 60, 5):
		fx.update(_sphere_s(100.0 + t, "water_sphere", t, 0, {}))
	fx.cancel()
	var gone_at := 160.0
	while not fx.finished() and gone_at < 260.0:
		gone_at += 1.0
		fx.update(_sphere_s(gone_at, "", 0, 0, {}))
		_expect(fx.wave_px() == 0.0, "a cancelled charge makes no wave")
	_expect(fx.finished() and gone_at <= 220.0, "a cancelled charge goes within 60 ticks (%s)" % (gone_at - 160.0))
	view.free()
	done += 1


static func _bolt_s(tick: float, raw: float, action: String, t: float, level: int, field: Dictionary, gone := -1.0, big := true,
		enemies := PackedVector2Array()) -> Dictionary:
	return {"tick": tick, "raw": raw, "caster": Vector2.ZERO, "aim": Vector2.RIGHT, "action": action, "t": t, "level": level,
		"field": field, "field_gone": gone, "enemies": enemies, "big": big}


## Charges to `level`, throws at `target` and strikes; returns [effect, freeze asked, impact frames seen, landing tick].
func _javelin_cast(view: Node, level: int, target: Vector2, enemies: PackedVector2Array, big := true) -> Array:
	var fx: Node3D = JAVELIN.new()
	view.add_child(fx)
	var hold: float = [5.0, 120.0, 190.0][level - 1]
	for t in range(0, int(hold) + 1):
		fx.update(_bolt_s(100.0 + t, 100.0 + t, "lightning", t, 0, {}))
	var tick := 100.0 + hold
	for t in 10:
		fx.update(_bolt_s(tick + t, tick + t, "lightning_%d" % level, t, level, {}))
	tick += 10.0
	var flight: float = [11.0, 10.0, 9.0][level - 1]
	for age in range(0, int(flight)):
		fx.update(_bolt_s(tick + age, tick + age, "", 0, level, {"pos": target, "age": float(age), "remaining": flight - age}))
	var hit := tick + flight
	fx.update(_bolt_s(hit, hit, "", 0, level, {"pos": target, "age": flight, "remaining": 0.0}, hit, big, enemies))
	var freeze: float = fx.freeze
	var inverted := false
	for f in range(1, 13): # the freeze: the game's clock holds, raw runs
		fx.update(_bolt_s(hit, hit + f, "", 0, level, {"pos": target, "age": flight, "remaining": 0.0}, hit, big, enemies))
		inverted = inverted or fx.screen.impact > 0.0
	return [fx, freeze, inverted, hit]


func _check_javelin() -> void:
	var view := _stage()
	var fx: Node3D = JAVELIN.new()
	view.add_child(fx)
	var want := {59: [0, -1.0], 60: [1, 1.4], 119: [1, -1.0], 120: [2, 2.0], 189: [2, -1.0], 190: [3, 2.8]}
	for t in range(0, 200):
		fx.update(_bolt_s(100.0 + t, 100.0 + t, "lightning", t, 0, {}))
		if want.has(t):
			_expect(fx.level_drawn() == want[t][0], "hold %d: Lv %d drawn (%d)" % [t, want[t][0], fx.level_drawn()])
			if want[t][1] > 0.0:
				_expect(absf(fx.length_now() - want[t][1]) < 0.02, "hold %d: the lab's %s m javelin (%s)" % [t, want[t][1], fx.length_now()])
	fx.free()
	# it strikes its field, a bolt to each enemy inside the radius; freezes by level; impact frames only at Lv 3
	var target := Vector2(380, 50)
	var crowd := PackedVector2Array([target + Vector2(60, 0), target + Vector2(0, 130), target + Vector2(-190, 0), target + Vector2(260, 0)])
	for level in [1, 2, 3]:
		var run := _javelin_cast(view, level, target, crowd)
		fx = run[0]
		var inside: int = [1, 2, 3][level - 1] # radius 109 / 160 / 218 px; enemies at 60, 130, 190 and 260 px
		_expect(fx.zapped_count() == inside, "Lv %d: a ground bolt to each of the %d enemies inside its radius (%d)" % [level, inside, fx.zapped_count()])
		var at: Vector3 = fx.strike_position()
		_expect(Vector2(at.x, at.z).distance_to(target / 64.0) < 0.05, "Lv %d strikes its field (%s)" % [level, Vector2(at.x, at.z) * 64.0])
		_expect(run[1] == [3.0, 5.0, 12.0][level - 1], "Lv %d: a %s-tick freeze (%s)" % [level, [3, 5, 12][level - 1], run[1]])
		_expect(run[2] == (level == 3), "Lv %d: impact frames %s" % [level, "only at Lv 3" if level == 3 else "none"])
		var t: float = run[3]
		while not fx.finished() and t < run[3] + 400.0:
			t += 1.0
			fx.update(_bolt_s(t, t + 12.0, "", 0, level, {"pos": target, "age": 20.0, "remaining": 0.0}, run[3]))
		_expect(fx.finished() and absf(t - run[3] - 210.0) <= 2.0, "Lv %d ends 210 ticks after the strike (%s)" % [level, t - run[3]])
		fx.free()
	var off := _javelin_cast(view, 3, target, crowd, false)
	_expect(off[1] == 0.0 and not off[2] and off[0].screen.zoom == 1.0, "Big hits off: no freeze, impact frames or zoom")
	off[0].free()
	# a cancelled charge fizzles out
	fx = JAVELIN.new()
	view.add_child(fx)
	for t in range(0, 80):
		fx.update(_bolt_s(100.0 + t, 100.0 + t, "lightning", t, 0, {}))
	fx.cancel()
	var gone_at := 180.0
	while not fx.finished() and gone_at < 300.0:
		gone_at += 1.0
		fx.update(_bolt_s(gone_at, gone_at, "", 0, 0, {}))
	_expect(fx.finished() and gone_at <= 240.0, "a cancelled charge fizzles out within 60 ticks (%s)" % (gone_at - 180.0))
	view.free()
	# with a Void at once: the darkest of each and the longest freeze
	var d := _driver()
	d.effects = DRIVER.EFFECTS
	var hole := _rec(1, 0, Vector2(0, 300), 0)
	d.update(hole, NAMES, _player("void", 40, 27), {Vector2i(1, 0): {"action": 40}}, {}, PackedVector2Array(), 1000.0, 1000.0, true)
	for t in range(0, 130):
		hole = _rec(1, 0, Vector2(0, 300), 1.0 + t)
		d.update(hole, NAMES, _player("lightning", 41, t), {}, {}, PackedVector2Array(), 1001.0 + t, 1001.0 + t, true)
	_expect(d.count() == 2, "a Void and a javelin at once (%d)" % d.count())
	var void_dark: float = d.live[0].fx.screen.dark
	var bolt_dark: float = d.live[1].fx.screen.p_dark
	_expect(void_dark > 0.5 and bolt_dark > 0.1 and is_equal_approx(d.screen.dark, void_dark) and is_equal_approx(d.screen.p_dark, bolt_dark), "both darken the frame (%s, %s)" % [d.screen.dark, d.screen.p_dark])
	d.free()
	done += 1


## Absolute Zero at effect tick t (lab ticks from the cast; the field spawns at the slam, 44), the caster at `caster`.
static func _zero_s(t: float, raw: float, enemies: PackedVector2Array, caster := Vector2.ZERO, big := true) -> Dictionary:
	var field := {} if t < 44.0 else {"pos": Vector2.ZERO, "age": t - 44.0, "remaining": maxf(444.0 - t, 0.0)}
	return {"tick": 1000.0 + t, "raw": raw, "caster": caster, "aim": Vector2.RIGHT, "action": "absolute_zero" if t < 64.0 else "",
		"t": t if t < 64.0 else 0.0, "level": 0, "field": field, "field_gone": 1444.0 if t >= 444.0 else -1.0, "enemies": enemies, "big": big}


func _check_zero() -> void:
	var view := _stage()
	var host := CanvasLayer.new() # main's spell screen layer
	host.add_to_group("spell_screen")
	root.add_child(host)
	var fx: Node3D = ZERO.new()
	view.add_child(fx)
	_expect(fx.ground, "it draws on the ground layer")
	# two enemies toward +x (3 m and 9 m), one past the reach (25 m)
	var crowd := PackedVector2Array([Vector2(192, 0), Vector2(576, 0), Vector2(1600, 0)])
	fx.update(_zero_s(20.0, 20.0, crowd))
	_expect(fx.visible and fx._held.is_empty() and fx._shells.is_empty(), "the cast: nothing frozen yet")
	_expect(is_equal_approx(fx.CROWD.x, 6.0), "turned toward the crowd in reach, the centroid at 6 m (%s)" % fx.CROWD)
	# the front as the lab's (and the core's hold): 0.3 + 20 (a / 50)^1.3 m
	_expect(is_equal_approx(fx.front(10.0), 0.3 + 20.0 * pow(0.2, 1.3)) and is_equal_approx(fx.front(50.0), 20.3), "the lab's front")
	fx.update(_zero_s(44.0 + 18.0, 62.0, crowd)) # front 7.0 m: the 3 m enemy is held, the 9 m one not yet
	_expect(fx._held.size() == 1, "one shell at a = 18 (%d)" % fx._held.size())
	fx.update(_zero_s(44.0 + 40.0, 84.0, crowd)) # front 15.6 m
	_expect(fx._held.size() == 2 and fx._shells.size() == 2 and fx._shells[1].visible, "both in reach held, none past it (%d)" % fx._held.size())
	_expect(fx._pieces.size() > 20 and fx._cover.visible, "the frozen pane and its pieces on the spell screen layer (%d)" % fx._pieces.size())
	_expect(fx.screen.zoom != 1.0 and fx.shake > 0.0, "the camera moves (%s, %s)" % [fx.screen.zoom, fx.shake])
	# the caster walks off: the ice stays at the field
	fx.update(_zero_s(100.0, 100.0, crowd, Vector2(-400, 0)))
	_expect(fx.position.is_equal_approx(Vector3.ZERO), "it stays at the field (%s)" % fx.position)
	fx.update(_zero_s(143.5, 143.5, crowd))
	_expect(fx.freeze == 0.0, "no freeze before the shatter")
	fx.update(_zero_s(144.0, 144.0, crowd))
	_expect(fx.freeze == 6.0, "one 6-tick freeze at the shatter (%s)" % fx.freeze)
	fx.update(_zero_s(144.0, 145.0, crowd))
	_expect(fx.freeze == 0.0 and fx._post.get_shader_parameter("impact") == 1.0, "the impact frame, asked once")
	_expect(not fx._shells[0].visible, "the shells burst")
	fx.update(_zero_s(300.0, 306.0, crowd))
	_expect(fx.snow > 0.9 and fx._pieces.all(func(p): return not p.visible), "under the snow, the pane gone (%s)" % fx.snow)
	fx.update(_zero_s(520.0, 526.0, crowd))
	_expect(fx.snow < 0.1 and not fx.finished(), "the thaw: the world comes back")
	fx.update(_zero_s(565.0, 571.0, crowd))
	_expect(fx.finished(), "it ends after the thaw")
	fx.free()
	# Big hits off: no freeze, impact frames or flash
	fx = ZERO.new()
	view.add_child(fx)
	fx.update(_zero_s(20.0, 20.0, crowd, Vector2.ZERO, false))
	fx.update(_zero_s(144.0, 144.0, crowd, Vector2.ZERO, false))
	fx.update(_zero_s(144.0, 145.0, crowd, Vector2.ZERO, false))
	_expect(fx.freeze == 0.0 and fx._post.get_shader_parameter("impact") == 0.0 and fx._post.get_shader_parameter("flash") == 0.0, "Big hits off: no freeze, impact frame or flash")
	fx.free()
	_expect(host.get_children().all(func(c): return c.is_queued_for_deletion()), "the pane and its pieces go with the effect")
	host.free()
	view.free()
	done += 1


## Fire Meteor at effect tick t (the field spawns at 34, at `field_at`; the aim was elsewhere).
static func _meteor_s(t: float, raw: float, field_at: Vector2, big := true) -> Dictionary:
	var field := {} if t < 34.0 else {"pos": field_at, "age": t - 34.0, "remaining": maxf(200.0 - t, 0.0)}
	return {"tick": 1000.0 + t, "raw": raw, "caster": Vector2.ZERO, "aim": Vector2.RIGHT, "aim_point": Vector2(300, 0),
		"action": "fire_meteor" if t < 55.0 else "", "t": t if t < 55.0 else 0.0, "level": 0, "field": field,
		"field_gone": 1200.0 if t >= 200.0 else -1.0, "enemies": PackedVector2Array(), "big": big}


func _check_meteor() -> void:
	var view := _stage()
	var host := CanvasLayer.new()
	host.add_to_group("spell_screen")
	root.add_child(host)
	var flame := Node3D.new() # the game's flame system: the driver counts the effects drawing into it
	var fx: Node3D = METEOR.new()
	fx.flame = flame
	view.add_child(fx)
	_expect(fx.ground and fx.flamed, "the scorch on the ground layer, the tongues in the flame buffer")
	fx.update(_meteor_s(20.0, 20.0, Vector2(250, 100)))
	var last := host.get_child_count() - 1
	_expect(host.get_child(last) == fx._passes[0] and host.get_child(last - 1) is BackBufferCopy, "its screen pass reads a fresh copy of the frame (not the layer's first)")
	_expect(fx.visible and fx._mm_flame.visible_instance_count > 0, "the stomp's fire before the field (%d)" % fx._mm_flame.visible_instance_count)
	fx.update(_meteor_s(150.0, 150.0, Vector2(250, 100)))
	var c: Vector3 = fx.to_global(fx.CENTRE)
	_expect(c.is_equal_approx(Vector3(250, 0, 100) / 64.0), "it strikes the field, not the aim (%s)" % c)
	_expect(fx.meteor_at(150.0).y > 1.0 and fx._post.get_shader_parameter("sky") > 0.5, "falling out of the burning sky")
	fx.update(_meteor_s(199.5, 199.5, Vector2(250, 100)))
	_expect(fx.freeze == 0.0, "no freeze before the impact")
	fx.update(_meteor_s(200.0, 200.0, Vector2(250, 100)))
	_expect(fx.freeze == 8.0, "one 8-tick freeze at the impact (%s)" % fx.freeze)
	fx.update(_meteor_s(200.0, 201.0, Vector2(250, 100)))
	_expect(fx.freeze == 0.0 and fx._post.get_shader_parameter("impact") == 1.0, "an impact frame, the freeze asked once")
	fx.update(_meteor_s(260.0, 268.0, Vector2(250, 100)))
	_expect(fx._crater.get_shader_parameter("open") == 1.0 and not fx.finished(), "the scorch burns on")
	fx.update(_meteor_s(401.0, 409.0, Vector2(250, 100)))
	_expect(fx.finished(), "it ends AFTER ticks after the impact")
	fx.free()
	fx = METEOR.new()
	view.add_child(fx)
	fx.update(_meteor_s(20.0, 20.0, Vector2(250, 100), false))
	fx.update(_meteor_s(200.0, 200.0, Vector2(250, 100), false))
	fx.update(_meteor_s(200.0, 201.0, Vector2(250, 100), false))
	_expect(fx.freeze == 0.0 and fx._post.get_shader_parameter("impact") == 0.0 and fx._post.get_shader_parameter("flash") == 0.0, "Big hits off: no freeze, impact frame or flash")
	_expect(fx._mm_flame.visible_instance_count == 0, "no flame buffer (Fire VFX off): no tongues")
	fx.free()
	flame.free()
	host.free()
	view.free()
	done += 1


## Star Pillar at effect tick t (the field spawns at 58, the thrust, at `field_at`; the aim was elsewhere).
static func _pillar_s(t: float, raw: float, field_at: Vector2, big := true) -> Dictionary:
	var field := {} if t < 58.0 else {"pos": field_at, "age": t - 58.0, "remaining": maxf(312.0 - t, 0.0)}
	return {"tick": 1000.0 + t, "raw": raw, "caster": Vector2.ZERO, "aim": Vector2.RIGHT, "aim_point": Vector2(300, 0),
		"action": "star_pillar" if t < 73.0 else "", "t": t if t < 73.0 else 0.0, "level": 0, "field": field,
		"field_gone": 1312.0 if t >= 312.0 else -1.0, "enemies": PackedVector2Array(), "big": big}


func _check_pillar() -> void:
	var view := _stage()
	var host := CanvasLayer.new()
	host.add_to_group("spell_screen")
	root.add_child(host)
	var flame := Node3D.new()
	var fx: Node3D = PILLAR.new()
	fx.flame = flame
	view.add_child(fx)
	var at := Vector2(200, 150)
	fx.update(_pillar_s(45.0, 45.0, at))
	_expect(fx._star.visible and fx._star.position.distance_to(Vector3.ZERO) < 1.5, "the star formed in the palms before the field")
	fx.update(_pillar_s(120.0, 120.0, at))
	var c: Vector3 = fx.to_global(fx.CENTRE)
	_expect(c.is_equal_approx(Vector3(at.x, 0, at.y) / 64.0), "it comes down on the field, not the aim (%s)" % c)
	fx.update(_pillar_s(178.0, 178.0, at))
	var down := Vector2(fx.to_global(fx._star.position).x, fx.to_global(fx._star.position).z) * 64.0
	_expect(down.distance_to(at) < 2.0, "the star touches down on the field at HIT (%s)" % down)
	fx.update(_pillar_s(191.5, 191.5, at))
	_expect(fx.freeze == 0.0, "no freeze before the eruption")
	fx.update(_pillar_s(192.0, 192.0, at))
	_expect(fx.freeze == 6.0, "one 6-tick freeze at the eruption (%s)" % fx.freeze)
	fx.update(_pillar_s(192.0, 193.0, at))
	_expect(fx.freeze == 0.0 and fx._post.get_shader_parameter("impact") == 1.0, "an impact frame, the freeze asked once")
	fx.update(_pillar_s(250.0, 256.0, at))
	var burning: int = fx._mm_flame.visible_instance_count
	fx.update(_pillar_s(450.0, 456.0, at))
	_expect(burning > 1000 and fx._mm_flame.visible_instance_count < burning / 4, "the pillar burns, then dies down (%d -> %d)" % [burning, fx._mm_flame.visible_instance_count])
	_expect(not fx.finished(), "the aftermath plays")
	fx.update(_pillar_s(453.0, 459.0, at))
	_expect(fx.finished(), "it ends AFTER ticks after the pillar")
	fx.free()
	flame.free()
	host.free()
	view.free()
	done += 1


## Pressure Beam at effect tick t, the caster at `caster`; its line field spawns at 92 at `centre`.
static func _beam_s(t: float, raw: float, caster: Vector2, centre: Vector2, big := true) -> Dictionary:
	var field := {} if t < 92.0 else {"pos": centre, "age": t - 92.0, "remaining": maxf(217.0 - t, 0.0)}
	return {"tick": 1000.0 + t, "raw": raw, "caster": caster, "aim": Vector2.RIGHT, "aim_point": centre,
		"action": "pressure_beam" if t < 142.0 else "", "t": t if t < 142.0 else 0.0, "level": 0, "field": field,
		"field_gone": 1217.0 if t >= 217.0 else -1.0, "enemies": PackedVector2Array(), "big": big}


func _check_beam() -> void:
	var view := _stage()
	var host := CanvasLayer.new()
	host.add_to_group("spell_screen")
	root.add_child(host)
	var fx: Node3D = BEAM.new()
	view.add_child(fx)
	var dir := Vector2(0.6, 0.8)
	var stood := Vector2(100, 50)
	var centre := stood + dir * 307.0
	fx.update(_beam_s(40.0, 40.0, Vector2(80, 50), centre))
	fx.update(_beam_s(60.0, 60.0, stood, centre))
	_expect(fx.orb_radius(60.0) > 0.1 and fx.position.is_equal_approx(Vector3(stood.x, 0, stood.y) / 64.0), "the ball charges over the caster, following it")
	_expect(not fx._floor_node.visible and fx.ground, "no trail on the floor before the ignition")
	fx.update(_beam_s(91.5, 91.5, stood, centre))
	_expect(fx.freeze == 0.0, "no freeze before the ignition")
	fx.update(_beam_s(92.0, 92.0, stood, centre))
	_expect(fx.freeze == 5.0, "a 5-tick freeze at the ignition (%s)" % fx.freeze)
	var start: Vector3 = fx.to_global(fx.trail(0.0))
	var want := Vector3(stood.x, 0, stood.y) / 64.0 + Vector3(dir.x, 0, dir.y) * 0.9
	_expect(start.is_equal_approx(want), "the line starts in front of where the caster stood, down the aim (%s, %s)" % [start, want])
	fx.update(_beam_s(110.0, 115.0, Vector2(400, 400), centre))
	_expect(fx.to_global(fx.trail(0.0)).is_equal_approx(want) and fx._floor_node.visible, "the line stays when the caster walks off")
	fx.update(_beam_s(187.5, 192.5, Vector2(400, 400), centre))
	_expect(fx.freeze == 0.0, "no freeze before the detonation")
	fx.update(_beam_s(188.0, 193.0, Vector2(400, 400), centre))
	_expect(fx.freeze == 12.0 and fx._post.get_shader_parameter("impact") == 1.0, "a 12-tick freeze and an impact frame at the detonation (%s)" % fx.freeze)
	fx.update(_beam_s(188.0, 194.0, Vector2(400, 400), centre))
	_expect(fx.freeze == 0.0, "the freeze asked once")
	fx.update(_beam_s(357.0, 374.0, Vector2(400, 400), centre))
	_expect(not fx.finished(), "the aftermath plays")
	fx.update(_beam_s(358.0, 375.0, Vector2(400, 400), centre))
	_expect(fx.finished(), "it ends AFTER ticks after the detonation")
	fx.free()
	fx = BEAM.new()
	view.add_child(fx)
	fx.update(_beam_s(92.0, 92.0, stood, centre, false))
	var first: float = fx.freeze
	fx.update(_beam_s(188.0, 188.0, stood, centre, false))
	_expect(first == 0.0 and fx.freeze == 0.0 and fx._post.get_shader_parameter("impact") == 0.0, "Big hits off: no freezes, no impact frame")
	fx.free()
	host.free()
	view.free()
	done += 1


## One Gathering Boulder cast: charged `held` ticks aiming at `aim`, released as `level`, its drop field at `drop`.
## Returns {"fx", "freeze" (asked at the burst), "impact" (the impact frame just after it), "radius" (at the release)}.
func _boulder_cast(view: Node, held: int, level: int, aim: Vector2, drop: Vector2) -> Dictionary:
	var fx: Node3D = BOULDER.new()
	view.add_child(fx)
	var s := {"tick": 0.0, "raw": 0.0, "caster": Vector2.ZERO, "aim": Vector2.RIGHT, "aim_point": aim, "action": "boulder",
		"t": 0.0, "level": 0, "field": {}, "field_gone": -1.0, "enemies": PackedVector2Array(), "big": true}
	var raw := 0.0
	for k in range(held + 1):
		s.t = float(k)
		s.raw = raw
		fx.update(s)
		raw += 1.0
	var out := {"fx": fx, "radius": fx.radius(float(held)), "freeze": 0.0, "impact": 0.0}
	s.action = "boulder_%d" % level
	s.level = level
	for k in range(12):
		s.t = float(k)
		s.raw = raw
		fx.update(s)
		raw += 1.0
	s.action = ""
	s.t = 0.0
	for age in range(13):
		s.field = {"pos": drop, "age": float(age), "remaining": 12.0 - age}
		s.raw = raw
		fx.update(s)
		raw += 1.0
		if age == 12:
			out.freeze = fx.freeze
	s.raw = raw
	fx.update(s)
	out.impact = fx._post.get_shader_parameter("impact")
	return out


func _check_boulder() -> void:
	var view := _stage()
	var host := CanvasLayer.new()
	host.add_to_group("spell_screen")
	root.add_child(host)
	var fx: Node3D = BOULDER.new()
	view.add_child(fx)
	var radii: Array = [fx.radius(60.0), fx.radius(120.0), fx.radius(190.0)]
	_expect(absf(radii[0] - 0.6) < 0.01 and absf(radii[1] - 1.0) < 0.01 and absf(radii[2] - 1.45) < 0.01, "the lab's level sizes at 60 / 120 / 190 (%s)" % [radii])
	var s := {"tick": 0.0, "raw": 30.0, "caster": Vector2(100, 0), "aim": Vector2.RIGHT, "aim_point": Vector2(300, 200),
		"action": "boulder", "t": 30.0, "level": 0, "field": {}, "field_gone": -1.0, "enemies": PackedVector2Array(), "big": true}
	fx.update(s)
	var over: Vector3 = fx.to_global(fx.centre(30.0))
	_expect(is_equal_approx(over.x, 300.0 / 64.0) and is_equal_approx(over.z, 200.0 / 64.0), "it forms over the aim point (%s)" % over)
	s.aim_point = Vector2(100, 1000)
	s.t = 31.0
	fx.update(s)
	over = fx.to_global(fx.centre(31.0))
	_expect(is_equal_approx(over.x, 100.0 / 64.0) and is_equal_approx(over.z, 420.0 / 64.0), "it follows the aim, within the release's range (%s)" % over)
	s.aim_point = s.caster # the charge has no point aim: down the aim at the lab's crowd distance
	s.t = 32.0
	fx.update(s)
	over = fx.to_global(fx.centre(32.0))
	_expect(is_equal_approx(over.x, (100.0 + 5.6 * 64.0) / 64.0) and is_equal_approx(over.z, 0.0), "no point aim: down the aim (%s)" % over)
	fx.free()
	var lv1 := _boulder_cast(view, 60, 1, Vector2(300, 0), Vector2(300, 0))
	var lv2 := _boulder_cast(view, 130, 2, Vector2(300, 0), Vector2(300, 0))
	var lv3 := _boulder_cast(view, 195, 3, Vector2(300, 0), Vector2(320, 10))
	_expect([lv1.freeze, lv2.freeze, lv3.freeze] == [3.0, 5.0, 12.0], "freezes 3 / 5 / 12 at the burst (%s)" % [[lv1.freeze, lv2.freeze, lv3.freeze]])
	_expect(lv1.impact == 0.0 and lv2.impact == 0.0 and lv3.impact == 1.0, "impact frames at Lv 3 only")
	var landed: Vector3 = lv3.fx.to_global(lv3.fx.CROWD)
	_expect(is_equal_approx(landed.x, 320.0 / 64.0) and is_equal_approx(landed.z, 10.0 / 64.0), "it lands on its drop field (%s)" % landed)
	_expect(lv1.fx._rocks.size() < lv3.fx._rocks.size() and not lv3.fx.finished(), "a short charge gathers less earth (%d < %d)" % [lv1.fx._rocks.size(), lv3.fx._rocks.size()])
	var tap := _boulder_cast(view, 2, 1, Vector2(300, 0), Vector2(300, 0))
	var dropped: float = tap.fx.radius(tap.fx.HOLD)
	_expect(absf(dropped - 0.6 * 0.91) < 0.01 and tap.fx._rocks.size() >= 34, "a tap drops a Lv 1 boulder, crushed (%.2f m, %d chunks)" % [dropped, tap.fx._rocks.size()])
	for c in [lv1, lv2, lv3, tap]:
		c.fx.free()
	host.free()
	view.free()
	done += 1
