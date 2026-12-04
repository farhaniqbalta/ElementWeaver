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
