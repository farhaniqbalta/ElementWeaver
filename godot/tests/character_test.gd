extends SceneTree
## M6.4d: the character view builds the wanderer (Hero 02) and poses it from HeroPose.

const HeroPose := preload("res://character/hero_pose.gd")

var ok := true


func _initialize() -> void:
	await _view_checks()
	_done()


func _view_checks() -> void:
	var View = load("res://character/character_view.gd")
	_expect(View != null, "character_view.gd exists")
	if View == null:
		return
	var view = View.new()
	root.add_child(view)
	await process_frame
	_expect(view.available and view.hero != null, "the view builds the hero")
	# Camera alignment: the model's foot lands where the 2D world draws the same ground point.
	var visible := Vector2(1280, 720)
	for zoom in [1.0, 1.2]:
		var xf := Transform2D(Vector2(zoom, 0.0), Vector2(0.0, zoom * 0.5), Vector2(300, 90)) # the isometric 2:1 view
		view.sync_camera(xf, visible, Vector2i(2560, 1440))
		var worst := 0.0
		for p in [Vector2(0, 0), Vector2(100, 40), Vector2(-250, 120), Vector2(900, -300), Vector2(3600, 2400)]:
			view.place(p, 0.7)
			var px: Vector2 = view.foot_screen(p) # in the logical (visible) space
			worst = maxf(worst, px.distance_to(xf * p))
		_expect(worst < 0.5, "zoom %.1f: foot within 0.5 px of the 2D point (worst %.3f)" % [zoom, worst])
	view.place(Vector2(100, 100), 0.0)
	_expect(is_equal_approx(view.hero.transform.basis.get_scale().y, View.HERO_SCALE), "the hero is drawn at HERO_SCALE")
	var fire := Color(1.0, 0.45, 0.15)
	var s := {"action": "fire_strike_1", "phase": 2, "t": 12, "ct": 0, "timing": {"windup": 10, "active": 8, "recovery": 12},
		"speed": 0.0, "accel": 0.0, "time": 0.0, "swap_age": INF, "hit_age": INF}
	view.show_hero(HeroPose.pose(s), fire, 0.5)
	_expect(view.current_move == "strike", "show_hero plays the strike (%s)" % view.current_move)
	var robe: Vector3 = view.hero.robe_mat.get_shader_parameter("element")
	_expect(robe.is_equal_approx(Vector3(fire.r, fire.g, fire.b)), "the robe glows in the element colour")
	s.action = ""
	view.show_hero(HeroPose.pose(s), fire, 0.6)
	_expect(view.current_move == "", "idle has no move")
	# The scarf's wave runs on its own phase: a speed change late in a long session never jumps it.
	var q: Dictionary = HeroPose.pose(s)
	q.move = 0.0
	view.show_hero(q, fire, 1000.0)
	var ph0: float = view.hero.scarf_phase
	q.move = 1.0
	view.show_hero(q, fire, 1000.0 + 1.0 / 60.0)
	_expect(absf(view.hero.scarf_phase - ph0) < 0.2, "the scarf phase steps smoothly (%f)" % (view.hero.scarf_phase - ph0))
	# A new move's first frame eases in over a few ticks instead of snapping (combo cancels, dodges).
	q.lean = 0.0
	view.show_hero(q, fire, 1001.0)
	view.show_hero(q, fire, 1002.0)
	q.lean = 20.0
	view.show_hero(q, fire, 1002.0 + 1.0 / 60.0)
	var lean: float = rad_to_deg(view.hero.body.rotation.x)
	_expect(lean > 1.0 and lean < 19.0, "the lean eases toward a new pose (%f)" % lean)
	for f in 30:
		view.show_hero(q, fire, 1003.0 + f / 60.0)
	_expect(absf(rad_to_deg(view.hero.body.rotation.x) - 20.0) < 0.5, "and reaches it")
	# Without the hero (--no-character with enemies on) nothing is built and posing is a no-op.
	var bare = View.new()
	bare.hero_enabled = false
	root.add_child(bare)
	await process_frame
	_expect(not bare.available and bare.hero == null, "a disabled hero builds nothing")
	bare.show_hero(HeroPose.pose(s), fire, 0.1)
	bare.place(Vector2.ZERO, 0.0)


func _expect(cond: bool, what: String) -> void:
	if not cond:
		ok = false
		print("FAIL: ", what)


func _done() -> void:
	print("CHARACTER %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)
