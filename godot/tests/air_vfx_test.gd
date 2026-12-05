extends SceneTree
## Air VFX (lab Air 05, 06, 07, 08) headless checks:
## 1. Port: every copied effect builds and runs through its whole life without errors.
## 2. Actions: the combo, Heaven's Breath and Whirling Sphere follow the player's action record.

const DIR := "res://vfx/air/"
const FX := preload("res://vfx/air/air_fx.gd")
const NONE := {}
var ok := true


func _initialize() -> void:
	await _check_port()
	await _check_actions()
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


func _player(action: String, t: int, pos: Vector2, aim: Vector2, prev := Vector2.INF) -> Dictionary:
	return {"action": action, "t": t, "pos": pos, "prev": pos if prev == Vector2.INF else prev, "aim": aim}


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
	# A01: at the player along the aim; released on the first active tick (3).
	fx.update(none, NONE, _player("air_strike_1", 0, at, aim), 1000.0)
	var sweep: Node3D = fx.effect_for("veil:1:1000")
	if not _expect(sweep != null, "A01 starts with its action"):
		return
	_expect(_game(sweep, Vector3(1, 0, 0)).distance_to(at + aim * 100) < 5, "A01's +X runs 100 px along the aim (%s)" % _game(sweep, Vector3(1, 0, 0)))
	for t in range(1, 4):
		fx.update(none, NONE, _player("air_strike_1", t, at, aim), 1000.0 + t)
	_expect(is_zero_approx(_life(sweep)), "A01 released on tick 3 (%s)" % _life(sweep))
	# Hitstop: the action's tick holds for 2 game ticks.
	fx.update(none, NONE, _player("air_strike_1", 4, at, aim), 1004.0)
	var held := _life(sweep)
	fx.update(none, NONE, _player("air_strike_1", 4, at, aim), 1005.0)
	fx.update(none, NONE, _player("air_strike_1", 4, at, aim), 1006.0)
	_expect(_keys(fx, "veil:1:").size() == 1 and is_equal_approx(_life(sweep), held), "hitstop holds the veil (%d, %s)" % [_keys(fx, "veil:1:").size(), _life(sweep)])
	# Pause: the same tick again and again.
	for i in 30:
		fx.update(none, NONE, _player("air_strike_1", 4, at, aim), 1006.0)
	_expect(is_equal_approx(_life(sweep), held), "pause holds the veil")
	# A02 replaces the action; A01 plays out, then is freed.
	fx.update(none, NONE, _player("air_strike_2", 0, at, aim), 1007.0)
	_expect(fx.effect_for("veil:1:1000") == sweep and fx.effect_for("veil:2:1007") != null, "A01 keeps playing beside A02")
	fx.update(none, NONE, _player("", 0, at, aim), 1060.0)
	_expect(fx.effect_for("veil:1:1000") == null, "A01 freed after its span")
	fx.update(none, NONE, _player("", 0, at, aim), 1200.0)
	_expect(fx.count() == 0, "all veils freed (%d)" % fx.count())
	# A03 releases on tick 5.
	fx.update(none, NONE, _player("air_strike_3", 0, at, aim), 1300.0)
	var gale: Node3D = fx.effect_for("veil:3:1300")
	fx.update(none, NONE, _player("air_strike_3", 5, at, aim), 1305.0)
	_expect(gale != null and is_zero_approx(_life(gale)), "A03 released on tick 5")
	fx.reset()
	_expect(fx.count() == 0, "reset empties")
	# Heaven's Breath: at the player, turned to the aim, follows; commits at the end of the windup.
	fx.update(none, NONE, _player("air_strike_heavy", 0, at, aim), 2000.0)
	var breath: Node3D = fx.effect_for("breath")
	if not _expect(breath != null, "the heavy starts the torrent"):
		return
	_expect(_game(breath._root, Vector3.ZERO).distance_to(at) < 5 and _game(breath._root, Vector3(1, 0, 0)).distance_to(at + aim * 100) < 5, "the torrent at the player along the aim")
	for t in range(1, 9):
		fx.update(none, NONE, _player("air_strike_heavy", t, at + Vector2(t * 4, 0), aim), 2000.0 + t)
	_expect(breath._state == breath.LIVE, "committed at tick 8")
	_expect(_game(breath._root, Vector3.ZERO).distance_to(at + Vector2(32, 0)) < 5, "it follows the player")
	for t in range(9, 40):
		fx.update(none, NONE, _player("air_strike_heavy", t, at, aim), 2000.0 + t)
	fx.update(none, NONE, _player("", 0, at, aim), 2040.0)
	_expect(breath._state == breath.DISPERSE, "release disperses")
	fx.update(none, NONE, _player("", 0, at, aim), 2075.0)
	fx.update(none, NONE, _player("", 0, at, aim), 2076.0)
	_expect(fx.effect_for("breath") == null, "the dispersed torrent is freed")
	# Released in its windup: still disperses.
	for t in 5:
		fx.update(none, NONE, _player("air_strike_heavy", t, at, aim), 2100.0 + t)
	var early: Node3D = fx.effect_for("breath")
	fx.update(none, NONE, _player("", 0, at, aim), 2105.0)
	_expect(early != null and early._state == early.DISPERSE, "released in windup disperses")
	fx.update(none, NONE, _player("", 0, at, aim), 2140.0)
	fx.update(none, NONE, _player("", 0, at, aim), 2141.0)
	_expect(fx.count() == 0, "and is freed (%d)" % fx.count())
	# Whirling Sphere: forms at the player, rides with the tick's velocity, tears apart after.
	var p := at
	for t in 10:
		var next := p + Vector2(7, 0)
		fx.update(none, NONE, _player("air_dodge", t, next, Vector2.RIGHT, p), 3000.0 + t)
		p = next
	var sphere: Node3D = fx.effect_for("sphere")
	if _expect(sphere != null, "the dodge rides a sphere"):
		_expect(_game(sphere._root, Vector3(0, -sphere.ball, 0)).distance_to(p) < 5, "the sphere under the rider")
		_expect(sphere._vel.is_equal_approx(Vector2(0.07, 0)), "ride gets the tick's velocity (%s)" % sphere._vel)
	fx.update(none, NONE, _player("", 0, p, Vector2.RIGHT), 3010.0)
	fx.update(none, NONE, _player("", 0, p, Vector2.RIGHT), 3022.0)
	fx.update(none, NONE, _player("", 0, p, Vector2.RIGHT), 3023.0)
	_expect(fx.count() == 0, "the sphere is freed after the dodge (%d)" % fx.count())
	fx.free()
