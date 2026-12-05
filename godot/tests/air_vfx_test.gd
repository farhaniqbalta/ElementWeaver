extends SceneTree
## Air VFX (lab Air 05, 06, 07, 08) headless checks:
## 1. Port: every copied effect builds and runs through its whole life without errors.

const DIR := "res://vfx/air/"
var ok := true


func _initialize() -> void:
	await _check_port()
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
