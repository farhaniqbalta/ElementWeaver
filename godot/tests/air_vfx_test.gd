extends SceneTree
## Air VFX (lab Air 05, 06, 07, 08) headless checks:
## 1. Port: every copied effect builds and runs through its whole life without errors.
## 2. Actions: the combo, Heaven's Breath and Whirling Sphere follow the player's action record.
## 3. Fields: Cyclone and Tempest follow their records; Carry links to the field it carries.

const DIR := "res://vfx/air/"
const FX := preload("res://vfx/air/air_fx.gd")
const NONE := {}
const NAMES := {0: "cyclone", 1: "tempest", 2: "gale_column", 3: "crater"}
var ok := true


func _initialize() -> void:
	await _check_port()
	await _check_actions()
	await _check_fields()
	print("AIR VFX %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("AIR VFX FAIL: ", what)
		ok = false
	return cond


func _count(node: Node, type: String) -> int:
	var n := 0
	for c in node.find_children("*", type, true, false):
		n += 1
	return n


func _check_port() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	await process_frame # nodes added during _initialize are not ready until the tree runs
	for shape in 3:
		var veil: Node3D = load(DIR + "silk_veil/silk_veil.gd").new()
		veil.shape = shape
		stage.add_child(veil)
		var life: float = -veil.GATHER[shape]
		var seen := false
		while life < veil.SPAN[shape]:
			veil.sample(life, life + 2.0)
			seen = seen or veil.visible
			life += 1.0 / 60.0
		_expect(seen and _count(veil, "MeshInstance3D") >= 4, "veil %d builds and shows (%d meshes)" % [shape, _count(veil, "MeshInstance3D")])
		_expect(_count(veil, "Sprite3D") > 0, "veil %d has its leaves and grit" % shape)
		_expect(veil.done(veil.SPAN[shape]) and not veil.done(0.0), "veil %d done after its span" % shape)
	for move in 3:
		var current: Node3D = load(DIR + "current/living_current.gd").new()
		current.move = move
		stage.add_child(current)
		var shown := false
		for t in range(-int(current.GATHER[move]), int(current.END[move]) + 1):
			current.sample(float(t), float(t + 40))
			shown = shown or (t == 10 and current.visible)
		_expect(shown, "current %d shows at release + 10" % move)
		_expect(_count(current, "Sprite3D") > 0 or move == 1, "current %d has its motes" % move)
		_expect(current.done(current.END[move]) and not current.done(10.0), "current %d done at its end" % move)
	var breath: Node3D = load(DIR + "heavens_breath/heavens_breath.gd").new()
	stage.add_child(breath)
	breath.channel_start(Vector2.ZERO, Vector2.RIGHT)
	for i in 8:
		breath.advance(1.0)
	breath.commit()
	for i in 20:
		breath.follow(Vector2.ZERO, Vector2(1, 0.1 * i))
		breath.advance(1.0)
	_expect(not breath.idle() and _count(breath, "Sprite3D") > 0, "the torrent streams, with motes")
	breath.channel_end()
	for i in 40:
		breath.advance(1.0)
	_expect(breath.idle(), "the torrent disperses")
	var sphere: Node3D = load(DIR + "whirling_sphere/whirling_sphere.gd").new()
	stage.add_child(sphere)
	sphere.ride_start(Vector2.ZERO, Vector2.RIGHT)
	for i in 10:
		sphere.ride(Vector2(i * 0.07, 0), Vector2(0.07, 0))
		sphere.advance(1.0)
	_expect(not sphere.idle() and _count(sphere, "Sprite3D") > 0, "the sphere rolls, with motes")
	sphere.ride_end()
	for i in 12:
		sphere.advance(1.0)
	_expect(sphere.idle(), "the sphere tears apart")
	stage.free()


var _ser := 0 # the core's action-instance serial (contract v9); set where an instance starts


func _player(action: String, t: int, pos: Vector2, aim: Vector2, prev := Vector2.INF, manips := []) -> Dictionary:
	return {"action": action, "t": t, "phase": _phase(action, t), "pos": pos, "prev": pos if prev == Vector2.INF else prev, "aim": aim, "aim_point": pos + aim * 200.0,
		"serial": _ser if action != "" else -1, "manips": manips, "spawned": {}, "ended": {}}


## A node-local point in game pixels.
func _game(node: Node3D, local: Vector3) -> Vector2:
	var g := node.to_global(local)
	return Vector2(g.x, g.z) * 64.0


func _keys(fx: Node3D, prefix: String) -> Array:
	return fx.effects.keys().filter(func(k) -> bool: return k is String and k.begins_with(prefix))


func _life(veil: Node3D) -> float:
	return veil.mats[0].get_shader_parameter("life")


func _check_actions() -> void:
	var fx: Node3D = FX.new()
	root.add_child(fx)
	await process_frame
	var none := PackedFloat32Array()
	var at := Vector2(800, 600)
	var aim := Vector2(1, 1).normalized()
	# A01: at the player along the aim; released on the first active tick (its windup, from the pack).
	var timing := preload("res://vfx/action_timing.gd")
	var w1: int = timing.windup("air_strike_1")
	var w3: int = timing.windup("air_strike_3")
	var hw: int = timing.windup("air_strike_heavy")
	var he: int = timing.active_end("air_strike_heavy")
	_ser = 1
	fx.update(none, NONE, _player("air_strike_1", 0, at, aim), 1000.0)
	var sweep: Node3D = fx.effect_for("veil:1:1000")
	if not _expect(sweep != null, "A01 starts with its action"):
		return
	_expect(_game(sweep, Vector3(1, 0, 0)).distance_to(at + aim * 72) < 5, "A01's +X runs 72 fit px along the aim (%s)" % _game(sweep, Vector3(1, 0, 0)))
	for t in range(1, w1 + 1):
		fx.update(none, NONE, _player("air_strike_1", t, at, aim), 1000.0 + t)
	_expect(is_zero_approx(_life(sweep)), "A01 released on its windup tick %d (%s)" % [w1, _life(sweep)])
	# Hitstop: the action's tick holds for 2 game ticks.
	fx.update(none, NONE, _player("air_strike_1", w1 + 1, at, aim), 1001.0 + w1)
	var held := _life(sweep)
	fx.update(none, NONE, _player("air_strike_1", w1 + 1, at, aim), 1002.0 + w1)
	fx.update(none, NONE, _player("air_strike_1", w1 + 1, at, aim), 1003.0 + w1)
	_expect(_keys(fx, "veil:1:").size() == 1 and is_equal_approx(_life(sweep), held), "hitstop holds the veil (%d, %s)" % [_keys(fx, "veil:1:").size(), _life(sweep)])
	# Pause: the same tick again and again.
	for i in 30:
		fx.update(none, NONE, _player("air_strike_1", w1 + 1, at, aim), 1003.0 + w1)
	_expect(is_equal_approx(_life(sweep), held), "pause holds the veil")
	# A02 replaces the action; A01 plays out, then is freed.
	_ser = 2
	fx.update(none, NONE, _player("air_strike_2", 0, at, aim), 1004.0 + w1)
	_expect(fx.effect_for("veil:1:1000") == sweep and fx.effect_for("veil:2:%d" % (1004 + w1)) != null, "A01 keeps playing beside A02")
	fx.update(none, NONE, _player("", 0, at, aim), 1060.0 + w1)
	_expect(fx.effect_for("veil:1:1000") == null, "A01 freed after its span")
	fx.update(none, NONE, _player("", 0, at, aim), 1200.0)
	_expect(fx.count() == 0, "all veils freed (%d)" % fx.count())
	# A03 releases on its windup tick.
	_ser = 3
	fx.update(none, NONE, _player("air_strike_3", 0, at, aim), 1300.0)
	var gale: Node3D = fx.effect_for("veil:3:1300")
	fx.update(none, NONE, _player("air_strike_3", w3, at, aim), 1300.0 + w3)
	_expect(gale != null and is_zero_approx(_life(gale)), "A03 released on its windup tick %d" % w3)
	# The same strike again inside one multi-tick frame: its tick never went back, but the
	# core's serial names a new instance, so a second veil plays.
	_ser = 4
	fx.update(none, NONE, _player("air_strike_1", 2, at, aim), 1402.0)
	_ser = 5
	fx.update(none, NONE, _player("air_strike_1", 2, at, aim), 1406.0)
	_expect(_keys(fx, "veil:1:").size() == 2, "a repeated strike is a second veil (%d)" % _keys(fx, "veil:1:").size())
	fx.reset()
	_expect(fx.count() == 0, "reset empties")
	# A new world restarts serials: its first instance is new even with an old number.
	_ser = 4
	fx.update(none, NONE, _player("air_strike_1", 0, at, aim), 10.0)
	_expect(fx.count() == 1, "after reset, a reused serial still starts its veil (%d)" % fx.count())
	fx.reset()
	_ser = 6
	# Heaven's Breath: at the player, turned to the aim, follows; commits at the end of the windup.
	fx.update(none, NONE, _player("air_strike_heavy", 0, at, aim), 2000.0)
	var breath: Node3D = fx.effect_for("breath")
	if not _expect(breath != null, "the heavy starts the torrent"):
		return
	_expect(_game(breath._root, Vector3.ZERO).distance_to(at) < 5 and _game(breath._root, Vector3(1, 0, 0)).distance_to(at + aim * 100) < 5, "the torrent at the player along the aim")
	for t in range(1, hw + 1):
		fx.update(none, NONE, _player("air_strike_heavy", t, at + Vector2(t * 4, 0), aim), 2000.0 + t)
	_expect(breath._state == breath.LIVE, "committed at its windup tick %d" % hw)
	_expect(_game(breath._root, Vector3.ZERO).distance_to(at + Vector2(hw * 4, 0)) < 5, "it follows the player")
	# Held, the core pins the channel on its last active tick (still active); let go, it moves
	# to recovery and the field ends as Active does, while the action runs on through recovery.
	for t in range(hw + 1, he):
		fx.update(none, NONE, _player("air_strike_heavy", t, at, aim), 2000.0 + t)
	for i in 120:
		fx.update(none, NONE, _player("air_strike_heavy", he - 1, at, aim), 2000.0 + he + i)
	_expect(breath._state == breath.LIVE, "held, the torrent streams (2 s past the old release)")
	fx.update(none, NONE, _player("air_strike_heavy", he, at, aim), 2120.0 + he)
	_expect(breath._state == breath.DISPERSE, "disperses when Active ends (t %d)" % he)
	for t in range(he + 1, he + 12):
		fx.update(none, NONE, _player("air_strike_heavy", t, at, aim), 2120.0 + t)
	fx.update(none, NONE, _player("", 0, at, aim), 2200.0 + he)
	fx.update(none, NONE, _player("", 0, at, aim), 2201.0 + he)
	_expect(fx.effect_for("breath") == null and _keys(fx, "breath").is_empty(), "the dispersed torrent is freed")
	# Whirling Sphere: forms at the player, rides with the tick's velocity, tears apart after.
	var p := at
	_ser = 7
	for t in 10:
		var next := p + Vector2(7, 0)
		fx.update(none, NONE, _player("air_dodge", t, next, Vector2.RIGHT, p), 3000.0 + t)
		p = next
	var sphere: Node3D = fx.effect_for("sphere")
	if _expect(sphere != null, "the dodge rides a sphere"):
		_expect(_game(sphere._root, Vector3(0, -sphere.ball, 0)).distance_to(p) < 5, "the sphere under the rider")
		_expect(sphere._vel.is_equal_approx(Vector2(0.07, 0)), "ride gets the tick's velocity (%s)" % sphere._vel)
	# The lunge ends on tick 10; the dodge's recovery runs on without the ride.
	fx.update(none, NONE, _player("air_dodge", 10, p, Vector2.RIGHT), 3010.0)
	_expect(sphere != null and not sphere._riding, "the ride ends with the lunge (t 10)")
	for t in range(11, 16):
		fx.update(none, NONE, _player("air_dodge", t, p, Vector2.RIGHT), 3000.0 + t)
	fx.update(none, NONE, _player("", 0, p, Vector2.RIGHT), 3022.0)
	fx.update(none, NONE, _player("", 0, p, Vector2.RIGHT), 3023.0)
	_expect(fx.count() == 0, "the sphere is freed after the dodge (%d)" % fx.count())
	fx.free()


## A phenomena record with the Cyclone and Tempest radii used by the game.
func _rec(index: int, def: int, pos: Vector2, age: float, remaining: float, angle := 0.0) -> PackedFloat32Array:
	var extent: float = {0: 70.0, 1: 260.0}.get(def, 0.0)
	return PackedFloat32Array([index, 0, def, 0, pos.x, pos.y, pos.x, pos.y, extent, remaining, age, 1, angle, 0])


func _breakup(node: Node3D) -> float:
	return node.materials[0].get_shader_parameter("breakup")


func _check_fields() -> void:
	var fx: Node3D = FX.new()
	root.add_child(fx)
	await process_frame
	var idle := _player("", 0, Vector2(400, 400), Vector2.RIGHT)
	# Cyclone: on its record, following it; the body holds while the field lives.
	fx.update(_rec(0, 0, Vector2(600, 400), 0, 150), NAMES, idle, 100.0)
	var cyclone: Node3D = fx.effect_for(Vector2i(0, 0))
	if _expect(cyclone != null, "a cyclone effect"):
		_expect(_game(cyclone, Vector3.ZERO).distance_to(Vector2(600, 400)) < 3, "on its record")
		fx.update(_rec(0, 0, Vector2(700, 450), 145, 5), NAMES, idle, 245.0)
		_expect(_game(cyclone, Vector3.ZERO).distance_to(Vector2(700, 450)) < 3, "follows its record")
		_expect(_breakup(cyclone) < 0.05, "held while the field lives (%s)" % _breakup(cyclone))
		fx.update(PackedFloat32Array(), NAMES, idle, 246.0)
		_expect(_breakup(cyclone) > 0.0, "breaks up after the field")
		fx.update(PackedFloat32Array(), NAMES, idle, 310.0)
		_expect(fx.count() == 0, "freed at its end (%d)" % fx.count())
	# Tempest: fits the 260 px field; an early end breaks up; two at once, two effects.
	var storms := _rec(1, 1, Vector2(800, 800), 100, 501)
	storms.append_array(_rec(2, 1, Vector2(1400, 800), 0, 601))
	fx.update(storms, NAMES, idle, 400.0)
	var storm: Node3D = fx.effect_for(Vector2i(1, 0))
	_expect(fx.count() == 2, "two tempests, two effects (%d)" % fx.count())
	if storm != null:
		_expect(absf(_game(storm, Vector3(4.2, 0, 0)).distance_to(Vector2(800, 800)) - 260.0) < 15, "the storm fits the field (%s)" % _game(storm, Vector3(4.2, 0, 0)))
		fx.update(_rec(2, 1, Vector2(1400, 800), 1, 600), NAMES, idle, 401.0)
		_expect(_breakup(storm) > 0.0 and fx.effect_for(Vector2i(2, 0)) != null, "early end breaks up")
		fx.update(_rec(2, 1, Vector2(1400, 800), 72, 529), NAMES, idle, 472.0)
		_expect(fx.effect_for(Vector2i(1, 0)) == null, "the ended storm is freed by its end")
	fx.reset()
	# Carry: from the player along the aim, linked to the field the core captured (its
	# manipulate event), not to the nearest field ahead.
	var gales := _rec(3, 2, Vector2(600, 420), 5, 25) # 200 px ahead: the old guess
	gales.append_array(_rec(4, 2, Vector2(700, 380), 5, 25)) # the core's choice
	_ser = 8
	var cw: int = preload("res://vfx/action_timing.gd").windup("air_carry")
	for t in cw + 1:
		var m := [{"serial": 8, "verb": 3, "source": Vector2i(4, 0), "pos": Vector2(700, 380)}] if t == cw else []
		fx.update(gales, NAMES, _player("air_carry", t, Vector2(400, 400), Vector2.RIGHT, Vector2.INF, m), 500.0 + t)
	var key := "carry:500"
	var carry: Node3D = fx.effect_for(key)
	if _expect(carry != null, "the carry ribbon"):
		_expect(fx.effects[key].target == Vector2i(4, 0), "carries the field the core captured (%s)" % fx.effects[key].target)
		var trail: PackedVector3Array = fx.effects[key].trail
		_expect(trail.size() == 16 and _game(carry, trail[15]).distance_to(Vector2(700, 380)) < 3, "the trail ends at the field")
		_expect(carry.materials[0].get_shader_parameter("link") > 0.0, "linked")
		fx.update(PackedFloat32Array(), NAMES, idle, 501.0 + cw) # the gale is gone mid-carry
		fx.update(PackedFloat32Array(), NAMES, idle, 580.0 + cw)
		_expect(fx.count() == 0, "carry freed at its end (%d)" % fx.count())
	# Carry without a target: the ribbon reaches the core's standalone gust (the event's pos).
	_ser = 9
	for t in cw + 2:
		var m := [{"serial": 9, "verb": 3, "source": Vector2i(-1, -1), "pos": Vector2(712, 400)}] if t == cw else []
		var caster := _player("air_carry", t, Vector2(400 + t * 3, 400), Vector2.RIGHT, Vector2.INF, m)
		caster.aim_point = Vector2(550, 400) # a tap: half the point range, not where the gust is
		fx.update(PackedFloat32Array(), NAMES, caster, 600.0 + t)
	var lone: Node3D = fx.effect_for("carry:600")
	var gust: PackedVector3Array = fx.effects["carry:600"].trail if lone != null else PackedVector3Array()
	_expect(gust.size() == 16 and _game(lone, gust[15]).distance_to(Vector2(712, 400)) < 3 and _game(lone, gust[0]).distance_to(Vector2(712, 400)) < 3,
		"carry without a target reaches the core's gust (%s)" % (_game(lone, gust[15]) if gust.size() == 16 else Vector2.ZERO))
	fx.free()


## The core's phase at action tick t (1 windup, 2 active, 3 recovery), from the pack; a held channel
## stays on its last active tick, so a test holding one passes that tick.
func _phase(action: String, t: int) -> int:
	if action == "":
		return 0
	var timing := preload("res://vfx/action_timing.gd")
	if t < timing.windup(action):
		return 1
	return 2 if t < timing.active_end(action) else 3
