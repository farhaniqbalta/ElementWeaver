extends SceneTree
## Fire VFX (lab Fire 14/15 flame, Fire 16, Fire 17) headless checks:
## 1. Core: the shared flame system steps only on game time and keeps every cast in its own frame.

const DIR := "res://vfx/fire/"
const FLAME := preload("res://vfx/fire/flame.gd")
var ok := true


func _initialize() -> void:
	await _check_core()
	await _check_actions()
	print("FIRE VFX %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("FIRE VFX FAIL: ", what)
		ok = false
	return cond


func _steps(flame: Node3D, n: int, dt := 1.0 / 60.0, fx: Node = null) -> void:
	for i in n:
		if fx != null:
			fx.advance(dt)
		flame.step(dt)


func _frame(at: Vector3, turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), at)


func _check_core() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 20.0
	cam.position = Vector3(3, 30, 2)
	cam.rotation = Vector3(-PI / 2, 0, 0)
	stage.add_child(cam)
	await process_frame
	var flame: Node3D = FLAME.new()
	stage.add_child(flame)
	flame.bind(cam)
	# Pause: step(0) moves, ages and spawns nothing.
	for i in 50:
		flame.puff(Vector3(0, 0.5, 0), Vector3(1, 2, 0), 2.0, 0.3, 1.0, 1.0, 0.6, 1.0, 1.0, 0.0)
	_steps(flame, 3)
	var before: Array = flame.flames.map(func(f: Dictionary) -> Array: return [f.p, f.age])
	_steps(flame, 30, 0.0)
	var after: Array = flame.flames.map(func(f: Dictionary) -> Array: return [f.p, f.age])
	_expect(before == after and flame.flames.size() == 50, "pause holds the fire")
	_steps(flame, 120)
	_expect(flame.flames.is_empty(), "puffs burn out on game time (%d left)" % flame.flames.size())
	_expect(flame.flame_cam.size == cam.size and flame.flame_cam.projection == cam.projection and flame.flame_cam.global_transform.is_equal_approx(cam.global_transform),
		"the flame camera mirrors the scene camera")
	# Crests in their own frames: two kicks, two directions.
	var frames := [_frame(Vector3(2, 0, 2), 0.0), _frame(Vector3(-4, 0, 1), PI / 2)]
	for fr in frames:
		for j in 6:
			flame.crest_puff(fr, 0.0, TAU * j / 6.0)
	_steps(flame, 18)
	for fr: Transform3D in frames:
		var sum := Vector3.ZERO
		var n := 0
		for f in flame.flames:
			if f.has("crest") and f.frame == fr:
				sum += fr.affine_inverse() * (f.p as Vector3)
				n += 1
		var c := sum / maxi(n, 1)
		_expect(n == 6 and c.x > 1.5 and absf(c.z) < 0.6, "ring and crest in their frame (%d, %s)" % [n, c])
	flame.clear()
	# A fireball in a turned frame strikes the ground along that frame's +X.
	var shot := _frame(Vector3(5, 0, -3), 0.7)
	var from := Vector3(1.02, 1.32, 0.0)
	flame.launch(shot, from, (flame.ground_target(from, 5.33) - from).normalized() * flame.ball_speed, 1.0)
	_steps(flame, 60)
	var hit: Vector3 = shot.affine_inverse() * (flame.last_bloom as Vector3)
	_expect(flame.balls.is_empty() and hit.x > 3.0 and absf(hit.z) < 0.3, "the fireball strikes along its frame (%s)" % hit)
	# A mark burns over its life, then goes.
	flame.clear()
	flame.mark(Vector3(1, 0, 1), 1.7, 1.0)
	_steps(flame, 30)
	_expect(flame.marks.size() == 1 and flame.flames.size() > 0, "a mark licks flame")
	_steps(flame, 40)
	_expect(flame.marks.is_empty(), "a burnt-out mark is freed")
	flame.clear()
	_expect(not flame.live(), "clear empties the fire")
	# Dragon's Breath and Flame Jet feed the shared flame only while on.
	var breath: Node = load(DIR + "dragons_breath.gd").new()
	breath.flame = flame
	breath.channel_start(Vector3(0.4, 1.1, 0), Vector3.RIGHT)
	_steps(flame, 8, 1.0 / 60.0, breath)
	breath.commit()
	_steps(flame, 20, 1.0 / 60.0, breath)
	var streaming: int = flame.flames.size()
	breath.channel_end()
	_steps(flame, 150, 1.0 / 60.0, breath)
	_expect(streaming > 100 and flame.flames.is_empty(), "the torrent streams, then burns out (%d)" % streaming)
	var jet: Node = load(DIR + "flame_jet.gd").new()
	jet.flame = flame
	jet.jet_start(Vector3(0, 1, 0.28), Vector3(0, 1, -0.28), Vector3.RIGHT)
	_steps(flame, 8, 1.0 / 60.0, jet)
	var back := Vector3.ZERO
	for f in flame.flames:
		back += f.v
	jet.jet_end()
	_expect(flame.flames.size() > 50 and back.x < 0.0, "the jets fire opposite the dash")
	_steps(flame, 90, 1.0 / 60.0, jet)
	_expect(flame.flames.is_empty(), "the jets leave nothing behind")
	breath.free()
	jet.free()
	stage.free()


# ---- 2. The player's moves: combo, heavy, dodge on the action's own ticks.

const FX := preload("res://vfx/fire/fire_fx.gd")
const NAMES := {7: "fire_wave"}
var _tick := 100.0


func _fx_stage() -> Node3D:
	var stage := Node3D.new()
	root.add_child(stage)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 20.0
	cam.position = Vector3(0, 30, 0)
	cam.rotation = Vector3(-PI / 2, 0, 0)
	stage.add_child(cam)
	var fx: Node3D = FX.new()
	stage.add_child(fx)
	fx.bind(cam)
	return fx


func _player(action: String, t: int, pos := Vector2(300, 200), aim := Vector2.RIGHT, prev := Vector2.ZERO) -> Dictionary:
	return {"action": action, "t": t, "pos": pos, "prev": pos if prev == Vector2.ZERO else prev, "aim": aim, "aim_point": pos + aim * 200.0}


## Runs one action from t0 to t1 (one game tick each), then idle frames; records come from rec(t).
func _run(fx: Node3D, action: String, t0: int, t1: int, pos := Vector2(300, 200), aim := Vector2.RIGHT, rec := Callable()) -> void:
	for t in range(t0, t1 + 1):
		_tick += 1.0
		fx.update(rec.call(t) if rec.is_valid() else PackedFloat32Array(), NAMES, _player(action, t, pos, aim), _tick)


func _idle(fx: Node3D, n: int, rec := Callable()) -> void:
	for i in n:
		_tick += 1.0
		fx.update(rec.call(1000 + i) if rec.is_valid() else PackedFloat32Array(), NAMES, _player("idle", 0), _tick)


func _keys(fx: Node3D, prefix: String) -> Array:
	return fx.effects.keys().filter(func(k) -> bool: return str(k).begins_with(prefix))


func _px(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z) * 30.0


func _check_actions() -> void:
	var fx := _fx_stage()
	await process_frame
	# F01: a ball at the commit (tick 4), striking at the hitbox's far edge (160 px) along the aim.
	for aim in [Vector2.RIGHT, Vector2(-1, 1).normalized()]:
		fx.reset()
		_run(fx, "fire_strike_1", 0, 3, Vector2(300, 200), aim)
		_expect(fx.flame.balls.is_empty(), "no fireball before the commit")
		_run(fx, "fire_strike_1", 4, 4, Vector2(300, 200), aim)
		_expect(fx.flame.balls.size() == 1 and _keys(fx, "combo:1:").size() == 1, "F01 fires on its first active tick")
		_run(fx, "fire_strike_1", 5, 17, Vector2(300, 200), aim)
		_idle(fx, 40)
		var hit := _px(fx.flame.last_bloom)
		_expect(fx.flame.balls.is_empty() and hit.distance_to(Vector2(300, 200) + aim * 160.0) < 15.0, "F01 strikes 160 px along %s (%s)" % [aim, hit])
	# Hitstop: the action's tick holds while the game's runs; one instance, and its clock holds.
	fx.reset()
	_run(fx, "fire_strike_1", 0, 2)
	for i in 3:
		_tick += 1.0
		fx.update(PackedFloat32Array(), NAMES, _player("fire_strike_1", 2), _tick)
	_expect(_keys(fx, "combo:").size() == 1 and fx.flame.balls.is_empty(), "hitstop holds the combo clock")
	_run(fx, "fire_strike_1", 3, 4)
	_expect(_keys(fx, "combo:").size() == 1 and fx.flame.balls.size() == 1, "after hitstop the same instance fires")
	# Pause: the same tick again and again spawns, moves and ages nothing.
	var before: Array = fx.flame.flames.map(func(f: Dictionary) -> Array: return [f.p, f.age])
	for i in 30:
		fx.update(PackedFloat32Array(), NAMES, _player("fire_strike_1", 4), _tick)
	var after: Array = fx.flame.flames.map(func(f: Dictionary) -> Array: return [f.p, f.age])
	_expect(not before.is_empty() and before == after, "pause holds the move")
	# F02: the crest rolls out around the caster, in front along the aim.
	fx.reset()
	_run(fx, "fire_strike_2", 0, 10, Vector2(-200, 50), Vector2.DOWN)
	var crest := Vector2.ZERO
	var n := 0
	for f in fx.flame.flames:
		if f.has("crest"):
			crest += _px(f.p)
			n += 1
	crest /= maxi(n, 1)
	_expect(n > 5 and crest.distance_to(Vector2(-200, 50)) < 160.0 and (crest - Vector2(-200, 50)).dot(Vector2.DOWN) > 0.0, "F02 crest around the caster (%d, %s)" % [n, crest])
	# F03: the fused ball follows the fire_wave and blooms where the wave ends.
	fx.reset()
	var wave := func(t: int) -> PackedFloat32Array:
		var age := t - 6 if t < 1000 else t - 1000 + 14
		if t < 6 or age >= 36:
			return PackedFloat32Array()
		var r := PackedFloat32Array()
		r.resize(14)
		r[0] = 3
		r[1] = 1
		r[2] = 7
		r[4] = 300.0 + 130.0 + 8.0 * age
		r[5] = 200.0
		r[9] = 36 - age
		r[10] = age
		return r
	_run(fx, "fire_strike_3", 0, 19, Vector2(300, 200), Vector2.RIGHT, wave)
	_idle(fx, 40, wave)
	var end := _px(fx.flame.last_bloom)
	_expect(end.distance_to(Vector2(300 + 130 + 8 * 35, 200)) < 40.0, "F03 blooms where the wave ends (%s)" % end)
	# Heavy: gathers from tick 0, streams along the aim from 8, ends with Active (16).
	fx.reset()
	_run(fx, "fire_strike_heavy", 0, 7, Vector2(0, 0), Vector2.UP)
	_expect(fx.effects.has("breath") and fx.effects.breath.node._state == fx.effects.breath.node.GATHER, "the heavy gathers")
	_run(fx, "fire_strike_heavy", 8, 14, Vector2(0, 0), Vector2.UP)
	var ahead := 0
	for f in fx.flame.flames:
		ahead += 1 if f.p.z < -0.5 else 0
	_expect(fx.effects.breath.node._state == fx.effects.breath.node.LIVE and ahead > 50, "the torrent streams along the aim (%d)" % ahead)
	for i in 20: # held: the core pins t
		_tick += 1.0
		fx.update(PackedFloat32Array(), NAMES, _player("fire_strike_heavy", 15, Vector2.ZERO, Vector2.UP), _tick)
	_expect(fx.effects.has("breath"), "a held channel keeps streaming")
	_run(fx, "fire_strike_heavy", 16, 16, Vector2(0, 0), Vector2.UP)
	_expect(not fx.effects.has("breath"), "the torrent ends with Active")
	# Dodge: jets opposite the travel from tick 0, cut at the lunge's end (8).
	fx.reset()
	for t in 8:
		_tick += 1.0
		fx.update(PackedFloat32Array(), NAMES, _player("dodge", t, Vector2(10 * t + 10, 0), Vector2.RIGHT, Vector2(10 * t, 0)), _tick)
	var back := 0.0
	for f in fx.flame.flames:
		back += f.v.x
	_expect(fx.effects.has("jet") and fx.flame.flames.size() > 30 and back < 0.0, "the dodge jets opposite the travel")
	_run(fx, "dodge", 8, 8)
	_expect(not fx.effects.has("jet"), "the jets cut out with the lunge")
	fx.reset()
	_expect(fx.effects.is_empty() and not fx.flame.live(), "reset clears the fire")
	fx.get_parent().free()
