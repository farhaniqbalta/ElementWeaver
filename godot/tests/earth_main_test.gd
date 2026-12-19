extends SceneTree
## Earth VFX in the real main scene (sandbox, dev build), headless, run with --fixed-fps 60:
## 1. A Stone Bastion cast shows its wall on the live field, along it.
## 2. A strike shows its effect; Cataclysm's eruptions land on the game's craters.
## 3. A world change clears every Earth effect.
## 4. --no-earth-vfx (earth_vfx off before _ready) builds no Earth layer.

var main
var ok := true


func _initialize() -> void:
	var off = load("res://main.tscn").instantiate()
	off.earth_vfx = false
	root.add_child(off)
	await _frames(2)
	_expect(off.water_view == null or off.water_view.earth == null, "--no-earth-vfx: no Earth layer")
	off.free()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.equip_old_moves() # M6.5a: these cast the pre-spell element moves
	await _frames(3)
	main.sim.set_player_elements(PackedStringArray(["earth", "air"]))
	main._stop()
	await _frames(2)
	await _check_bastion()
	await _check_fault()
	await _check_hit_and_heavy()
	await _check_strike_and_cataclysm()
	await _check_jump()
	_check_world_change()
	print("EARTH MAIN %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("EARTH MAIN FAIL: ", what)
		ok = false
	return cond


func _slot(name: String) -> int:
	for i in main.sim.slot_count():
		if main.sim.slot_name(i) == name:
			return i
	return -1


## Live records of one phenomenon: [{key, pos, angle}].
func _fields(name: String) -> Array:
	var out := []
	var r: PackedFloat32Array = main.feedback.fields
	for i in r.size() / 14:
		if main.field_names.get(int(r[i * 14 + 2]), "") == name:
			out.append({"key": Vector2i(int(r[i * 14]), int(r[i * 14 + 1])), "pos": Vector2(r[i * 14 + 4], r[i * 14 + 5]), "angle": r[i * 14 + 12]})
	return out


func _check_bastion() -> void:
	main.sim.submit_slot_press(_slot("control"), Vector2(1, 0.5))
	await _frames(2)
	main.sim.submit_slot_release(_slot("control"))
	await _frames(14)
	var walls := _fields("stone_bastion")
	if not _expect(walls.size() == 1, "one stone_bastion field (%d)" % walls.size()):
		return
	var wall: Node3D = main.water_view.earth.effect_for(walls[0].key)
	if not _expect(wall != null, "the wall effect is on the field"):
		return
	var w: Vector2 = walls[0].pos
	var end := wall.to_global(Vector3(3.3, 0, 0))
	var d := Vector2.from_angle(walls[0].angle)
	_expect(Vector2(end.x, end.z).distance_to((w + d * 130) / 64.0) < 0.3 or Vector2(end.x, end.z).distance_to((w - d * 130) / 64.0) < 0.3,
		"the wall's end sits on the field's end (%s, field %s)" % [Vector2(end.x, end.z) * 64.0, w])
	await _frames(160)


## Earth Fault: the core's rupture field (named by the cast's action serial, contract v9)
## shows one Fault, on that field.
func _check_fault() -> void:
	main.sim.submit_slot_press(_slot("manipulate"), Vector2(1, 0))
	await _frames(2)
	main.sim.submit_slot_release(_slot("manipulate"))
	await _frames(16)
	var lines := _fields("fault_line")
	_expect(lines.size() == 1 and _count("fault") == 1 and main.water_view.earth.effect_for(lines[0].key) != null,
		"a Fault cast shows one Fault on its rupture (%d fields, %d effects)" % [lines.size(), _count("fault")])
	await _frames(80)


## Earth effects of one kind live in the overlay.
func _count(kind: String, prefix := "") -> int:
	var n := 0
	for key in main.water_view.earth.effects:
		var e: Dictionary = main.water_view.earth.effects[key]
		if e.kind == kind and (prefix == "" or (key is String and key.begins_with(prefix))):
			n += 1
	return n


## A strike that lands (hitstop) shows one Stone Fist; a held heavy's monument settles into
## one wall (the core respawns it as a new field id).
func _check_hit_and_heavy() -> void:
	main.sim.call("debug_spawn", "dummy", main.sim.player_position() + Vector2(70, 0))
	await _frames(2)
	main.sim.submit_slot_press(_slot("strike"), Vector2(1, 0))
	await _frames(2)
	main.sim.submit_slot_release(_slot("strike"))
	await _frames(20)
	_expect(_count("strike", "strike:1:") == 1, "a landed strike shows one Stone Fist (%d)" % _count("strike", "strike:1:"))
	await _frames(60)
	main.sim.submit_slot_press(_slot("strike"), Vector2(0, -1))
	await _frames(20)
	main.sim.submit_slot_release(_slot("strike"))
	var walls := 0
	for f in 160:
		await process_frame
		if not _fields("monument_wall").is_empty():
			walls += 1
			if walls == 5:
				var drives := []
				for key in main.water_view.earth.effects:
					if main.water_view.earth.effects[key].kind == "monument":
						drives.append(main.water_view.earth.effects[key].node)
				_expect(drives.size() == 1 and drives[0]._state == drives[0].WALL, "the settled monument is one wall (%d)" % drives.size())
	_expect(walls >= 5, "the monument settled (%d)" % walls)
	await _frames(200)


func _check_strike_and_cataclysm() -> void:
	main.sim.submit_slot_press(_slot("strike"), Vector2(0, 1))
	await _frames(2)
	main.sim.submit_slot_release(_slot("strike"))
	await _frames(4)
	var strikes := 0
	for key in main.water_view.earth.effects:
		if key is String and key.begins_with("strike:1:"):
			strikes += 1
	_expect(strikes == 1, "the strike shows Stone Fist (%d)" % strikes)
	await _frames(40)
	# Fill the meter on a dummy, then cast the ultimate.
	main.sim.call("debug_spawn", "dummy", main.sim.player_position() + Vector2(60, 0))
	await _frames(2)
	for i in 3:
		main.sim.debug_pulse(120.0, 50)
		await _frames(2)
	_expect(main.sim.player_meter_fraction() >= 1.0, "meter full (%s)" % main.sim.player_meter_fraction())
	main.sim.submit_slot_press(_slot("ultimate"), Vector2(-1, -0.4))
	await _frames(2)
	main.sim.submit_slot_release(_slot("ultimate"))
	var worst := 0.0
	var checked := 0
	var matched := {}
	for f in 200:
		await process_frame
		var cata := _fields("cataclysm")
		if cata.is_empty():
			continue
		var fx: Node3D = main.water_view.earth.effect_for(cata[0].key)
		if fx == null:
			continue
		for crater in _fields("crater"):
			if matched.has(crater.key):
				continue
			var best := INF
			for cluster in fx.get_children():
				if cluster.scene_file_path.ends_with("stone_spikes.tscn"):
					best = minf(best, Vector2(cluster.global_position.x, cluster.global_position.z).distance_to(crater.pos / 64.0) * 64.0)
			matched[crater.key] = true
			worst = maxf(worst, best)
			checked += 1
	_expect(checked >= 8, "craters checked (%d)" % checked)
	_expect(worst < 12.0, "every eruption on its crater (worst %.1f px)" % worst)


## M6.1d: the Earth dodge lifts the player's pawn (and its stand-in) and sets it down.
func _check_jump() -> void:
	await _frames(60)
	_expect(main.lift == 0.0 and main.lifted == -1, "on the ground before the jump")
	var peak := 0.0
	var right_pawn := true
	main.sim.submit_slot_press(_slot("dodge"), Vector2(-1, 0))
	main.sim.submit_slot_release(_slot("dodge"))
	for i in 24:
		await process_frame
		peak = maxf(peak, main.lift)
		if main.lifted >= 0:
			var at := Vector2(main.pawn_buffer[main.lifted * main.MM_STRIDE + 3], main.pawn_buffer[main.lifted * main.MM_STRIDE + 7])
			right_pawn = right_pawn and at.distance_to(main.sim.player_position()) < 30.0
	_expect(peak > 20.0, "the pawn rises (peak %.1f px)" % peak)
	_expect(right_pawn, "the lifted instance is the player's pawn")
	await _frames(30)
	_expect(main.lift == 0.0 and main.lifted == -1, "back on the ground")
	main.sim.submit_slot_press(_slot("dodge"), Vector2(1, 0))
	main.sim.submit_slot_release(_slot("dodge"))
	await _frames(6)
	_expect(main.lift > 0.0, "mid-jump")
	main.sim.start_sandbox(main.MAP, 7)
	main._after_world_change()
	await _frames(2)
	_expect(main.lift == 0.0, "a world change lands it")
	main.sim.set_player_elements(PackedStringArray(["earth", "air"]))
	await _frames(2)


func _check_world_change() -> void:
	main.sim.submit_slot_press(_slot("control"), Vector2(1, 0))
	main._update_water(1.0 / 60.0)
	main.sim.start_sandbox(main.MAP, 7)
	main._after_world_change()
	_expect(main.water_view.earth.count() == 0, "world change clears Earth (%d)" % main.water_view.earth.count())
