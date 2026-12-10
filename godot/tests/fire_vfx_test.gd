extends SceneTree
## Fire VFX (lab Fire 14/15 flame, Fire 16, Fire 17) headless checks:
## 1. Core: the shared flame system steps only on game time and keeps every cast in its own frame.

const DIR := "res://vfx/fire/"
const FLAME := preload("res://vfx/fire/flame.gd")
var ok := true


func _initialize() -> void:
	await _check_core()
	await _check_actions()
	await _check_fields()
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
	_expect(flame.flame_cam.cull_mask & load("res://vfx/water/storm/storm.gd").CLOUD_LAYER == 0 and cam.cull_mask & flame.FLAME_LAYER == 0,
		"fire's render layer is its own (not the Water storm's clouds)")
	flame.step(0.0)
	_expect(flame.sv.render_target_update_mode == SubViewport.UPDATE_DISABLED and not flame.layer.visible, "no fire, no flame buffer render")
	flame.puff(Vector3.ZERO, Vector3.ZERO, 1.0, 0.3, 0.5, 1.0, 0.5, 1.0, 1.0, 0.0)
	flame.step(1.0 / 60.0)
	_expect(flame.sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS and flame.layer.visible, "fire renders its buffer")
	flame.clear()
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
	# A full pool of decorative flame (a held Dragon's Breath) never starves a live hazard: the
	# Rampart's curtain still burns, and its patch's mark still licks flame.
	flame.clear()
	for i in flame.MAX_FLAME + 50:
		flame.puff(Vector3.ZERO, Vector3.UP, 1.0, 0.3, 0.5, 1.0, 5.0, 1.0, 1.0, 0.0)
	var abilities: RefCounted = load(DIR + "abilities.gd").new(flame)
	var wall: Dictionary = abilities.wall(_frame(Vector3(4, 0, 0), 0.0), 4.0, 0.5, 6.0)
	var full: int = flame.flames.size()
	abilities.wall_tick(wall, 1.0 / 60.0)
	_expect(flame.flames.size() > full and flame.dropped_hazard == 0,
		"a saturated pool still feeds the Rampart (%d -> %d, %d refused)" % [full, flame.flames.size(), flame.dropped_hazard])
	_expect(flame.dropped >= 50, "decorative puffs still stop at the cap (%d refused)" % flame.dropped)
	flame.clear()
	stage.free()


# ---- 2. The player's moves: combo, heavy, dodge on the action's own ticks.

const FX := preload("res://vfx/fire/fire_fx.gd")
const NAMES := {7: "fire_wave", 1: "heat_patch", 2: "ember_patch", 3: "flame_rampart", 4: "inferno_front"}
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


var _ser := 0 # the core's action-instance serial (contract v9)


func _player(action: String, t: int, pos := Vector2(300, 200), aim := Vector2.RIGHT, prev := Vector2.ZERO, manips := [], spawned := {}) -> Dictionary:
	return {"action": action, "t": t, "phase": _phase(action, t), "pos": pos, "prev": pos if prev == Vector2.ZERO else prev, "aim": aim, "aim_point": pos + aim * 200.0,
		"serial": _ser if action != "idle" else -1, "manips": manips, "spawned": spawned, "ended": {}}


## Runs one action from t0 to t1 (one game tick each), then idle frames; records come from rec(t).
## A run from tick 0 is a new action instance.
func _run(fx: Node3D, action: String, t0: int, t1: int, pos := Vector2(300, 200), aim := Vector2.RIGHT, rec := Callable()) -> void:
	if t0 == 0:
		_ser += 1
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
	for i in 3: # same instance
		_tick += 1.0
		fx.update(PackedFloat32Array(), NAMES, _player("fire_strike_1", 2), _tick)
	_expect(_keys(fx, "combo:").size() == 1 and fx.flame.balls.is_empty(), "hitstop holds the combo clock")
	_run(fx, "fire_strike_1", 3, 4)
	_expect(_keys(fx, "combo:").size() == 1 and fx.flame.balls.size() == 1, "after hitstop the same instance fires")
	# A catch-up frame (several ticks) simulates each tick but draws once.
	var draws: int = fx.flame.draws
	_tick += 5.0
	fx.update(PackedFloat32Array(), NAMES, _player("fire_strike_1", 9), _tick)
	_expect(fx.flame.draws == draws + 1, "a catch-up frame draws once (%d)" % (fx.flame.draws - draws))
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
	# F03: the fused ball follows the fire_wave its strike spawned (contract v9) and blooms
	# where the wave ends; another wave in an earlier slot (a carried one) is not it.
	fx.reset()
	var wave := func(t: int) -> PackedFloat32Array:
		var age := t - 6 if t < 1000 else t - 1000 + 14
		if t < 6 or age >= 36:
			return PackedFloat32Array()
		var r := _rec(2, 7, Vector2(300.0 + 8.0 * age, 600.0), age, 0.0, Vector2.ZERO, 0.0, 36) # the decoy
		r.append_array(_rec(3, 7, Vector2(300.0 + 130.0 + 8.0 * age, 200.0), age, 0.0, Vector2.ZERO, 0.0, 36))
		return r
	_ser += 1
	for t in 20:
		_tick += 1.0
		var born := {Vector2i(3, 1): {"action": _ser, "parent": Vector2i(-1, -1), "mine": true}} if t == 6 else {}
		fx.update(wave.call(t), NAMES, _player("fire_strike_3", t, Vector2(300, 200), Vector2.RIGHT, Vector2.ZERO, [], born), _tick)
	_idle(fx, 40, wave)
	var end := _px(fx.flame.last_bloom)
	_expect(end.distance_to(Vector2(300 + 130 + 8 * 35, 200)) < 40.0, "F03 blooms where the wave ends (%s)" % end)
	# Heavy: gathers from tick 0, streams along the aim from its windup, held on its channel tick
	# while the core keeps it active, ends when the core moves it to recovery (timing from the pack).
	var timing := preload("res://vfx/action_timing.gd")
	var hw: int = timing.windup("fire_strike_heavy")
	var he: int = timing.active_end("fire_strike_heavy")
	fx.reset()
	_run(fx, "fire_strike_heavy", 0, hw - 1, Vector2(0, 0), Vector2.UP)
	_expect(fx.effects.has("breath") and fx.effects.breath.node._state == fx.effects.breath.node.GATHER, "the heavy gathers")
	_run(fx, "fire_strike_heavy", hw, he - 2, Vector2(0, 0), Vector2.UP)
	var ahead := 0
	for f in fx.flame.flames:
		ahead += 1 if f.p.z < -0.5 else 0
	_expect(fx.effects.breath.node._state == fx.effects.breath.node.LIVE and ahead > 50, "the torrent streams along the aim (%d)" % ahead)
	for i in 120: # held: the core pins t on the channel tick, still active
		_tick += 1.0
		fx.update(PackedFloat32Array(), NAMES, _player("fire_strike_heavy", he - 1, Vector2.ZERO, Vector2.UP), _tick)
	_expect(fx.effects.has("breath") and fx.effects.breath.node._state == fx.effects.breath.node.LIVE, "a held channel keeps streaming (2 s past the old cut-off)")
	_run(fx, "fire_strike_heavy", he, he, Vector2(0, 0), Vector2.UP)
	_expect(not fx.effects.has("breath"), "the torrent ends with Active")
	# Dodge: jets opposite the travel from tick 0, cut at the lunge's end (8).
	fx.reset()
	_ser += 1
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


# ---- 3. Fields: burning marks, Rampart, Vent, Solar Inferno.

## One field record: index i (generation 1), def, position, travel this tick, extent, age, angle.
func _rec(i: int, def: int, pos: Vector2, age: int, angle := 0.0, travel := Vector2.ZERO, extent := 0.0, life := 420) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(14)
	r[0] = i
	r[1] = 1
	r[2] = def
	r[4] = pos.x
	r[5] = pos.y
	r[6] = pos.x - travel.x
	r[7] = pos.y - travel.y
	r[8] = extent
	r[9] = life - age
	r[10] = age
	r[12] = angle
	return r


func _frame_of(fx: Node3D, fields: PackedFloat32Array, player := {}) -> void:
	_tick += 1.0
	fx.update(fields, NAMES, _player("idle", 0) if player.is_empty() else player, _tick)


func _near(fx: Node3D, at: Vector2, r: float) -> int:
	var n := 0
	for f in fx.flame.flames:
		n += 1 if _px(f.p).distance_to(at) < r else 0
	return n


func _check_fields() -> void:
	var fx := _fx_stage()
	await process_frame
	# A heat patch's mark follows its field, lasts while it lives, burns down when it goes.
	for t in 60:
		_frame_of(fx, _rec(5, 1, Vector2(200 + t, 100), t))
	var m: Dictionary = fx.effects[Vector2i(5, 1)].mark
	_expect(fx.flame.marks.size() == 1 and _px(m.p).distance_to(Vector2(259, 100)) < 2.0 and _near(fx, Vector2(259, 100), 60.0) > 5, "the mark burns on its moving patch")
	for t in 42:
		_frame_of(fx, PackedFloat32Array())
	_expect(fx.flame.marks.is_empty(), "an ended patch burns down")
	# Ember patches (the Inferno's wake) burn too.
	fx.reset()
	_frame_of(fx, _rec(1, 2, Vector2(0, 0), 0) + _rec(2, 2, Vector2(170, 0), 0))
	_expect(fx.flame.marks.size() == 2, "ember patches get marks")
	# Rampart: an open curve fitted to the 280 px line, bulging away from the caster.
	fx.reset()
	var line := func(t: int) -> PackedFloat32Array:
		return _rec(3, 3, Vector2(400, 300), t, PI / 2, Vector2.ZERO, 140.0) + _rec(4, 3, Vector2(-400, 300), t, PI / 2, Vector2.ZERO, 140.0)
	for t in 30:
		_frame_of(fx, line.call(t))
	var w: Dictionary = fx.effects[Vector2i(3, 1)].fx
	var ends := [_px(fx.abilities.wall_point(w, -1.0)), _px(fx.abilities.wall_point(w, 1.0))]
	var mid := _px(fx.abilities.wall_point(w, 0.0))
	_expect(ends[0].distance_to(Vector2(400, 160)) < 22.0 and ends[1].distance_to(Vector2(400, 440)) < 22.0, "the curtain spans the field's line (%s)" % [ends])
	_expect(mid.x > 410.0 and absf(mid.y - 300.0) < 1.0, "the curtain bulges away from the caster (%s)" % mid)
	_expect(_keys(fx, "(").size() == 2 and _near(fx, Vector2(400, 300), 160.0) > 100, "two ramparts, two burning walls")
	for t in 90:
		_frame_of(fx, PackedFloat32Array())
	_expect(fx.effects.is_empty() and _near(fx, Vector2(400, 300), 200.0) == 0 and fx.flame.marks.is_empty(), "the curtain dies down with its field")
	# Vent: the patch the core's manipulate event names flashes over where it was.
	var vent := func(source: Vector2i, at: Vector2) -> Array:
		return [{"serial": _ser, "verb": 0, "source": source, "pos": at}]
	fx.reset()
	_ser += 1
	for t in 5:
		_frame_of(fx, _rec(6, 1, Vector2(500, 200), 30 + t), _player("fire_vent", t, Vector2(400, 200)))
	_frame_of(fx, PackedFloat32Array(), _player("fire_vent", 5, Vector2(400, 200), Vector2.RIGHT, Vector2.ZERO, vent.call(Vector2i(6, 1), Vector2(500, 200))))
	# Select S2: the core picks the source near the aim point, far from the player.
	fx.reset()
	_ser += 1
	var far := {"action": "fire_vent", "t": 0, "phase": 1, "pos": Vector2(0, 200), "prev": Vector2(0, 200), "aim": Vector2.RIGHT, "aim_point": Vector2(450, 200),
		"serial": _ser, "manips": [], "spawned": {}, "ended": {}}
	for t in 5:
		far.t = t
		_frame_of(fx, _rec(6, 1, Vector2(500, 200), 30 + t), far)
	far.t = 5
	far.manips = vent.call(Vector2i(6, 1), Vector2(500, 200))
	_frame_of(fx, PackedFloat32Array(), far)
	var vs := _keys(fx, "vent:")
	_expect(vs.size() == 1 and _px(fx.effects[vs[0]].fx.frame.origin).distance_to(Vector2(500, 200)) < 1.0, "S2: the vent plays at the source near the aim point")
	# The source the core names, not a nearer patch that ran out on the same tick.
	fx.reset()
	_ser += 1
	for t in 5:
		_frame_of(fx, _rec(5, 1, Vector2(420, 200), 30 + t) + _rec(6, 1, Vector2(500, 200), 30 + t), _player("fire_vent", t, Vector2(400, 200)))
	_frame_of(fx, PackedFloat32Array(), _player("fire_vent", 5, Vector2(400, 200), Vector2.RIGHT, Vector2.ZERO, vent.call(Vector2i(6, 1), Vector2(500, 200))))
	var vents := _keys(fx, "vent:")
	_expect(vents.size() == 1 and _px(fx.effects[vents[0]].fx.frame.origin).distance_to(Vector2(500, 200)) < 1.0 and fx.effects[vents[0]].fx.size == 1.0,
		"the vent plays at the source the core ended")
	for t in 20:
		_frame_of(fx, PackedFloat32Array(), _player("fire_vent", 6 + t, Vector2(400, 200)))
	_expect(_near(fx, Vector2(500, 200), 40.0) > 30, "the vented patch flashes over")
	fx.reset()
	_ser += 1
	for t in 20:
		var lone: Array = vent.call(Vector2i(-1, -1), Vector2(600, 200)) if t == 5 else []
		_frame_of(fx, PackedFloat32Array(), _player("fire_vent", t, Vector2(400, 200), Vector2.RIGHT, Vector2.ZERO, lone))
	vents = _keys(fx, "vent:")
	_expect(vents.size() <= 1, "one flashover per vent")
	_expect(_near(fx, Vector2(600, 200), 40.0) > 5 and _near(fx, Vector2(400, 200), 40.0) == 0, "no source: a small flashover where the core's gust is")
	# Solar Inferno: the front advances with its field and spans its 520 px line.
	fx.reset()
	for t in 30:
		_frame_of(fx, _rec(8, 4, Vector2(100 + 6 * t, 0), t, PI / 2, Vector2(6, 0), 260.0, 150))
	var cx := 0.0
	var wide := 0.0
	for f in fx.flame.flames:
		cx += _px(f.p).x
		wide = maxf(wide, absf(_px(f.p).y))
	cx /= maxf(fx.flame.flames.size(), 1)
	_expect(absf(cx - (100 + 6 * 29)) < 80.0 and wide > 200.0, "the front rides its field across the line (%.0f, %.0f)" % [cx, wide])
	for t in 120:
		_frame_of(fx, PackedFloat32Array())
	_expect(not fx.flame.live() and fx.effects.is_empty(), "the front burns out after its field")
	fx.get_parent().free()


## The core's phase at action tick t (1 windup, 2 active, 3 recovery), from the pack; a held channel
## stays on its last active tick, so a test holding one passes that tick.
func _phase(action: String, t: int) -> int:
	if action == "":
		return 0
	var timing := preload("res://vfx/action_timing.gd")
	if t < timing.windup(action):
		return 1
	return 2 if t < timing.active_end(action) else 3
