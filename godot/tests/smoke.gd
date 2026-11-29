extends SceneTree
## Headless integration smoke test, run by scripts/check.sh when Godot is installed:
## the extension loads, the contract version matches, and buffers have contract sizes.

const EXPECTED_CONTRACT := 1


func _init() -> void:
	var ok := true
	if not ClassDB.class_exists("Sim"):
		printerr("SMOKE FAIL: Sim class not registered (extension not loaded)")
		quit(1)
		return
	var sim = ClassDB.instantiate("Sim")
	ok = _expect(sim.CONTRACT_VERSION == EXPECTED_CONTRACT, "contract version %d" % sim.CONTRACT_VERSION) and ok
	sim.setup(Vector2(1000, 800), 7)
	sim.set_bouncer_count(50)
	sim.submit_move(Vector2(1, 0))
	var ticks: int = sim.advance(1.0 / 60.0 * 3.0 + 0.001)
	ok = _expect(ticks == 3, "advance ran %d ticks" % ticks) and ok
	var n: int = sim.instance_count()
	ok = _expect(n == 51, "instance_count %d" % n) and ok
	ok = _expect(sim.transform_buffer().size() == n * 8, "transform buffer size") and ok
	ok = _expect(sim.entity_ints().size() == n * 4, "entity_ints size") and ok
	ok = _expect(sim.entity_floats().size() == n * 8, "entity_floats size") and ok
	ok = _expect(sim.drain_events().size() == n * 4, "spawn events for all entities") and ok
	ok = _expect(sim.drain_events().is_empty(), "events drained") and ok
	ok = _expect(sim.player_position().x > 500.0, "player moved right") and ok
	sim.set_paused(true)
	ok = _expect(sim.advance(1.0) == 0, "paused runs no ticks") and ok
	print("SMOKE %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("SMOKE FAIL: ", what)
	return cond
