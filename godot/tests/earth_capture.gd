extends SceneTree
## Dev capture (not part of check.sh; needs a window and the dev build): every Earth move in
## the sandbox with a few dummies, saving frames to --out=/abs/dir.
##   godot --path godot -s res://tests/earth_capture.gd -- --out=/abs/dir

var main: Node
var out := "user://earth_capture"
var frame := 0

# frame -> [slot, aim, hold frames]
const PRESSES := {
	30: ["strike", Vector2(1, 0), 2], 45: ["strike", Vector2(1, 0), 2], 60: ["strike", Vector2(1, 0), 2],
	130: ["control", Vector2(1, 0.3), 2], 300: ["manipulate", Vector2(1, -0.2), 2],
	400: ["strike", Vector2(0, 1), 20], 650: ["dodge", Vector2(-1, 0.4), 2], 720: ["ultimate", Vector2(1, 0.2), 2],
}
const SAVES := {
	"combo": [36, 40, 44, 50, 56, 64, 70, 80, 95], "bastion": [142, 150, 165, 250, 285],
	"fault": [312, 320, 330, 360, 400], "monument": [405, 415, 425, 440, 470, 520, 600, 640],
	"leap": [652, 656, 660, 664, 675], "cataclysm": [745, 770, 800, 840, 880, 920],
}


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


func _process(_delta: float) -> bool:
	frame += 1
	if frame == 2:
		main.equip_old_moves() # M6.5a: these cast the pre-spell element moves (main is ready now)
	var sim = main.sim
	if frame == 3:
		sim.set_player_elements(PackedStringArray(["earth", "air"]))
		main._stop()
	if frame == 8:
		var at: Vector2 = sim.player_position()
		for p in [Vector2(160, 0), Vector2(220, 60), Vector2(200, -80), Vector2(0, 220), Vector2(300, 40)]:
			sim.call("debug_spawn", "dummy", at + p)
	if frame in [690, 700, 710]:
		sim.debug_pulse(400.0, 60)
	if PRESSES.has(frame):
		var p: Array = PRESSES[frame]
		sim.submit_slot_press(_slot(p[0]), p[1])
	for f in PRESSES:
		if frame == f + PRESSES[f][2]:
			sim.submit_slot_release(_slot(PRESSES[f][0]))
	for tag in SAVES:
		if frame in SAVES[tag]:
			root.get_texture().get_image().save_png("%s/%s_f%03d.png" % [out, tag, frame])
	return frame > 930
