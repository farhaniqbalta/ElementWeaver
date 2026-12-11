extends SceneTree
## Decorative feedback timing and independence (M4 engineering requirement), headless:
## 1. Independence: the same workload with defeat rings and health bars on vs off ends in
##    the identical simulation state hash (presentation never feeds back into the core).
## 2. Timing: rings appear on the frame whose drained events contain the deaths, one per
##    defeated actor that had a previous-frame snapshot position.
## 3. Fallback: an actor that spawns and dies between two frames (dev builds) produces no
##    ring and no error.

const INT_STRIDE := 12
const EVENT_STRIDE := 8
const EV_DIED := 3
const DT := 1.0 / 60.0
const FRAMES := 900


func _initialize() -> void:
	var ok := true
	if not ClassDB.class_exists("Sim"):
		printerr("FEEDBACK FAIL: Sim class not registered")
		quit(1)
		return
	var on := _run(true)
	var off := _run(false)
	ok = _expect(on.hash == off.hash, "state hash independent of decoration (%d vs %d)" % [on.hash, off.hash]) and ok
	ok = _expect(on.deaths > 50, "workload produced defeats (%d)" % on.deaths) and ok
	ok = _expect(on.timing_ok, "rings appear on the death frame, one per cached defeated actor") and ok
	ok = _expect(off.rings == 0, "rings disabled -> none spawned") and ok
	ok = _check_unseen_defeat() and ok
	ok = _check_progressive_geometry() and ok
	ok = _check_front_preview() and ok
	ok = _check_shake_per_frame() and ok
	print("FEEDBACK %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _make_feedback(sim):
	var pad = load("res://action_pad.gd").new()
	var fb = load("res://feedback.gd").new()
	root.add_child(pad)
	root.add_child(fb)
	fb.setup(sim, null, pad)
	return fb


func _run(decorate: bool) -> Dictionary:
	var sim = ClassDB.instantiate("Sim")
	var fb = _make_feedback(sim)
	fb.defeat_rings = decorate
	fb.health_bars = decorate
	fb.health_bars_all = decorate
	sim.start_workload("dense", 42)
	var deaths := 0
	var timing_ok := true
	var prev := PackedInt32Array()
	for f in FRAMES:
		sim.advance(DT * 2.0 + 0.0001) # 2 ticks per frame
		var ev: PackedInt32Array = sim.drain_events()
		var ints: PackedInt32Array = sim.entity_ints()
		var before: int = fb.pops.size()
		var expected := 0
		for i in range(0, ev.size(), EVENT_STRIDE):
			if ev[i] == EV_DIED:
				deaths += 1
				if _present(prev, ev[i + 1], ev[i + 2]):
					expected += 1
		fb.update_frame(DT, ev, ints, sim.entity_floats(), sim.player_id())
		if decorate and fb.pops.size() < fb.MAX_POPS and fb.pops.size() - before != expected:
			timing_ok = false
		prev = ints
	var r := {"hash": sim.state_hash(), "deaths": deaths, "timing_ok": timing_ok, "rings": fb.pops.size()}
	fb.queue_free()
	return r


static func _present(ints: PackedInt32Array, index: int, generation: int) -> bool:
	for r in ints.size() / INT_STRIDE:
		if ints[r * INT_STRIDE] == index and ints[r * INT_STRIDE + 1] == generation:
			return true
	return false


## Dev builds: a dummy spawned and killed within one frame has no cached position.
func _check_unseen_defeat() -> bool:
	var sim = ClassDB.instantiate("Sim")
	if not sim.has_debug_commands():
		return true # production flavor: no spawn/damage entry points to set this up
	var fb = _make_feedback(sim)
	sim.start_sandbox("graybox", 1)
	sim.advance(DT + 0.0001)
	fb.update_frame(DT, sim.drain_events(), sim.entity_ints(), sim.entity_floats(), sim.player_id())
	sim.call("debug_spawn", "dummy", sim.player_position() + Vector2(30, 0))
	sim.advance(DT + 0.0001) # spawned this tick
	sim.call("debug_pulse", 60.0, 100000)
	sim.advance(DT + 0.0001) # and killed before any frame saw it
	var ev: PackedInt32Array = sim.drain_events()
	var died := 0
	for i in range(0, ev.size(), EVENT_STRIDE):
		died += int(ev[i] == EV_DIED)
	fb.update_frame(DT, ev, sim.entity_ints(), sim.entity_floats(), sim.player_id())
	var ok := _expect(died == 1, "dummy spawned and died between frames (%d deaths)" % died)
	ok = _expect(fb.pops.is_empty(), "no ring without a cached position") and ok
	return ok


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("FEEDBACK FAIL: ", what)
	return cond


## The drawn geometry follows the core's progressive hitbox formula (R51-C01).
func _check_progressive_geometry() -> bool:
	var fb = load("res://feedback.gd")
	var front := {"shape": "circle", "offset": 40.0, "offset_to": 220.0, "radius": 34.0, "radius_from": 34.0}
	var wave := {"shape": "arc", "range": 230.0, "range_from": 50.0, "band": 50.0, "angle_deg": 70.0, "sweep_deg": 110.0}
	var ok := true
	ok = _expect(fb.progress(0, 6) == 0.0 and fb.progress(5, 6) == 1.0 and fb.progress(0, 1) == 1.0, "progress endpoints") and ok
	ok = _expect(is_equal_approx(fb.geometry_at(front, 0.5).offset, 130.0), "circle travels") and ok
	ok = _expect(is_equal_approx(fb.geometry_at(wave, 0.5).range, 140.0), "arc extends") and ok
	ok = _expect(is_equal_approx(fb.geometry_at(wave, 1.0).rot, deg_to_rad(55.0)), "arc sweeps") and ok
	return ok


## The drag preview of a thrown line follows the output's orientation, not a fixed 90 deg.
func _check_front_preview() -> bool:
	var fb = load("res://feedback.gd")
	var hb := {"preview_length": 520.0, "preview_offset": 80.0, "preview_turn": PI / 2.0}
	var across: PackedVector2Array = fb.front_preview(Vector2.ZERO, Vector2(1, 0), hb)
	var ok := _expect(across[0].is_equal_approx(Vector2(80, -260)) and across[1].is_equal_approx(Vector2(80, 260)), "turned 90: across the aim %s" % across)
	hb.preview_turn = 0.0
	var along: PackedVector2Array = fb.front_preview(Vector2.ZERO, Vector2(1, 0), hb)
	ok = _expect(along[0].is_equal_approx(Vector2(-180, 0)) and along[1].is_equal_approx(Vector2(340, 0)), "no turn: along the aim %s" % along) and ok
	var curtain := {"preview_length": 280.0, "preview_offset": 0.0, "preview_turn": PI / 2.0,
		"preview_at_aim_point": true, "aim_mode": "point", "point_range": 240.0}
	var aimed: PackedVector2Array = fb.front_preview(Vector2.ZERO, Vector2(0.5, 0), curtain)
	ok = _expect(aimed[0].is_equal_approx(Vector2(120, -140)) and aimed[1].is_equal_approx(Vector2(120, 140)), "curtain centered on the selected point %s" % aimed) and ok
	ok = _expect(fb.aim_guide_end(Vector2.ZERO, Vector2(0.5, 0), curtain, aimed).is_equal_approx(Vector2(120, 0)), "curtain guide ends at the selected point") and ok
	ok = _expect(fb.aim_guide_end(Vector2.ZERO, Vector2(1, 0), hb, along).is_equal_approx(Vector2(400, 0)), "a thrown front keeps the long guide") and ok
	return ok


## M6.4c: one camera impulse per frame, sized by its strongest hit on or by the player: a sweep
## through ten enemies shakes like one hit, a finisher harder than a jab.
func _check_shake_per_frame() -> bool:
	var sim = ClassDB.instantiate("Sim")
	var fb = _make_feedback(sim)
	sim.start_sandbox("graybox", 1)
	var me: Vector2i = sim.player_id()
	var hits := func(n: int, amount: int) -> PackedInt32Array:
		var ev := PackedInt32Array()
		for i in n:
			ev.append_array([2, 500 + i, 1, me.x, me.y, me.x, me.y, amount])
		return ev
	var trauma := func(ev: PackedInt32Array) -> float:
		fb.trauma = 0.0
		fb.update_frame(0.0, ev, sim.entity_ints(), sim.entity_floats(), me)
		return fb.trauma
	var one: float = trauma.call(hits.call(1, 12))
	var ten: float = trauma.call(hits.call(10, 12))
	var finisher: float = trauma.call(hits.call(1, 30))
	var ok := _expect(one > 0.0 and is_equal_approx(ten, one), "ten hits in a frame shake like one (%.2f vs %.2f)" % [ten, one])
	ok = _expect(finisher > one * 1.5 and finisher < 1.0, "a finisher shakes harder, short of the cap (%.2f vs %.2f)" % [finisher, one]) and ok
	return ok
