extends Node2D
## Touch action pad (ADR 0007, hybrid aiming). Tracks fingers by touch index itself
## (multitouch, and drags, which TouchScreenButton can't report).
##
## Gesture modes per slot (presentation settings, provisional until the iPad playtest):
## - "press" (Strike, Dodge): fires on touch-down with assisted aim, so there is no
##   recognition delay. Dragging past the threshold while held sends manual aim (re-aims
##   during windup; a held Strike's heavy upgrade uses it).
## - "release" (Control, Manipulate, Ultimate): touch-down shows aim, release fires; a drag
##   past the threshold aims manually, otherwise the release is a tap (assisted aim).
## Element chips (switch prototype on the stub loadout) sit between Strike and the arc.

signal slot_pressed(slot: int, aim: Vector2)
signal slot_aimed(slot: int, aim: Vector2)
signal slot_released(slot: int)
signal element_selected(index: int)

# --- tunables (presentation settings; not final until the iPad playtest) ---
var gesture := {"strike": "press", "dodge": "press", "control": "release", "manipulate": "release", "ultimate": "release"}
var drag_threshold_px := 28.0 # below this a touch is a tap
var max_drag_px := 120.0 # drag length that means 100% of a point action's range
var corner_inset := Vector2(130, 130)
var primary_radius := 72.0
var radius := 50.0
var arc_distance := 190.0
# Frequency-based placement (degrees, y down): dodge right next to Strike, rarest furthest.
var slot_angle := {"dodge": 172.0, "manipulate": 210.0, "control": 248.0, "ultimate": 288.0}
var chip_radius := 22.0
var chip_distance := 110.0

var slot_names: PackedStringArray
var centers: PackedVector2Array
var radii: PackedFloat32Array
var cooldown_ticks: PackedInt32Array
var meter_fraction := 0.0
var elements: PackedStringArray
var active_element := -1
var chip_centers: PackedVector2Array

## touch index -> {slot, origin, aim (Vector2), dragging (bool)}
var fingers := {}


func setup(names: PackedStringArray, viewport_size: Vector2) -> void:
	slot_names = names
	var n := names.size()
	centers.resize(n)
	radii.resize(n)
	cooldown_ticks.resize(n)
	var corner := viewport_size - corner_inset
	var fallback := 0
	for i in n:
		if i == 0:
			centers[i] = corner
			radii[i] = primary_radius
			continue
		var a: float = slot_angle.get(names[i], 160.0 - 30.0 * fallback)
		if not slot_angle.has(names[i]):
			fallback += 1
		centers[i] = corner + Vector2.from_angle(deg_to_rad(a)) * arc_distance
		radii[i] = radius


func set_elements(names: PackedStringArray, active: int) -> void:
	if names != elements or active != active_element:
		elements = names
		active_element = active
		var corner := centers[0] if centers.size() > 0 else Vector2.ZERO
		chip_centers.resize(names.size())
		for i in names.size():
			var span := 50.0 / maxf(1.0, names.size() - 1.0)
			var a := deg_to_rad(205.0 + i * span)
			chip_centers[i] = corner + Vector2.from_angle(a) * chip_distance
		queue_redraw()


## Active drags for the aim-line indicator: [{slot, aim}].
func drags() -> Array:
	var out := []
	for f in fingers.values():
		if f.dragging:
			out.append({"slot": f.slot, "aim": f.aim})
	return out


## Release everything locally (app pause/focus loss); the core gets ClearInput separately.
func clear() -> void:
	fingers.clear()
	queue_redraw()


func update_state(cooldowns: PackedInt32Array, meter: float) -> void:
	cooldown_ticks = cooldowns
	meter_fraction = meter
	queue_redraw()


func is_down(slot: int) -> bool:
	for f in fingers.values():
		if f.slot == slot:
			return true
	return false


func _slot_at(p: Vector2) -> int:
	for i in centers.size():
		if p.distance_to(centers[i]) <= radii[i]:
			return i
	return -1


func _mode(slot: int) -> String:
	return gesture.get(slot_names[slot], "press")


## Returns true when the event was consumed by the pad (joystick must ignore it).
func handle_input(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		if event.pressed:
			for i in chip_centers.size():
				if event.position.distance_to(chip_centers[i]) <= chip_radius + 6.0:
					element_selected.emit(i)
					return true
			var slot := _slot_at(event.position)
			if slot < 0:
				return false
			fingers[event.index] = {"slot": slot, "origin": centers[slot], "aim": Vector2.ZERO, "dragging": false}
			if _mode(slot) == "press":
				slot_pressed.emit(slot, Vector2.ZERO) # tap = assisted aim, zero delay
			queue_redraw()
			return true
		if fingers.has(event.index):
			var f: Dictionary = fingers[event.index]
			fingers.erase(event.index)
			if _mode(f.slot) == "release":
				slot_pressed.emit(f.slot, f.aim if f.dragging else Vector2.ZERO)
			slot_released.emit(f.slot)
			queue_redraw()
			return true
	elif event is InputEventScreenDrag and fingers.has(event.index):
		var f: Dictionary = fingers[event.index]
		var v: Vector2 = event.position - f.origin
		f.dragging = v.length() > drag_threshold_px
		# Direction plus fraction of range (length <= 1) for point-aim actions.
		f.aim = (v / max_drag_px).limit_length(1.0) if f.dragging else Vector2.ZERO
		if f.dragging and _mode(f.slot) == "press":
			slot_aimed.emit(f.slot, f.aim)
		queue_redraw()
		return true
	return false


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in centers.size():
		var c := centers[i]
		var r := radii[i]
		var ready := cooldown_ticks.size() <= i or cooldown_ticks[i] == 0
		var fill := Color(1, 1, 1, 0.35 if is_down(i) else 0.15)
		if not ready:
			fill = Color(0.3, 0.3, 0.3, 0.3)
		draw_circle(c, r, fill)
		draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.6), 3.0)
		if slot_names[i] == "ultimate":
			draw_arc(c, r - 6.0, -PI / 2, -PI / 2 + TAU * meter_fraction, 48, Color(1.0, 0.8, 0.2), 6.0)
		var label := slot_names[i].capitalize()
		var size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 18)
		draw_string(font, c - Vector2(size.x / 2.0, -6), label, HORIZONTAL_ALIGNMENT_CENTER, -1, 18)
	for f in fingers.values():
		if f.dragging:
			draw_line(f.origin, f.origin + f.aim * max_drag_px, Color(1, 1, 1, 0.8), 4.0)
	for i in chip_centers.size():
		var on := i == active_element
		draw_circle(chip_centers[i], chip_radius, Color(1.0, 0.8, 0.3, 0.8) if on else Color(1, 1, 1, 0.2))
		var t := elements[i].substr(0, 1).to_upper()
		draw_string(font, chip_centers[i] - Vector2(6, -7), t, HORIZONTAL_ALIGNMENT_CENTER, -1, 20, Color.BLACK if on else Color.WHITE)
