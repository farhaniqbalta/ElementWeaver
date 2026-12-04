extends SceneTree
## Dev capture (not part of check.sh; needs a window): runs the main scene on the
## horde500_fw workload, whose player alternates Fire and Water combos, and saves frames
## while the Water 08 effect is live to the given folder.
## godot --path godot -s res://tests/water_capture.gd -- --out=/abs/dir [--no-water-vfx]

var main: Node
var out := "user://water_capture"
var frame := 0
var saved := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	call_deferred("_begin")


func _begin() -> void:
	main.sim.start_workload("horde500_fw", 42)
	main._after_world_change() # player key, map, styles: as main's own bench start
	main.mode = "bench"


func _process(_delta: float) -> bool:
	frame += 1
	var live: bool = main.water_view != null and main.water_view.effect_count() > 0
	var clock: float = main.water_chain._clock
	# Early W01 frames (the water must be at the caster's right palm) and a spread of the rest.
	var lo := 0.0
	var hi := 999.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--clock="): # e.g. --clock=28-80: only that part of the chain
			lo = float(a.trim_prefix("--clock=").get_slice("-", 0))
			hi = float(a.trim_prefix("--clock=").get_slice("-", 1))
	if live and saved < 24 and clock >= lo and clock <= hi and (clock < 3.0 or frame % 3 == 0):
		var img := root.get_texture().get_image()
		img.save_png("%s/water_%03d_t%05.1f.png" % [out, saved, clock])
		saved += 1
	return saved >= 24 or frame > 3000
