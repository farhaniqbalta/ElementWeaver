extends SceneTree
## M6.4b: the enemies as astral jellies in the real main scene (sandbox, headless, --fixed-fps 60).

var main
var ok := true


func _initialize() -> void:
	var off = load("res://main.tscn").instantiate()
	off.enemy_model = false
	off.character_model = false
	root.add_child(off)
	await _frames(2)
	_expect(off.character_view == null, "--no-enemy-model --no-character mounts no 3D layer")
	off.free()
	# The model switches are independent: enemies without the player's rig, and the rig without enemies.
	for flags in [[false, true], [true, false]]:
		var one = load("res://main.tscn").instantiate()
		one.character_model = flags[0]
		one.enemy_model = flags[1]
		root.add_child(one)
		await _frames(2)
		var cv = one.character_view
		_expect(cv != null and (cv.enemies != null) == flags[1] and (cv.hero != null) == flags[0],
			"character %s, enemies %s: only what was asked for mounts" % flags)
		one.free()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	for i in 1200: # the effects warm-up pauses the sim
		if main.water_view == null or not main.water_view.warming:
			break
		await process_frame
	main.sim.set_player_elements(PackedStringArray(["fire", "water"]))
	main._stop()
	await _frames(3)
	var layer = main.character_view.enemies if main.character_view != null else null
	_expect(layer != null, "the jelly layer mounts in the character view")
	if layer == null:
		_done()
		return
	_expect(layer.live == 0, "no enemies in the empty sandbox (%d)" % layer.live)
	var at: Vector2 = main.sim.player_position()
	for p in [["swarm", Vector2(300, 0)], ["swarm", Vector2(300, 60)], ["rusher", Vector2(300, -60)], ["bulwark", Vector2(360, 0)]]:
		main.sim.call("debug_spawn", p[0], at + p[1])
	await _frames(4)
	_expect(layer.live == 4, "four enemies are drawn as jellies (%d)" % layer.live)
	_expect(layer.layers.heavy.mm.visible_instance_count == 1 and layer.layers.standard.mm.visible_instance_count == 3, "the bulwark uses the heavy body")
	# A defeated swarm starts a dissolve.
	main.sim.call("debug_spawn", "swarm", at + Vector2(70, 0))
	await _frames(3)
	var before: int = layer.dissolving
	# M6.5 made a swarm outlast one strike (48 health): the dev pulse defeats it instead.
	main.sim.call("debug_pulse", 200.0, 1000)
	await _frames(40)
	_expect(layer.dissolving > before, "a defeated enemy dissolves (%d -> %d)" % [before, layer.dissolving])
	# Repeated restarts with dissolves in flight: nothing of the old world survives.
	for round in 3:
		for k in 8:
			main.sim.call("debug_spawn", "swarm", main.sim.player_position() + Vector2.from_angle(k * TAU / 8.0) * 90.0)
		await _frames(3)
		var started: int = layer.dissolving
		main.sim.call("debug_pulse", 140.0, 1000) # kills the ring (and maybe the player)
		await _frames(3)
		_expect(layer.dissolving >= started + 8, "round %d: the ring dissolves (%d)" % [round, layer.dissolving - started])
		main._stop()
		await _frames(1)
		_expect(layer._last.is_empty() or layer.live == 0, "round %d: restart forgets the old enemies" % round)
		_expect(layer.layers.standard.next == 0 and layer._next_mote == 0, "round %d: restart frees the death pools" % round)
		await _frames(2)
		_expect(layer.live == 0, "round %d: the new world starts without jellies (%d)" % [round, layer.live])
	# Mass deaths at 300 and 500: every enemy drawn, the dissolve and mote pools stay their size.
	var pool: int = layer.layers.standard.dmm.instance_count
	var mote_pool: int = layer.motes.instance_count
	for n in [300, 500]:
		for round in 3:
			var placed := 0
			for k in n:
				var ring: float = 140.0 + 24.0 * (k / 40)
				placed += int(main.sim.call("debug_spawn", "swarm", main.sim.player_position() + Vector2.from_angle(k * TAU / 40.0 + (k / 40) * 0.07) * ring))
			await _frames(3)
			_expect(layer.live >= placed - 2, "%d/%d: every enemy is a jelly (%d drawn, %d placed)" % [n, round, layer.live, placed])
			var t0 := Time.get_ticks_usec()
			main._update_character(PackedInt32Array())
			var us := Time.get_ticks_usec() - t0
			var started: int = layer.dissolving
			main.sim.call("debug_pulse", 4000.0, 100000)
			await _frames(4)
			print("JELLY STRESS n=%d round=%d drawn=%d deaths=%d update_us=%d" % [n, round, placed, layer.dissolving - started, us])
			_expect(layer.dissolving - started >= placed - 2, "%d/%d: each death dissolves (%d)" % [n, round, layer.dissolving - started])
			_expect(layer.layers.standard.dmm.instance_count == pool and layer.motes.instance_count == mote_pool, "%d/%d: death pools stay bounded" % [n, round])
			_expect(layer.live == 0, "%d/%d: no body left after the mass death (%d)" % [n, round, layer.live])
	main._stop()
	await _frames(3)
	# Player death: the rig goes, the enemies stay drawn; a restart brings the rig back.
	var v = main.character_view
	await _frames(2)
	_expect(v.hero.visible and v.visible, "the player's rig shows in a fresh world")
	for k in 30: # a ring of rushers defeats the standing player (the core has no friendly fire to do it faster)
		main.sim.call("debug_spawn", "rusher", main.sim.player_position() + Vector2.from_angle(k * TAU / 30.0) * 120.0)
	var dead := false
	for f in 3600:
		await process_frame
		if not main.sim.player_alive():
			dead = true
			break
	if _expect(dead, "the player can be defeated for the check"):
		await _frames(2)
		_expect(not v.hero.visible, "a dead player's rig is hidden")
		_expect(v.visible and layer.live > 0, "the enemies are still drawn after the player's death (%d)" % layer.live)
		main._stop()
		await _frames(3)
		_expect(v.hero.visible and v.visible, "a restart brings the rig back")
	_done()


func _slot(name: String) -> int:
	for i in main.sim.slot_count():
		if main.sim.slot_name(i) == name:
			return i
	return -1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		ok = false
		printerr("JELLY MAIN FAIL: ", what)
	return cond


func _done() -> void:
	print("JELLY MAIN %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)
