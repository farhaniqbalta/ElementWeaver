extends Node2D
## Touch action pad: one TouchScreenButton per pack slot (multitouch-safe, unlike Button),
## arranged as a large primary button in the bottom-right corner with the rest in an arc.
## A tap means contextual auto-aim (zero aim vector), ADR 0007.
## shortcut: no drag-to-aim gesture yet; the command already carries an aim vector, and the
## core applies aim assist to manual aim. Add it once the iPad playtest sets drag thresholds.

signal slot_pressed(slot: int)
signal slot_released(slot: int)

const RADIUS := 55.0
const PRIMARY_SCALE := 1.3
const ARC_DISTANCE := 235.0 # adjacent arc buttons (30 deg apart) need chord > 2 * RADIUS
const CORNER_INSET := Vector2(140, 140)

var slot_names: PackedStringArray
var centers: PackedVector2Array
var radii: PackedFloat32Array
var is_down: Array[bool] = []
var cooldown_ticks: PackedInt32Array
var meter_fraction := 0.0


func setup(names: PackedStringArray, viewport_size: Vector2) -> void:
	slot_names = names
	var n := names.size()
	centers.resize(n)
	radii.resize(n)
	cooldown_ticks.resize(n)
	is_down.resize(n)
	var corner := viewport_size - CORNER_INSET
	for i in n:
		var c := corner
		if i > 0:
			# Arc from straight left (180 deg) to straight up (270 deg), y pointing down.
			var span := 90.0 / maxf(1.0, n - 2.0)
			var a := deg_to_rad(180.0 + (i - 1) * span)
			c = corner + Vector2(cos(a), sin(a)) * ARC_DISTANCE
		centers[i] = c
		radii[i] = RADIUS * (PRIMARY_SCALE if i == 0 else 1.0)
		is_down[i] = false
		var b := TouchScreenButton.new()
		var shape := CircleShape2D.new()
		shape.radius = radii[i]
		b.shape = shape
		b.position = c
		b.pressed.connect(_on_pressed.bind(i))
		b.released.connect(_on_released.bind(i))
		add_child(b)


## Release everything locally (app pause/focus loss); the core gets ClearInput separately.
func clear() -> void:
	for i in is_down.size():
		is_down[i] = false
	queue_redraw()


func update_state(cooldowns: PackedInt32Array, meter: float) -> void:
	cooldown_ticks = cooldowns
	meter_fraction = meter
	queue_redraw()


func _on_pressed(i: int) -> void:
	is_down[i] = true
	slot_pressed.emit(i)
	queue_redraw()


func _on_released(i: int) -> void:
	is_down[i] = false
	slot_released.emit(i)
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in centers.size():
		var c := centers[i]
		var r := radii[i]
		var ready := cooldown_ticks.size() <= i or cooldown_ticks[i] == 0
		var fill := Color(1, 1, 1, 0.35 if is_down[i] else 0.15)
		if not ready:
			fill = Color(0.3, 0.3, 0.3, 0.3)
		draw_circle(c, r, fill)
		draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.6), 3.0)
		if slot_names[i] == "ultimate":
			draw_arc(c, r - 6.0, -PI / 2, -PI / 2 + TAU * meter_fraction, 48, Color(1.0, 0.8, 0.2), 6.0)
		var label := slot_names[i].capitalize()
		var size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 20)
		draw_string(font, c - Vector2(size.x / 2.0, -7), label, HORIZONTAL_ALIGNMENT_CENTER, -1, 20)
