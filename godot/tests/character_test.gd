extends SceneTree
## M6.4a: the ported rig and the four element clip kits load and build one library.

const RIG := "res://character/rig/Superhero_Male_FullBody.gltf"
## Clips the lab approved (Anim 03-07), one per move plus loop/transition variants.
const CORE := [
	"f01_flame_fist", "f02_flame_sweep", "f03_twin_inferno", "f04_flame_rampart", "f05_vent",
	"f06_solar_inferno", "fh01_in", "fh01_loop", "fh01_out", "fd01_forward", "fd01_back",
	"w01_rising_current", "w02_ebbing_current", "w03_breaking_tide", "w04_rising_spring", "w05_draw",
	"w06_torrential_dominion", "wh01_in", "wh01_out",
	"e01_stone_fist", "e02_mountain_sweep", "e03_tectonic_overturn", "e04_stone_bastion", "e05_fault",
	"e06_cataclysm", "eh01_monument_drive", "ed01_forward",
	"a01_wind_sweep", "a02_air_dome", "a03_spiral_gale", "a04_wandering_cyclone", "a05_carry",
	"a06_tempest", "ah01_in", "ah01_out", "guard", "run",
]

var ok := true


func _initialize() -> void:
	var Lib = load("res://character/clip_library.gd")
	_expect(Lib != null, "clip_library.gd exists")
	if Lib == null:
		_done()
		return
	var rig: Node = (load(RIG) as PackedScene).instantiate()
	root.add_child(rig)
	var sk := _skeleton(rig)
	_expect(sk != null, "the rig has a skeleton")
	var lib: AnimationLibrary = Lib.build(sk, str(rig.get_path_to(sk)))
	for n in CORE:
		_expect(lib.has_animation(n), "clip %s is in the library" % n)
	for n in lib.get_animation_list():
		if n == "guard" or n == "run":
			_expect(lib.get_animation(n).loop_mode == Animation.LOOP_LINEAR, "%s loops" % n)
		_expect(Lib.length_ticks(n) > 0, "%s has a length" % n)
		var want: float = Lib.length_ticks(n) / 60.0
		_expect(absf(lib.get_animation(n).length - want) < 1e-3, "%s length %.4f is %d ticks" % [n, lib.get_animation(n).length, Lib.length_ticks(n)])
	var Logic = load("res://character/anim_logic.gd")
	for action in Logic.CHANNELS:
		var c: Array = Logic.CHANNELS[action]
		_expect(Lib.length_ticks(c[0]) == c[3] and Lib.length_ticks(c[1]) == c[4], "%s channel lengths match the clips" % action)
	for action in Logic.SINGLE:
		_expect(lib.has_animation(Logic.SINGLE[action]), "%s -> %s exists" % [action, Logic.SINGLE[action]])
	for p in Logic.DODGES.values():
		for d in ["forward", "back", "left", "right"]:
			_expect(lib.has_animation("%s_%s" % [p, d]), "%s_%s exists" % [p, d])
	for after in Logic.AFTER_END.values():
		_expect(lib.has_animation(after[1]), "%s exists" % after[1])
	_expect(Lib.names().size() == lib.get_animation_list().size(), "names() lists the whole library")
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
	_expect(view.available, "the view loads the rig")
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
	_expect(is_equal_approx(view._rig.transform.basis.get_scale().y, View.MODEL_SCALE), "the rig is drawn at MODEL_SCALE")
	view.show_pose("f01_flame_fist", 0.2)
	_expect(view.current_clip == "f01_flame_fist", "show_pose selects the clip")
	view.show_pose("no_such_clip", 0.5)
	_expect(view.current_clip == "guard", "a missing clip falls back to guard, never a frozen or T pose (got %s)" % view.current_clip)
	# A missing rig falls back quietly (the disc stays).
	var bad = View.new()
	bad.rig_path = "res://character/rig/missing.gltf"
	root.add_child(bad)
	await process_frame
	_expect(not bad.available, "a missing rig is unavailable, not an error")
	bad.show_pose("f01_flame_fist", 0.1)
	bad.place(Vector2.ZERO, 0.0)


func _skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _skeleton(c)
		if s != null:
			return s
	return null


func _expect(cond: bool, what: String) -> void:
	if not cond:
		ok = false
		print("FAIL: ", what)


func _done() -> void:
	print("CHARACTER %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)
