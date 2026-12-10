extends SceneTree
## Fire VFX in the real main scene (sandbox, dev build), headless, run with --fixed-fps 60:
## 1. --no-fire-vfx (fire_vfx off before _ready) builds no Fire layer.
## 2. A strike that lands shows one F01; the combo's F03 heat patch burns; Flame Rampart's field has its wall.
## 3. A held heavy streams Dragon's Breath; a dodge fires the Flame Jet.
## 4. Once all fire has burnt out the overlay idles.
## 5. A world change during a held heavy clears every flame and mark.

var main
var ok := true


func _initialize() -> void:
	var off = load("res://main.tscn").instantiate()
	off.fire_vfx = false
	root.add_child(off)
	await _frames(2)
	_expect(off.water_view == null or off.water_view.fire == null, "--no-fire-vfx: no Fire layer")
	off.free()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	main.sim.set_player_elements(PackedStringArray(["fire", "air"]))
	main._stop()
	await _frames(2)
	await _check_combo_and_fields()
	await _check_heavy_and_dodge()
	await _check_idle()
	await _check_world_change()
	print("FIRE MAIN %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("FIRE MAIN FAIL: ", what)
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


func _fire() -> Node3D:
	return main.water_view.fire


func _keys(prefix: String) -> Array:
	return _fire().effects.keys().filter(func(k) -> bool: return k is String and k.begins_with(prefix))


## Whether a live field of this name has a Fire effect of this kind.
func _field_has(name: String, kind: String) -> bool:
	var r: PackedFloat32Array = main.feedback.fields
	for i in r.size() / 14:
		if main.field_names.get(int(r[i * 14 + 2]), "") == name:
			var e: Dictionary = _fire().effects.get(Vector2i(int(r[i * 14]), int(r[i * 14 + 1])), {})
			if e.get("kind", "") == kind:
				return true
	return false


func _check_combo_and_fields() -> void:
	main.sim.call("debug_spawn", "dummy", main.sim.player_position() + Vector2(70, 0))
	await _frames(2)
	await _press("strike", Vector2(1, 0), 2)
	await _frames(20) # strike_1 chain window opens at 22 (M6.4a)
	_expect(_keys("combo:1:").size() == 1, "a landed strike shows one F01 (%d)" % _keys("combo:1:").size())
	await _press("strike", Vector2(1, 0), 2)
	await _frames(38) # strike_2 chain window opens at 42
	await _press("strike", Vector2(1, 0), 2)
	var burning := false
	var f03 := false
	for f in 150: # M6.1d: the patch arrives when the F03 wave ends
		await process_frame
		f03 = f03 or _keys("combo:3:").size() == 1
		burning = burning or _field_has("heat_patch", "mark")
	_expect(f03 and burning, "the combo's F03 heat patch burns")
	await _frames(60)
	await _press("control", Vector2(0, 1), 2)
	var wall := false
	for f in 30:
		await process_frame
		wall = wall or _field_has("flame_rampart", "wall")
	_expect(wall, "Flame Rampart's field has its wall")
	await _frames(60)


func _check_heavy_and_dodge() -> void:
	main.sim.submit_slot_press(_slot("strike"), Vector2(0, -1))
	# The hold upgrade's lead-in, then the heavy's windup from the pack: it commits on its first active tick.
	var live := false
	for f in 90:
		await process_frame
		live = _fire().effects.has("breath") and _fire().effects.breath.node._state == _fire().effects.breath.node.LIVE
		if live:
			break
	_expect(live, "a held heavy streams")
	await _frames(40) # held well past the old fixed cut-off
	_expect(_fire().effects.has("breath"), "the held torrent keeps streaming")
	main.sim.submit_slot_release(_slot("strike"))
	await _frames(40)
	_expect(not _fire().effects.has("breath"), "the torrent ends")
	await _press("dodge", Vector2(-1, 0), 2)
	await _frames(3)
	_expect(_fire().effects.has("jet"), "a dodge fires the Flame Jet")
	await _frames(30)
	_expect(not _fire().effects.has("jet"), "the jets cut out")


func _check_idle() -> void:
	for f in 900:
		await process_frame
		if not main.water_view.rect.visible:
			break
	_expect(_fire().count() == 0 and not main.water_view.rect.visible, "idle after the fire (%d)" % _fire().count())


func _check_world_change() -> void:
	main.sim.submit_slot_press(_slot("strike"), Vector2(1, 0))
	await _frames(20)
	_expect(_fire().flame.flames.size() > 0, "the heavy burns before the change")
	main._update_water(1.0 / 60.0)
	main.sim.start_sandbox(main.MAP, 7)
	main._after_world_change()
	_expect(_fire().count() == 0 and _fire().flame.flames.is_empty() and _fire().flame.marks.is_empty(), "world change clears Fire (%d)" % _fire().count())
