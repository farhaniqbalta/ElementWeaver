extends SceneTree
## Dev capture (not part of check.sh; needs a window): W04 Rising Spring, then W05 Draw of
## that pool, in the sandbox; then the W06 ultimate on the ult500_fw workload. Saves frames
## to --out=/abs/dir. godot --path godot -s res://tests/water_abilities_capture.gd -- --out=/abs/dir

var main: Node
var out := "user://water_abilities"
var frame := 0
var phase := "sandbox"
var saved := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


func _slot(name: String) -> int:
	for i in main.sim.slot_count():
		if main.sim.slot_name(i) == name:
			return i
	return -1


func _save(tag: String) -> void:
	root.get_texture().get_image().save_png("%s/%s_%03d.png" % [out, tag, saved])
	saved += 1


func _process(_delta: float) -> bool:
	frame += 1
	if frame == 2:
		main.equip_old_moves() # M6.5a: these cast the pre-spell element moves (main is ready now)
	var sim = main.sim
	if phase == "sandbox":
		if frame == 5 and sim.element_name(sim.player_active_element()) != "water":
			sim.submit_cycle_element()
		if frame == 30:
			sim.submit_slot_press(_slot("control"), Vector2(0.4, 0.0))
		if frame == 32:
			sim.submit_slot_release(_slot("control"))
		if frame == 110:
			sim.submit_slot_press(_slot("manipulate"), Vector2(1.0, 0.0))
		if frame == 112:
			sim.submit_slot_release(_slot("manipulate"))
		if frame in [34, 40, 50, 70, 108, 116, 124, 132, 140, 150, 170, 200]:
			_save("w04w05_f%d" % frame)
		if frame == 220:
			sim.start_workload("ult500_fw", 42)
			main._after_world_change()
			main.mode = "bench"
			phase = "ult"
			frame = 0
		return false
	if main.water_view.storms().size() > 0 and frame % 20 == 0 and saved < 30:
		_save("w06_f%d" % frame)
	return saved >= 30 or frame > 3000
