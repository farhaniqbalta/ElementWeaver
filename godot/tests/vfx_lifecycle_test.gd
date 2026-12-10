extends SceneTree
## VFX lifecycle stress in the real main scene (sandbox, dev build), headless, --fixed-fps 60.
## Every element's moves cast again and again (combos, held heavies, dodges, control,
## manipulate, ultimates, element swaps), then with a world change mid-cast and a pause; after
## casting stops and dissipation completes, every effect is gone, the overlay renders nothing
## and the overlay's nodes are back to their baseline. Prints the measured counts.

var main
var ok := true
var peak := {}
# Windowed runs (recording, video memory): the game pauses when its window loses focus
# (main.gd), which would freeze every effect. Count it, and resume except while this
# harness holds its own pause.
var focus_lost := 0
var holding := false
var resume := false # set_paused clears input, so resume once per focus loss, never every frame


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	root.focus_exited.connect(_on_focus_lost)
	await _frames(3)
	for pair in [["fire", "water"], ["earth", "air"], ["water", "earth"], ["air", "fire"]]:
		await _stress(pair)
	await _overlap()
	await _reset_mid_cast()
	await _pause_mid_cast()
	print("VFX LIFECYCLE peak %s (window focus lost %d times, resumed)" % [_fmt(peak), focus_lost])
	_teardown()
	print("VFX LIFECYCLE %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _on_focus_lost() -> void:
	focus_lost += 1
	resume = true


func _frames(n: int) -> void:
	for i in n:
		await process_frame
		if resume and not holding:
			resume = false
			main.sim.set_paused(false)
		_sample()


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("VFX LIFECYCLE FAIL: ", what)
		ok = false
	return cond


func _slot(name: String) -> int:
	for i in main.sim.slot_count():
		if main.sim.slot_name(i) == name:
			return i
	return -1


func _press(slot: String, aim: Vector2, hold: int) -> void:
	main.sim.submit_slot_press(_slot(slot), aim)
	await _frames(hold)
	main.sim.submit_slot_release(_slot(slot))


## The overlay's node count and every driver's live and dissipating effects.
func _counts() -> Dictionary:
	var v = main.water_view
	var c := {"nodes": _tree(v), "earth": v.earth.count(), "air": v.air.count(), "fire": v.fire.count(),
		"flames": v.fire.flame.flames.size(), "marks": v.fire.flame.marks.size(), "balls": v.fire.flame.balls.size(),
		"water": v.fields.count() + v.effect_count(), "rendering": int(v.rect.visible) + int(v.ground_rect.visible) + int(v.fire.flame.layer.visible),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT), "resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"vram_mb": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)} # 0 headless
	if v.motion != null:
		c.bolts = v.motion.raging._bolts.size() if v.motion.raging != null else 0
		c.splashes = v.motion.raging._splashes.size() if v.motion.raging != null else 0
		c.pools = v.motion.ski._pools.size() if v.motion.ski != null else 0
	return c


func _tree(n: Node) -> int:
	var k := 1
	for child in n.get_children():
		k += _tree(child)
	return k


func _sample() -> void:
	var c := _counts()
	for key in c:
		peak[key] = maxi(peak.get(key, 0), c[key])


func _fmt(c: Dictionary) -> String:
	var parts := []
	for key in c:
		parts.append("%s=%d" % [key, c[key]])
	return " ".join(parts)


func _fill_meter() -> void:
	main.sim.call("debug_spawn", "dummy", main.sim.player_position() + Vector2(60, 0))
	await _frames(2)
	for i in 3:
		main.sim.debug_pulse(120.0, 50)
		await _frames(2)


## One element's whole kit, `rounds` times.
func _kit(rounds: int) -> void:
	var aims := [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0.3), Vector2(0.4, -1)]
	for r in rounds:
		var aim: Vector2 = aims[r % aims.size()]
		for k in 3: # the combo
			await _press("strike", aim, 2)
			await _frames(10)
		await _frames(20)
		await _press("strike", aim, 60) # a held heavy
		await _frames(30)
		for k in 3: # repeated dodges
			await _press("dodge", -aim, 2)
			await _frames(18)
		await _press("control", aim, 2)
		await _frames(40)
		await _press("manipulate", aim, 2)
		await _frames(40)
		await _fill_meter()
		await _press("ultimate", aim, 2)
		await _frames(90)


func _settle(frames: int) -> void:
	await _frames(frames)


func _stress(pair: Array) -> void:
	main.sim.set_player_elements(PackedStringArray(pair))
	main._stop()
	await _frames(30)
	var base := _counts()
	for swap in 2:
		await _kit(3)
		main.sim.submit_cycle_element()
		await _frames(2)
	await _kit(1)
	var busy := _counts()
	await _settle(1200)
	var after := _counts()
	# Retained, not leaked: the Water motion driver (Raging Current, Water Ski) is built on
	# first use and kept for the world; a second round must not grow anything.
	var kept: int = _tree(main.water_view.motion) if main.water_view.motion != null else 0
	await _kit(2)
	await _settle(1200)
	var again := _counts()
	print("VFX LIFECYCLE %s base   %s" % ["+".join(pair), _fmt(base)])
	print("VFX LIFECYCLE %s busy   %s" % ["+".join(pair), _fmt(busy)])
	print("VFX LIFECYCLE %s after  %s (water motion driver kept: %d nodes)" % ["+".join(pair), _fmt(after), kept])
	print("VFX LIFECYCLE %s again  %s" % ["+".join(pair), _fmt(again)])
	_check_back(pair, base, after, kept)
	_check_back(pair, after, again, 0)
	_expect(again.resources <= after.resources and again.objects <= after.objects + 8,
		"%s: a second round grows resources %d -> %d, objects %d -> %d" % [pair, after.resources, again.resources, after.objects, again.objects])


## After dissipation: no effect left, nothing rendering, the overlay's nodes at baseline.
func _check_back(what, base: Dictionary, after: Dictionary, kept := 0) -> void:
	var d: Dictionary = main.water_view.diagnostics()
	_expect(d.live == 0 and d.dissipating == 0 and d.passes == 0, "%s: diagnostics after dissipation: %s" % [what, d])
	for key in ["earth", "air", "fire", "flames", "marks", "balls", "water", "rendering", "bolts", "splashes", "pools"]:
		_expect(after.get(key, 0) == 0, "%s: %s left after dissipation (%d)" % [what, key, after.get(key, 0)])
	_expect(after.nodes <= base.nodes + kept, "%s: overlay nodes %d -> %d (kept %d)" % [what, base.nodes, after.nodes, kept])
	_expect(after.orphans <= base.orphans, "%s: orphan nodes %d -> %d" % [what, base.orphans, after.orphans])


## World changes (encounter resets) in the middle of held casts and live fields.
func _reset_mid_cast() -> void:
	main.sim.set_player_elements(PackedStringArray(["fire", "earth"]))
	main._stop()
	await _frames(30)
	var base := _counts()
	for i in 6:
		await _press("control", Vector2(1, 0), 2)
		await _frames(20)
		main.sim.submit_slot_press(_slot("strike"), Vector2(0, 1)) # held heavy, never released
		await _frames(25)
		main._restart()
		await _frames(2)
		main.sim.submit_slot_release(_slot("strike"))
		main.sim.submit_cycle_element()
	await _settle(600)
	var after := _counts()
	print("VFX LIFECYCLE resets after  %s" % _fmt(after))
	_check_back("resets", base, after)


## Pause holds effects (no dissipation while paused); resume lets them finish.
func _pause_mid_cast() -> void:
	main.sim.set_player_elements(PackedStringArray(["air", "water"]))
	main._stop()
	await _frames(30)
	var base := _counts()
	await _press("strike", Vector2(1, 0), 60)
	await _frames(40) # the heavy's recovery no longer cancels into control (M6.4a)
	await _press("control", Vector2(0, 1), 2)
	await _frames(40) # crosswind windup 34 (M6.4a)
	main.sim.set_paused(true)
	holding = true
	var held := _counts()
	var paused: Dictionary = main.water_view.diagnostics()
	_expect(paused.live + paused.dissipating > 0 and paused.peak.nodes >= paused.nodes, "diagnostics see the held effects (%s)" % paused)
	await _frames(300)
	var still := _counts()
	_expect(still.air == held.air and still.water == held.water, "pause holds effects (%s -> %s)" % [_fmt(held), _fmt(still)])
	holding = false
	main.sim.set_paused(false)
	await _settle(1200)
	var after := _counts()
	print("VFX LIFECYCLE pause after  %s" % _fmt(after))
	_check_back("pause", base, after)


## Overlapping persistent Fire: two Flame Ramparts burning while a held Dragon's Breath streams
## for 5 s and Flame Jets fire; the shared flame pool must not starve the Ramparts' fire.
func _overlap() -> void:
	main.sim.set_player_elements(PackedStringArray(["fire", "air"]))
	main._stop()
	await _frames(30)
	var flame = main.water_view.fire.flame
	var dropped: int = flame.dropped
	var refused: int = flame.dropped_hazard
	await _press("control", Vector2(1, 0), 2)
	await _frames(40)
	await _press("control", Vector2(1, 0.4), 2)
	await _frames(40)
	var hazards := 0 # the Ramparts' own fire before the breath
	for i in 30:
		await _frames(1)
		hazards = maxi(hazards, flame.hazard_live)
	main.sim.submit_slot_press(_slot("strike"), Vector2(1, 0))
	var top := 0
	var low := 1 << 30 # the Ramparts' fire while the breath streams
	for i in 300:
		await _frames(1)
		top = maxi(top, flame.flames.size())
		if i >= 60:
			low = mini(low, flame.hazard_live)
	main.sim.submit_slot_release(_slot("strike"))
	for k in 4:
		await _press("dodge", Vector2(0, 1), 2)
		await _frames(18)
		top = maxi(top, flame.flames.size())
	print("VFX LIFECYCLE overlap flames peak %d of %d+%d; decorative refused %d; Rampart fire %d before the breath, at least %d during it (burning down with age); hazard puffs starved %d"
		% [top, flame.MAX_FLAME, flame.HAZARD_RESERVE, flame.dropped - dropped, hazards, low, flame.dropped_hazard - refused])
	_expect(flame.dropped_hazard == refused, "no hazard flame starved by a saturating breath (%d)" % (flame.dropped_hazard - refused))

	await _settle(1200)
	_check_back("overlap", _counts(), _counts())


## Scene teardown: freeing the main scene leaves no orphan nodes behind.
func _teardown() -> void:
	main.free()
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	print("VFX LIFECYCLE teardown orphans %d objects %d resources %d" % [orphans, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)])
	_expect(orphans == 0, "teardown leaves %d orphan nodes" % orphans)
