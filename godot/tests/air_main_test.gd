extends SceneTree
## Air VFX in the real main scene (sandbox, dev build), headless, run with --fixed-fps 60:
## 1. --no-air-vfx (air_vfx off before _ready) builds no Air layer.
## 2. A strike that lands shows one Wind Sweep; Crosswind's cyclone has its effect on the field.
## 3. A held heavy shows the torrent, gone after the release; a dodge rides the sphere.
## 4. A world change during a held heavy clears every Air effect.

var main
var ok := true


func _initialize() -> void:
	var off = load("res://main.tscn").instantiate()
	off.air_vfx = false
	root.add_child(off)
	await _frames(2)
	_expect(off.water_view == null or off.water_view.air == null, "--no-air-vfx: no Air layer")
	off.free()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	main.sim.set_player_elements(PackedStringArray(["air", "earth"]))
	main._stop()
	await _frames(2)
	await _check_strike_and_cyclone()
	await _check_heavy_and_dodge()
	_check_world_change()
	print("AIR MAIN %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("AIR MAIN FAIL: ", what)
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


func _keys(prefix: String) -> Array:
	return main.water_view.air.effects.keys().filter(func(k) -> bool: return k is String and k.begins_with(prefix))


func _check_strike_and_cyclone() -> void:
	main.sim.call("debug_spawn", "dummy", main.sim.player_position() + Vector2(70, 0))
	await _frames(2)
	await _press("strike", Vector2(1, 0), 2)
	await _frames(30) # strike windup 17 (M6.4a)
	_expect(_keys("veil:1:").size() == 1, "a landed strike shows one Wind Sweep (%d)" % _keys("veil:1:").size())
	await _frames(80)
	await _press("control", Vector2(0, 1), 2)
	var found := false
	var fits := false
	var air_view = main.water_view.air
	_expect(air_view.air_root.scale.y < air_view.air_root.scale.x, "Air effects use a lower vertical scale")
	for f in 60: # crosswind windup 34 (M6.4a)
		await process_frame
		var r: PackedFloat32Array = main.feedback.fields
		for i in r.size() / 14:
			if main.field_names.get(int(r[i * 14 + 2]), "") == "cyclone":
				var view: Node3D = air_view.effect_for(Vector2i(int(r[i * 14]), int(r[i * 14 + 1])))
				if view != null:
					found = true
					fits = is_equal_approx(view.scale.x * air_view.LAB, r[i * 14 + 8])
	_expect(found, "Crosswind's cyclone has its effect")
	_expect(fits, "Cyclone's visual footprint follows the live field radius")
	await _frames(240)


func _check_heavy_and_dodge() -> void:
	main.sim.submit_slot_press(_slot("strike"), Vector2(0, -1))
	await _frames(24) # strike_1 lead-in + heavy windup 22 (M6.4a)
	_expect(main.water_view.air.effect_for("breath") != null, "a held heavy shows the torrent")
	main.sim.submit_slot_release(_slot("strike"))
	await _frames(70)
	_expect(_keys("breath").is_empty(), "the torrent is gone after the release (%s)" % [_keys("breath")])
	await _press("dodge", Vector2(-1, 0), 2)
	await _frames(4)
	_expect(main.water_view.air.effect_for("sphere") != null, "a dodge rides the sphere")
	await _frames(60)
	main.sim.submit_slot_press(_slot("strike"), Vector2(1, 0))
	await _frames(25)


func _check_world_change() -> void:
	main._update_water(1.0 / 60.0)
	main.sim.start_sandbox(main.MAP, 7)
	main._after_world_change()
	_expect(main.water_view.air.count() == 0, "world change clears Air (%d)" % main.water_view.air.count())
