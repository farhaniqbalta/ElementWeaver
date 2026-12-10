extends SceneTree
## M6.4b: the enemies as astral jellies in the real main scene (sandbox, headless, --fixed-fps 60).

var main
var ok := true


func _initialize() -> void:
	var off = load("res://main.tscn").instantiate()
	off.enemy_model = false
	off.character_model = false
	root.add_child(off)
	await _frames(2)
	_expect(off.character_view == null, "--no-enemy-model --no-character mounts no 3D layer")
	off.free()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	main.sim.set_player_elements(PackedStringArray(["fire", "water"]))
	main._stop()
	await _frames(3)
	var layer = main.character_view.enemies if main.character_view != null else null
	_expect(layer != null, "the jelly layer mounts in the character view")
	if layer == null:
		_done()
		return
	_expect(layer.live == 0, "no enemies in the empty sandbox (%d)" % layer.live)
	var at: Vector2 = main.sim.player_position()
	for p in [["swarm", Vector2(300, 0)], ["swarm", Vector2(300, 60)], ["rusher", Vector2(300, -60)], ["bulwark", Vector2(360, 0)]]:
		main.sim.call("debug_spawn", p[0], at + p[1])
	await _frames(4)
	_expect(layer.live == 4, "four enemies are drawn as jellies (%d)" % layer.live)
	_expect(layer.layers.heavy.mm.visible_instance_count == 1 and layer.layers.standard.mm.visible_instance_count == 3, "the bulwark uses the heavy body")
	# A defeated swarm starts a dissolve.
	main.sim.call("debug_spawn", "swarm", at + Vector2(70, 0))
	await _frames(3)
	var before: int = layer.dissolving
	main.sim.submit_slot_press(_slot("strike"), Vector2(1, 0))
	await _frames(2)
	main.sim.submit_slot_release(_slot("strike"))
	await _frames(40)
	_expect(layer.dissolving > before, "a defeated enemy dissolves (%d -> %d)" % [before, layer.dissolving])
	_done()


func _slot(name: String) -> int:
	for i in main.sim.slot_count():
		if main.sim.slot_name(i) == name:
			return i
	return -1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _expect(cond: bool, what: String) -> void:
	if not cond:
		ok = false
		printerr("JELLY MAIN FAIL: ", what)


func _done() -> void:
	print("JELLY MAIN %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)
