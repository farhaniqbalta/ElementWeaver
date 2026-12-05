extends SceneTree
## Fire VFX (lab Fire 14/15 flame, Fire 16, Fire 17) headless checks:
## 1. Core: the shared flame system steps only on game time and keeps every cast in its own frame.

const DIR := "res://vfx/fire/"
const FLAME := preload("res://vfx/fire/flame.gd")
var ok := true


func _initialize() -> void:
	await _check_core()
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
