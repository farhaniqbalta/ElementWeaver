extends Node2D
## M1 feasibility scene: Rust sim -> packed buffer -> one MultiMesh buffer set per frame.
## Toggle "GDScript" to run the same mover sim in GDScript for comparison.

const TICK_HZ := 60
const DT := 1.0 / TICK_HZ
const MAX_CATCHUP_TICKS := 5
const SAMPLE_FRAMES := 600
const JOY_RADIUS := 120.0

var sim # Sim (Rust); untyped so a missing extension gives a clear error, not a parse failure.
var mm := MultiMesh.new()
var accumulator := 0.0
var mover_count := 300
var use_gdscript := false

var frame_ms: PackedFloat32Array = []
var sim_usec := 0.0
var bridge_usec := 0.0
var p50 := 0.0
var p99 := 0.0

# GDScript comparison sim (same rules as game-core World).
var gd_pos := PackedVector2Array()
var gd_vel := PackedVector2Array()
var gd_buf := PackedFloat32Array()

var joy_touch := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO

var label := Label.new()

# Startup benchmark sweep; results go to stdout (device console).
# shortcut: always runs at launch, make it opt-in once a settings menu exists.
const BENCH_PHASES := [[false, 300], [true, 300], [false, 1000], [true, 1000], [false, 3000], [true, 3000], [false, 10000], [true, 10000]]
const BENCH_WARMUP := 1.0
const BENCH_SECONDS := 5.0
var bench_i := -1
var bench_t := 0.0
var bench_sim_sum := 0.0
var bench_buf_sum := 0.0
var bench_n := 0
var bench_lines := PackedStringArray()


func _ready() -> void:
	if not ClassDB.class_exists("Sim"):
		push_error("Sim class missing: run scripts/build-bridge.sh and check elementweaver.gdextension")
		set_process(false)
		return
	sim = ClassDB.instantiate("Sim")
	sim.setup(get_viewport_rect().size, 42)

	var quad := QuadMesh.new()
	quad.size = Vector2(8, 8)
	mm.mesh = quad
	mm.transform_format = MultiMesh.TRANSFORM_2D
	var mmi := MultiMeshInstance2D.new()
	mmi.multimesh = mm
	mmi.modulate = Color(1.0, 0.45, 0.2)
	mmi.show_behind_parent = true # player marker (drawn in _draw) stays on top
	add_child(mmi)

	_build_ui()
	_set_count(mover_count)
	_next_bench_phase()


func _next_bench_phase() -> void:
	bench_i += 1
	if bench_i >= BENCH_PHASES.size():
		bench_lines.append("BENCH done")
		# iOS doesn't route Godot stdout to the devicectl console; pull this file instead.
		var f := FileAccess.open("user://bench.txt", FileAccess.WRITE)
		f.store_string("\n".join(bench_lines) + "\n")
		print("BENCH written to ", ProjectSettings.globalize_path("user://bench.txt"))
		use_gdscript = false
		_set_count(300)
		return
	use_gdscript = BENCH_PHASES[bench_i][0]
	_set_count(BENCH_PHASES[bench_i][1])
	bench_t = 0.0


func _bench_tick(delta: float) -> void:
	if bench_i < 0 or bench_i >= BENCH_PHASES.size():
		return
	bench_t += delta
	if bench_t < BENCH_WARMUP:
		frame_ms.clear()
		bench_sim_sum = 0.0
		bench_buf_sum = 0.0
		bench_n = 0
		return
	bench_sim_sum += sim_usec
	bench_buf_sum += bridge_usec
	bench_n += 1
	if bench_t >= BENCH_WARMUP + BENCH_SECONDS:
		var s := frame_ms.duplicate()
		s.sort()
		bench_lines.append("BENCH %s %s movers=%d frames=%d frame_p50=%.2fms frame_p99=%.2fms sim_avg=%.0fus buffer_avg=%.0fus" % [
			OS.get_model_name(), "gdscript" if use_gdscript else "rust", mover_count, bench_n,
			s[s.size() / 2], s[mini(s.size() - 1, int(s.size() * 0.99))],
			bench_sim_sum / bench_n, bench_buf_sum / bench_n])
		print(bench_lines[-1])
		_next_bench_phase()


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	label.position = Vector2(16, 16)
	label.add_theme_font_size_override("font_size", 22)
	ui.add_child(label)
	var box := HBoxContainer.new()
	box.anchor_left = 1.0
	box.anchor_right = 1.0
	box.offset_left = -520
	box.offset_top = 16
	ui.add_child(box)
	for spec in [["-100", -100], ["+100", 100], ["+500", 500]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(110, 70)
		b.pressed.connect(_set_count.bind(spec[1], true))
		box.add_child(b)
	var t := Button.new()
	t.text = "GDScript"
	t.toggle_mode = true
	t.custom_minimum_size = Vector2(150, 70)
	t.toggled.connect(func(on: bool) -> void: use_gdscript = on)
	box.add_child(t)


func _set_count(n: int, relative := false) -> void:
	mover_count = maxi(0, mover_count + n if relative else n)
	sim.set_mover_count(mover_count)
	sim.step(0) # refresh buffer
	# Mirror Rust's state into the GDScript sim so both modes start equal.
	var buf: PackedFloat32Array = sim.transform_buffer()
	var count: int = sim.instance_count()
	gd_pos.resize(count)
	gd_vel.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in count:
		gd_pos[i] = Vector2(buf[i * 8 + 3], buf[i * 8 + 7])
		var a := rng.randf() * TAU
		gd_vel[i] = Vector2.ZERO if i == 0 else Vector2.from_angle(a) * rng.randf_range(50, 200)
	mm.instance_count = count


func _notification(what: int) -> void:
	# Resume must not fast-forward the sim.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		accumulator = 0.0


func _process(delta: float) -> void:
	_record_frame(delta)
	var input := joy_vec
	if input == Vector2.ZERO:
		input = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	accumulator += delta
	var ticks := int(accumulator / DT)
	if ticks > MAX_CATCHUP_TICKS:
		ticks = MAX_CATCHUP_TICKS
		accumulator = 0.0 # drop backlog instead of spiralling
	else:
		accumulator -= ticks * DT

	if use_gdscript:
		var t0 := Time.get_ticks_usec()
		_gd_step(ticks, input)
		sim_usec = Time.get_ticks_usec() - t0
		t0 = Time.get_ticks_usec()
		mm.buffer = gd_buf
		bridge_usec = Time.get_ticks_usec() - t0
	else:
		sim.set_player_input(input)
		sim.step(ticks)
		sim_usec = sim.last_step_usec()
		var t0 := Time.get_ticks_usec()
		mm.buffer = sim.transform_buffer()
		bridge_usec = Time.get_ticks_usec() - t0

	_bench_tick(delta)
	queue_redraw()
	label.text = "%s | movers %d | FPS %d\nframe p50 %.2f ms  p99 %.2f ms\nsim %.0f us  buffer %.0f us  tick %d" % [
		"GDScript" if use_gdscript else "Rust", mover_count, Engine.get_frames_per_second(),
		p50, p99, sim_usec, bridge_usec, sim.tick()]


func _gd_step(ticks: int, input: Vector2) -> void:
	var size := get_viewport_rect().size
	var n := gd_pos.size()
	gd_vel[0] = input.limit_length(1.0) * 300.0
	for _t in ticks:
		for i in n:
			var p := gd_pos[i] + gd_vel[i] * DT
			var v := gd_vel[i]
			if p.x < 0.0 or p.x > size.x:
				v.x = -v.x
				p.x = clampf(p.x, 0.0, size.x)
			if p.y < 0.0 or p.y > size.y:
				v.y = -v.y
				p.y = clampf(p.y, 0.0, size.y)
			gd_pos[i] = p
			gd_vel[i] = v
	gd_buf.resize(n * 8)
	for i in n:
		var o := i * 8
		gd_buf[o] = 1.0; gd_buf[o + 1] = 0.0; gd_buf[o + 2] = 0.0; gd_buf[o + 3] = gd_pos[i].x
		gd_buf[o + 4] = 0.0; gd_buf[o + 5] = 1.0; gd_buf[o + 6] = 0.0; gd_buf[o + 7] = gd_pos[i].y


func _record_frame(delta: float) -> void:
	frame_ms.append(delta * 1000.0)
	if frame_ms.size() > SAMPLE_FRAMES:
		frame_ms.remove_at(0)
	if Engine.get_process_frames() % 30 == 0:
		var s := frame_ms.duplicate()
		s.sort()
		p50 = s[s.size() / 2]
		p99 = s[mini(s.size() - 1, int(s.size() * 0.99))]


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
	var p: Vector2 = gd_pos[0] if use_gdscript else sim.player_position()
	draw_circle(p, 14.0, Color(0.3, 0.8, 1.0))
	if joy_touch != -1:
		draw_arc(joy_origin, JOY_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.3), 3.0)
		draw_circle(joy_origin + joy_vec * JOY_RADIUS, 30.0, Color(1, 1, 1, 0.4))
