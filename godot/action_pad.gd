extends Node2D
## Touch action pad (ADR 0007, hybrid aiming). Tracks fingers by touch index itself
## (multitouch, and drags, which TouchScreenButton can't report).
##
## Gesture modes per slot (presentation settings, provisional until the iPad playtest):
## - "press" (Strike, Dodge, Ranged, Heavy): fires on touch-down with assisted aim, so there is no
##   recognition delay. Dragging past the threshold while held sends manual aim (re-aims
##   during windup; a held Strike's heavy upgrade uses it).
## - "charge" (M6.5a charge spells): as "press", but a cancelled touch emits slot_cancelled.
## - "release" (Control, Manipulate, Ultimate): touch-down shows aim, release fires; a drag
##   past the threshold aims manually, otherwise the release is a tap (assisted aim).
## The swap button (M6) sits between Strike and the arc: current element large, next small.
## While an orb is claimable, "Replace" buttons appear just right of the midline. They act
## on release, only for a finger that went down on that button for that same orb while it
## named the same element.

signal slot_pressed(slot: int, aim: Vector2)
signal slot_aimed(slot: int, aim: Vector2)
signal slot_released(slot: int)
## A "charge" touch the system cancelled (M6.5a): drop the charge, don't cast it.
signal slot_cancelled(slot: int)
signal swap_pressed()
signal offer_chosen(serial: int, index: int)

# Placeholder element colours, shared with the world overlays in main.gd.
const ELEMENT_COLORS := {"fire": Color(1.0, 0.45, 0.15), "water": Color(0.25, 0.6, 1.0),
	"earth": Color(0.65, 0.5, 0.25), "air": Color(0.75, 0.95, 0.9)}

# --- tunables (presentation settings; not final until the iPad playtest) ---
var gesture := {"strike": "press", "dodge": "press", "ranged": "press", "heavy": "press", "control": "release", "manipulate": "release", "ultimate": "release"}
var drag_threshold_px := 28.0 # below this a touch is a tap
var max_drag_px := 120.0 # drag length that means 100% of a point action's range
var corner_inset := Vector2(130, 130)
var primary_radius := 72.0
var radius := 50.0
var arc_distance := 190.0
# Frequency-based placement (degrees, y down): dodge right next to Strike, rarest furthest.
var slot_angle := {"dodge": 172.0, "manipulate": 210.0, "control": 248.0, "ultimate": 288.0}
# Simple off (M6.4e): an outer arc, clear of the inner one and of the Replace buttons.
var outer_distance := 300.0
var outer_angle := {"ranged": 205.0, "heavy": 232.0}
var simple := true # Strike does it all: the outer buttons are hidden
var swap_radius := 32.0
var swap_distance := 110.0
var swap_angle := 230.0

var slot_names: PackedStringArray
var centers: PackedVector2Array
var radii: PackedFloat32Array
var cooldown_ticks: PackedInt32Array
var meter_fraction := 0.0
## Per-slot button text (M6.5a: the equipped spell's name); empty = the slot's name.
var labels: PackedStringArray
var elements: PackedStringArray
var active_element := -1
var swap_center: Vector2
const OFFER_SIZE := Vector2(220, 80)
var view_size := Vector2.ZERO
var view_to_ground := Transform2D.IDENTITY
var offer := {} # {serial, element} the player may claim now, else empty
var offer_rects: Array[Rect2] = [] # one per carried element, loadout order
## touch index -> {button, serial, outgoing}; separate from `fingers` (slot touches)
var offer_fingers := {}

## touch index -> {slot, origin, aim (Vector2), dragging (bool)}
var fingers := {}


func setup(names: PackedStringArray, viewport_size: Vector2) -> void:
	slot_names = names
	var n := names.size()
	centers.resize(n)
	radii.resize(n)
	cooldown_ticks.resize(n)
	view_size = viewport_size
	var corner := viewport_size - corner_inset
	var fallback := 0
	for i in n:
		if i == 0:
			centers[i] = corner
			radii[i] = primary_radius
			continue
		if outer_angle.has(names[i]):
			centers[i] = corner + Vector2.from_angle(deg_to_rad(outer_angle[names[i]])) * outer_distance
			radii[i] = radius
			continue
		var a: float = slot_angle.get(names[i], 160.0 - 30.0 * fallback)
		if not slot_angle.has(names[i]):
			fallback += 1
		centers[i] = corner + Vector2.from_angle(deg_to_rad(a)) * arc_distance
		radii[i] = radius
	swap_center = corner + Vector2.from_angle(deg_to_rad(swap_angle)) * swap_distance


## Simple on: only Strike. Off: Ranged and Heavy get their own buttons.
func set_simple(on: bool) -> void:
	simple = on
	for finger in fingers.keys():
		var slot: int = fingers[finger].slot
		if _hidden(slot):
			fingers.erase(finger)
			if not is_down(slot):
				slot_released.emit(slot)
	queue_redraw()


func _hidden(slot: int) -> bool:
	return simple and outer_angle.has(slot_names[slot])


func set_elements(names: PackedStringArray, active: int) -> void:
	if names != elements or active != active_element:
		elements = names
		active_element = active
		queue_redraw()


## The claimable orb (empty = none). Call after `set_elements`.
func set_offer(value: Dictionary) -> void:
	var count := 0 if value.is_empty() else elements.size()
	if value == offer and count == offer_rects.size():
		return
	offer = value.duplicate()
	offer_rects.clear()
	for i in count:
		# Stacked bottom-up from the screen edge, clear of the joystick half.
		var top := view_size.y - 190.0 + 90.0 * i
		offer_rects.append(Rect2(Vector2(view_size.x / 2.0 + 16.0, top), OFFER_SIZE))
	queue_redraw()


func _offer_button_at(p: Vector2) -> int:
	for i in offer_rects.size():
		if offer_rects[i].has_point(p):
			return i
	return -1


## Keep the stick/drag strength while converting its screen direction to the arena plane.
func ground_vector(screen_vector: Vector2) -> Vector2:
	return view_to_ground.basis_xform(screen_vector).normalized() * screen_vector.length()


## Active drags for the arena aim-line indicator: [{slot, aim}].
func drags() -> Array:
	var out := []
	for f in fingers.values():
		if f.dragging:
			out.append({"slot": f.slot, "aim": ground_vector(f.aim)})
	return out


## Release everything locally (app pause/focus loss); the core gets ClearInput separately.
func clear() -> void:
	fingers.clear()
	offer_fingers.clear()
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
		if not _hidden(i) and p.distance_to(centers[i]) <= radii[i]:
			return i
	return -1


func _mode(slot: int) -> String:
	return gesture.get(slot_names[slot], "press")


## Returns true when the event was consumed by the pad (joystick must ignore it).
func handle_input(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.distance_to(swap_center) <= swap_radius + 6.0:
				swap_pressed.emit()
				return true
			var button := _offer_button_at(event.position)
			if button >= 0:
				offer_fingers[event.index] = {"button": button, "serial": offer.serial, "outgoing": elements[button]}
				return true
			var slot := _slot_at(event.position)
			if slot < 0:
				return false
			fingers[event.index] = {"slot": slot, "origin": centers[slot], "aim": Vector2.ZERO, "dragging": false}
			if _mode(slot) != "release":
				slot_pressed.emit(slot, Vector2.ZERO) # tap = assisted aim, zero delay
			queue_redraw()
			return true
		if offer_fingers.has(event.index):
			var down: Dictionary = offer_fingers[event.index]
			offer_fingers.erase(event.index)
			# A cancelled touch (system gesture, call banner) is not a choice, and neither
			# is one whose orb or named element changed while the finger rested.
			if not event.canceled and _offer_button_at(event.position) == down.button and offer.serial == down.serial and elements[down.button] == down.outgoing:
				offer_chosen.emit(down.serial, down.button)
			return true
		if fingers.has(event.index):
			var f: Dictionary = fingers[event.index]
			fingers.erase(event.index)
			if _mode(f.slot) == "release" and not event.canceled:
				slot_pressed.emit(f.slot, ground_vector(f.aim) if f.dragging else Vector2.ZERO)
			# The core holds one bit per slot: a held ("press") slot is let go only by its
			# last finger.
			if _mode(f.slot) == "charge" and event.canceled:
				slot_cancelled.emit(f.slot) # a cancelled touch is not a choice: no cast
			elif _mode(f.slot) == "release" or not is_down(f.slot):
				slot_released.emit(f.slot)
			queue_redraw()
			return true
	elif event is InputEventScreenDrag and offer_fingers.has(event.index):
		return true
	elif event is InputEventScreenDrag and fingers.has(event.index):
		var f: Dictionary = fingers[event.index]
		var v: Vector2 = event.position - f.origin
		f.dragging = v.length() > drag_threshold_px
		# Direction plus fraction of range (length <= 1) for point-aim actions.
		f.aim = (v / max_drag_px).limit_length(1.0) if f.dragging else Vector2.ZERO
		if f.dragging and _mode(f.slot) != "release":
			slot_aimed.emit(f.slot, ground_vector(f.aim))
		queue_redraw()
		return true
	return false


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in centers.size():
		if _hidden(i):
			continue
		var c := centers[i]
		var r := radii[i]
		var ready := cooldown_ticks.size() <= i or cooldown_ticks[i] == 0
		var fill := Color(1, 1, 1, 0.35 if is_down(i) else 0.15)
		if not ready:
			fill = Color(0.3, 0.3, 0.3, 0.3)
		draw_circle(c, r, fill)
		draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.6), 3.0)
		var label := labels[i] if i < labels.size() and labels[i] != "" else slot_names[i].capitalize()
		var size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 18)
		draw_string(font, c - Vector2(size.x / 2.0, -6), label, HORIZONTAL_ALIGNMENT_CENTER, -1, 18)
		if not ready:
			var secs := str(ceili(cooldown_ticks[i] / 60.0))
			size = font.get_string_size(secs, HORIZONTAL_ALIGNMENT_CENTER, -1, 16)
			draw_string(font, c - Vector2(size.x / 2.0, -26), secs, HORIZONTAL_ALIGNMENT_CENTER, -1, 16)
	for f in fingers.values():
		if f.dragging:
			draw_line(f.origin, f.origin + f.aim * max_drag_px, Color(1, 1, 1, 0.8), 4.0)
	if active_element >= 0 and active_element < elements.size():
		_draw_element(font, swap_center, swap_radius, elements[active_element], 26)
		if elements.size() > 1:
			var next := elements[(active_element + 1) % elements.size()]
			_draw_element(font, swap_center + Vector2(24, -24), 14.0, next, 14)
	_draw_offer(font)


func _draw_offer(font: Font) -> void:
	if offer_rects.is_empty():
		return
	var colour: Color = ELEMENT_COLORS.get(offer.element, Color.WHITE)
	var title := "Take %s" % String(offer.element).capitalize()
	draw_string(font, offer_rects[0].position + Vector2(0, -12), title, HORIZONTAL_ALIGNMENT_CENTER, OFFER_SIZE.x, 24, colour)
	for i in offer_rects.size():
		var r := offer_rects[i]
		draw_rect(r, Color(0.05, 0.05, 0.08, 0.75))
		draw_rect(r, colour, false, 3.0)
		var text := "%d  Replace %s" % [i + 1, elements[i].capitalize()]
		draw_string(font, r.position + Vector2(0, 48), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22)


func _draw_element(font: Font, at: Vector2, r: float, element: String, size: int) -> void:
	draw_circle(at, r, ELEMENT_COLORS.get(element, Color.WHITE))
	draw_arc(at, r, 0, TAU, 32, Color(1, 1, 1, 0.8), 2.0)
	var t := element.substr(0, 1).to_upper()
	draw_string(font, at + Vector2(-size * 0.3, size * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.BLACK)
