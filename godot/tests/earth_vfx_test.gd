extends SceneTree
## The Earth VFX trial layer (M6.5), headless, dev build, run with --fixed-fps 60.

const LAYER := "res://vfx/earth/earth_layer.gd"

var ok := true
var finished := 0 # checks that ran to the end: a script error aborts one silently
var sim


func _initialize() -> void:
	sim = ClassDB.instantiate("Sim")
	var checks: Array[Callable] = [_check_alignment]
	for check in checks:
		await check.call()
	_expect(finished == checks.size(), "every check ran to the end")
	print("EARTH VFX %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


## A layer in an empty 2D world, plus that world.
func _make_layer() -> Array:
	var world := Node2D.new()
	root.add_child(world)
	var layer = load(LAYER).new()
	layer.setup(sim)
	world.add_child(layer)
	return [layer, world]


func _nothing(layer, delta := 0.0) -> void:
	layer.update_frame(delta, PackedInt32Array(), PackedInt32Array(), PackedFloat32Array(), PackedFloat32Array())


func _check_alignment() -> void:
	var made := _make_layer()
	var layer = made[0]
	var world: Node2D = made[1]
	var camera := Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 2400
	camera.limit_bottom = 1600
	world.add_child(camera)
	await process_frame # the tree is not live yet during _initialize
	camera.make_current()
	var views := {} # distinct canvas transforms actually tested
	for size in [Vector2i(1366, 1024), Vector2i(1194, 834)]:
		root.size = size
		# An open spot with a shake offset, then a corner where the limits clamp the camera.
		for view in [[Vector2(1200, 800), Vector2(9, -6)], [Vector2.ZERO, Vector2.ZERO]]:
			camera.position = view[0]
			camera.offset = view[1]
			await process_frame
			camera.force_update_scroll()
			_nothing(layer)
			await process_frame
			var seen := world.get_viewport()
			views[seen.get_canvas_transform().origin] = true
			var centre: Vector2 = seen.get_canvas_transform().affine_inverse() * seen.get_visible_rect().get_center()
			for p in [centre, centre + Vector2(400, -300), centre + Vector2(-500, 350)]:
				var shown: Vector2 = layer.canvas_point(layer.to_world(p))
				_expect(shown.distance_to(p) <= 1.5, "ground lines up at %s %s: shown %s" % [size, p, shown])
				_expect(layer.canvas_point(layer.to_world(p) + Vector3.UP).y < shown.y - 20.0, "height shows upward")
	_expect(views.size() >= 3, "the camera really moved between cases (%s)" % [views.keys()])
	for aim in [Vector2.UP, Vector2.RIGHT, Vector2(-1, 1).normalized()]:
		var forward: Vector3 = Basis(Vector3.UP, layer.yaw_for(aim)) * Vector3.FORWARD
		_expect(forward.is_equal_approx(Vector3(aim.x, 0, aim.y)), "aim %s gives forward %s" % [aim, forward])
	world.free()
	finished += 1


func _expect(cond: bool, what: String) -> void:
	if not cond:
		ok = false
		print("  FAIL: %s" % what)
