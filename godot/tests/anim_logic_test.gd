extends SceneTree
## M6.4a: AnimLogic picks a clip and a time from the player's snapshot state.
## State: action (name, "" = none), phase (0-3), t (action_tick), speed (px/s), dir (dodge: forward/back/left/right), serial.

var ok := true


func _initialize() -> void:
	var Logic = load("res://character/anim_logic.gd")
	_expect(Logic != null, "anim_logic.gd exists")
	if Logic == null:
		_done()
		return
	var L = Logic.new()
	# Strikes map per element and time is ticks / 60.
	for row in [["fire_strike_1", "f01_flame_fist"], ["fire_strike_3", "f03_twin_inferno"], ["water_strike_2", "w02_ebbing_current"],
			["earth_strike_1", "e01_stone_fist"], ["earth_strike_3", "e03_tectonic_overturn"], ["air_strike_2", "a02_air_dome"],
			["fire_patch", "f04_flame_rampart"], ["fire_vent", "f05_vent"], ["ult_fire", "f06_solar_inferno"],
			["water_surge", "w04_rising_spring"], ["water_draw", "w05_draw"], ["ult_water", "w06_torrential_dominion"],
			["earth_shock", "e04_stone_bastion"], ["earth_fault", "e05_fault"], ["ult_earth", "e06_cataclysm"],
			["air_crosswind", "a04_wandering_cyclone"], ["air_carry", "a05_carry"], ["ult_air", "a06_tempest"],
			["earth_strike_heavy", "eh01_monument_drive"]]:
		var r: Dictionary = L.pick(_s(row[0], 1, 12))
		_expect(r.clip == row[1], "%s plays %s (got %s)" % [row[0], row[1], r.clip])
		_expect(is_equal_approx(r.seconds, 12.0 / 60.0), "%s time is t/60" % row[0])
	# Channels: in, then the loop while active, then out from the first recovery tick.
	var c: Dictionary = L.pick(_s("fire_strike_heavy", 1, 10, 0, "", 5))
	_expect(c.clip == "fh01_in" and is_equal_approx(c.seconds, 10.0 / 60.0), "heavy windup plays the in clip")
	c = L.pick(_s("fire_strike_heavy", 2, 24 + 15, 0, "", 5))
	_expect(c.clip == "fh01_loop" and is_equal_approx(c.seconds, 15.0 / 60.0), "heavy active plays the loop")
	c = L.pick(_s("fire_strike_heavy", 2, 24 + 80, 0, "", 5))
	_expect(c.clip == "fh01_loop" and c.seconds < 1.0 + 1e-6, "the loop wraps by its own length (%.3f)" % c.seconds)
	c = L.pick(_s("fire_strike_heavy", 3, 120, 0, "", 5))
	_expect(c.clip == "fh01_out" and is_equal_approx(c.seconds, 0.0), "recovery starts the out clip at 0")
	c = L.pick(_s("fire_strike_heavy", 3, 125, 0, "", 5))
	_expect(c.clip == "fh01_out" and is_equal_approx(c.seconds, 5.0 / 60.0), "the out clip advances with recovery")
	# A cancel (new serial) starts the next clip at its own beginning, not the old action's tick.
	c = L.pick(_s("dodge", 1, 0, 0, "forward", 6, "fire"))
	_expect(c.clip == "fd01_forward" and c.seconds == 0.0, "fire dodge plays fd01 in its direction from 0")
	c = L.pick(_s("earth_dodge", 1, 3, 300, "left", 7))
	_expect(c.clip == "ed01_left", "earth dodge plays ed01 left")
	c = L.pick(_s("water_dodge", 2, 3, 300, "back", 8))
	_expect(c.clip == "wd01_back", "water dodge plays wd01 back")
	# Strike 1 right after strike 3 uses the chain-end variant where the kit has one.
	L = Logic.new()
	L.pick(_s("earth_strike_3", 1, 5, 0, "", 20))
	L.pick(_s("", 0, 0, 0, "", 0))
	c = L.pick(_s("earth_strike_1", 1, 2, 0, "", 21))
	_expect(c.clip == "e01_from_e03", "e01 after e03 plays e01_from_e03 (got %s)" % c.clip)
	L = Logic.new()
	c = L.pick(_s("earth_strike_1", 1, 2, 0, "", 22))
	_expect(c.clip == "e01_stone_fist", "e01 from cold plays e01_stone_fist")
	# Nothing playing: guard, or the run cycle when the library has one and the player is moving.
	c = L.pick(_s("", 0, 0, 0, "", 0))
	_expect(c.clip == "guard", "idle is guard")
	c = L.pick(_s("", 0, 0, 200.0, "", 0))
	_expect(c.clip == Logic.LOCOMOTION_CLIP, "moving plays the run clip")
	# An action with no clip (placeholder, enemy action) never T-poses.
	c = L.pick(_s("spit", 1, 4, 0, "", 30))
	_expect(c.clip == "guard", "unmapped action falls back to guard")
	# Held channel: the core pins t on the channel tick and counts ct; the pose runs on with t + ct,
	# into the loop, held by hitstop (same ct), and the out clip starts at the release.
	L = Logic.new()
	var pin := 14 + 8 - 1 # fire_strike_heavy channel tick (windup + active - 1)
	c = L.pick(_s("fire_strike_heavy", 2, pin, 0, "", 40, "", 0))
	_expect(c.clip == "fh01_in" and is_equal_approx(c.seconds, pin / 60.0), "held: in clip up to the pin")
	c = L.pick(_s("fire_strike_heavy", 2, pin, 0, "", 40, "", 30))
	_expect(c.clip == "fh01_loop" and is_equal_approx(c.seconds, (pin + 30 - 24) / 60.0), "held: the channel clock carries into the loop (%s %.3f)" % [c.clip, c.seconds])
	var held: Dictionary = L.pick(_s("fire_strike_heavy", 2, pin, 0, "", 40, "", 30))
	_expect(held.seconds == c.seconds, "hitstop or pause (same ct) holds the loop")
	c = L.pick(_s("fire_strike_heavy", 3, pin + 1, 0, "", 40, "", 30))
	_expect(c.clip == "fh01_out" and is_equal_approx(c.seconds, 0.0), "release starts the out clip")
	# Idle and run clocks advance on game ticks (the snapshot's tick), so pause holds them.
	L = Logic.new()
	var i0: Dictionary = L.pick(_s("", 0, 0, 0, "", 0, "", 0, 100.0))
	var i1: Dictionary = L.pick(_s("", 0, 0, 0, "", 0, "", 0, 110.0))
	_expect(is_equal_approx(i1.seconds - i0.seconds, 10.0 / 60.0), "guard breathes with game time (%.3f)" % (i1.seconds - i0.seconds))
	var i2: Dictionary = L.pick(_s("", 0, 0, 0, "", 0, "", 0, 110.0))
	_expect(i2.seconds == i1.seconds, "paused: guard holds")
	var r0: Dictionary = L.pick(_s("", 0, 0, Logic.RUN_SPEED, "", 0, "", 0, 200.0))
	var r1: Dictionary = L.pick(_s("", 0, 0, Logic.RUN_SPEED, "", 0, "", 0, 210.0))
	var r2: Dictionary = L.pick(_s("", 0, 0, Logic.RUN_SPEED / 2.0, "", 0, "", 0, 220.0))
	_expect(r1.clip == "run" and is_equal_approx(r1.seconds - r0.seconds, 10.0 / 60.0), "run cycle advances at its authored speed")
	_expect(is_equal_approx(r2.seconds - r1.seconds, 5.0 / 60.0), "half speed, half the cycle rate (%.3f)" % (r2.seconds - r1.seconds))
	# Reset (world restart, map switch, sandbox): no memory of the old world's chain or clocks.
	L.pick(_s("earth_strike_3", 1, 5, 0, "", 20))
	L.pick(_s("", 0, 0, 0, "", 0))
	L.reset()
	c = L.pick(_s("earth_strike_1", 1, 2, 0, "", 21))
	_expect(c.clip == "e01_stone_fist", "after reset, e01 starts cold (got %s)" % c.clip)
	# A dodge keeps the direction it set off in for its whole instance.
	L = Logic.new()
	L.pick(_s("earth_dodge", 1, 0, 0, "forward", 50))
	c = L.pick(_s("earth_dodge", 1, 1, 300, "left", 50))
	_expect(c.clip == "ed01_left", "the dodge's direction is set by its first motion")
	c = L.pick(_s("earth_dodge", 1, 6, 300, "right", 50))
	_expect(c.clip == "ed01_left", "steering mid-dodge keeps the clip (got %s)" % c.clip)
	c = L.pick(_s("earth_dodge", 1, 1, 300, "back", 51))
	_expect(c.clip == "ed01_back", "a new dodge takes its own direction")
	# Dodge direction against the facing (facing +x on the ground; character-left is -y there).
	_expect(Logic.dodge_dir(Vector2(5, 0), 0.0) == "forward", "lunge along the facing is forward")
	_expect(Logic.dodge_dir(Vector2(-5, 0), 0.0) == "back", "lunge against the facing is back")
	_expect(Logic.dodge_dir(Vector2(0, -5), 0.0) == "left", "lunge to -y with facing +x is left")
	_expect(Logic.dodge_dir(Vector2(0, 5), 0.0) == "right", "lunge to +y with facing +x is right")
	_expect(Logic.dodge_dir(Vector2(0, 5), PI / 2.0) == "forward", "facing +y: a +y lunge is forward")
	_expect(Logic.dodge_dir(Vector2.ZERO, 1.0) == "forward", "no motion defaults to forward")
	_done()


func _s(action: String, phase: int, t: int, speed := 0.0, dir := "", serial := 0, element := "", ct := 0, tick := 0.0) -> Dictionary:
	return {"action": action, "phase": phase, "t": t, "speed": speed, "dir": dir, "serial": serial, "element": element, "ct": ct, "tick": tick}


func _expect(cond: bool, what: String) -> void:
	if not cond:
		ok = false
		print("FAIL: ", what)


func _done() -> void:
	print("ANIM LOGIC %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)
