extends SceneTree
## Water 08 (lab effect, presentation only), headless:
## 1. The copied effect loads and samples every tick of each chain ending.
## 2. The chain driver follows the strikes that actually run: full chain, early stops,
##    a dodge cancel, hitstop and repeated combos.
## 3. The overlay's 3D camera lines a game point up with its 2D screen position.

const FX_PATH := "res://vfx/water/water_fx.gd"
const CHAIN_PATH := "res://vfx/water/water_chain.gd"
const VIEW_PATH := "res://vfx/water/water_view.gd"


func _initialize() -> void:
	call_deferred("_run") # the root is in the tree (nodes get _ready) only after _initialize


func _run() -> void:
	var ok := _check_effect()
	ok = _check_abilities() and ok
	ok = _check_chain() and ok
	ok = _check_view() and ok
	ok = _check_fields() and ok
	print("WATER VFX OK" if ok else "WATER VFX FAIL")
	quit(0 if ok else 1)


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("WATER VFX FAIL: ", what)
	return cond


func _check_effect() -> bool:
	if not ResourceLoader.exists(FX_PATH):
		return _expect(false, "effect script missing")
	var fx_script: GDScript = load(FX_PATH)
	var ok := true
	var finishes := []
	for last in [1, 2, 3]:
		var fx: Node3D = fx_script.new()
		fx.last = last
		root.add_child(fx)
		var t: float = fx.start()
		while t <= fx.finish():
			fx.sample(t)
			t += 0.5
		finishes.append(fx.finish())
		fx.free()
	ok = _expect(finishes == [30.0, 46.0, 118.0], "finish() per ending %s" % [finishes]) and ok
	return ok


## W04 spring, W05 Draw blob (and its empty pulse), W06 storm: each loads and samples its
## whole range without error.
func _check_abilities() -> bool:
	var ok := true
	for item in [["res://vfx/water/spring/spring.gd", false, 426.0, 1.0], ["res://vfx/water/draw/blob.gd", false, 420.0, 1.0],
			["res://vfx/water/draw/blob.gd", true, 60.0, 1.0], ["res://vfx/water/storm/storm.gd", false, 1180.0, 7.0]]:
		if not ResourceLoader.exists(item[0]):
			ok = _expect(false, "missing %s" % item[0]) and ok
			continue
		var fx: Node3D = load(item[0]).new()
		if item[1]:
			fx.empty = true
		root.add_child(fx)
		var t := 0.0
		while t <= item[2]:
			fx.sample(t)
			t += item[3]
		fx.free()
	return ok


## Feeds `frames` of (action, t) to the driver at 60 frames per second of game ticks,
## starting at game tick `tick0`. Returns the states.
func _feed(chain, frames: Array, tick0: int) -> Array:
	var out := []
	for i in frames.size():
		var f: Array = frames[i]
		out.append(chain.step(f[0], f[1], float(tick0 + i), Vector2.RIGHT))
	return out


func _strike(n: int, from: int, to: int) -> Array:
	var out := []
	for t in range(from, to + 1):
		out.append(["water_strike_%d" % n, t])
	return out


func _idle(n: int) -> Array:
	var out := []
	for i in n:
		out.append(["", 0])
	return out


func _check_chain() -> bool:
	if not ResourceLoader.exists(CHAIN_PATH):
		return _expect(false, "chain driver missing")
	var Chain: GDScript = load(CHAIN_PATH)
	var ok := true
	# Full chain: each strike pressed at the previous one's t 12.
	var c = Chain.new()
	var states := _feed(c, _strike(1, 0, 12) + _strike(2, 0, 12) + _strike(3, 0, 25) + _idle(120), 0)
	var prev := -1.0
	var monotone := true
	for s in states:
		if s.active and s.clock < prev - 2.0:
			monotone = false
		prev = s.clock if s.active else prev
	ok = _expect(monotone, "full chain: clock never runs back") and ok
	ok = _expect(states[13].clock >= 14.0 and states[13].clock < 15.0, "strike 2 starts at chain 14 (%s)" % states[13].clock) and ok
	ok = _expect(states[26].clock >= 28.0 and states[26].clock < 29.0, "strike 3 starts at chain 28 (%s)" % states[26].clock) and ok
	ok = _expect(states[30].last == 3, "full chain keeps last 3") and ok
	ok = _expect(states[0].started and not states[13].started, "one start per combo") and ok
	ok = _expect(not states[-1].active, "full chain ends") and ok
	# Stop after strike 1: dissolves through finish(1) = 30.
	c = Chain.new()
	states = _feed(c, _strike(1, 0, 17) + _idle(40), 0)
	ok = _expect(states[20].last == 1 and states[20].active, "stop after 1: last 1, still dissolving") and ok
	ok = _expect(not states[-1].active, "stop after 1: ends") and ok
	var top := 0.0
	for s in states:
		if s.active:
			top = maxf(top, s.clock)
	ok = _expect(top >= 29.0 and top <= 30.5, "stop after 1 runs to 30 (%s)" % top) and ok
	# Strike 2 cancelled into a dodge: last 2, through 46.
	c = Chain.new()
	states = _feed(c, _strike(1, 0, 12) + _strike(2, 0, 10) + [["dodge", 0], ["dodge", 1]] + _idle(60), 0)
	ok = _expect(states[30].last == 2, "dodge after 2: last 2") and ok
	ok = _expect(not states[-1].active, "dodge after 2: ends") and ok
	# Hitstop: the same action tick for 5 frames holds the clock (within one tick).
	c = Chain.new()
	states = _feed(c, _strike(1, 0, 5) + [["water_strike_1", 5], ["water_strike_1", 5], ["water_strike_1", 5], ["water_strike_1", 5]], 0)
	ok = _expect(states[-1].clock - states[5].clock <= 1.0, "hitstop holds the clock (%s -> %s)" % [states[5].clock, states[-1].clock]) and ok
	# Repeated combos: one start each.
	c = Chain.new()
	var frames := []
	for k in 20:
		frames += _strike(1, 0, 12) + _strike(2, 0, 12) + _strike(3, 0, 25) + _idle(5)
	states = _feed(c, frames, 0)
	var starts := 0
	for s in states:
		starts += 1 if s.started else 0
	ok = _expect(starts == 20, "20 combos, 20 starts (%d)" % starts) and ok
	return ok


func _check_view() -> bool:
	if not ResourceLoader.exists(VIEW_PATH):
		return _expect(false, "view missing")
	var ok := true
	var view = load(VIEW_PATH).new()
	root.add_child(view)
	var cam := Camera2D.new()
	cam.position = Vector2(1200, 800)
	cam.zoom = Vector2(0.85, 0.85)
	root.add_child(cam)
	# What the game draws with: world -> screen, here a camera at (1200, 800), zoom 0.85,
	# shaken by (7, -4) px: the overlay must follow the canvas transform itself, which
	# already includes shake, limits and smoothing. Pixel size of another aspect (2388 x
	# 1668, the iPad) must not stretch it.
	var size := Vector2(1000, 750)
	var xform := Transform2D(0.0, Vector2(0.85, 0.85), 0.0, size / 2.0 + Vector2(7, -4) - Vector2(1200, 800) * 0.85)
	for pixels in [Vector2i(1000, 750), Vector2i(2388, 1668)]:
		view.sync_camera(xform, size, pixels)
		for p in [Vector2(1200, 800), Vector2(900, 650), Vector2(1550, 1010), Vector2(1100, 1100)]:
			var want: Vector2 = xform * p
			var got: Vector2 = view.project(p)
			ok = _expect(got.distance_to(want) < 1.0, "alignment at %s (%s px): %s vs %s" % [p, pixels, got, want]) and ok
	# The isometric view (main.GROUND_TO_VIEW: turned 45 degrees, depth halved): the ground
	# still lands where the game draws it, and up is up on screen.
	var iso: Transform2D = xform * Transform2D(Vector2(0.707107, 0.353553), Vector2(-0.707107, 0.353553), Vector2.ZERO)
	view.sync_camera(iso, size, Vector2i(2388, 1668))
	for p in [Vector2(1200, 800), Vector2(900, 650), Vector2(1550, 1010), Vector2(1100, 1100)]:
		var got: Vector2 = view.project(p)
		ok = _expect(got.distance_to(iso * p) < 1.0, "isometric alignment at %s: %s vs %s" % [p, got, iso * p]) and ok
	var above: Vector2 = view.camera.unproject_position(Vector3(1200 / 64.0, 1.0, 800 / 64.0)) * size / Vector2(view.viewport.size)
	ok = _expect(above.x - view.project(Vector2(1200, 800)).x == 0.0 or absf(above.x - view.project(Vector2(1200, 800)).x) < 0.5, "height stays upright") and ok
	ok = _expect(above.y < view.project(Vector2(1200, 800)).y - 10.0, "height rises on screen") and ok
	# Repeated combos leave at most one effect.
	var Chain: GDScript = load(CHAIN_PATH)
	var c = Chain.new()
	var frames := []
	for k in 20:
		frames += _strike(1, 0, 12) + _strike(2, 0, 12) + _strike(3, 0, 25) + _idle(5)
	var most := 0
	for i in frames.size():
		var s: Dictionary = c.step(frames[i][0], frames[i][1], float(i), Vector2.RIGHT)
		view.show_chain(s, Vector2(1200, 800))
		most = maxi(most, view.effect_count())
	ok = _expect(most == 1, "at most one effect node (%d)" % most) and ok
	view.free()
	cam.free()
	return ok


const NAMES := {0: "spring_pool", 1: "rain_pool", 2: "flood_water", 3: "torrent", 4: "steam", 5: "wake", 6: "ski_pool"}
const IDLE := {"action": "", "t": 0, "pos": Vector2(1000, 800), "aim_point": Vector2(1000, 800)}


## One phenomena record (stride 14).
func _rec(index: int, def: int, pos: Vector2, age: int, remaining: int, drawing := false, prev := Vector2.INF, radius := 90.0) -> PackedFloat32Array:
	var p := pos if prev == Vector2.INF else prev
	return PackedFloat32Array([index, 0, def, 0, pos.x, pos.y, p.x, p.y, radius, remaining, age, 1.0 if drawing else 0.0, 0, 0])


## W04-W06: the live field records drive the effects (water_view.show_fields).
func _check_fields() -> bool:
	var ok := true
	var view = load(VIEW_PATH).new()
	root.add_child(view)
	var size := Vector2(1000, 750)
	view.sync_camera(Transform2D(0.0, Vector2.ONE, 0.0, size / 2.0 - Vector2(1000, 800)), size, Vector2i(2388, 1668))
	# Spring: its pool sits on the field; freed when the field ends.
	view.show_fields(_rec(0, 0, Vector2(1100, 760), 10, 410), NAMES, IDLE, 100.0)
	var fx: Node3D = view.field_effect(Vector2i(0, 0))
	ok = _expect(fx != null and fx.get_script().resource_path.ends_with("spring.gd"), "spring effect for spring_pool") and ok
	if fx != null:
		var at: Vector3 = fx.position + Vector3(fx.AT.x, 0, fx.AT.y)
		ok = _expect(Vector2(at.x, at.z).distance_to(Vector2(1100, 760) / 64.0) < 0.02, "spring pool on the field (%s)" % at) and ok
	view.show_fields(PackedFloat32Array(), NAMES, IDLE, 101.0)
	ok = _expect(view.field_count() == 0, "spring freed with its field") and ok
	# The small pools (W03 wake, Water dodge ski_pool) take the settled pool surface, on the field.
	for def in [5, 6]:
		view.show_fields(_rec(3, def, Vector2(900, 700), 0, 300, false, Vector2.INF, 40.0), NAMES, IDLE, 110.0)
		fx = view.field_effect(Vector2i(3, 0))
		ok = _expect(fx != null and fx.get_script().resource_path.ends_with("spring.gd"), "pool surface for %s" % NAMES[def]) and ok
		if fx != null:
			var at: Vector3 = fx.position + Vector3(fx.AT.x, 0, fx.AT.y)
			ok = _expect(Vector2(at.x, at.z).distance_to(Vector2(900, 700) / 64.0) < 0.02 and is_equal_approx(fx.RADIUS, 40.0 / 64.0), "%s pool on its field at its size" % NAMES[def]) and ok
			ok = _expect(not fx._mound.visible, "%s: no welling mound" % NAMES[def]) and ok
		view.show_fields(PackedFloat32Array(), NAMES, IDLE, 111.0)
	# Many at once, then none.
	var many := PackedFloat32Array()
	for i in 12:
		many.append_array(_rec(i, 0, Vector2(600 + 80 * i, 800), 5, 400))
	view.show_fields(many, NAMES, IDLE, 102.0)
	ok = _expect(view.field_count() == 12, "12 springs, 12 effects (%d)" % view.field_count()) and ok
	view.show_fields(PackedFloat32Array(), NAMES, IDLE, 103.0)
	ok = _expect(view.field_count() == 0, "all freed (%d)" % view.field_count()) and ok
	# A transform keeps the id with a new def: the effect goes.
	view.show_fields(_rec(0, 0, Vector2(1100, 760), 10, 410), NAMES, IDLE, 104.0)
	view.show_fields(_rec(0, 4, Vector2(1100, 760), 0, 100), NAMES, IDLE, 105.0)
	ok = _expect(view.field_count() == 0, "def change frees the effect") and ok
	# Draw: the spring becomes one blob that rides the live field, and stays a blob after landing.
	var from := Vector2(1000, 800)
	var dest := Vector2(1260, 800)
	var drawer := {"action": "water_draw", "t": 6, "pos": Vector2(900, 800), "aim_point": dest}
	view.show_fields(_rec(1, 0, from, 50, 370), NAMES, IDLE, 200.0)
	var step := 260.0 / 60.0
	var worst := 0.0
	var tick := 201
	var pos := from
	var kinds := {}
	# The core flags the field on the cast tick and moves it from the next one.
	view.show_fields(_rec(1, 0, from, 51, 369, true), NAMES, drawer, 201.0)
	tick = 202
	while pos != dest:
		var nxt := pos.move_toward(dest, step)
		view.show_fields(_rec(1, 0, nxt, 50 + tick - 200, 370 - tick + 200, nxt != dest, pos), NAMES, drawer, float(tick))
		fx = view.field_effect(Vector2i(1, 0))
		kinds[fx.get_script().resource_path.get_file() if fx else "none"] = true
		if fx != null and fx.has_method("travelled") and nxt != dest:
			var head: Vector2 = fx.along(fx.travelled(tick + view.fields.effects[Vector2i(1, 0)].offset)) + Vector2(fx.position.x, fx.position.z) * 64.0
			worst = maxf(worst, head.distance_to(nxt))
		pos = nxt
		tick += 1
	for k in 5:
		view.show_fields(_rec(1, 0, dest, 50 + tick - 200, 370 - tick + 200), NAMES, IDLE, float(tick))
		tick += 1
	fx = view.field_effect(Vector2i(1, 0))
	ok = _expect(kinds.keys() == ["blob.gd"], "drawn spring shows only the blob (%s)" % [kinds.keys()]) and ok
	ok = _expect(worst < 6.0, "blob rides the live field (worst %.1f px)" % worst) and ok
	ok = _expect(fx != null and fx.get_script().resource_path.ends_with("blob.gd") and view.field_count() == 1, "landed pool stays the blob") and ok
	if fx != null:
		# The landed pool is drawn on the effect's own floor plane (16 x 12 units round the node).
		var land: Vector2 = fx.TO / 64.0
		ok = _expect((land * 64.0 + Vector2(fx.position.x, fx.position.z) * 64.0).distance_to(dest) < 1.0, "landed pool at the destination") and ok
		ok = _expect(absf(land.x) + fx.RADIUS < 8.0 and absf(land.y) + fx.RADIUS < 6.0, "landed pool on the floor plane (%s)" % land) and ok
	view.show_fields(PackedFloat32Array(), NAMES, IDLE, float(tick))
	# Draw again while the pool is still flying: the blob takes the new path, and no
	# "nothing drawn" pulse appears.
	var dest2 := Vector2(1000, 1050)
	pos = Vector2(1000, 800)
	tick = 600
	view.show_fields(_rec(2, 0, pos, 50, 370), NAMES, IDLE, float(tick))
	worst = 0.0
	var pulsed := false
	for k in 70:
		var target := dest if k < 12 else dest2
		var cast := {"action": "water_draw", "t": k if k < 12 else k - 12, "pos": Vector2(900, 800), "aim_point": target}
		var nxt := pos.move_toward(target, step)
		tick += 1
		view.show_fields(_rec(2, 0, nxt, 50 + k, 370 - k, nxt != target, pos), NAMES, cast, float(tick))
		pulsed = pulsed or view.field_effect("pulse") != null
		fx = view.field_effect(Vector2i(2, 0))
		if k > 14 and nxt != target and fx != null:
			var head: Vector2 = fx.along(fx.travelled(tick + view.fields.effects[Vector2i(2, 0)].offset)) + Vector2(fx.position.x, fx.position.z) * 64.0
			worst = maxf(worst, head.distance_to(nxt))
		pos = nxt
	ok = _expect(worst < 6.0, "re-drawn blob rides the new path (worst %.1f px)" % worst) and ok
	ok = _expect(not pulsed, "no pulse when Draw takes water") and ok
	view.show_fields(PackedFloat32Array(), NAMES, IDLE, float(tick + 1))
	view.show_fields(PackedFloat32Array(), NAMES, IDLE, float(tick + 100))
	# Draw with nothing to draw: the pulse at the aim point, then gone.
	for t in range(0, 70):
		view.show_fields(PackedFloat32Array(), NAMES, {"action": "water_draw" if t < 20 else "", "t": t, "pos": Vector2(900, 800), "aim_point": dest}, 300.0 + t)
		if t == 10:
			ok = _expect(view.field_count() == 1, "empty Draw shows a pulse") and ok
			var pulse: Node3D = view.field_effect("pulse")
			ok = _expect(pulse != null and Vector2(pulse.position.x, pulse.position.z).distance_to(dest / 64.0) < 0.02, "pulse at the aim point") and ok
	ok = _expect(view.field_count() == 0, "pulse ends (%d)" % view.field_count()) and ok
	# Ult: gathers over the aim point in the windup, then binds the torrent.
	var aim := Vector2(1400, 900)
	view.show_fields(PackedFloat32Array(), NAMES, {"action": "ult_water", "t": 10, "pos": Vector2(1000, 800), "aim_point": aim}, 400.0)
	ok = _expect(view.field_count() == 1, "ult windup gathers") and ok
	var storms: Array = view.storms()
	if storms.size() == 1:
		var c: Vector3 = storms[0].position + storms[0].centre()
		ok = _expect(Vector2(c.x, c.z).distance_to(aim / 64.0) < 0.02, "windup storm over the aim point") and ok
	var torrent := Vector2(1410, 905)
	var live := _rec(9, 3, torrent, 200, 521, false, Vector2.INF, 300.0)
	live.append_array(_rec(10, 1, Vector2(1580, 905), 20, 250, false, Vector2.INF, 70.0))
	live.append_array(_rec(11, 1, Vector2(1300, 905), 20, 250, true, Vector2(1296, 905), 70.0))
	view.show_fields(live, NAMES, {"action": "ult_water", "t": 26, "pos": Vector2(1000, 800), "aim_point": aim}, 401.0)
	storms = view.storms()
	ok = _expect(storms.size() == 1, "one storm after the torrent spawns (%d)" % storms.size()) and ok
	if storms.size() == 1:
		var st: Node3D = storms[0]
		var c: Vector3 = st.position + st.centre()
		ok = _expect(Vector2(c.x, c.z).distance_to(torrent / 64.0) < 0.02, "storm centred on the torrent") and ok
		ok = _expect(st.children.size() == 1, "storm pools = live pools minus drawn (%d)" % st.children.size()) and ok
		if st.children.size() == 1:
			# The storm's floor works in its centre's frame (the floor plane sits at centre()).
			ok = _expect((st.children[0].at + torrent).distance_to(Vector2(1580, 905)) < 1.0, "storm pool on its field (%s)" % st.children[0].at) and ok
		st.sample(220.0) # in the tree: sizes its cloud layer
		ok = _expect(st._view.size == view.viewport.size, "cloud layer at the overlay's render size (%s vs %s)" % [st._view.size, view.viewport.size]) and ok
	# The storm outlives the torrent until the lab's end (1180), then goes.
	view.show_fields(PackedFloat32Array(), NAMES, IDLE, 402.0)
	ok = _expect(view.storms().size() == 1, "storm holds after the torrent") and ok
	view.show_fields(PackedFloat32Array(), NAMES, IDLE, 402.0 + 1180.0)
	ok = _expect(view.field_count() == 0, "storm ends") and ok
	view.free()
	return ok
