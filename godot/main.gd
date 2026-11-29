extends Node2D
## Debug sandbox: Rust sim owns time and state; this script only feeds input,
## draws the interpolated transform buffer (one MultiMesh upload per frame) and shows stats.

const SAMPLE_FRAMES := 600
const JOY_RADIUS := 120.0

var sim # Sim (Rust); untyped so a missing extension gives a clear error, not a parse failure.
var mm := MultiMesh.new()
var bouncer_count := 300
var event_count := 0

var frame_ms: PackedFloat32Array = []
var sim_usec := 0.0
var bridge_usec := 0.0
var p50 := 0.0
var p99 := 0.0

var joy_touch := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO

var label := Label.new()

# Opt-in benchmark sweep (Bench button). Results -> stdout and user://bench.txt
# (iOS does not route Godot stdout to the devicectl console).
const BENCH_COUNTS := [300, 1000, 3000, 10000]
const BENCH_WARMUP := 1.0
const BENCH_SECONDS := 5.0
var bench_i := -1
var bench_t := 0.0
var bench_sim_per_tick := PackedFloat32Array() # only frames that ran >= 1 tick
var bench_buf := PackedFloat32Array()
var bench_frames := 0
var bench_ticks := 0
var last_ticks := 0
var bench_lines := PackedStringArray()
var bench_run_id := "manual" # set via --bench-id=<id> so scripts can reject stale result files


func _ready() -> void:
	if not ClassDB.class_exists("Sim"):
		push_error("Sim class missing: run scripts/build-bridge.sh and check elementweaver.gdextension")
		set_process(false)
		return
	sim = ClassDB.instantiate("Sim")
	sim.setup(get_viewport_rect().size, 42)
	# Dev cheats only in debug builds or on request; release has no grant path.
	sim.debug_commands = OS.is_debug_build() or "--debug-commands" in OS.get_cmdline_user_args()

	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1) # core transforms scale the unit quad to entity diameter
	mm.mesh = quad
	mm.transform_format = MultiMesh.TRANSFORM_2D
	var mmi := MultiMeshInstance2D.new()
	mmi.multimesh = mm
	mmi.modulate = Color(1.0, 0.45, 0.2)
	mmi.show_behind_parent = true # player ring (drawn in _draw) stays on top
	add_child(mmi)

	_build_ui()
	_set_count(bouncer_count)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bench-id="):
			bench_run_id = arg.trim_prefix("--bench-id=")
	if "--bench" in OS.get_cmdline_user_args():
		_start_bench()


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	label.position = Vector2(16, 16)
	label.add_theme_font_size_override("font_size", 22)
	ui.add_child(label)
	var box := HBoxContainer.new()
	box.anchor_left = 1.0
	box.anchor_right = 1.0
	box.offset_left = -760
	box.offset_top = 16
	ui.add_child(box)
	for spec in [["-100", -100], ["+100", 100], ["+500", 500]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(110, 70)
		b.pressed.connect(_set_count.bind(spec[1], true))
		box.add_child(b)
	for spec in [["Dummy", _spawn_dummy], ["Pulse", _pulse]]:
		var d := Button.new()
		d.text = spec[0]
		d.custom_minimum_size = Vector2(120, 70)
		d.disabled = not sim.debug_commands
		d.pressed.connect(spec[1])
		box.add_child(d)
	var bench := Button.new()
	bench.text = "Bench"
	bench.custom_minimum_size = Vector2(130, 70)
	bench.pressed.connect(_start_bench)
	box.add_child(bench)


func _set_count(n: int, relative := false) -> void:
	bouncer_count = maxi(0, bouncer_count + n if relative else n)
	sim.set_bouncer_count(bouncer_count)


func _spawn_dummy() -> void:
	sim.debug_spawn("dummy", sim.player_position() + Vector2(80, 0))


func _pulse() -> void:
	sim.debug_pulse(150.0, 40) # player damages everything nearby; team filter spares allies


func _notification(what: int) -> void:
	if not sim:
		return
	# Resume never fast-forwards: the core clock clears its backlog on pause.
	if what == NOTIFICATION_APPLICATION_PAUSED:
		sim.set_paused(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		sim.set_paused(false)


func _process(delta: float) -> void:
	_record_frame(delta)
	var input := joy_vec
	if input == Vector2.ZERO:
		input = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	sim.submit_move(input)
	last_ticks = sim.advance(delta)
	sim_usec = sim.last_step_usec()
	event_count += sim.drain_events().size() / 8 # contract v2 EVENT_STRIDE

	var t0 := Time.get_ticks_usec()
	var buf: PackedFloat32Array = sim.transform_buffer()
	if mm.instance_count != buf.size() / 8:
		mm.instance_count = buf.size() / 8 # reallocates; only on population change
	mm.buffer = buf
	bridge_usec = Time.get_ticks_usec() - t0

	_bench_tick(delta)
	queue_redraw()
	label.text = "bouncers %d | FPS %d | tick %d | events %d\nframe p50 %.2f ms  p99 %.2f ms\nsim %.0f us  buffer %.0f us" % [
		bouncer_count, Engine.get_frames_per_second(), sim.tick(), event_count,
		p50, p99, sim_usec, bridge_usec]


func _record_frame(delta: float) -> void:
	frame_ms.append(delta * 1000.0)
	if frame_ms.size() > SAMPLE_FRAMES:
		frame_ms.remove_at(0)
	if Engine.get_process_frames() % 30 == 0:
		var s := frame_ms.duplicate()
		s.sort()
		p50 = s[s.size() / 2]
		p99 = s[mini(s.size() - 1, int(s.size() * 0.99))]


func _start_bench() -> void:
	bench_lines.clear()
	var v := Engine.get_version_info()
	# Header makes every result file self-describing (device, engine, build type, contract).
	bench_lines.append("BENCH-HEADER run_id=%s model=%s os=%s godot=%s build=%s contract=v%d renderer=%s screen_hz=%.0f warmup=%.1fs window=%.1fs" % [
		bench_run_id, OS.get_model_name(), OS.get_name(), v.string, "debug" if OS.is_debug_build() else "release",
		sim.CONTRACT_VERSION, ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		DisplayServer.screen_get_refresh_rate(), BENCH_WARMUP, BENCH_SECONDS])
	print(bench_lines[-1])
	bench_i = -1
	_next_bench_phase()


func _next_bench_phase() -> void:
	bench_i += 1
	if bench_i >= BENCH_COUNTS.size():
		bench_lines.append("BENCH done run_id=%s" % bench_run_id)
		var f := FileAccess.open("user://bench.txt", FileAccess.WRITE)
		f.store_string("\n".join(bench_lines) + "\n")
		print("BENCH written to ", ProjectSettings.globalize_path("user://bench.txt"))
		bench_i = -1
		_set_count(300)
		return
	_set_count(BENCH_COUNTS[bench_i])
	bench_t = 0.0


func _bench_tick(delta: float) -> void:
	if bench_i < 0:
		return
	bench_t += delta
	if bench_t < BENCH_WARMUP:
		frame_ms.clear()
		bench_sim_per_tick.clear()
		bench_buf.clear()
		bench_frames = 0
		bench_ticks = 0
		return
	bench_frames += 1
	bench_ticks += last_ticks
	if last_ticks > 0:
		bench_sim_per_tick.append(sim_usec / last_ticks)
	bench_buf.append(bridge_usec)
	if bench_t >= BENCH_WARMUP + BENCH_SECONDS:
		bench_lines.append("BENCH bouncers=%d frames=%d ticks=%d frame_ms p50=%.2f p99=%.2f max=%.2f | sim_us/tick avg=%.0f p99=%.0f | buffer_us/frame avg=%.0f p99=%.0f" % [
			bouncer_count, bench_frames, bench_ticks,
			_pct(frame_ms, 0.5), _pct(frame_ms, 0.99), _pct(frame_ms, 1.0),
			_avg(bench_sim_per_tick), _pct(bench_sim_per_tick, 0.99),
			_avg(bench_buf), _pct(bench_buf, 0.99)])
		print(bench_lines[-1])
		_next_bench_phase()


func _avg(a: PackedFloat32Array) -> float:
	var t := 0.0
	for x in a:
		t += x
	return t / maxi(a.size(), 1)


func _pct(a: PackedFloat32Array, q: float) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return s[mini(s.size() - 1, int(s.size() * q))]


func _input(event: InputEvent) -> void:
	# Virtual joystick: first touch on the left half of the screen.
	if event is InputEventScreenTouch:
		if event.pressed and joy_touch == -1 and event.position.x < get_viewport_rect().size.x * 0.5:
			joy_touch = event.index
			joy_origin = event.position
			joy_vec = Vector2.ZERO
		elif not event.pressed and event.index == joy_touch:
			joy_touch = -1
			joy_vec = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == joy_touch:
		joy_vec = ((event.position - joy_origin) / JOY_RADIUS).limit_length(1.0)


func _draw() -> void:
	if sim.player_alive():
		draw_arc(sim.player_position(), 18.0, 0, TAU, 32, Color(0.3, 0.8, 1.0), 3.0)
	_draw_health_bars()
	if joy_touch != -1:
		draw_arc(joy_origin, JOY_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.3), 3.0)
		draw_circle(joy_origin + joy_vec * JOY_RADIUS, 30.0, Color(1, 1, 1, 0.4))


## Debug view: health bars for damaged entities only (keeps the per-frame GDScript loop cheap).
## shortcut: uses current (not interpolated) positions; fine for a debug overlay.
func _draw_health_bars() -> void:
	var ints: PackedInt32Array = sim.entity_ints()
	var floats: PackedFloat32Array = sim.entity_floats()
	for i in ints.size() / 6:
		var hp := ints[i * 6 + 4]
		var max_hp := ints[i * 6 + 5]
		if hp >= max_hp:
			continue
		var pos := Vector2(floats[i * 8], floats[i * 8 + 1])
		var r := floats[i * 8 + 7]
		var w := maxf(24.0, r * 2.0)
		var top := pos + Vector2(-w / 2.0, -r - 10.0)
		draw_rect(Rect2(top, Vector2(w, 4)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(top, Vector2(w * float(hp) / max_hp, 4)), Color(0.3, 1.0, 0.4))
