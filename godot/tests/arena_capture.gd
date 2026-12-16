extends SceneTree
## Dev capture for the Arena 04 layer (not part of check.sh; needs a window, no Rust bridge):
## mounts arena_view.gd alone under the game's ground transform, frames fixed ground spots at the
## game zoom and one overview, saves a still of each at a fixed frame, and reports the stage's
## build time and the 3D viewport's measured CPU/GPU render time. Compare two builds by running
## both with the same --fixed-fps and size and diffing the stills.
##   godot --path godot --rendering-method mobile --fixed-fps 60 --resolution 1366x1024 -s res://tests/arena_capture.gd -- --out=/abs/dir [--shots=spawn,overview]

const ARENA_VIEW := preload("res://arena/arena_view.gd")
const GROUND_TO_VIEW := Transform2D(Vector2(0.707107, 0.353553), Vector2(-0.707107, 0.353553), Vector2.ZERO) # main.gd
const WARM := 8 # frames before a shot: pipelines compiled, timings settled
const MEASURE := 8 # frames averaged per shot
# Ground spots in world px (1 m = 100 px), at the game zoom, and one overview.
const ALL_SHOTS := [
	["spawn", Vector2(3600, 2400), 1.2],
	["lab_player", Vector2(5450, 2900), 1.2], # arena_stage.player: the petals' box, a stream
	["sea_south", Vector2(4300, 4250), 1.2], # off the south rim: mostly the cloud bed (the march's worst case)
	["rim_north", Vector2(3300, 600), 1.2], # far rim: tall trees, arches
	["rim_west", Vector2(1650, 1200), 1.2], # west rim, an islet and the open sky
	["overview", Vector2(3600, 2400), 0.16],
]

var out := "user://arena_capture"
var SHOTS := ALL_SHOTS
var view: Node
var world := Node2D.new()
var camera := Camera2D.new()
var shot := 0
var frame := 0
var cpu := 0.0
var gpu := 0.0
var report := []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--shots="):
			var names := a.trim_prefix("--shots=").split(",")
			SHOTS = ALL_SHOTS.filter(func(s): return s[0] in names)
	DirAccess.make_dir_recursive_absolute(out)
	world.transform = GROUND_TO_VIEW
	root.add_child(world)
	world.add_child(camera)
	view = ARENA_VIEW.new()
	world.add_child(view)
	view.mount(world)
	view.set_active(true)
	RenderingServer.viewport_set_measure_render_time(view.viewport.get_viewport_rid(), true)


func _process(_delta: float) -> bool:
	if report.is_empty(): # build cost: a second stage, timed while the tree runs, then dropped
		var holder := Node3D.new()
		root.add_child(holder)
		var t0 := Time.get_ticks_usec()
		holder.add_child(ARENA_VIEW.STAGE.instantiate())
		report.append("build %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
		holder.free()
	var s: Array = SHOTS[shot]
	camera.zoom = Vector2.ONE * s[2]
	camera.position = GROUND_TO_VIEW * s[1]
	camera.force_update_scroll()
	view.sync_camera(root.get_canvas_transform() * world.transform, root.get_visible_rect().size, root.size)
	frame += 1
	if frame > WARM:
		var rid: RID = view.viewport.get_viewport_rid()
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	if frame == WARM + MEASURE:
		root.get_texture().get_image().save_png("%s/%s.png" % [out, s[0]])
		report.append("%-13s cpu %6.2f ms  gpu %7.2f ms" % [s[0], cpu / MEASURE, gpu / MEASURE])
		shot += 1
		frame = 0
		cpu = 0.0
		gpu = 0.0
		if shot == SHOTS.size():
			for line in report:
				print("ARENA_CAPTURE ", line)
			return true
	return false
