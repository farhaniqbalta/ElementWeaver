extends Node2D
## M4 horde slice (debug presentation). The Rust sim owns time and state; this script feeds
## input, follows the player with a camera over the map world, draws the interpolated
## transform buffer (one MultiMesh upload per frame), and offers fixture selection, quick
## repeat and an unpressured end panel. Placeholder visuals only.

# Rotate the arena by 45 degrees and compress depth to a 2:1 ground grid.
const GROUND_TO_VIEW := Transform2D(Vector2(0.707107, 0.353553), Vector2(-0.707107, 0.353553), Vector2.ZERO)
const WALL_HEIGHT := 56.0
const PILLAR_HEIGHT := 72.0

const SAMPLE_FRAMES := 600
const JOY_RADIUS := 120.0
# Snapshot strides (docs/contracts/snapshot-v9.md); MultiMesh 2D transform + colour.
const INT_STRIDE := 12
const FLOAT_STRIDE := 11
const EVENT_STRIDE := 8
const MM_STRIDE := 12
const PHASE_WINDUP := 1
const PHASE_ACTIVE := 2
const EV_SPAWNED := 0
const EV_DESPAWNED := 1
const EV_DAMAGED := 2
const EV_DIED := 3
const EV_ACTION_STARTED := 4
const EV_FIELD_SPAWNED := 6
const EV_FIELD_ENDED := 7
const EV_MANIPULATE := 10
const EV_OFFER_ENDED := 12
const TOOLBAR_BOTTOM := 148.0 # two rows of dev buttons
const OFFER_STRIDE := 5
const OFFER_BLINK_TICKS := 300 # an orb blinks during its last 5 s
const ARENA_VIEW := preload("res://arena/arena_view.gd")
# Arena 04 (M6.3): the meadow is the default map since M6.4c (the owner plays it from the iPad's home screen,
# which cannot pass launch arguments). --graybox brings back the graybox map; test scripts (-s) keep it unless
# they pass --arena, so their graybox-framed checks are unchanged.
var ARENA_ON := "--arena" in OS.get_cmdline_user_args() or (not "--graybox" in OS.get_cmdline_user_args()
	and not ("-s" in OS.get_cmdline_args() or "--script" in OS.get_cmdline_args()))
var MAP := "meadow" if ARENA_ON else "graybox"
const SLOT_KEYS := {"strike": KEY_J, "control": KEY_K, "manipulate": KEY_L, "dodge": KEY_SPACE, "ultimate": KEY_U, "ranged": KEY_I, "heavy": KEY_O}
# Placeholder visual table (presentation data, not gameplay): archetype name -> colour.
const JELLY_KINDS: Dictionary = preload("res://enemy/jelly_layer.gd").KINDS # the archetypes the jelly layer draws: only their discs are hidden
const ARCHETYPE_COLORS := {
	"player": Color(0.3, 0.8, 1.0), "bench_player": Color(0.3, 0.8, 1.0),
	"swarm": Color(1.0, 0.58, 0.2), "rusher": Color(0.95, 0.15, 0.4), "bulwark": Color(0.72, 0.5, 0.3), "spitter": Color(0.55, 0.9, 0.35),
	"carrier_fire": Color(0.72, 0.5, 0.3), "carrier_water": Color(0.72, 0.5, 0.3), "carrier_earth": Color(0.72, 0.5, 0.3), "carrier_air": Color(0.72, 0.5, 0.3),
	"dummy": Color(0.6, 0.6, 0.6), "bouncer": Color(1.0, 0.45, 0.2)}


## Joystick drawn in screen space (the world camera moves).
class Joy extends Node2D:
	var active := false
	var origin := Vector2.ZERO
	var vec := Vector2.ZERO

	func _draw() -> void:
		if active:
			draw_arc(origin, 120.0, 0, TAU, 48, Color(1, 1, 1, 0.3), 3.0)
			draw_circle(origin + vec * 120.0, 30.0, Color(1, 1, 1, 0.4))


var sim # Sim (Rust); untyped so a missing extension gives a clear error, not a parse failure.
var mm := MultiMesh.new()
var field_mm := MultiMesh.new() # phenomena (M5): one instanced draw, below actors
var event_count := 0

var frame_ms: PackedFloat32Array = []
var sim_usec := 0.0
var bridge_usec := 0.0
var snapshot_usec := 0.0
var p50 := 0.0
var p99 := 0.0

var joy_touch := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO
var joy := Joy.new()

var label := Label.new()
var dev_box := HFlowContainer.new() # the dev toolbar (M6.5: hidden unless Settings > Dev tools)
var settings_box := HBoxContainer.new()
# M6.5a spell slots: the dev Spell book equips any spell on Control, Manipulate or Ultimate.
# M6.5c: slots first: tap a slot tile, then a spell card; old moves in a collapsed section.
const SPELL_SLOTS := ["control", "manipulate", "ultimate"]
const SPELL_BOOK := [["void", "Void", "air"], ["water_sphere", "Water Sphere", "water"], ["lightning", "Lightning", "lightning"],
		["absolute_zero", "Absolute Zero", "ice"], ["pressure_beam", "Pressure Beam", "water"], ["fire_meteor", "Fire Meteor", "fire"],
		["boulder", "Gathering Boulder", "earth"], ["star_pillar", "Star Pillar", "fire"]] # action, name, element
## The pre-M6.5a moves (following the active element), kept for revision.
const OLD_MOVES := [["control_placeholder", "Old Control", ""], ["manipulate_placeholder", "Old Manipulate", ""]]
const BOOK_COLORS := {"lightning": Color(1.0, 0.95, 0.45), "ice": Color(0.7, 0.9, 1.0), "": Color(0.6, 0.6, 0.6)} # beyond the pad's elements
var spells := PackedStringArray(["void", "water_sphere", "lightning"]) # per SPELL_SLOTS
var spell_book := PanelContainer.new()
var book_tiles: Array[Button] = [] # one per SPELL_SLOTS
var book_cards := {} # action -> Button
var book_slot := 0 # the selected tile
var old_toggle: Button
var old_box := HFlowContainer.new()
var settings_button: Button
var dev_button: Button
var pad := preload("res://action_pad.gd").new()
# Water 08 lab effect over the player's Water combo (presentation only); off with
# the user arg --no-water-vfx.
var water_vfx := not ("--no-water-vfx" in OS.get_cmdline_user_args())
# Earth lab effects (design 2026-12-05-earth-vfx) on the same overlay; off with --no-earth-vfx.
var earth_vfx := not ("--no-earth-vfx" in OS.get_cmdline_user_args())
# Air lab effects (design 2026-12-05-air-vfx) on the same overlay; off with --no-air-vfx.
var air_vfx := not ("--no-air-vfx" in OS.get_cmdline_user_args())
var character_model := not ("--no-character" in OS.get_cmdline_user_args()) # the player's 3D character (M6.4a)
var enemy_model := not ("--no-enemy-model" in OS.get_cmdline_user_args()) # enemies as astral jellies (M6.4b)
var archetype_names: Array = []
var character_view: CanvasLayer
const HeroPose := preload("res://character/hero_pose.gd")
const ActionTiming := preload("res://vfx/action_timing.gd")
var hero_element := -1 # the player's active element last frame: a change starts the swap gesture
var hero_swap_at := -1.0 # game clock (s) of the last swap / hit on the player, -1 none
var hero_hit_at := -1.0
var hero_speed := 0.0 # last frame's speed and clock, for the glide's acceleration lean
var hero_accel := 0.0
var hero_clock := -1.0
var character_index := -1 # pawn instance drawn as the 3D character this frame, -1 none
var character_foot := Vector2.ZERO
# Fire 14-17 lab effects over every Fire move (presentation only); off with --no-fire-vfx.
var fire_vfx := not ("--no-fire-vfx" in OS.get_cmdline_user_args())
var spell_vfx := not ("--no-spell-vfx" in OS.get_cmdline_user_args()) # M6.5b: the lab's effects on the spells
var big_hits := false # Settings: the spells' freezes, impact frames, white flash and zoom (players default on)
var freeze_left := 0.0 # ticks of hitstop left: the sim is not advanced meanwhile (input is kept, unlike a pause)
var raw_ticks := 0.0 # real time in ticks, running through a freeze: the effects' impact frames count it
var screen_pass: ColorRect # the spells' full-screen pass (screen.gdshader), under the HUD
var water_view: CanvasLayer
var arena_view: Node # the Arena 04 layer, only on the meadow (default; not with --graybox)
var pillar_height := PILLAR_HEIGHT # view px; the arena map's ruin columns are taller
var field_names := {} # phenomenon def -> name
var water_caster := Vector2.ZERO # last known player position, kept when the player is gone
var crest_hidden := false # tide_crest placeholder hidden while the Water 08 breaker shows
# Drawn by the W04-W06 effects while they are on (their fields still act).
const WATER_VFX_FIELDS := ["spring_pool", "rain_pool", "flood_water", "torrent", "wake", "ski_pool", "water_bolt", "water_shot", "water_shot_big", "water_shot_burst", "steam", "wet_ground", "mud_trench"]
const EARTH_VFX_FIELDS := ["stone_bastion", "fault_line", "cataclysm", "crater", "monument", "monument_wall", "earth_shot", "earth_shot_big", "earth_shot_burst", "magma_seam", "mud_trench"]
const FIRE_VFX_FIELDS := ["fire_wave", "heat_patch", "ember_patch", "flame_rampart", "inferno_front", "fire_shot", "fire_shot_big", "fire_shot_burst", "magma_seam", "steam", "wet_ground"] # M6.4f: a fusion shows when either element's effects are on
const SPELL_VFX_FIELDS := ["void", "water_sphere_fly_1", "water_sphere_fly_2", "water_sphere_fly_3", "lightning_fly_1", "lightning_fly_2", "lightning_fly_3", "scorch_1", "scorch_2", "scorch_3", "absolute_zero", "pressure_beam_line", "beam_cut", "fire_meteor_fall", "boulder_drop_1", "boulder_drop_2", "boulder_drop_3", "star_pillar_star"]
const AIR_VFX_FIELDS := ["cyclone", "tempest", "heaven_breath", "air_shot", "air_shot_big", "air_shot_burst"] # gale_column keeps its shape: Carry can move it off A03's column
var water_chain = preload("res://vfx/water/water_chain.gd").new()
var water_tick_frac := 0.0
var player_serial := -1 # the player's latest action instance (contract v9), -1 none yet
var feedback := preload("res://feedback.gd").new()
var camera := Camera2D.new()
var arena := Node2D.new()
var cover := Node2D.new()
var pawn_buffer := PackedFloat32Array() # this frame's pawn MultiMesh buffer, for the VFX stand-ins
# The Earth dodge is a jump: the player's pawn instance rises `lift` view px (presentation only).
const EARTH_FX := preload("res://vfx/earth/earth_fx.gd")
const LEAP := preload("res://vfx/earth/seismic_leap.gd")
const LEAP_PEAK := 50.0
var lifted := -1 # pawn instance in the air, -1 none
var lift := 0.0
var pawn_material := ShaderMaterial.new()
var key_slots := {} # keycode -> slot index
var colliders: Array = []
var spawn_points := {}

# Session state: fixture/pressure choice, run outcome and the unpressured end panel.
var fixtures := PackedStringArray()
var pressures := PackedStringArray()
var fixture := ""
var pressure := "default"
var seed := 42
var mode := "encounter" # encounter | sandbox | bouncers | bench
var run_start_tick := 0
var run_over := false
var end_panel := PanelContainer.new()
var end_label := Label.new()
var pressure_button: Button
var select_button: Button
var hold_button: Button
var strike_hold := 0 # M6 comparison: 0 = hold for heavy, 1 = hold to repeat
const HOLD_NAMES := ["heavy", "repeat"]
var carrier_elements := {} # archetype index -> element its orb carries
# Latest snapshot, for the world overlays in _draw.
var last_ints := PackedInt32Array()
var last_floats := PackedFloat32Array()
var shake_button: Button
var big_button: Button
var simple_button: Button # M6.4e: one attack button (on), or Strike, Ranged and Heavy (off)
var pair_button: Button
# Sandbox/testing pair choice (M5b six-pair check); applies on restart.
const PAIRS := [["fire", "water"], ["fire", "earth"], ["fire", "air"], ["water", "earth"], ["water", "air"], ["earth", "air"]]
var pair_index := 0
# Accessibility: camera shake intensity (motion sensitivity). Saved in user settings.
const SHAKE_STEPS := [1.0, 0.5, 0.25, 0.0]
const SETTINGS_PATH := "user://settings.cfg"
var manipulate_select := 0 # M5a comparison: 0 = S1 ray then point, 1 = S2 point then point
var show_nav := false
var show_spawns := false
var bouncer_count := 0

# Per-run playtest telemetry (appended to user://playtest_runs.txt at run end).
var tele := {}
var player_key := Vector2i(-1, -1)
var rusher_arch := -1
var lunge_action := -1
var dodge_action := -1
var player_action_hits := -1 # hits by the player's current action; -1 = none running
var player_action_kills := 0 # defeats credited to the player during that action
var rusher_keys := {} # Vector2i -> true for live rushers, from spawn/despawn events

# Touch diagnostics and input-to-active latency (ADR 0004 revisit trigger).
var touches := {}
var touch_peak := 0
var lat_pending_usec := -1
var lat_samples := PackedFloat32Array()

# Benchmarks. Legacy bouncer sweep (M1-M3b baseline) or horde workloads (spec v0).
const BENCH_COUNTS := [300, 1000, 3000, 10000]
const BENCH_WARMUP := 1.0
const BENCH_SECONDS := 5.0
const HORDE_WORKLOADS := ["horde300", "horde500", "concentrated300", "dense", "dense_designed", "overlap", "concentrated_force", "horde500_fw", "horde500_ea", "ult500_fw", "ult500_ea"]
# Quick sweep: only workloads whose content changed since the last device run (the M4
# workloads are unchanged and already measured), one health-bar mode. ~50 s.
# Quick mode runs only what changed since the last device run (spec v9: the four meadow
# workloads, plus horde500 as an unchanged regression reference). Run them on the default meadow and with
# --graybox, and with --no-water-vfx --no-earth-vfx --no-air-vfx --no-fire-vfx, to compare.
const QUICK_WORKLOADS := ["horde500", "meadow300", "meadow500", "meadow_walls300", "meadow_walls500"]
var bench_quick := false
const HORDE_WARMUP := 3.0
const HORDE_SECONDS := 20.0
var bench_mode := "legacy"
var bench_phases: Array = [] # legacy: counts; horde: [workload, health_bars]
var bench_i := -1
var bench_t := 0.0
var bench_sim_per_tick := PackedFloat32Array()
var bench_buf := PackedFloat32Array()
var bench_snap := PackedFloat32Array()
var bench_fb := PackedFloat32Array()
var bench_events := PackedFloat32Array()
var bench_live := PackedFloat32Array()
var bench_char := PackedFloat32Array() # µs a frame posing the hero and building the jelly buffers (M6.4b)
var bench_gpu := PackedFloat32Array() # ms a frame of GPU render: the screen plus the 3D views
var bench_jellies := PackedFloat32Array()
var bench_workloads: Array = [] # --bench-workloads=a,b: run only these (changed configs first)
var character_usec := 0
var bench_frame_ms := PackedFloat32Array() # whole window (frame_ms is a rolling 600-frame HUD buffer)
var bench_dropped0 := 0
var bench_frames := 0
var bench_ticks := 0
var bench_nav0 := {}
var last_ticks := 0
var bench_lines := PackedStringArray()
var bench_run_id := "manual"


func _ready() -> void:
	if not ClassDB.class_exists("Sim"):
		push_error("Sim class missing: run scripts/build-bridge.sh and check elementweaver.gdextension")
		set_process(false)
		return
	sim = ClassDB.instantiate("Sim")
	RenderingServer.set_default_clear_color(Color(0.042, 0.055, 0.078))
	transform = GROUND_TO_VIEW
	pad.view_to_ground = GROUND_TO_VIEW.affine_inverse()
	arena.z_index = -3
	arena.draw.connect(_draw_arena)
	add_child(arena)
	cover.z_index = -1
	cover.draw.connect(_draw_cover)
	add_child(cover)
	var colors := PackedColorArray()
	for i in sim.archetype_count():
		var c: Color = ARCHETYPE_COLORS.get(sim.archetype_name(i), Color.WHITE)
		if enemy_model and JELLY_KINDS.has(sim.archetype_name(i)):
			c.a = 0.0 # drawn by the jelly layer instead
			feedback.self_flashing[i] = true # and it flashes them itself (M6.4c): no 2D hit ring
		colors.append(c)
		archetype_names.append(sim.archetype_name(i))
		var drops: String = sim.archetype_offer(i)
		if drops != "":
			carrier_elements[i] = drops
		if sim.archetype_name(i) == "rusher":
			rusher_arch = i
	sim.set_archetype_colors(colors)
	for a in 64:
		var n: String = sim.action_name(a)
		if n == "":
			break
		if n == "rusher_lunge":
			lunge_action = a
		elif n == "dodge":
			dodge_action = a

	# Ground fields sit between the arena floor and the cover.
	var fquad := QuadMesh.new()
	fquad.size = Vector2(1, 1)
	field_mm.mesh = fquad
	field_mm.transform_format = MultiMesh.TRANSFORM_2D
	field_mm.use_colors = true
	field_mm.use_custom_data = true # pattern kind, fade, drawing (set before instance_count)
	var fmmi := MultiMeshInstance2D.new()
	fmmi.multimesh = field_mm
	fmmi.z_index = -2
	var fmat := ShaderMaterial.new()
	fmat.shader = preload("res://field.gdshader")
	fmmi.material = fmat
	add_child(fmmi)
	_set_field_styles()

	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1) # core transforms scale the unit quad to entity diameter
	mm.mesh = quad
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true # per-archetype colour (set before instance_count)
	var mmi := MultiMeshInstance2D.new()
	mmi.multimesh = mm
	# shortcut: pawns overlap in slot order, sort the draw buffer by projected depth if dense fights need it.
	pawn_material.shader = preload("res://disc.gdshader")
	pawn_material.set_shader_parameter("ground_axis", GROUND_TO_VIEW.x)
	pawn_material.set_shader_parameter("cover_heights", Vector2(WALL_HEIGHT, pillar_height))
	mmi.material = pawn_material
	mmi.show_behind_parent = true # world overlays drawn in _draw stay on top
	add_child(mmi)

	fixtures = sim.encounter_names() # bench_* encounters are hidden, so the default list never shows the meadow
	if ARENA_ON:
		fixtures.append("bench_meadow_swarm")
	pressures = sim.pressure_names()
	if character_model or enemy_model:
		character_view = preload("res://character/character_view.gd").new()
		character_view.enemy_model = enemy_model
		character_view.hero_enabled = character_model
		add_child(character_view) # under the effects layer, over the 2D world
		if enemy_model:
			character_view.enemies.set_archetypes(archetype_names)
	if water_vfx or earth_vfx or air_vfx or fire_vfx or spell_vfx:
		water_view = preload("res://vfx/water/water_view.gd").new()
		add_child(water_view) # before the UI layer: drawn under the HUD
		if water_vfx:
			water_view.mount_ground(self)
		if earth_vfx:
			water_view.enable_earth()
		if air_vfx:
			water_view.enable_air()
		if fire_vfx:
			water_view.enable_fire()
		water_view.enable_fusion(water_view.FUSION.EFFECTS.keys().filter(_vfx_hides))
		if spell_vfx:
			water_view.enable_spells()
	if ARENA_ON:
		arena_view = ARENA_VIEW.new()
		add_child(arena_view)
		arena_view.mount(self)
	var screen_layer := CanvasLayer.new() # over the world and the overlay, under the HUD (tree order)
	add_child(screen_layer)
	screen_pass = ColorRect.new()
	screen_pass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen_pass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_pass.material = ShaderMaterial.new()
	screen_pass.material.shader = preload("res://vfx/spells/screen.gdshader")
	screen_pass.visible = false
	screen_layer.add_child(screen_pass)
	screen_layer.add_to_group("spell_screen") # M6.5d: Absolute Zero's frozen pane draws here too
	_build_ui()
	var names := PackedStringArray()
	for i in sim.slot_count():
		names.append(sim.slot_name(i))
		if SLOT_KEYS.has(names[i]):
			key_slots[SLOT_KEYS[names[i]]] = i
	pad.setup(names, get_viewport_rect().size)
	pad.slot_pressed.connect(_on_slot_pressed)
	pad.slot_aimed.connect(func(slot: int, aim: Vector2) -> void: sim.submit_slot_aim(slot, aim))
	pad.slot_released.connect(_on_slot_released)
	pad.slot_cancelled.connect(func(_slot: int) -> void: sim.submit_clear_input())
	pad.swap_pressed.connect(_swap)
	pad.offer_chosen.connect(func(serial: int, index: int) -> void: sim.submit_accept_offer(serial, index))
	$UI.add_child(pad)
	$UI.add_child(joy)
	camera.top_level = true
	camera.zoom = Vector2(1.2, 1.2)
	add_child(camera)
	add_child(feedback)
	feedback.setup(sim, camera, pad)
	feedback.shake_scale = _load_setting("shake_scale", 1.0)
	_set_dev_tools(_load_setting("dev_tools", 0.0) > 0.0)
	var cfg := ConfigFile.new()
	# Test scripts get the defaults, not the spells last picked on this machine.
	if get_tree().get_script() == null and cfg.load(SETTINGS_PATH) == OK:
		var saved = cfg.get_value("dev", "spells", spells)
		if saved is PackedStringArray and saved.size() == SPELL_SLOTS.size():
			for i in SPELL_SLOTS.size():
				_equip(i, saved[i], false)
	_update_shake_button()
	# A test script (-s) starts from the default, whatever this machine has saved.
	set_simple(get_tree().get_script() != null or _load_setting("simple_attack", 1.0) > 0.0)
	# Test scripts start with Big hits off, so a cast's freeze never shifts their timing; freeze tests turn it on.
	big_hits = get_tree().get_script() == null and _load_setting("big_hits", 1.0) > 0.0
	_update_big_button()

	var args := OS.get_cmdline_user_args()
	var first := fixtures[0] if not fixtures.is_empty() else ""
	if arena_view != null:
		first = "bench_meadow_swarm"
	for arg in args:
		if arg.begins_with("--fixture="): # playtest/dev convenience: start on a fixture
			first = arg.trim_prefix("--fixture=")
		if arg.begins_with("--bench-id="):
			bench_run_id = arg.trim_prefix("--bench-id=")
		elif arg.begins_with("--bench-workloads="):
			bench_workloads = Array(arg.trim_prefix("--bench-workloads=").split(","))
		elif arg.begins_with("--bench-mode="):
			bench_mode = arg.trim_prefix("--bench-mode=")
			if bench_mode == "quick":
				bench_mode = "horde"
				bench_quick = true
	if "--bench" in args and bench_mode == "firstcast":
		_first_cast_bench()
	elif "--bench" in args:
		_start_bench()
	else:
		_start_fixture(first)
	if water_view != null:
		_warm_up()


## Prepares every effect behind a loading cover, the game paused, so no first cast stalls.
func _warm_up() -> void:
	var cover := ColorRect.new()
	cover.color = Color(0.04, 0.04, 0.07)
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	var text := Label.new()
	text.text = "Loading…"
	text.add_theme_font_size_override("font_size", 28)
	text.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cover.add_child(text)
	$UI.add_child(cover)
	sim.set_paused(true)
	var started := Time.get_ticks_msec()
	await water_view.warm_up()
	bench_lines.append("BENCH warmup ms=%d" % (Time.get_ticks_msec() - started)) # bench results only
	sim.set_paused(false)
	cover.free()


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	ui.name = "UI"
	add_child(ui)
	label.position = Vector2(16, TOOLBAR_BOTTOM + 8)
	label.add_theme_font_size_override("font_size", 18)
	ui.add_child(label)
	# M6.5: players see the element chooser and Settings; the dev tools sit behind Settings > Dev tools.
	var bar := VBoxContainer.new()
	bar.position = Vector2(16, 12)
	ui.add_child(bar)
	var top := HBoxContainer.new()
	bar.add_child(top)
	pair_button = _button(top, "Pair: Fire/Water", _cycle_pair)
	settings_button = _button(top, "Settings", func() -> void: settings_box.visible = not settings_box.visible)
	settings_box.visible = false
	top.add_child(settings_box)
	shake_button = _button(settings_box, "Shake", _cycle_shake)
	big_button = _button(settings_box, "Big hits: on", _toggle_big_hits)
	simple_button = _button(settings_box, "Simple: on", _toggle_simple)
	dev_button = _button(settings_box, "Dev tools: off", func() -> void: _set_dev_tools(not dev_box.visible, true))
	var box := dev_box # wraps: the dev toolbar is wider than the screen
	box.custom_minimum_size.x = get_viewport_rect().size.x - 32.0
	bar.add_child(box)
	for f in fixtures:
		_button(box, f.trim_prefix("bench_").capitalize(), _start_fixture.bind(f))
	pressure_button = _button(box, "Pressure: default", _cycle_pressure)
	_button(box, "Restart", _restart)
	_button(box, "Sandbox", _stop)
	_button(box, "Nav", func() -> void: show_nav = not show_nav)
	_button(box, "Spawns", func() -> void: show_spawns = not show_spawns)
	select_button = _button(box, "Select: S1", _cycle_select)
	hold_button = _button(box, "Hold: Heavy", _cycle_hold)
	_button(box, "Bench", _start_bench)
	_button(box, "Spell book", _toggle_book)
	for spec in [["Dummy", _spawn_dummy], ["Pulse", _pulse]]:
		var b := _button(box, spec[0], spec[1])
		b.disabled = not sim.has_debug_commands() # compiled in only with build-bridge.sh --dev
	_build_spell_book(ui)

	# End panel: outcome plus three equal, unhurried choices (no timer, no score).
	end_panel.visible = false
	end_panel.anchor_left = 0.5
	end_panel.anchor_top = 0.5
	end_panel.offset_left = -230
	end_panel.offset_top = -90
	var v := VBoxContainer.new()
	end_label.add_theme_font_size_override("font_size", 26)
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(end_label)
	var row := HBoxContainer.new()
	_button(row, "Repeat", _restart)
	_button(row, "Change setup", func() -> void: end_panel.visible = false)
	_button(row, "Stop", _stop)
	v.add_child(row)
	end_panel.add_child(v)
	ui.add_child(end_panel)


func _build_spell_book(parent: Node) -> void:
	spell_book.visible = false
	spell_book.set_anchors_preset(Control.PRESET_CENTER)
	spell_book.grow_horizontal = Control.GROW_DIRECTION_BOTH
	spell_book.grow_vertical = Control.GROW_DIRECTION_BOTH
	parent.add_child(spell_book)
	var rows := VBoxContainer.new()
	spell_book.add_child(rows)
	var top := HBoxContainer.new()
	rows.add_child(top)
	for i in SPELL_SLOTS.size():
		var tile := _button(top, "", _select_slot.bind(i))
		tile.toggle_mode = true
		tile.custom_minimum_size = Vector2(220, 72)
		book_tiles.append(tile)
	_button(top, "Close", func() -> void: spell_book.visible = false)
	var cards := HFlowContainer.new()
	cards.custom_minimum_size.x = 4 * 212.0
	rows.add_child(cards)
	for entry in SPELL_BOOK:
		_book_card(cards, entry)
	old_toggle = _button(rows, "▸ Old moves (for revision)", func() -> void:
		old_box.visible = not old_box.visible
		old_toggle.text = ("▾" if old_box.visible else "▸") + " Old moves (for revision)")
	old_box.visible = false
	old_box.custom_minimum_size.x = cards.custom_minimum_size.x
	rows.add_child(old_box)
	for entry in OLD_MOVES:
		_book_card(old_box, entry)
	_refresh_book()


func _book_card(parent: Control, entry: Array) -> void:
	var card := _button(parent, "", func() -> void: _equip(book_slot, entry[0]))
	card.toggle_mode = true
	card.custom_minimum_size = Vector2(200, 96)
	card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var colour: Color = pad.ELEMENT_COLORS.get(entry[2], BOOK_COLORS.get(entry[2], Color.WHITE))
	for state in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
		card.add_theme_color_override(state, colour)
	book_cards[entry[0]] = card


func _toggle_book() -> void:
	spell_book.visible = not spell_book.visible
	_refresh_book()


func _select_slot(index: int) -> void:
	book_slot = index
	_refresh_book()


## A card: its name and the other slots it is on; element and point/charge; cooldown (from the pack).
func _card_text(action: String) -> String:
	var entry: Array = []
	for e in SPELL_BOOK + OLD_MOVES:
		if e[0] == action:
			entry = e
	var on := ""
	for i in SPELL_SLOTS.size():
		if i != book_slot and spells[i] == action:
			on += " " + String(SPELL_SLOTS[i]).left(1).to_upper()
	var info: Dictionary = sim.spell_info(action)
	return "%s %s\n%s · %s\n%d s" % [entry[1], on, entry[2] if entry[2] != "" else "old",
		"charge" if info.get("charge", false) else String(info.get("aim", "")), roundi(info.get("cooldown", 0) / 60.0)]


## Equip `action` on spell slot `index` (0 = Control); saved, and kept in later worlds.
func _equip(index: int, action: String, save := true) -> void:
	if not sim.set_player_spell(_slot_index(SPELL_SLOTS[index]), action):
		_refresh_book() # a tap already flipped the card's toggle: put the marks back
		return
	spells[index] = action
	if save:
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS_PATH)
		cfg.set_value("dev", "spells", spells)
		cfg.save(SETTINGS_PATH)
	_refresh_book()


func _refresh_book() -> void:
	for i in book_tiles.size():
		book_tiles[i].text = "%s\n%s" % [String(SPELL_SLOTS[i]).capitalize(), _spell_label(spells[i])]
		book_tiles[i].set_pressed_no_signal(i == book_slot)
	for action in book_cards:
		book_cards[action].text = _card_text(action)
		book_cards[action].set_pressed_no_signal(spells[book_slot] == action)


## Old moves on all three spell slots (tests and benches of the pre-M6.5a moves); not saved.
func equip_old_moves() -> void:
	for i in SPELL_SLOTS.size():
		sim.set_player_spell(_slot_index(SPELL_SLOTS[i]), ["control_placeholder", "manipulate_placeholder", "ultimate"][i])


func _slot_index(slot_name: String) -> int:
	for i in sim.slot_count():
		if sim.slot_name(i) == slot_name:
			return i
	return -1


## The button text for a spell slot's action: its book name, else the action's own name.
func _spell_label(action: String) -> String:
	for entry in SPELL_BOOK + OLD_MOVES:
		if entry[0] == action:
			return entry[1]
	return action.capitalize()


## Shows or hides the dev toolbar and the debug text; save: remember it (the Settings toggle).
func _set_dev_tools(on: bool, save := false) -> void:
	if not on:
		spell_book.visible = false # the book is a dev tool: it goes with them
	dev_box.visible = on
	label.visible = on
	dev_button.text = "Dev tools: on" if on else "Dev tools: off"
	if save:
		_save_setting("dev_tools", 1.0 if on else 0.0)


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(96, 64)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


# --- session control ---

func _update_lift() -> void:
	lifted = -1
	lift = 0.0
	for i in last_ints.size() / INT_STRIDE: # entity order: the pawn buffer's instance order
		var o := i * INT_STRIDE
		if Vector2i(last_ints[o], last_ints[o + 1]) != player_key:
			continue
		var t := last_ints[o + 8]
		if last_ints[o + 6] >= 0 and t < EARTH_FX.leap_land() and sim.action_name(last_ints[o + 6]) == "earth_dodge":
			lifted = i
			lift = LEAP.lift((t + 1.0) / EARTH_FX.leap_land()) * LEAP_PEAK
		break
	pawn_material.set_shader_parameter("lifted", lifted)
	pawn_material.set_shader_parameter("lift", lift)


## Placeholder field styles from phenomenon tags (presentation data, not gameplay):
## hot = orange jagged edge, hot + wet = pale puffs, wet = blue ripple.
## Poses the player's 3D character from the snapshot: the core's action, phase and tick pick the pose
## (hero_pose.gd); nothing here feeds back into the simulation. Without the hero the disc stays.
func _update_character(events: PackedInt32Array) -> void:
	if character_view == null:
		return
	var shown: bool = character_view.available
	pawn_material.set_shader_parameter("hidden_body", -1)
	character_index = -1
	var enemies: Node3D = character_view.enemies
	var clock: float = (sim.tick() + water_tick_frac) / 60.0
	if enemies != null:
		enemies.update(last_ints, last_floats, INT_STRIDE, FLOAT_STRIDE, water_tick_frac, clock, events, EVENT_STRIDE, EV_DIED, player_key)
	var player := shown and _pose_player(events)
	# The hero shows only while the player's entity is in the snapshot; the shared view renders while the
	# hero or any jelly (live or dissolving) needs it.
	character_view.set_player_shown(player)
	character_view.set_shown(player or (enemies != null and not enemies.idle(clock)))
	if character_view.visible:
		camera.force_update_scroll()
		character_view.sync_camera(get_viewport().get_canvas_transform() * transform, get_viewport_rect().size, get_window().size)


## Poses the hero from the player's snapshot row; false when the player's entity is gone (dead, no world).
func _pose_player(events: PackedInt32Array) -> bool:
	var clock: float = (sim.tick() + water_tick_frac) / 60.0
	for o in range(0, events.size(), EVENT_STRIDE):
		if events[o] == EV_DAMAGED and Vector2i(events[o + 1], events[o + 2]) == player_key:
			hero_hit_at = clock
	var element: int = sim.player_active_element()
	if hero_element >= 0 and element != hero_element:
		hero_swap_at = clock
	hero_element = element
	for i in last_ints.size() / INT_STRIDE:
		var o := i * INT_STRIDE
		if Vector2i(last_ints[o], last_ints[o + 1]) != player_key:
			continue
		var f := i * FLOAT_STRIDE
		var facing := last_floats[f + 6]
		var speed := Vector2(last_floats[f + 4], last_floats[f + 5]).length()
		var dt := clock - hero_clock if hero_clock >= 0.0 else 0.0
		if dt > 0.0: # the snapshot's speed steps per tick: smooth the lean it drives
			hero_accel = lerpf(hero_accel, (speed - hero_speed) / dt, 0.2)
		hero_speed = speed
		hero_clock = clock
		var action := ""
		if last_ints[o + 6] >= 0:
			action = sim.action_name(last_ints[o + 6])
		var w := ActionTiming.windup(action)
		var a := ActionTiming.active_end(action)
		var pose: Dictionary = HeroPose.pose({"action": action, "phase": last_ints[o + 7], "t": last_ints[o + 8],
			"ct": sim.player_channel_ticks(), "timing": {"windup": w, "active": a - w, "recovery": ActionTiming.total(action) - a},
			"speed": speed, "accel": hero_accel, "time": clock,
			"swap_age": clock - hero_swap_at if hero_swap_at >= 0.0 else INF, "hit_age": clock - hero_hit_at if hero_hit_at >= 0.0 else INF})
		var els: PackedStringArray = sim.player_elements()
		var col: Color = pad.ELEMENT_COLORS.get(els[element] if element >= 0 and element < els.size() else "", Color.WHITE)
		var at := Vector2(last_floats[f + 2], last_floats[f + 3]).lerp(Vector2(last_floats[f], last_floats[f + 1]), water_tick_frac)
		character_view.place(at, facing)
		character_view.show_hero(pose, col, clock)
		pawn_material.set_shader_parameter("hidden_body", i)
		character_index = i
		character_foot = at
		return true
	return false


## How far ahead along `aim` a shot from `at` would first touch someone (px; 0: no one ahead). The ranged effects
## curve their path onto it, as the lab did onto its targets; the core's own hits stay authoritative.
func _shot_target(at: Vector2, aim: Vector2) -> float:
	const REACH := 28.0 # contact: a shot's radius plus a pawn's
	var dir := aim.normalized()
	var best := 0.0
	for i in last_ints.size() / INT_STRIDE:
		if Vector2i(last_ints[i * INT_STRIDE], last_ints[i * INT_STRIDE + 1]) == player_key:
			continue
		var d := Vector2(last_floats[i * FLOAT_STRIDE], last_floats[i * FLOAT_STRIDE + 1]) - at
		var along := d.dot(dir)
		var off := absf(d.cross(dir))
		if along > 0.0 and off < REACH:
			var touch := along - sqrt(REACH * REACH - off * off)
			if touch > 0.0 and (best == 0.0 or touch < best):
				best = touch
	return best


## Feeds the player's current action to the Water 08 driver and draws the effect.
func _update_water(delta: float, events := PackedInt32Array()) -> void:
	if water_view == null:
		return
	var action := ""
	var phase := 0
	var t := 0
	var aim := Vector2.RIGHT
	var at := Vector2.ZERO
	var prev := Vector2.ZERO
	var aim_point := Vector2.ZERO
	for i in last_ints.size() / INT_STRIDE:
		var o := i * INT_STRIDE
		if Vector2i(last_ints[o], last_ints[o + 1]) != player_key:
			continue
		if last_ints[o + 6] >= 0:
			action = sim.action_name(last_ints[o + 6])
			phase = last_ints[o + 7]
			t = last_ints[o + 8]
		var f := i * FLOAT_STRIDE
		aim = Vector2(last_floats[f + 8], last_floats[f + 9])
		at = Vector2(last_floats[f], last_floats[f + 1])
		prev = Vector2(last_floats[f + 2], last_floats[f + 3])
		water_caster = Vector2(last_floats[f + 2], last_floats[f + 3]).lerp(at, water_tick_frac)
		aim_point = at + aim.normalized() * last_floats[f + 10] # reach: the point-aim distance
		break
	camera.force_update_scroll() # the camera applies this frame's position only after main's _process
	water_view.sync_camera(get_viewport().get_canvas_transform() * transform, get_viewport_rect().size, get_window().size) # transform: the isometric view
	var tick: float = sim.tick() + water_tick_frac
	var player := {"action": action, "phase": phase, "t": t, "pos": at, "prev": prev, "aim": aim, "aim_point": aim_point,
		"target": _shot_target(at, aim) if "_ranged_" in action else 0.0}
	_add_decisions(player, events)
	if water_vfx:
		water_view.show_chain(water_chain.step(action, t, tick, aim, player.serial), water_caster)
		if water_view.breaker_visible() != crest_hidden: # the crest still hits after its breaker is gone
			crest_hidden = not crest_hidden
			_set_field_styles()
		water_view.show_fields(feedback.fields, field_names, player, tick)
		water_view.show_motion(feedback.fields, field_names, player, tick)
	if earth_vfx:
		water_view.show_earth(feedback.fields, field_names, player, tick)
	if air_vfx:
		water_view.show_air(feedback.fields, field_names, player, tick)
	if fire_vfx:
		water_view.show_fire(feedback.fields, field_names, player, tick)
	water_view.show_fusion(feedback.fields, field_names, player, tick)
	feedback.trauma = minf(1.0, feedback.trauma + water_view.fusion.shake) # feedback scales by the Shake setting
	water_view.fusion.shake = 0.0
	if water_view.spells != null:
		var spells: Node3D = water_view.spells
		water_view.show_spells(feedback.fields, field_names, player, _enemy_positions(), tick, raw_ticks, big_hits)
		feedback.trauma = clampf(spells.shake, feedback.trauma, 1.0) # a level, held while the effect wants it
		spells.shake = 0.0
		if big_hits:
			freeze_left = maxf(freeze_left, spells.freeze)
		_show_screen(spells.screen)
		if character_view != null and character_view.enemies != null:
			character_view.enemies.set_snow(spells.snow) # M6.5d: Absolute Zero's snow
	if water_view.raised_live():
		water_view.show_pawns(pawn_buffer, MM_STRIDE, lifted, lift, character_index)
		water_view.show_character(character_view.viewport.get_texture() if character_index >= 0 else null, character_foot)


## The core's decisions the VFX drivers follow (contract v9), read once from this frame's
## events: the player's action instance (serial), its Manipulate results tagged with the
## instance that made them, and every field's spawn cause and end reason and position.
func _add_decisions(player: Dictionary, events: PackedInt32Array) -> void:
	var manips := []
	var spawned := {}
	var ended := {}
	for o in range(0, events.size(), EVENT_STRIDE):
		var type := events[o]
		if type == EV_ACTION_STARTED and Vector2i(events[o + 1], events[o + 2]) == player_key:
			player_serial = events[o + 5]
		elif type == EV_MANIPULATE and Vector2i(events[o + 1], events[o + 2]) == player_key:
			manips.append({"serial": player_serial, "verb": events[o + 7],
				"source": Vector2i(events[o + 3], events[o + 4]), "pos": Vector2(events[o + 5], events[o + 6])})
		elif type == EV_FIELD_SPAWNED:
			# mine: an output of the player's instance (its start precedes its outputs in the events)
			spawned[Vector2i(events[o + 1], events[o + 2])] = {"action": events[o + 5], "parent": Vector2i(events[o + 3], events[o + 4]),
				"mine": events[o + 5] >= 0 and events[o + 5] == player_serial}
		elif type == EV_FIELD_ENDED:
			ended[Vector2i(events[o + 1], events[o + 2])] = {"reason": events[o + 4], "pos": Vector2(events[o + 5], events[o + 6])}
	player.serial = player_serial if player.action != "" else -1
	player.manips = manips
	player.spawned = spawned
	player.ended = ended


## Spell buttons show the equipped spell; a charge spell presses on touch-down (held to charge,
## cast on lift), any other fires on lift with the drag aim. A gesture changes only between touches.
func _enemy_positions() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in last_ints.size() / INT_STRIDE:
		if last_ints[i * INT_STRIDE + 3] != 0: # team 0 is the player's
			out.append(Vector2(last_floats[i * FLOAT_STRIDE], last_floats[i * FLOAT_STRIDE + 1]))
	return out


## The spells' screen numbers to the full-screen pass, which only draws when they are not at rest; the
## zoom moves the camera (Big hits only).
func _show_screen(screen: Dictionary) -> void:
	var rest: Dictionary = water_view.SPELLS.BASE.NEUTRAL
	var on := false
	for k in screen:
		if k != "zoom" and screen[k] != rest[k]:
			on = true
			break
	screen_pass.visible = on
	if on:
		var mat: ShaderMaterial = screen_pass.material
		var size := get_viewport_rect().size
		mat.set_shader_parameter("aspect", size.x / size.y)
		for k in screen:
			if k != "zoom":
				mat.set_shader_parameter(k, screen[k])
	camera.zoom = Vector2(1.2, 1.2) / (screen.zoom if big_hits else 1.0)


func _update_spell_buttons() -> void:
	var labels := PackedStringArray()
	labels.resize(sim.slot_count())
	for name in SPELL_SLOTS:
		var i := _slot_index(name)
		if i < 0:
			continue
		labels[i] = _spell_label(sim.action_name(sim.player_slot_action(i)))
		if not pad.is_down(i):
			pad.gesture[name] = "charge" if sim.player_slot_charges(i) else "release"
	pad.labels = labels


func _set_field_styles() -> void:
	field_names.clear()
	var colors := PackedColorArray()
	var kinds := PackedFloat32Array()
	var def := 0
	while true:
		var info: Dictionary = sim.phenomenon_info(def)
		if info.is_empty():
			break
		field_names[def] = info.name
		var tags: PackedStringArray = info.tags
		var hot := tags.has("hot")
		var wet := tags.has("wet")
		# Strike waves carry no element tags (no reactions); colour them by element name.
		# Ultimate sources and their products (R51-C02) are untagged too: kind 4 rain,
		# kind 5 cyclone, kind 3 ground.
		var wave: Dictionary = {"fire_wave": [Color(1.0, 0.45, 0.1), 0.0], "tide_crest": [Color(0.25, 0.55, 1.0), 3.0], "gale_column": [Color(0.85, 1.0, 0.95), 3.0],
			"flame_rampart": [Color(1.0, 0.5, 0.15), 3.0],
			"inferno_front": [Color(1.0, 0.35, 0.05), 0.0], "torrent": [Color(0.35, 0.6, 1.0), 4.0], "tempest": [Color(0.8, 1.0, 0.95), 5.0], "cyclone": [Color(0.8, 1.0, 0.95), 5.0],
			"cataclysm": [Color(0.8, 0.65, 0.45), 1.0], "crater": [Color(0.9, 0.7, 0.4), 1.0],
			# M6.1b heavies (untagged); ski_pool is wet and takes the wet ripple below.
			"water_bolt": [Color(0.3, 0.6, 1.0), 1.0], "heaven_breath": [Color(0.85, 1.0, 0.95), 3.0],
			# M6.4e ranged shots (untagged): solid discs (kind 6) in the element's colour until their effects land.
			"fire_shot": [Color(1.0, 0.45, 0.1), 6.0], "fire_shot_big": [Color(1.0, 0.45, 0.1), 6.0], "fire_shot_burst": [Color(1.0, 0.45, 0.1), 6.0],
			"water_shot": [Color(0.3, 0.6, 1.0), 6.0], "water_shot_big": [Color(0.3, 0.6, 1.0), 6.0], "water_shot_burst": [Color(0.3, 0.6, 1.0), 6.0],
			"earth_shot": [Color(0.8, 0.65, 0.45), 6.0], "earth_shot_big": [Color(0.8, 0.65, 0.45), 6.0], "earth_shot_burst": [Color(0.8, 0.65, 0.45), 6.0],
			"air_shot": [Color(0.85, 1.0, 0.95), 6.0], "air_shot_big": [Color(0.85, 1.0, 0.95), 6.0], "air_shot_burst": [Color(0.85, 1.0, 0.95), 6.0],
			# EH01: the travelling monument (untagged); monument_wall takes the ground bands.
			"monument": [Color(0.72, 0.6, 0.45), 3.0],
			# M6.5a spells (stand-ins until their lab effects land): the void swirls, the
			# thrown sphere and javelin are discs at the landing spot; scorch is hot (orange).
			"void": [Color(0.7, 0.55, 1.0), 5.0],
			"water_sphere_fly_1": [Color(0.3, 0.6, 1.0), 6.0], "water_sphere_fly_2": [Color(0.3, 0.6, 1.0), 6.0], "water_sphere_fly_3": [Color(0.3, 0.6, 1.0), 6.0],
			"lightning_fly_1": [Color(1.0, 0.95, 0.4), 6.0], "lightning_fly_2": [Color(1.0, 0.95, 0.4), 6.0], "lightning_fly_3": [Color(1.0, 0.95, 0.4), 6.0]}
		if water_vfx and crest_hidden:
			# The Water 08 breaker draws the crest; the field itself still acts.
			wave["tide_crest"] = [Color(0.25, 0.55, 1.0, 0.0), 3.0]
		if wave.has(info.get("name", "")):
			colors.append(wave[info.name][0])
			kinds.append(wave[info.name][1])
		elif tags.has("ground"):
			# Ground lines (ruptures, seams): band pattern; hot ground glows orange.
			colors.append(Color(1.0, 0.42, 0.1) if hot else Color(0.72, 0.6, 0.45))
			kinds.append(3.0)
		elif hot and wet:
			colors.append(Color(0.88, 0.92, 1.0))
			kinds.append(2.0)
		elif hot:
			colors.append(Color(1.0, 0.5, 0.15))
			kinds.append(0.0)
		else:
			# wet = blue ripple; mobile-only / untagged (crosswind, bolts) = pale cyan.
			colors.append(Color(0.3, 0.6, 1.0) if wet else Color(0.75, 0.95, 1.0))
			kinds.append(1.0)
		if _vfx_hides(info.name):
			colors[-1].a = 0.0
		def += 1
	sim.set_field_styles(colors, kinds)


## An effect draws this field in place of its 2D placeholder.
func _vfx_hides(name: String) -> bool:
	return (spell_vfx and name in SPELL_VFX_FIELDS) or (water_vfx and name in WATER_VFX_FIELDS) or (earth_vfx and name in EARTH_VFX_FIELDS) or (air_vfx and name in AIR_VFX_FIELDS) or (fire_vfx and name in FIRE_VFX_FIELDS)


## Manipulate source selection comparison (applies by restarting the current setup).
## Starting element pair, for testing all six pairs (sandbox/testing).
func _cycle_pair() -> void:
	pair_index = (pair_index + 1) % PAIRS.size()
	var pair: Array = PAIRS[pair_index]
	sim.set_player_elements(PackedStringArray(pair))
	pair_button.text = "Pair: %s/%s" % [String(pair[0]).capitalize(), String(pair[1]).capitalize()]
	_restart()


## Camera shake: 100% -> 50% -> 25% -> off -> 100%. Presentation only; saved.
func _cycle_shake() -> void:
	var i := SHAKE_STEPS.find(feedback.shake_scale)
	feedback.shake_scale = SHAKE_STEPS[(i + 1) % SHAKE_STEPS.size()]
	_save_setting("shake_scale", feedback.shake_scale)
	_update_shake_button()


func _update_shake_button() -> void:
	if shake_button:
		var s: float = feedback.shake_scale
		shake_button.text = "Shake: off" if s <= 0.0 else "Shake: %d%%" % int(round(s * 100.0))


func _toggle_big_hits() -> void:
	big_hits = not big_hits
	_save_setting("big_hits", 1.0 if big_hits else 0.0)
	_update_big_button()


func _update_big_button() -> void:
	if big_button:
		big_button.text = "Big hits: on" if big_hits else "Big hits: off"


func _toggle_simple() -> void:
	set_simple(not pad.simple)
	_save_setting("simple_attack", 1.0 if pad.simple else 0.0)


func set_simple(on: bool) -> void:
	pad.set_simple(on)
	sim.set_simple_attack(on)
	simple_button.text = "Simple: on" if on else "Simple: off"


func _load_setting(key: String, default_value: float) -> float:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return default_value
	return float(cfg.get_value("accessibility", key, default_value))


func _save_setting(key: String, value: float) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH) # keep other settings; a missing file is fine
	cfg.set_value("accessibility", key, value)
	cfg.save(SETTINGS_PATH)


func _cycle_select() -> void:
	manipulate_select = 1 - manipulate_select
	sim.set_manipulate_select(manipulate_select)
	select_button.text = "Select: S%d" % (manipulate_select + 1)
	_restart()


func _cycle_hold() -> void:
	strike_hold = 1 - strike_hold
	sim.set_strike_hold(strike_hold)
	hold_button.text = "Hold: %s" % String(HOLD_NAMES[strike_hold]).capitalize()
	_restart()


func _swap() -> void:
	sim.submit_cycle_element()
	tele.swap_presses += 1 # successful swaps are counted by the core (diagnostics)


func _start_fixture(name: String) -> void:
	fixture = name
	mode = "encounter"
	if name == "" or not sim.start_encounter(name, pressure, seed):
		_stop()
		return
	_after_world_change()


func _restart() -> void:
	if mode == "encounter":
		_start_fixture(fixture)
	else:
		_stop()


func _stop() -> void:
	mode = "sandbox"
	sim.start_sandbox(MAP, seed)
	_after_world_change()


func _cycle_pressure() -> void:
	var i := pressures.find(pressure)
	pressure = pressures[(i + 1) % pressures.size()]
	pressure_button.text = "Pressure: " + pressure
	if mode == "encounter":
		_start_fixture(fixture)


func _after_world_change() -> void:
	if character_view != null and character_view.enemies != null:
		character_view.enemies.reset() # the new world's clock restarts: no old dissolve or record may carry over
	hero_element = -1 # a new world's clock restarts: no gesture or flinch carries over
	hero_swap_at = -1.0
	hero_hit_at = -1.0
	hero_clock = -1.0
	freeze_left = 0.0
	if water_view != null: # the new world's tick restarts at 0: no effect may carry over
		water_chain = preload("res://vfx/water/water_chain.gd").new()
		water_view.reset()
		if water_view.spells != null:
			_show_screen(water_view.SPELLS.BASE.NEUTRAL)
		player_serial = -1
		if crest_hidden:
			crest_hidden = false
			_set_field_styles()
	_set_arena_active(arena_view != null and sim.map_name() == arena_view.MAP_ID)
	colliders = sim.map_colliders()
	_update_cover_mask()
	spawn_points = sim.map_spawn_points()
	var size: Vector2 = sim.world_size()
	# Buffers are uploaded directly, so the MultiMesh bounds are not recomputed; a field
	# MultiMesh that starts empty was culled forever. Bound both by the world instead.
	var bounds := AABB(Vector3(-256, -256, -1), Vector3(size.x + 512, size.y + 512, 2))
	mm.custom_aabb = bounds
	field_mm.custom_aabb = bounds
	var view_bounds := Rect2().expand(GROUND_TO_VIEW * Vector2(size.x, 0))
	view_bounds = view_bounds.expand(GROUND_TO_VIEW * Vector2(0, size.y))
	view_bounds = view_bounds.expand(GROUND_TO_VIEW * size)
	camera.limit_left = floori(view_bounds.position.x)
	camera.limit_top = floori(view_bounds.position.y)
	camera.limit_right = ceili(view_bounds.end.x)
	camera.limit_bottom = ceili(view_bounds.end.y)
	var focus: Vector2 = sim.player_position() if sim.player_alive() else size * 0.5
	camera.position = GROUND_TO_VIEW * focus
	arena.queue_redraw()
	cover.queue_redraw()
	player_key = sim.player_id()
	run_start_tick = sim.tick()
	run_over = false
	end_panel.visible = false
	feedback.reset()
	player_action_hits = -1
	player_action_kills = 0
	rusher_keys.clear()
	tele = {"kills": 0, "damage_taken": 0, "player_actions": 0, "hits": 0, "max_hits": 0,
		"multi_hit_actions": 0, "multi_kill_actions": 0, "rusher_lunges": 0, "rusher_hits": 0, "dodges": 0, "swap_presses": 0, "offers_taken": 0, "offers_expired": 0}
	_clear_local_input()


func _end_run(outcome: String) -> void:
	run_over = true
	var secs: float = (sim.tick() - run_start_tick) / 60.0
	end_label.text = "%s in %.0f s" % [outcome, secs]
	end_panel.visible = true
	if player_action_hits >= 0:
		_close_player_action()
	var rs: Dictionary = sim.run_stats() # tick-sampled maxima (core state after every tick)
	var line := "run pair=%s select=S%d fixture=%s pressure=%s seed=%d outcome=%s secs=%.1f kills=%d damage_taken=%d player_actions=%d hits=%d max_hits=%d multi_hit_actions=%d multi_kill_actions=%d rusher_lunges=%d rusher_hits=%d dodges=%d max_near60=%d max_enclosure=%d/8 max_committed=%d reactions=%d hold=%s swap_presses=%d swaps=%d offers_taken=%d offers_expired=%d" % [
		"/".join(sim.player_elements()), sim.manipulate_select() + 1, fixture, pressure, seed, outcome, secs, tele.kills, tele.damage_taken, tele.player_actions, tele.hits,
		tele.max_hits, tele.multi_hit_actions, tele.multi_kill_actions, tele.rusher_lunges, tele.rusher_hits, tele.dodges,
		rs.max_near60, rs.max_enclosure, rs.max_committed, sim.reaction_stats().executed,
		HOLD_NAMES[sim.strike_hold()], tele.swap_presses, sim.diagnostics().swaps, tele.offers_taken, tele.offers_expired]
	print(line)
	var path := "user://playtest_runs.txt"
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line(Time.get_datetime_string_from_system() + " " + line)


func _spawn_dummy() -> void:
	if sim.has_debug_commands():
		sim.call("debug_spawn", "dummy", sim.player_position() + Vector2(80, 0))


func _pulse() -> void:
	if sim.has_debug_commands(): # player damages everything nearby; team filter spares allies
		sim.call("debug_pulse", 150.0, 40)


func _on_slot_pressed(slot: int, aim := Vector2.ZERO) -> void:
	sim.submit_slot_press(slot, aim) # zero aim = contextual assisted aim
	lat_pending_usec = Time.get_ticks_usec()


func _on_slot_released(slot: int) -> void:
	sim.submit_slot_release(slot)


func _clear_local_input() -> void:
	joy_touch = -1
	joy_vec = Vector2.ZERO
	touches.clear()
	pad.clear()
	lat_pending_usec = -1


func _notification(what: int) -> void:
	if not sim:
		return
	# Resume never fast-forwards (core clock clears its backlog) and no held input
	# survives a pause: local touch state is dropped and set_paused sends ClearInput.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_local_input()
		sim.set_paused(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_clear_local_input()
		sim.set_paused(false)


# --- frame ---

func _process(delta: float) -> void:
	_record_frame(delta)
	var input := joy_vec
	if input == Vector2.ZERO:
		input = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if mode != "bench":
		sim.submit_move(pad.ground_vector(input))
	raw_ticks += delta * 60.0
	var frozen := freeze_left > 0.0
	if frozen: # hitstop: the game's clock holds; input queues and applies on the next tick
		freeze_left = maxf(0.0, freeze_left - delta * 60.0)
		last_ticks = 0
	else:
		last_ticks = sim.advance(delta)
	sim_usec = sim.last_step_usec()
	var events: PackedInt32Array = sim.drain_events()
	event_count += events.size() / EVENT_STRIDE
	var cooldowns := PackedInt32Array()
	for i in sim.slot_count():
		cooldowns.append(sim.player_slot_cooldown(i))
	pad.update_state(cooldowns, sim.player_meter_fraction())
	_update_spell_buttons()
	pad.set_elements(sim.player_elements(), sim.player_active_element())
	pad.set_offer(sim.player_offer() if mode != "bench" else {})

	var t0 := Time.get_ticks_usec()
	var buf: PackedFloat32Array = sim.transform_buffer()
	if mm.instance_count != buf.size() / MM_STRIDE:
		mm.instance_count = buf.size() / MM_STRIDE # reallocates; only on population change
	mm.buffer = buf
	pawn_buffer = buf
	var fbuf: PackedFloat32Array = sim.field_transform_buffer()
	if field_mm.instance_count != fbuf.size() / 16:
		field_mm.instance_count = fbuf.size() / 16
	if fbuf.size() > 0:
		field_mm.buffer = fbuf
	bridge_usec = Time.get_ticks_usec() - t0

	t0 = Time.get_ticks_usec()
	var ints: PackedInt32Array = sim.entity_ints()
	var floats: PackedFloat32Array = sim.entity_floats()
	snapshot_usec = Time.get_ticks_usec() - t0
	last_ints = ints
	last_floats = floats
	_sample_latency(ints)
	feedback.update_frame(delta, events, ints, floats, player_key)
	if mode == "encounter":
		_track_run(events, ints)
	if sim.player_alive():
		camera.position = GROUND_TO_VIEW * sim.player_position()
	_update_lift()
	if arena_view != null and arena_view.active:
		camera.force_update_scroll()
		arena_view.sync_camera(get_viewport().get_canvas_transform() * transform, get_viewport_rect().size, get_window().size)
	if not frozen:
		water_tick_frac = clampf(water_tick_frac + delta * 60.0 - last_ticks, 0.0, 0.999) # the bridge clock's sub-tick position, mirrored
	var tc := Time.get_ticks_usec()
	_update_character(events)
	character_usec = Time.get_ticks_usec() - tc
	_update_water(delta, events)
	_bench_tick(delta, events.size() / EVENT_STRIDE)
	queue_redraw()
	joy.active = joy_touch != -1
	joy.origin = joy_origin
	joy.vec = joy_vec
	joy.queue_redraw()
	if label.visible: # the debug text: built only with the dev tools on
		_update_label()


func _update_label() -> void:
	var st: Dictionary = sim.encounter_status()
	var enc := "sandbox"
	if st.get("running", false):
		enc = "%s / %s | live %d pending %d dropped %d" % [st.encounter, st.pressure, st.live, st.pending, st.dropped]
	elif mode == "bouncers":
		enc = "bouncers %d" % bouncer_count
	var pr: Vector2i = sim.player_pressure(60.0)
	var d: Dictionary = sim.diagnostics()
	var rx: Dictionary = sim.reaction_stats()
	var els: PackedStringArray = sim.player_elements()
	var active: int = sim.player_active_element()
	var el := els[active] if active >= 0 and active < els.size() else "-"
	label.text = "%s | element %s | select S%d hold %s | fields %d reactions %d\nFPS %d | frame p50 %.2f p99 %.2f ms | sim %.0f us | buffer %.0f us | snapshot %.0f us | feedback %.0f us\nnav rebuilds %d (last %.0f us, max %.0f us) | near %d enclosure %d/8 | events %d\ntouches %d (peak %d) | press->active %s" % [
		enc, el, sim.manipulate_select() + 1, HOLD_NAMES[sim.strike_hold()], rx.fields, rx.executed, Engine.get_frames_per_second(), p50, p99, sim_usec, bridge_usec, snapshot_usec,
		feedback.update_usec + feedback.draw_usec, d.nav_rebuilds, d.nav_rebuild_us_last, d.nav_rebuild_us_max,
		pr.x, pr.y, event_count, touches.size(), touch_peak, _latency_text()]
	if water_view != null and sim.has_method("debug_pulse"): # dev builds: VFX lifecycle diagnostics
		var v: Dictionary = water_view.diagnostics()
		label.text += "\nvfx live %d dissipating %d | flames %d (hazard %d, refused %d, starved %d) | overlay nodes %d passes %d | peak live %d flames %d nodes %d" % [
			v.live, v.dissipating, v.get("flames", 0), v.get("hazard_flames", 0), v.get("flames_refused", 0), v.get("hazards_starved", 0), v.nodes, v.passes,
			v.peak.live, v.peak.get("flames", 0), v.peak.nodes]


## Telemetry for the playtest record and the run outcome.
func _track_run(events: PackedInt32Array, _ints: PackedInt32Array) -> void:
	if run_over:
		return
	for i in range(0, events.size(), EVENT_STRIDE):
		var t := events[i]
		var a := Vector2i(events[i + 1], events[i + 2])
		var b := Vector2i(events[i + 3], events[i + 4])
		# Rusher identity comes from the event history, so a rusher that hits and is then
		# defeated (and despawned) in the same frame is still attributed.
		if t == EV_SPAWNED and events[i + 7] == rusher_arch:
			rusher_keys[a] = true
		elif t == EV_DESPAWNED:
			rusher_keys.erase(a)
		elif t == EV_OFFER_ENDED:
			var reason := events[i + 4] # 0 expired, 1 taken, 2 evicted
			if reason == 1 and a == player_key:
				tele.offers_taken += 1
			elif reason == 0:
				tele.offers_expired += 1
		elif t == EV_DIED and b == player_key:
			tele.kills += 1
			if player_action_hits >= 0:
				player_action_kills += 1
		elif t == EV_DAMAGED:
			if a == player_key:
				tele.damage_taken += events[i + 7]
				if rusher_keys.has(b):
					tele.rusher_hits += 1
			elif b == player_key and player_action_hits >= 0:
				player_action_hits += 1
		elif t == EV_ACTION_STARTED:
			if a == player_key:
				if player_action_hits >= 0:
					_close_player_action()
				player_action_hits = 0
				player_action_kills = 0
				tele.player_actions += 1
				if events[i + 7] == dodge_action:
					tele.dodges += 1
			elif events[i + 7] == lunge_action:
				tele.rusher_lunges += 1
	if not sim.player_alive():
		_end_run("Defeated")
	else:
		var st: Dictionary = sim.encounter_status()
		if st.get("cleared", false):
			_end_run("Cleared")


func _close_player_action() -> void:
	tele.hits += player_action_hits
	tele.max_hits = maxi(tele.max_hits, player_action_hits)
	if player_action_hits >= 3:
		tele.multi_hit_actions += 1 # hit 3+ enemies (hits, not necessarily defeats)
	if player_action_kills >= 3:
		tele.multi_kill_actions += 1 # defeated 3+ enemies
	player_action_hits = -1
	player_action_kills = 0


func _record_frame(delta: float) -> void:
	frame_ms.append(delta * 1000.0)
	if frame_ms.size() > SAMPLE_FRAMES:
		frame_ms.remove_at(0)
	if Engine.get_process_frames() % 30 == 0:
		var s := frame_ms.duplicate()
		s.sort()
		p50 = s[s.size() / 2]
		p99 = s[mini(s.size() - 1, int(s.size() * 0.99))]


# --- benchmarks ---

func _start_bench() -> void:
	mode = "bench"
	end_panel.visible = false
	bench_lines.clear()
	var v := Engine.get_version_info()
	bench_phases.clear()
	for view in _bench_views():
		RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
	if bench_mode == "horde":
		for w in (bench_workloads if not bench_workloads.is_empty() else QUICK_WORKLOADS if bench_quick else HORDE_WORKLOADS):
			for bars in (["damaged"] if bench_quick else ["damaged", "off", "all"]): # all = worst case, a bar per actor
				bench_phases.append([w, bars])
	else:
		bench_phases = BENCH_COUNTS.duplicate()
	# Header makes every result file self-describing (device, engine, build type, contract).
	bench_lines.append("BENCH-HEADER run_id=%s mode=%s model=%s os=%s godot=%s build=%s contract=v%d renderer=%s screen_hz=%.0f warmup=%.1fs window=%.1fs seed=%d overlay=hud" % [
		bench_run_id, bench_mode + ("-quick" if bench_quick else ""), OS.get_model_name(), OS.get_name(), v.string, "debug" if OS.is_debug_build() else "release",
		sim.CONTRACT_VERSION, ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		DisplayServer.screen_get_refresh_rate(), HORDE_WARMUP if bench_mode == "horde" else BENCH_WARMUP,
		HORDE_SECONDS if bench_mode == "horde" else BENCH_SECONDS, seed])
	print(bench_lines[-1])
	bench_i = -1
	_next_bench_phase()


func _next_bench_phase() -> void:
	bench_i += 1
	if bench_i >= bench_phases.size():
		bench_lines.append("BENCH done run_id=%s" % bench_run_id)
		var f := FileAccess.open("user://bench.txt", FileAccess.WRITE)
		f.store_string("\n".join(bench_lines) + "\n")
		print("BENCH written to ", ProjectSettings.globalize_path("user://bench.txt"))
		bench_i = -1
		feedback.health_bars = true
		feedback.health_bars_all = false
		if DisplayServer.get_name() == "headless":
			get_tree().quit()
		_stop()
		return
	if bench_mode == "horde":
		sim.start_workload(bench_phases[bench_i][0], seed)
		feedback.health_bars = bench_phases[bench_i][1] != "off"
		feedback.health_bars_all = bench_phases[bench_i][1] == "all"
		_after_world_change()
		mode = "bench"
	else:
		sim.start_bouncer_world(seed)
		_after_world_change()
		mode = "bench"
		bouncer_count = bench_phases[bench_i]
		sim.set_bouncer_count(bouncer_count)
	bench_t = 0.0


## First-use stalls: each element's moves cast twice in one launch, two dummies ahead (dev builds
## only), worst frame in the second after each press. Round 1 is first use, round 2 the usual cost.
## Ultimates need a full meter: dev builds fill it with the debug pulse on the dummies.
func _first_cast_bench() -> void:
	var v := Engine.get_version_info()
	bench_lines.append("BENCH-HEADER run_id=%s mode=firstcast model=%s os=%s godot=%s build=%s contract=v%d renderer=%s screen_hz=%.0f debug_commands=%s" % [
		bench_run_id, OS.get_model_name(), OS.get_name(), v.string, "debug" if OS.is_debug_build() else "release", sim.CONTRACT_VERSION,
		ProjectSettings.get_setting("rendering/renderer/rendering_method"), DisplayServer.screen_get_refresh_rate(), sim.has_debug_commands()])
	var slots := {}
	for i in sim.slot_count():
		slots[sim.slot_name(i)] = i
	# [label, slot, taps, frames held]
	equip_old_moves() # it measures the element moves' first-use cost, as before M6.5a
	var moves := [["combo", "strike", 3, 2], ["heavy", "strike", 1, 60], ["control", "control", 1, 2], ["manipulate", "manipulate", 1, 2], ["dodge", "dodge", 1, 2], ["ultimate", "ultimate", 1, 2]]
	for round in 2:
		for e in ["fire", "water", "earth", "air"]:
			sim.set_player_elements(PackedStringArray([e, "water" if e == "fire" else "fire"]))
			_stop()
			if sim.has_debug_commands():
				for off in [Vector2(70, -20), Vector2(90, 30)]:
					sim.debug_spawn("dummy", sim.player_position() + off)
			await _probe_frames(20)
			for m in moves:
				if m[0] == "ultimate":
					if not sim.has_debug_commands():
						continue
					sim.debug_spawn("dummy", sim.player_position() + Vector2(60, 0))
					for i in 3:
						sim.debug_pulse(120.0, 50)
						await _probe_frames(2)
				var worst := 0.0
				for tap in m[2]:
					sim.submit_slot_press(slots[m[1]], Vector2.RIGHT)
					worst = maxf(worst, await _probe_frames(m[3]))
					sim.submit_slot_release(slots[m[1]])
					worst = maxf(worst, await _probe_frames(20))
				worst = maxf(worst, await _probe_frames(100))
				bench_lines.append("BENCH firstcast round=%d element=%s move=%s worst_frame_ms=%.2f" % [round + 1, e, m[0], worst])
				print(bench_lines[-1])
	bench_lines.append("BENCH done run_id=%s" % bench_run_id)
	var f := FileAccess.open("user://bench.txt", FileAccess.WRITE)
	f.store_string("\n".join(bench_lines) + "\n")
	get_tree().quit()


## Waits n frames; the longest of them in ms.
func _probe_frames(n: int) -> float:
	var worst := 0.0
	for i in n:
		var t0 := Time.get_ticks_usec()
		await get_tree().process_frame
		worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
	return worst


func _bench_tick(delta: float, n_events: int) -> void:
	if bench_i < 0:
		return
	bench_t += delta
	var warmup := HORDE_WARMUP if bench_mode == "horde" else BENCH_WARMUP
	var window := HORDE_SECONDS if bench_mode == "horde" else BENCH_SECONDS
	if bench_t < warmup:
		frame_ms.clear()
		for a in [bench_sim_per_tick, bench_buf, bench_snap, bench_fb, bench_events, bench_live, bench_frame_ms, bench_char, bench_gpu, bench_jellies]:
			a.clear()
		bench_frames = 0
		bench_ticks = 0
		bench_nav0 = sim.diagnostics()
		sim.reset_tick_stats()
		bench_dropped0 = sim.tick_stats().dropped_ticks
		return
	bench_frames += 1
	bench_frame_ms.append(delta * 1000.0)
	bench_ticks += last_ticks
	if last_ticks > 0:
		bench_sim_per_tick.append(sim_usec / last_ticks)
	bench_buf.append(bridge_usec)
	bench_snap.append(snapshot_usec)
	bench_fb.append(feedback.update_usec + feedback.draw_usec)
	bench_events.append(n_events)
	bench_live.append(sim.instance_count())
	bench_char.append(character_usec)
	bench_gpu.append(_gpu_ms())
	bench_jellies.append(character_view.enemies.live if character_view != null and character_view.enemies != null else 0)
	if bench_t < warmup + window:
		return
	var over8 := 0
	var misses := 0
	for ms in bench_frame_ms:
		over8 += int(ms > 8.34) # 120 Hz frame budget (8.33 ms, small vsync tolerance)
		misses += int(ms > 16.7)
	var ts: Dictionary = sim.tick_stats() # individual World::step samples (bridge, Rust)
	var dropped: int = ts.dropped_ticks - bench_dropped0
	var tick_fields := "tick_us p50=%.0f p99=%.0f max=%.0f samples=%d over4ms=%d dropped_ticks=%d" % [
		ts.p50_us, ts.p99_us, ts.max_us, ts.samples, ts.over_4ms, dropped]
	if bench_mode == "horde":
		var d: Dictionary = sim.diagnostics()
		var rb: int = d.nav_rebuilds - bench_nav0.nav_rebuilds
		var rb_us: float = (d.nav_rebuild_us_total - bench_nav0.nav_rebuild_us_total) / maxi(rb, 1)
		bench_lines.append("BENCH workload=%s health_bars=%s frames=%d ticks=%d live_avg=%.0f | frame_ms p50=%.2f p99=%.2f max=%.2f over8.33=%d over16.7=%d | %s | sim_frame_us_per_tick avg=%.0f p99=%.0f | buffer_us avg=%.0f p99=%.0f | snapshot_us avg=%.0f p99=%.0f | feedback_us avg=%.0f p99=%.0f | events/frame avg=%.1f max=%.0f | nav rebuilds=%d avg_us=%.0f max_us=%.0f" % [
			bench_phases[bench_i][0], bench_phases[bench_i][1], bench_frames, bench_ticks, _avg(bench_live),
			_pct(bench_frame_ms, 0.5), _pct(bench_frame_ms, 0.99), _pct(bench_frame_ms, 1.0), over8, misses, tick_fields,
			_avg(bench_sim_per_tick), _pct(bench_sim_per_tick, 0.99), _avg(bench_buf), _pct(bench_buf, 0.99),
			_avg(bench_snap), _pct(bench_snap, 0.99), _avg(bench_fb), _pct(bench_fb, 0.99),
			_avg(bench_events), _pct(bench_events, 1.0), rb, rb_us, d.nav_rebuild_us_max])
		bench_lines[-1] += " | character_us avg=%.0f p99=%.0f jellies_avg=%.0f | gpu_ms avg=%.2f p99=%.2f | draw_calls=%d | mem_static_mb=%.1f vram_mb=%.1f" % [
			_avg(bench_char), _pct(bench_char, 0.99), _avg(bench_jellies), _avg(bench_gpu), _pct(bench_gpu, 0.99),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0]
	else:
		# Historical field names kept for comparison with M1-M3b; sim_us/tick is the
		# frame-averaged cost (frame sim time / ticks that frame), tick_us the true samples.
		bench_lines.append("BENCH bouncers=%d frames=%d ticks=%d frame_ms p50=%.2f p99=%.2f max=%.2f over8.33=%d over16.7=%d | sim_us/tick avg=%.0f p99=%.0f | buffer_us/frame avg=%.0f p99=%.0f | %s" % [
			bouncer_count, bench_frames, bench_ticks,
			_pct(bench_frame_ms, 0.5), _pct(bench_frame_ms, 0.99), _pct(bench_frame_ms, 1.0), over8, misses,
			_avg(bench_sim_per_tick), _pct(bench_sim_per_tick, 0.99),
			_avg(bench_buf), _pct(bench_buf, 0.99), tick_fields])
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


func _latency_text() -> String:
	if lat_samples.is_empty():
		return "-"
	return "%.0f ms avg, %.0f max (n=%d)" % [_avg(lat_samples), _pct(lat_samples, 1.0), lat_samples.size()]


## Closes a pending latency sample when the player's record shows an action in its
## active phase that started after the press.
func _sample_latency(ints: PackedInt32Array) -> void:
	if lat_pending_usec < 0:
		return
	for i in ints.size() / INT_STRIDE:
		if Vector2i(ints[i * INT_STRIDE], ints[i * INT_STRIDE + 1]) != player_key:
			continue
		if ints[i * INT_STRIDE + 7] == PHASE_ACTIVE:
			lat_samples.append((Time.get_ticks_usec() - lat_pending_usec) / 1000.0)
			lat_pending_usec = -1
			if lat_samples.size() > 200:
				lat_samples.remove_at(0)
			var f := FileAccess.open("user://latency.txt", FileAccess.WRITE)
			f.store_string("press_to_active_ms n=%d avg=%.1f p50=%.1f max=%.1f\n" % [
				lat_samples.size(), _avg(lat_samples), _pct(lat_samples, 0.5), _pct(lat_samples, 1.0)])
		return


# --- input ---

func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or k.echo or mode == "bench":
		return
	if k.keycode == KEY_Q:
		if k.pressed:
			_swap()
		return
	if k.keycode == KEY_1 or k.keycode == KEY_2:
		var offer: Dictionary = sim.player_offer()
		if k.pressed and not offer.is_empty():
			sim.submit_accept_offer(offer.serial, 0 if k.keycode == KEY_1 else 1)
		return
	if not key_slots.has(k.keycode):
		return
	if k.pressed:
		_on_slot_pressed(key_slots[k.keycode])
	else:
		_on_slot_released(key_slots[k.keycode])


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = true
			touch_peak = maxi(touch_peak, touches.size())
		else:
			touches.erase(event.index)
	if mode == "bench" or pad.handle_input(event):
		return # the pad owns this finger
	# Virtual joystick: first touch on the left half of the screen.
	if event is InputEventScreenTouch:
		if event.pressed and joy_touch == -1 and event.position.x < get_viewport_rect().size.x * 0.5 and event.position.y > TOOLBAR_BOTTOM:
			joy_touch = event.index
			joy_origin = event.position
			joy_vec = Vector2.ZERO
		elif not event.pressed and event.index == joy_touch:
			joy_touch = -1
			joy_vec = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == joy_touch:
		joy_vec = ((event.position - joy_origin) / JOY_RADIUS).limit_length(1.0)


# --- world-space drawing: arena, obstacles, player ring, debug views ---

func _draw_arena() -> void:
	var size: Vector2 = sim.world_size()
	var corner_x := Vector2(size.x, 0)
	var corner_y := Vector2(0, size.y)
	var thickness: Vector2 = pad.view_to_ground * Vector2(0, 36)
	_draw_face(arena, corner_x, size, thickness, Color("#25364a"))
	_draw_face(arena, size, corner_y, thickness, Color("#192738"))
	arena.draw_rect(Rect2(Vector2.ZERO, size), Color("#344555"))
	for x in range(0, ceili(size.x), 96):
		arena.draw_line(Vector2(x, 0), Vector2(x, size.y), Color("#3c4e5f"), 1.0, true)
	for y in range(0, ceili(size.y), 96):
		arena.draw_line(Vector2(0, y), Vector2(size.x, y), Color("#3c4e5f"), 1.0, true)
	arena.draw_rect(Rect2(Vector2.ZERO, size), Color("#627988"), false, 3.0)


func _draw_face(item: Node2D, a: Vector2, b: Vector2, rise: Vector2, color: Color) -> void:
	item.draw_colored_polygon(PackedVector2Array([a, b, b + rise, a + rise]), color)


func _draw_cover() -> void:
	var top := Color("#8192a1")
	var side := Color("#495b6d")
	var wall_rise: Vector2 = pad.view_to_ground * Vector2(0, -WALL_HEIGHT)
	var pillar_rise: Vector2 = pad.view_to_ground * Vector2(0, -pillar_height)
	for c in colliders:
		if c.shape == "aabb":
			var rect := Rect2(c.min, c.max - c.min)
			if not c.enabled:
				cover.draw_rect(rect, Color(top, 0.2))
				continue
			_draw_face(cover, Vector2(c.max.x, c.min.y), c.max, wall_rise, side)
			_draw_face(cover, c.max, Vector2(c.min.x, c.max.y), wall_rise, side.darkened(0.27))
			rect.position += wall_rise
			cover.draw_rect(rect, top)
			cover.draw_rect(rect, top.lightened(0.22), false, 2.0)
		else:
			if not c.enabled:
				cover.draw_circle(c.center, c.radius, Color(top, 0.2))
				continue
			var a: Vector2 = c.center + Vector2.from_angle(-PI / 4) * c.radius
			for i in range(1, 17):
				var b: Vector2 = c.center + Vector2.from_angle(-PI / 4 + PI * i / 16) * c.radius
				_draw_face(cover, a, b, pillar_rise, side.darkened(0.27 * i / 16))
				a = b
			cover.draw_circle(c.center + pillar_rise, c.radius, top, true, -1.0, true)
			cover.draw_arc(c.center + pillar_rise, c.radius, 0, TAU, 32, top.lightened(0.22), 2.0, true)


## The arena layer draws, syncs and animates only while the running map is its own. Its props
## (ruin columns, the ancient tree) are 3D, so the 2D cover is not drawn for them, but the same
## colliders still hide pawns and effects behind them (the cover mask and the stand-ins).
func _set_arena_active(on: bool) -> void:
	if arena_view != null:
		arena_view.set_active(on)
	arena.visible = not on
	cover.visible = not on
	pillar_height = arena_view.PILLAR_HEIGHT if on else PILLAR_HEIGHT
	pawn_material.set_shader_parameter("cover_heights", Vector2(WALL_HEIGHT, pillar_height))


func _update_cover_mask() -> void:
	# One texel per enabled collider lets the shader keep pawns in a single draw.
	var bounds := Image.create_empty(maxi(1, colliders.size()), 1, false, Image.FORMAT_RGBAF)
	var count := 0
	for c in colliders:
		if not c.enabled:
			continue
		if c.shape == "aabb":
			bounds.set_pixel(count, 0, Color(c.min.x, c.min.y, c.max.x, c.max.y))
		else:
			bounds.set_pixel(count, 0, Color(c.center.x, c.center.y, c.radius, -1.0))
		count += 1
	pawn_material.set_shader_parameter("cover_count", count)
	pawn_material.set_shader_parameter("cover_bounds", ImageTexture.create_from_image(bounds))
	if water_view != null:
		water_view.set_cover(colliders, WALL_HEIGHT, pillar_height)
	if character_view != null:
		character_view.set_cover(colliders, WALL_HEIGHT, pillar_height)


func _draw_upright_at(at: Vector2) -> void:
	draw_set_transform_matrix(Transform2D(pad.view_to_ground.x, pad.view_to_ground.y, at))


func _draw() -> void:
	if not sim:
		return
	if show_nav:
		_draw_nav()
	if show_spawns:
		var font := ThemeDB.fallback_font
		for n in spawn_points:
			draw_arc(spawn_points[n], 26.0, 0, TAU, 24, Color(0.5, 1.0, 0.5, 0.8), 3.0)
			_draw_upright_at(spawn_points[n])
			draw_string(font, Vector2(-24, -32), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.5, 1.0, 0.5))
			draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_orbs()
	_draw_carrier_rings()
	if sim.player_alive():
		draw_arc(sim.player_position(), 18.0, 0, TAU, 32, Color(0.3, 0.8, 1.0), 3.0)
		_draw_old_element_ring()


## Element orbs: a coloured disc with the initial, blinking shortly before it expires.
func _draw_orbs() -> void:
	var orbs: PackedFloat32Array = sim.offers_buffer()
	var font := ThemeDB.fallback_font
	for i in range(0, orbs.size(), OFFER_STRIDE):
		var left := int(orbs[i + 4])
		if left < OFFER_BLINK_TICKS and (left / 8) % 2 != 0:
			continue
		var element: String = sim.element_name(int(orbs[i + 1]))
		var at := Vector2(orbs[i + 2], orbs[i + 3])
		draw_circle(at, 12.0, Color(0.03, 0.05, 0.07, 0.65))
		_draw_upright_at(at)
		var hover := Vector2(0, -13)
		draw_circle(hover, 10.0, pad.ELEMENT_COLORS.get(element, Color.WHITE), true, -1.0, true)
		draw_arc(hover, 10.0, 0, TAU, 24, Color.WHITE, 2.0, true)
		draw_string(font, hover + Vector2(-5, 5), element.substr(0, 1).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.BLACK)
		draw_set_transform_matrix(Transform2D.IDENTITY)


## Special enemies wear a ring in the colour of the orb they drop.
## shortcut: current-tick position, not interpolated like the bodies; interpolate if the
## ring visibly trails them on the device.
func _draw_carrier_rings() -> void:
	for i in last_ints.size() / INT_STRIDE:
		var archetype := last_ints[i * INT_STRIDE + 2]
		if not carrier_elements.has(archetype):
			continue
		var f := i * FLOAT_STRIDE
		var at := Vector2(last_floats[f], last_floats[f + 1])
		draw_arc(at, 24.0, 0, TAU, 32, pad.ELEMENT_COLORS.get(carrier_elements[archetype], Color.WHITE), 3.0)


## An attack keeps the element it started with: ring the player in it while it differs
## from the one in hand (M6-D02).
func _draw_old_element_ring() -> void:
	var els: PackedStringArray = sim.player_elements()
	var active: int = sim.player_active_element()
	if active < 0 or active >= els.size():
		return
	for i in last_ints.size() / INT_STRIDE:
		var o := i * INT_STRIDE
		if Vector2i(last_ints[o], last_ints[o + 1]) != player_key:
			continue
		var bound: String = sim.element_name(last_ints[o + 9])
		if last_ints[o + 6] >= 0 and bound != "" and bound != els[active]:
			var f := i * FLOAT_STRIDE
			draw_arc(Vector2(last_floats[f], last_floats[f + 1]), 24.0, 0, TAU, 32, pad.ELEMENT_COLORS.get(bound, Color.WHITE), 4.0)
		return


## Flow-field debug view (small class): arrows per walkable cell, dark unwalkable cells.
func _draw_nav() -> void:
	var f: PackedInt32Array = sim.debug_flow_field(0)
	if f.is_empty():
		return
	var cols := f[0]
	var cell := float(f[2])
	var dirs := [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
	for c in f.size() - 3:
		var d := f[c + 3]
		var center := Vector2((c % cols + 0.5) * cell, (c / cols + 0.5) * cell)
		if d < 0:
			draw_rect(Rect2(center - Vector2(cell, cell) / 2.0, Vector2(cell, cell)), Color(0.6, 0.1, 0.1, 0.25))
		elif d < 8:
			draw_line(center, center + dirs[d].normalized() * cell * 0.4, Color(0.4, 0.9, 1.0, 0.35), 1.5)


## The screen and the 3D views drawn into it (the character and jelly view, the effects overlay).
func _bench_views() -> Array:
	var views: Array = [get_viewport()]
	if character_view != null:
		views.append(character_view.viewport)
	if water_view != null:
		views.append(water_view.viewport)
	return views


## GPU render time of the last frame (ms) over _bench_views (measuring switched on by _start_bench).
func _gpu_ms() -> float:
	var total := 0.0
	for v in _bench_views():
		total += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())
	return total
