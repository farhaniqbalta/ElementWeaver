extends SceneTree
## M6.4f: the fusion effects through the real main scene (sandbox, dev build), headless, run with
## --fixed-fps 60. Each fusion is made by play: Fire's or Water's third strike leaves a heat patch or a
## wake; Earth Fault ruptures through it (magma seam, mud trench), or Water's third strike rolls a wake
## onto the heat patch (steam). The overlay then draws the fusion's effect on that field, its 2D
## placeholder is hidden, and the fusion shakes the camera.

const INT_STRIDE := 12
const STRIDE := 14

var main
var ok := true
var done := 0 # fusions checked to their end: a script error only leaves its function


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	main.equip_old_moves() # M6.5a: these cast the pre-spell element moves
	for i in 1200: # the effects warm-up pauses the sim
		if main.water_view == null or not main.water_view.warming:
			break
		await process_frame
	await _check_fault_into("fire", "heat_patch", "magma_seam", "res://vfx/fusion/magma.gd")
	await _check_fault_into("water", "wake", "mud_trench", "res://vfx/fusion/mud.gd")
	await _check_steam()
	_expect(done == 3, "every fusion checked (%d)" % done)
	print("FUSION MAIN %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


## `element`'s third strike leaves `left`; the player steps closer and casts Earth Fault through it.
func _check_fault_into(element: String, left: String, into: String, script: String) -> void:
	await _world([element, "earth"])
	await _combo(60) # the tide crest breaks into its wake at its end
	var spot := _field(left)
	if not _expect(spot.size() > 0, "%s's third strike leaves a %s" % [element, left]):
		return
	Input.action_press("ui_right") # the view is isometric: this steps up and right, toward it
	for i in 120:
		if main.sim.player_position().distance_to(spot.pos) < 320.0:
			break
		await process_frame
	Input.action_release("ui_right")
	main.sim.submit_cycle_element()
	await _frames(3)
	var slot := Array(main.pad.slot_names).find("manipulate")
	main.sim.submit_slot_press(slot, (spot.pos - main.sim.player_position()).normalized())
	await _frames(2)
	main.sim.submit_slot_release(slot)
	await _expect_fusion(into, script)


## A heat patch, then Water's third strike rolls its wake onto it: steam.
func _check_steam() -> void:
	await _world(["fire", "water"])
	await _combo()
	_expect(_field("heat_patch").size() > 0, "fire's third strike leaves a heat patch")
	main.sim.submit_cycle_element()
	await _frames(40)
	await _combo(0)
	await _expect_fusion("steam", "res://vfx/fusion/steam.gd")


## Within 60 frames the field becomes `into`, its effect draws it, its 2D disc is hidden, the camera shakes.
func _expect_fusion(into: String, script: String) -> void:
	var trauma := 0.0
	var fused := {}
	for i in 60:
		await process_frame
		trauma = maxf(trauma, main.feedback.trauma)
		fused = _field(into)
		if fused.size() > 0:
			break
	if not _expect(fused.size() > 0, "a %s forms" % into):
		return
	await _frames(2)
	trauma = maxf(trauma, main.feedback.trauma)
	var fusion: Node3D = main.water_view.fusion
	var e: Dictionary = fusion.live.get(fused.key, {}) if fusion != null else {}
	_expect(not e.is_empty() and e.fx.get_script().resource_path == script, "%s: its effect draws it (%s)" % [into, e])
	_expect(main._vfx_hides(into), "%s: its 2D placeholder is hidden" % into)
	_expect(trauma > 0.1, "%s: the fusion shakes the camera (%.2f)" % [into, trauma])
	_expect(main.water_view.rect.visible, "%s: the overlay renders it" % into)
	done += 1


## Fire's or Water's three-strike combo, in place; waits for the third strike's field.
func _combo(wait := 30) -> void:
	for i in 3:
		var at: Vector2 = main.pad.centers[Array(main.pad.slot_names).find("strike")]
		_touch(at, true)
		await _frames(2)
		_touch(at, false)
		await _frames(14)
	await _frames(wait)


## A fresh sandbox holding `elements` (the first current), Simple off.
func _world(elements: Array) -> void:
	main.sim.set_player_elements(PackedStringArray(elements))
	main._stop()
	main.set_simple(false)
	await _frames(5)


func _field(name: String) -> Dictionary:
	var r: PackedFloat32Array = main.feedback.fields
	for o in range(0, r.size(), STRIDE):
		if main.field_names.get(int(r[o + 2]), "") == name:
			return {"key": Vector2i(int(r[o]), int(r[o + 1])), "pos": Vector2(r[o + 4], r[o + 5])}
	return {}


func _touch(at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = pressed
	main._input(e)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("FUSION MAIN FAIL: ", what)
		ok = false
	return cond
