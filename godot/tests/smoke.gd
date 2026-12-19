extends SceneTree
## Headless integration smoke test, run by scripts/check.sh when Godot is installed:
## the extension loads, the contract version matches, buffers have contract sizes, and
## debug commands are absent from production builds (--mode=production) and work through
## the core in dev builds (--mode=dev).

const EXPECTED_CONTRACT := 9
const INT_STRIDE := 12
const FLOAT_STRIDE := 11
const EVENT_STRIDE := 8
const EV_DAMAGED := 2
const EV_DIED := 3
const EV_ACTION_STARTED := 4
const DT := 1.0 / 60.0


func _init() -> void:
	var ok := true
	if not ClassDB.class_exists("Sim"):
		printerr("SMOKE FAIL: Sim class not registered (extension not loaded)")
		quit(1)
		return
	var sim = ClassDB.instantiate("Sim")
	ok = _expect(sim.CONTRACT_VERSION == EXPECTED_CONTRACT, "contract version %d" % sim.CONTRACT_VERSION) and ok
	ok = _expect(not sim.has_method("setup"), "viewport-driven setup(size) is retired") and ok
	sim.start_bouncer_world(7)
	sim.set_bouncer_count(50)
	sim.submit_move(Vector2(1, 0))
	var ticks: int = sim.advance(DT * 3.0 + 0.001)
	ok = _expect(ticks == 3, "advance ran %d ticks" % ticks) and ok
	var n: int = sim.instance_count()
	ok = _expect(n == 51, "instance_count %d" % n) and ok
	ok = _expect(sim.transform_buffer().size() == n * 12, "transform buffer size (transform + colour)") and ok
	var ints: PackedInt32Array = sim.entity_ints()
	ok = _expect(ints.size() == n * INT_STRIDE, "entity_ints size") and ok
	ok = _expect(sim.archetype_name(ints[2]) == "player" and sim.team_name(ints[3]) == "player", "player record first") and ok
	ok = _expect(sim.entity_floats().size() == n * FLOAT_STRIDE, "entity_floats size") and ok
	ok = _expect(sim.drain_events().size() == n * EVENT_STRIDE, "spawn events for all entities") and ok
	ok = _expect(sim.drain_events().is_empty(), "events drained") and ok
	ok = _expect(sim.player_position().x > 500.0, "player moved right") and ok

	# Slots and actions (both build flavors): tap strike -> action_started for the player.
	ok = _expect(sim.slot_count() == 7 and sim.slot_name(0) == "strike", "pack slots") and ok
	sim.submit_slot_press(0, Vector2.ZERO)
	sim.submit_slot_release(0)
	sim.advance(DT + 0.001)
	var started := false
	var aev: PackedInt32Array = sim.drain_events()
	for i in range(0, aev.size(), EVENT_STRIDE):
		# The player starts with Fire active (M5a starting loadout): the Fire variant starts.
		started = started or (aev[i] == EV_ACTION_STARTED and sim.action_name(aev[i + 7]) == "fire_strike_1")
	ok = _expect(started, "fire_strike_1 started from slot press") and ok
	var pints: PackedInt32Array = sim.entity_ints()
	ok = _expect(pints[6] >= 0 and pints[7] == 1, "player record shows action in windup") and ok
	ok = _expect(not sim.action_hitbox(pints[6]).is_empty(), "hitbox geometry exposed") and ok
	sim.submit_slot_press(99, Vector2.ZERO) # invalid slot: ignored by the core
	sim.set_paused(true) # also clears input
	sim.set_paused(false)
	sim.advance(DT * 30.0)
	sim.drain_events()

	ok = _check_horde(sim) and ok
	sim.start_bouncer_world(7)
	sim.set_bouncer_count(50)
	sim.advance(DT + 0.001)
	ints = sim.entity_ints()
	n = sim.instance_count()
	sim.drain_events()

	var production := "--mode=production" in OS.get_cmdline_user_args()
	if production:
		# Compile-time restriction: the cheat entry points must not exist at all.
		for m in ["debug_spawn", "debug_pulse", "debug_grant_element", "debug_add_modifier"]:
			ok = _expect(not sim.has_method(m), "production build exposes %s" % m) and ok
		ok = _expect(not sim.has_debug_commands(), "production reports no debug commands") and ok
		_finish(sim, ok, "production")
		return
	ok = _expect(sim.has_debug_commands() and sim.has_method("debug_spawn"), "dev build has debug commands") and ok
	ok = _expect(not sim.debug_spawn("no_such_archetype", Vector2.ZERO), "unknown archetype refused") and ok
	ok = _expect(sim.debug_spawn("dummy", sim.player_position() + Vector2(30, 0)), "debug spawn queued") and ok
	sim.advance(DT + 0.001)
	ok = _expect(sim.instance_count() == n + 1, "dummy spawned") and ok
	sim.drain_events()
	ok = _expect(sim.debug_pulse(60.0, 1000) >= 2, "pulse found player + dummy") and ok
	sim.advance(DT + 0.001)
	var ev: PackedInt32Array = sim.drain_events()
	var died := 0
	var damaged_player := false
	for i in range(0, ev.size(), EVENT_STRIDE):
		died += int(ev[i] == EV_DIED)
		damaged_player = damaged_player or (ev[i] == EV_DAMAGED and sim.archetype_name(0) == "player" and ev[i + 1] == ints[0] and ev[i + 2] == ints[1])
	ok = _expect(died >= 1, "pulse killed the dummy") and ok
	ok = _expect(not damaged_player and sim.player_alive(), "team filter spared the player") and ok

	# M6: a defeated special enemy leaves an orb; taking it replaces; restart restores.
	sim.start_sandbox("graybox", 1)
	sim.advance(DT + 0.001)
	ok = _expect(sim.debug_spawn("carrier_earth", sim.player_position() + Vector2(30, 0)), "carrier spawn queued") and ok
	sim.advance(DT + 0.001)
	sim.debug_pulse(60.0, 1000)
	sim.advance(DT + 0.001)
	var offer: Dictionary = sim.player_offer()
	ok = _expect(offer.get("element", "") == "earth", "defeat leaves an earth orb (%s)" % offer) and ok
	sim.submit_accept_offer(offer.get("serial", -1), 0)
	sim.advance(DT + 0.001)
	ok = _expect(sim.player_elements() == PackedStringArray(["earth", "water"]), "orb replaces the chosen element") and ok
	sim.start_sandbox("graybox", 1)
	ok = _expect(sim.player_elements() == PackedStringArray(["fire", "water"]) and sim.offers_buffer().is_empty(), "restart restores the pair") and ok
	sim.drain_events()

	_finish(sim, ok, "dev")


## M6.5a: the spell slots default to spells; put the old element moves back (kept in later worlds).
func _equip_old_moves(sim) -> void:
	var old := {"control": "control_placeholder", "manipulate": "manipulate_placeholder", "ultimate": "ultimate"}
	for i in sim.slot_count():
		if old.has(sim.slot_name(i)):
			sim.set_player_spell(i, old[sim.slot_name(i)])


## M4: map-driven encounter and workload worlds through the bridge.
func _check_horde(sim) -> bool:
	var ok := true
	ok = _expect(not sim.start_encounter("no_such_fixture", "default", 1), "unknown fixture refused") and ok
	ok = _expect(not sim.start_encounter("small_swarm", "no_such_pressure", 1), "unknown pressure refused") and ok
	ok = _expect(sim.start_encounter("small_swarm", "default", 1), "fixture starts") and ok
	_equip_old_moves(sim) # the checks below are of the pre-M6.5a element moves
	ok = _expect(sim.world_size() == Vector2(2400, 1600), "world size from map data") and ok
	ok = _expect(sim.map_colliders().size() == 6, "map colliders exposed") and ok
	ok = _expect(sim.map_spawn_points().has("north"), "spawn points exposed") and ok
	for i in 20:
		sim.advance(DT * 5.0 + 0.001)
	var st: Dictionary = sim.encounter_status()
	ok = _expect(st.running and st.encounter == "small_swarm" and st.pressure == "default", "status names the fixture") and ok
	ok = _expect(st.live > 0, "fixture spawned enemies (live %d)" % st.get("live", -1)) and ok
	ok = _expect(sim.debug_flow_field(0).size() > 3, "flow field debug view") and ok
	ok = _expect(sim.run_stats().has("max_committed"), "tick-sampled run stats exposed") and ok
	ok = _expect(sim.phenomena_buffer().size() % 14 == 0, "phenomena buffer stride 14") and ok
	ok = _expect(sim.player_preview_manipulate(2, Vector2.ZERO).get("verb", "") == "vent", "fire Manipulate previews Vent") and ok
	ok = _expect(sim.phenomenon_info(0).get("name", "") == "heat_patch", "phenomenon info") and ok
	# M6: swapping, orbs and the hold mode through the bridge.
	ok = _expect(sim.player_active_element() == 0 and sim.element_name(0) == "fire", "starting element") and ok
	sim.submit_cycle_element()
	sim.advance(DT + 0.001)
	ok = _expect(sim.player_active_element() == 1, "swap selects the next element") and ok
	ok = _expect(sim.offers_buffer().is_empty() and sim.player_offer().is_empty(), "no orbs yet") and ok
	ok = _expect(sim.archetype_offer(0) == "", "the player offers nothing") and ok
	sim.start_sandbox("graybox", 1)
	ok = _expect(sim.player_active_element() == 0 and sim.player_elements() == PackedStringArray(["fire", "water"]), "restart restores the starting pair") and ok
	sim.set_strike_hold(1)
	sim.start_sandbox("graybox", 1)
	ok = _expect(sim.strike_hold() == 1, "hold mode applies at world start") and ok
	sim.set_strike_hold(0)
	# M6.4e: Simple applies at once and survives a restart.
	ok = _expect(sim.simple_attack(), "Simple is on by default") and ok
	sim.set_simple_attack(false)
	sim.advance(DT + 0.001)
	ok = _expect(not sim.simple_attack(), "Simple off applies on the next tick") and ok
	sim.start_sandbox("graybox", 1)
	sim.advance(DT + 0.001)
	ok = _expect(not sim.simple_attack(), "Simple off survives a restart") and ok
	sim.set_simple_attack(true)
	sim.set_player_elements(PackedStringArray(["earth", "air"]))
	sim.start_sandbox("graybox", 1)
	ok = _expect(sim.player_elements() == PackedStringArray(["earth", "air"]), "pair selector applies at world start") and ok
	ok = _expect(sim.reaction_stats().fields >= 1, "sandbox spawns the pool source") and ok
	# R51-C02: previews follow the element variant and report an output's shape.
	var slots := {}
	for i in sim.slot_count():
		slots[sim.slot_name(i)] = i
	sim.set_player_elements(PackedStringArray(["water"]))
	sim.start_sandbox("graybox", 1)
	var ult: Dictionary = sim.action_hitbox(sim.player_slot_action(slots.ultimate))
	ok = _expect(ult.get("preview_radius", 0.0) == 300.0 and ult.get("aim_mode", "") == "point" and ult.get("ultimate", false), "water Ultimate preview: storm radius at a point (%s)" % ult) and ok
	sim.set_player_elements(PackedStringArray(["fire"]))
	sim.start_sandbox("graybox", 1)
	var tide: Dictionary = sim.action_hitbox(sim.player_slot_action(slots.ultimate))
	ok = _expect(tide.get("preview_length", 0.0) == 520.0 and tide.get("preview_width", 0.0) == 70.0 and tide.get("preview_offset", 0.0) == 80.0 and is_equal_approx(tide.get("preview_turn", 0.0), PI / 2.0), "fire Ultimate preview: the front's line (%s)" % tide) and ok
	sim.set_player_elements(PackedStringArray(["earth"]))
	sim.start_sandbox("graybox", 1)
	var strike: Dictionary = sim.action_hitbox(sim.player_slot_action(slots.strike))
	ok = _expect(strike.get("offset_to", 0.0) == 220.0, "Strike preview uses the element variant") and ok
	sim.set_player_elements(PackedStringArray())
	ok = _expect(sim.encounter_names().size() == 5, "five fixtures listed (incl. magic_lab), bench encounters hidden") and ok
	ok = _expect(sim.start_workload("horde300", 1), "horde workload starts") and ok
	for i in 24:
		sim.advance(DT * 5.0 + 0.001)
	ok = _expect(sim.instance_count() > 100, "workload spawns a horde (%d)" % sim.instance_count()) and ok
	ok = _expect(sim.diagnostics().nav_rebuilds > 0, "nav rebuilds counted") and ok
	var ts: Dictionary = sim.tick_stats()
	ok = _expect(ts.samples == sim.tick() and ts.max_us >= ts.p99_us and ts.p99_us >= ts.p50_us, "individual tick samples (%d)" % ts.samples) and ok
	sim.reset_tick_stats()
	ok = _expect(sim.tick_stats().samples == 0, "tick stats reset") and ok
	sim.drain_events()
	return ok


func _finish(sim, ok: bool, mode: String) -> void:
	sim.set_paused(true)
	ok = _expect(sim.advance(1.0) == 0, "paused runs no ticks") and ok
	print("SMOKE %s (%s)" % ["OK" if ok else "FAIL", mode])
	quit(0 if ok else 1)


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("SMOKE FAIL: ", what)
	return cond
