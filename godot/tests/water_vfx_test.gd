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
	ok = _check_motion() and ok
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
		out.append(chain.step(f[0], f[1], float(tick0 + i), Vector2.RIGHT, f[2] if f.size() > 2 else -1))
	return out


var _ser := 0 # the core's action-instance serial (contract v9)


## One strike instance's frames; from tick 0 it is a new instance.
func _strike(n: int, from: int, to: int) -> Array:
	if from == 0:
		_ser += 1
	var out := []
	for t in range(from, to + 1):
		out.append(["water_strike_%d" % n, t, _ser])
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
	# Contact: each strike's lab contact lands on its pack windup (W03's wave on the core's spawn).
	var timing := preload("res://vfx/action_timing.gd")
	for n in [1, 2, 3]:
		var w: int = timing.windup("water_strike_%d" % n)
		c = Chain.new()
		states = _feed(c, _strike(n, 0, w), 0)
		var want: float = Chain.CHAIN[n - 1] + Chain.LAB_CONTACT[n - 1]
		ok = _expect(is_equal_approx(states[-1].clock, want), "W0%d contact on its windup tick %d (%s, want %s)" % [n, w, states[-1].clock, want]) and ok
	ok = _expect(is_equal_approx(Chain.CHAIN[2] + Chain.LAB_CONTACT[2], load("res://vfx/water/water_fx.gd").SPAWN), "W03 contact is the tide wave's lab spawn") and ok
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
	states = _feed(c, _strike(1, 0, 12) + _strike(2, 0, 10) + [["dodge", 0, 900], ["dodge", 1, 900]] + _idle(60), 0)
	ok = _expect(states[30].last == 2, "dodge after 2: last 2") and ok
	ok = _expect(not states[-1].active, "dodge after 2: ends") and ok
	# Hitstop: the same action tick for 5 frames holds the clock (within one tick).
	c = Chain.new()
	states = _feed(c, _strike(1, 0, 5) + [["water_strike_1", 5, _ser], ["water_strike_1", 5, _ser], ["water_strike_1", 5, _ser], ["water_strike_1", 5, _ser]], 0)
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
	# The same strike again inside one multi-tick frame (its tick never went back): the
	# core's serial names a new instance, so a new chain starts.
	c = Chain.new()
	states = _feed(c, _strike(1, 0, 3) + _strike(1, 0, 6).slice(4), 0)
	ok = _expect(states[4].started, "a repeated strike starts a new chain") and ok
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
		var s: Dictionary = c.step(frames[i][0], frames[i][1], float(i), Vector2.RIGHT, frames[i][2] if frames[i].size() > 2 else -1)
		view.show_chain(s, Vector2(1200, 800))
		most = maxi(most, view.effect_count())
	ok = _expect(most == 1, "at most one effect node (%d)" % most) and ok
	view.free()
	cam.free()
	return ok


const NAMES := {0: "spring_pool", 1: "rain_pool", 2: "flood_water", 3: "torrent", 4: "steam", 5: "wake", 6: "ski_pool"}
const IDLE := {"action": "", "t": 0, "pos": Vector2(1000, 800), "aim_point": Vector2(1000, 800), "serial": -1, "manips": [], "spawned": {}, "ended": {}}


## The player record with the core's decisions (contract v9): its instance and Draw events.
func _cast(action: String, t: int, aim_point: Vector2, serial: int, manips := []) -> Dictionary:
	return {"action": action, "t": t, "pos": Vector2(900, 800) if action != "ult_water" else Vector2(1000, 800), "aim_point": aim_point,
		"serial": serial if action != "" else -1, "manips": manips, "spawned": {}, "ended": {}}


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
	# The W03 wake uses the settled spring surface. Water Ski is verified through main.
	view.show_fields(_rec(3, 5, Vector2(900, 700), 0, 300, false, Vector2.INF, 40.0), NAMES, IDLE, 110.0)
	fx = view.field_effect(Vector2i(3, 0))
	ok = _expect(fx != null and fx.get_script().resource_path.ends_with("spring.gd"), "wake uses the spring surface") and ok
	if fx != null:
		var at: Vector3 = fx.position + Vector3(fx.AT.x, 0, fx.AT.y)
		ok = _expect(Vector2(at.x, at.z).distance_to(Vector2(900, 700) / 64.0) < 0.02 and is_equal_approx(fx.RADIUS, 40.0 / 64.0), "wake sits on its field at its size") and ok
		ok = _expect(not fx._mound.visible, "wake has no welling mound") and ok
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
	var drawer := _cast("water_draw", 6, dest, 40, [{"serial": 40, "verb": 1, "source": Vector2i(1, 0), "pos": from}])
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
		var drew := [{"serial": 41 if k < 12 else 42, "verb": 1, "source": Vector2i(2, 0), "pos": pos}] if k == 6 or k == 18 else []
		var cast := _cast("water_draw", k if k < 12 else k - 12, target, 41 if k < 12 else 42, drew)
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
	var dw: int = preload("res://vfx/action_timing.gd").windup("water_draw") # the core's empty-Draw event tick
	for t in range(0, dw + 64):
		var none := [{"serial": 43, "verb": 1, "source": Vector2i(-1, -1), "pos": dest}] if t == dw else []
		view.show_fields(PackedFloat32Array(), NAMES, _cast("water_draw" if t < dw + 14 else "", t, dest, 43, none), 300.0 + t)
		if t == dw + 4:
			ok = _expect(view.field_count() == 1, "empty Draw shows a pulse") and ok
			var pulse: Node3D = view.field_effect("pulse")
			ok = _expect(pulse != null and Vector2(pulse.position.x, pulse.position.z).distance_to(dest / 64.0) < 0.02, "pulse at the aim point") and ok
	ok = _expect(view.field_count() == 0, "pulse ends (%d)" % view.field_count()) and ok
	# Ult: gathers over the aim point in the windup, then binds the torrent.
	var aim := Vector2(1400, 900)
	view.show_fields(PackedFloat32Array(), NAMES, _cast("ult_water", 10, aim, 44), 300.0 + dw + 64)
	ok = _expect(view.field_count() == 1, "ult windup gathers") and ok
	var storms: Array = view.storms()
	if storms.size() == 1:
		var c: Vector3 = storms[0].position + storms[0].centre()
		ok = _expect(Vector2(c.x, c.z).distance_to(aim / 64.0) < 0.02, "windup storm over the aim point") and ok
	var torrent := Vector2(1410, 905)
	var live := _rec(9, 3, torrent, 200, 521, false, Vector2.INF, 300.0)
	live.append_array(_rec(10, 1, Vector2(1580, 905), 20, 250, false, Vector2.INF, 70.0))
	live.append_array(_rec(11, 1, Vector2(1300, 905), 20, 250, true, Vector2(1296, 905), 70.0))
	view.show_fields(live, NAMES, _cast("ult_water", preload("res://vfx/action_timing.gd").windup("ult_water"), aim, 44), 301.0 + dw + 64)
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


## W13 Raging Current from the core's decisions (contract v9): a bolt splashes where the core
## ended it, only when it hit; a new heavy instance restarts the channel.
func _check_motion() -> bool:
	var ok := true
	var motion: Node3D = load("res://vfx/water/water_motion.gd").new()
	root.add_child(motion)
	var names := {8: "water_bolt"}
	var heavy := func(serial: int, t: int, ended := {}) -> Dictionary:
		return {"action": "water_strike_heavy" if serial >= 0 else "", "phase": 2 if serial >= 0 else 0, "t": t, "pos": Vector2(300, 300), "prev": Vector2(300, 300),
			"aim": Vector2.RIGHT, "aim_point": Vector2(500, 300), "serial": serial, "manips": [], "spawned": {}, "ended": ended}
	var bolt := func(index: int, x: float) -> PackedFloat32Array:
		return PackedFloat32Array([index, 0, 8, 0, x, 300, x - 10, 300, 20, 30, 5, 0, 0, 0])
	motion.update(bolt.call(0, 400) + bolt.call(1, 400), names, heavy.call(50, 0), 100.0, {})
	motion.update(bolt.call(0, 410) + bolt.call(1, 410), names, heavy.call(50, 5), 105.0, {})
	var raging: Node3D = motion.raging
	ok = _expect(raging != null and raging._t > 0.0, "the heavy channels") and ok
	# The same heavy again inside one multi-tick frame: its tick never went back.
	motion.update(bolt.call(0, 420) + bolt.call(1, 420), names, heavy.call(51, 5), 106.0, {})
	ok = _expect(is_zero_approx(raging._t), "a new heavy instance restarts the channel (%s)" % raging._t) and ok
	# Bolt 0 hit at 437 (between frames, past its last record); bolt 1 stopped at a wall.
	var splashes: int = raging._splashes.size()
	var ends := {Vector2i(0, 0): {"reason": 1, "pos": Vector2(437, 302)}, Vector2i(1, 0): {"reason": 2, "pos": Vector2(425, 300)}}
	motion.update(PackedFloat32Array(), names, heavy.call(51, 6, ends), 107.0, {})
	ok = _expect(raging._splashes.size() == splashes + 1, "only the bolt that hit splashes (%d)" % (raging._splashes.size() - splashes)) and ok
	if raging._splashes.size() == splashes + 1:
		var p: Vector3 = raging._splashes[-1].node.position
		ok = _expect(Vector2(p.x, p.z).distance_to(Vector2(437, 302) / 64.0) < 0.01, "the splash is where the core ended the bolt (%s)" % (Vector2(p.x, p.z) * 64.0)) and ok
	motion.free()
	return ok
