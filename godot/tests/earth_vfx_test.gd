extends SceneTree
## Earth VFX (lab Earth 06, 07-12, 15, 16) headless checks:
## 1. Port: every copied effect builds and runs through its whole life without errors.
## 2. Fields: Bastion, Fault, Cataclysm and Monument follow their live field records.
## 3. Actions: the combo strikes and Seismic Leap follow the player's action record.

const DIR := "res://vfx/earth/"
const FX := preload("res://vfx/earth/earth_fx.gd")
const NAMES := {0: "stone_bastion", 1: "fault_line", 2: "cataclysm", 3: "monument", 4: "monument_wall"}
const IDLE := {"action": "", "t": 0, "pos": Vector2(600, 600), "prev": Vector2(600, 600), "aim": Vector2.RIGHT,
	"serial": -1, "manips": [], "spawned": {}, "ended": {}}
var ok := true


func _initialize() -> void:
	await _check_port()
	await _check_heights()
	await _check_fields()
	await _check_actions()
	print("EARTH VFX %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("EARTH VFX FAIL: ", what)
		ok = false
	return cond


func _check_port() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	await process_frame # nodes added during _initialize are not ready until the tree runs
	for name in ["stone_fist", "mountain_sweep", "tectonic_overturn", "stone_bastion", "fault"]:
		var fx: Node3D = load(DIR + name + ".gd").new()
		stage.add_child(fx)
		fx.set_process(false)
		for i in 240:
			fx._process(1.0 / 60.0)
		_expect(is_equal_approx(fx._age, 4.0), "%s ran its life (%s)" % [name, fx._age])
	var drive: Node3D = load(DIR + "monument_drive.gd").new()
	stage.add_child(drive)
	drive.cast(Vector2(0, 0), Vector2.RIGHT)
	for i in 30:
		drive.advance(1.0)
		if i > 12:
			drive.travel(Vector2(i * 0.3, 0))
	drive.settled(Vector2(9, 0))
	for i in 60:
		drive.advance(1.0)
	drive.expired()
	for i in 60:
		drive.advance(1.0)
	var leap: Node3D = load(DIR + "seismic_leap.gd").new()
	stage.add_child(leap)
	leap.leap_start(Vector2.ZERO, Vector2.RIGHT)
	for i in 9:
		leap.rider(Vector2(i * 0.25, 0), (i + 1) / 9.0)
		leap.advance(1.0)
	leap.land(Vector2(2.25, 0), 70.0 / 40.0)
	for i in 60:
		leap.advance(1.0)
	var cata: Node3D = load(DIR + "cataclysm.gd").new()
	stage.add_child(cata)
	var seen := {}
	for a in 181:
		cata.sample(float(a))
		seen[a] = cata.erupted()
	_expect(seen[0] == 0 and seen[1] == 1 and seen[18] == 1 and seen[19] == 2 and seen[163] == 10 and seen[180] == 10,
		"cataclysm erupts at field ages 1 + 18k (%s, %s, %s, %s)" % [seen[1], seen[19], seen[163], seen[180]])
	await process_frame
	stage.free()


## One phenomena record (snapshot v9, stride 14).
func _rec(index: int, def: int, pos: Vector2, age: float, remaining: float, angle := 0.0, prev := Vector2.INF) -> PackedFloat32Array:
	if prev == Vector2.INF:
		prev = pos
	return PackedFloat32Array([index, 0, def, 0, pos.x, pos.y, prev.x, prev.y, 130, remaining, age, 0, angle, 80])


func _game(node: Node3D, local: Vector3) -> Vector2:
	var g := node.to_global(local)
	return Vector2(g.x, g.z) * 64.0


## M6.1d: the wall stands about half its old height; the fault is broken ground no taller than
## an ankle. Highest point of the risen rocks, in the effect's own units.
func _check_heights() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	await process_frame
	for spec in [["stone_bastion", "_slabs", 2.9], ["fault", "_tier", 0.4]]:
		var fx: Node3D = load(DIR + spec[0] + ".gd").new()
		stage.add_child(fx)
		fx.set_process(false)
		for i in 90:
			fx._process(1.0 / 60.0)
		var rocks: Array = fx.get(spec[1])
		var top := 0.0
		var work := rocks.duplicate()
		while not work.is_empty():
			var m = work.pop_back()
			if m is Array:
				work.append_array(m)
			elif m.visible:
				var box: AABB = m.transform * m.mesh.get_aabb()
				top = maxf(top, box.end.y)
		print("EARTH VFX %s top %.2f" % [spec[0], top])
		_expect(top > 0.05 and top < spec[2], "%s top %.2f under %.2f" % [spec[0], top, spec[2]])
	stage.free()


func _check_fields() -> void:
	var fx: Node3D = FX.new()
	root.add_child(fx)
	await process_frame
	_expect(is_equal_approx(FX.lab_tick(13, [[0, 0], [32, 13]]), 32.0) and is_equal_approx(FX.lab_tick(20, [[0, 0], [32, 13]]), 39.0)
		and is_equal_approx(FX.lab_tick(11.5, [[0, 0], [10, 9], [56, 14]]), 33.0), "lab_tick maps beats, then 1:1")
	# Bastion: the wall runs along the field line, centred on it; its age leads the field by 10.
	var at := Vector2(900, 700)
	var a := deg_to_rad(30.0)
	var dir := Vector2.from_angle(a)
	fx.update(_rec(0, 0, at, 20, 130, a), NAMES, IDLE, 100.0)
	var wall: Node3D = fx.effect_for(Vector2i(0, 0))
	if _expect(wall != null, "a bastion effect"):
		_expect(_game(wall, Vector3(3.3, 0, 0)).distance_to(at + dir * 130) < 15 and _game(wall, Vector3(-3.3, 0, 0)).distance_to(at - dir * 130) < 15,
			"wall spans the field (%s, %s)" % [_game(wall, Vector3(3.3, 0, 0)), _game(wall, Vector3(-3.3, 0, 0))])
		_expect(is_equal_approx(wall._age * 60.0, 30.0), "wall age = field age + 10 (%s)" % (wall._age * 60.0))
		fx.update(PackedFloat32Array(), NAMES, IDLE, 101.0)
		_expect(fx.effect_for(Vector2i(0, 0)) == wall and wall._age * 60.0 >= 150.0, "early end: the wall collapses (%s)" % (wall._age * 60.0))
		fx.update(PackedFloat32Array(), NAMES, IDLE, 180.0)
		_expect(fx.count() == 0, "collapsed wall freed")
	# Fault: only the rupture the core spawned for the player's earth_fault (contract v9),
	# along its record's angle; a second cast while the first lives adds its own. A Cataclysm
	# seam born right on the rupture's spot, in an earlier slot, is not it.
	var caster := {"action": "earth_fault", "t": 12, "pos": Vector2(500, 500), "prev": Vector2(500, 500), "aim": Vector2.RIGHT,
		"serial": 1, "manips": [], "spawned": {Vector2i(1, 0): {"action": 1, "parent": Vector2i(-1, -1), "mine": true},
			Vector2i(0, 0): {"action": -1, "parent": Vector2i(-1, -1), "mine": false}}, "ended": {}}
	var faults := _rec(0, 1, Vector2(662, 503), 0, 45, 0.0) # the seam
	faults.append_array(_rec(1, 1, Vector2(660, 500), 0, 45, 0.0))
	faults.append_array(_rec(2, 1, Vector2(660, 540), 0, 45, 0.0)) # a seam seen later: never spawned this frame
	fx.update(faults, NAMES, caster, 200.0)
	_expect(fx.count() == 1 and fx.effect_for(Vector2i(1, 0)) != null, "only the rupture is E05 (%d)" % fx.count())
	var fault: Node3D = fx.effect_for(Vector2i(1, 0))
	if fault != null:
		var near := _game(fault, Vector3(0, 0, fault.start_z))
		var far := _game(fault, Vector3(0, 0, fault.start_z - fault.N * fault.SEG))
		_expect(near.distance_to(Vector2(520, 500)) < 15 and far.distance_to(Vector2(800, 500)) < 15, "fault spans the rupture outward (%s, %s)" % [near, far])
	var again := caster.duplicate()
	again.t = 0
	again.serial = 2
	again.spawned = {}
	fx.update(faults, NAMES, again, 201.0)
	again.t = 12
	again.pos = Vector2(500, 800)
	again.spawned = {Vector2i(3, 0): {"action": 2, "parent": Vector2i(-1, -1), "mine": true}}
	faults.append_array(_rec(3, 1, Vector2(660, 800), 0, 45, 0.0))
	fx.update(faults, NAMES, again, 213.0)
	_expect(fx.count() == 2, "a second cast, a second fault (%d)" % fx.count())
	fx.update(PackedFloat32Array(), NAMES, IDLE, 214.0)
	_expect(fault != null and fault._age * 60.0 >= 135.0, "ended fault sinks")
	fx.reset()
	var ult := caster.duplicate()
	ult.action = "ult_earth"
	ult.spawned = {Vector2i(4, 0): {"action": -1, "parent": Vector2i(-1, -1), "mine": false}}
	fx.update(_rec(4, 1, Vector2(660, 500), 0, 45, 0.0), NAMES, ult, 300.0)
	_expect(fx.count() == 0, "a seam born outside earth_fault is not E05 (%d)" % fx.count())
	fx.reset()
	# Cataclysm: eruption 0 on the aim line 120 px ahead, once the field is 1 tick old.
	var aim := Vector2(1, 1).normalized()
	fx.update(_rec(5, 2, at, 1, 179, aim.angle()), NAMES, IDLE, 400.0)
	var cata: Node3D = fx.effect_for(Vector2i(5, 0))
	if _expect(cata != null and cata.erupted() == 1, "cataclysm erupted once"):
		var first: Node3D = cata.get_child(0)
		_expect(Vector2(first.global_position.x, first.global_position.z).distance_to((at + aim * 120) / 64.0) < 0.3, "eruption 0 on the aim line")
	fx.update(PackedFloat32Array(), NAMES, IDLE, 401.0)
	fx.update(PackedFloat32Array(), NAMES, IDLE, 470.0)
	_expect(fx.count() == 0, "cataclysm freed after its field")
	# Monument: cast on the heavy, adopted by the field, settles, expires, freed.
	var heavy := {"action": "earth_strike_heavy", "t": 0, "pos": Vector2(500, 500), "prev": Vector2(500, 500), "aim": Vector2.RIGHT,
		"serial": 3, "manips": [], "spawned": {}, "ended": {}}
	fx.update(PackedFloat32Array(), NAMES, heavy, 500.0)
	var drive: Node3D = fx.effect_for("heavy")
	_expect(drive != null and drive._state == drive.RISING, "heavy raises the monument")
	heavy.t = 12
	heavy.spawned = {Vector2i(6, 0): {"action": 3, "parent": Vector2i(-1, -1), "mine": true}}
	fx.update(_rec(6, 3, Vector2(560, 500), 0, 120), NAMES, heavy, 512.0)
	heavy.spawned = {}
	fx.update(_rec(6, 3, Vector2(580, 500), 1, 119), NAMES, IDLE, 513.0)
	_expect(fx.effect_for(Vector2i(6, 0)) == drive and drive._state == drive.TRAVEL and fx.effect_for("heavy") == null, "the field adopts it and it travels")
	_expect(drive != null and drive._pos.distance_to(Vector3(580, 0, 500) / 40.0) < 0.01, "travels with the record")
	# The core ends the monument and spawns the wall naming it as the parent.
	var settle := IDLE.duplicate()
	settle.spawned = {Vector2i(6, 1): {"action": -1, "parent": Vector2i(6, 0), "mine": false}}
	fx.update(_rec(6, 4, Vector2(900, 500), 0, 180).slice(0, 1) + PackedFloat32Array([1]) + _rec(6, 4, Vector2(900, 500), 0, 180).slice(2), NAMES, settle, 560.0)
	_expect(drive != null and drive._state == drive.WALL and fx.count() == 1, "settles into the wall, one stone (%d)" % fx.count())
	fx.update(PackedFloat32Array(), NAMES, IDLE, 561.0)
	_expect(drive != null and drive._state == drive.COLLAPSE, "collapses when the wall ends")
	fx.update(PackedFloat32Array(), NAMES, IDLE, 721.0)
	_expect(fx.count() == 0, "monument freed")
	# A monument seen without its heavy (the field's angle is the aim + 90) faces the aim;
	# one that ends while travelling collapses where it is.
	fx.update(_rec(7, 3, Vector2(500, 500), 0, 120, PI / 2), NAMES, IDLE, 730.0)
	var lone: Node3D = fx.effect_for(Vector2i(7, 0))
	_expect(lone != null and lone._aim_basis.is_equal_approx(Basis(Vector3.UP, -PI / 2)), "a lone monument faces the aim (%s)" % (lone._aim_basis if lone else null))
	fx.update(PackedFloat32Array(), NAMES, IDLE, 731.0)
	_expect(lone != null and lone._state == lone.COLLAPSE, "ended in flight: collapses")
	# Its slot reused at once by an unrelated wall (next generation, no parent): the
	# collapsing stone is not adopted.
	var reuse := IDLE.duplicate()
	reuse.spawned = {Vector2i(7, 1): {"action": -1, "parent": Vector2i(-1, -1), "mine": false}}
	fx.update(_rec(7, 4, Vector2(1200, 900), 0, 180).slice(0, 1) + PackedFloat32Array([1]) + _rec(7, 4, Vector2(1200, 900), 0, 180).slice(2), NAMES, reuse, 732.0)
	_expect(fx.effect_for(Vector2i(7, 0)) == lone and lone._state == lone.COLLAPSE and fx.count() == 2,
		"a reused slot's wall is its own stone (%d)" % fx.count())
	fx.reset()
	# A hit during the heavy's windup freezes its action tick, not the game's: same monument.
	heavy.t = 4
	fx.update(PackedFloat32Array(), NAMES, heavy, 740.0)
	drive = fx.effect_for("heavy")
	for i in 3:
		fx.update(PackedFloat32Array(), NAMES, heavy, 741.0 + i)
	_expect(drive != null and fx.effect_for("heavy") == drive, "hitstop keeps the raised monument")
	fx.reset()
	# Reset empties everything.
	fx.update(_rec(0, 0, at, 20, 130, a), NAMES, IDLE, 800.0)
	fx.reset()
	_expect(fx.count() == 0, "reset empties")
	fx.free()


var _ser := 0 # the core's action-instance serial (contract v9); set where an instance starts


func _player(action: String, t: int, pos: Vector2, aim: Vector2) -> Dictionary:
	return {"action": action, "t": t, "pos": pos, "prev": pos, "aim": aim,
		"serial": _ser if action != "" else -1, "manips": [], "spawned": {}, "ended": {}}


func _check_actions() -> void:
	var fx: Node3D = FX.new()
	root.add_child(fx)
	await process_frame
	var none := PackedFloat32Array()
	var at := Vector2(800, 600)
	var aim := Vector2(1, 1).normalized()
	# E01: thrown from the player along the aim; contact lands on the game's last hit tick.
	var hits := [0]
	_ser = 1
	fx.update(none, NAMES, _player("earth_strike_1", 0, at, aim), 1000.0)
	var fist: Node3D = fx.effect_for("strike:1:1000")
	if not _expect(fist != null, "E01 starts with its action"):
		return
	fist.hit.connect(func() -> void: hits[0] += 1)
	_expect(_game(fist, fist.endpoint * Vector3(1, 0, 1)).distance_to(at + aim * 220) < 10, "E01 endpoint 220 px along the aim (%s)" % _game(fist, fist.endpoint * Vector3(1, 0, 1)))
	# A landed hit freezes the player's action tick for 3 ticks (hitstop) while the game's runs.
	for t in range(1, 8):
		fx.update(none, NAMES, _player("earth_strike_1", t, at, aim), 1000.0 + t)
	var age: float = fist._age
	for i in 3:
		fx.update(none, NAMES, _player("earth_strike_1", 7, at, aim), 1008.0 + i)
	_expect(absf(fist._age - age) * 60.0 <= 1.0, "hitstop holds the effect (%s ticks)" % ((fist._age - age) * 60.0))
	var strikes := 0
	for key in fx.effects:
		if key is String and key.begins_with("strike:1:"):
			strikes += 1
	_expect(strikes == 1, "hitstop does not start a new strike (%d)" % strikes)
	var e1: int = preload("res://vfx/action_timing.gd").active_end("earth_strike_1") # the pack's hit end
	for t in range(8, e1):
		fx.update(none, NAMES, _player("earth_strike_1", t, at, aim), 1003.0 + t)
	_expect(hits[0] == 0, "no contact before the hit ends")
	fx.update(none, NAMES, _player("earth_strike_1", e1, at, aim), 1003.0 + e1)
	_expect(hits[0] == 1, "contact at the action's tick %d (its active end)" % e1)
	# Pause: the tick holds, the effect holds.
	age = fist._age
	for i in 30:
		fx.update(none, NAMES, _player("earth_strike_1", e1, at, aim), 1003.0 + e1)
	_expect(fist._age == age, "held tick, held effect")
	# E02 replaces the action; E01 plays out, then is freed.
	_ser = 2
	fx.update(none, NAMES, _player("earth_strike_2", 0, at, aim), 1017.0)
	_expect(fx.effect_for("strike:1:1000") == fist and fx.effect_for("strike:2:1017") != null, "E01 keeps playing beside E02")
	fx.update(none, NAMES, _player("", 0, at, aim), 1100.0)
	_expect(fx.effect_for("strike:1:1000") == null, "E01 freed past its end")
	fx.update(none, NAMES, _player("", 0, at, aim), 1300.0)
	_expect(fx.count() == 0, "all strikes freed (%d)" % fx.count())
	# E03 on its beats: the punch (lab 12) on the strike's windup, from the pack.
	var w3: int = preload("res://vfx/action_timing.gd").windup("earth_strike_3")
	_ser = 3
	fx.update(none, NAMES, _player("earth_strike_3", 0, at, aim), 1400.0)
	var overturn: Node3D = fx.effect_for("strike:3:1400")
	fx.update(none, NAMES, _player("earth_strike_3", w3, at, aim), 1400.0 + w3)
	_expect(overturn != null and is_equal_approx(overturn._age * 60.0, 12.0), "E03 punch at its windup tick %d" % w3)
	fx.reset()
	# The same strike again inside one multi-tick frame (its tick never went back): the
	# core's serial names a second instance, so a second effect plays.
	_ser = 5
	fx.update(none, NAMES, _player("earth_strike_1", 2, at, aim), 1502.0)
	_ser = 6
	fx.update(none, NAMES, _player("earth_strike_1", 2, at, aim), 1506.0)
	_expect(fx.count() == 2, "a repeated strike is a second effect (%d)" % fx.count())
	fx.reset()
	_ser = 4
	# Seismic Leap: lands once, on tick 18, where the record is; freed after.
	var lands := 0
	for t in 21:
		var p := at + Vector2(10 * t, 0)
		fx.update(none, NAMES, _player("earth_dodge", t, p, Vector2.RIGHT), 2000.0 + t)
		var leap: Node3D = fx.effect_for("leap:2000")
		if leap != null:
			lands = leap._rings.size()
			if t == 18:
				_expect(lands == 1 and Vector2(leap._rings[0].pos.x, leap._rings[0].pos.z).distance_to(p / 40.0) < 0.01, "lands at tick 18 on the record")
	_expect(lands == 1, "one landing (%d)" % lands)
	fx.update(none, NAMES, _player("", 0, at, Vector2.RIGHT), 2080.0)
	_expect(fx.count() == 0, "leap freed")
	fx.free()
