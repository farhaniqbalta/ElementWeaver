extends SceneTree
## M6.4a: the pack's action timing follows the animation. For every animated action the pack's
## windup + active + recovery equals the clip it plays (channels: windup + active + the out clip),
## and no cancel window reaches past the end of the action.

var ok := true


func _initialize() -> void:
	var Lib = load("res://character/clip_library.gd")
	var Logic = load("res://character/anim_logic.gd")
	var rig: Node = (load("res://character/rig/Superhero_Male_FullBody.gltf") as PackedScene).instantiate()
	root.add_child(rig)
	var sk := _skeleton(rig)
	Lib.build(sk, str(rig.get_path_to(sk)))
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../packs/gameplay/elemental/pack.json"))
	var actions := {}
	for a in pack.actions:
		actions[a.id] = a
	var checked := 0
	for id in Logic.SINGLE:
		checked += _check(actions, id, Lib.length_ticks(Logic.SINGLE[id]))
	for id in Logic.CHANNELS:
		checked += _check(actions, id, actions[id].windup + actions[id].active + Lib.length_ticks(Logic.CHANNELS[id][2]), true)
	for id in Logic.DODGES:
		checked += _check(actions, id, Lib.length_ticks(Logic.DODGES[id] + "_forward"))
	print("checked %d actions" % checked)
	_expect(checked >= 34, "every animated action is checked (%d)" % checked)
	print("ANIM SYNC %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _check(actions: Dictionary, id: String, clip_total: int, channel := false) -> int:
	if not actions.has(id):
		_expect(false, "%s is not in the pack" % id)
		return 0
	var a: Dictionary = actions[id]
	var total: int = a.windup + a.active + a.recovery
	_expect(total == clip_total, "%s: windup+active+recovery %d+%d+%d = %d, its clip is %d ticks" % [id, a.windup, a.active, a.recovery, total, clip_total])
	for c in a.get("cancels", []):
		_expect(c.to <= total - 1 and c.from <= c.to, "%s: cancel %d-%d lies inside the action (%d ticks)" % [id, c.from, c.to, total])
		_expect(c.from >= a.windup + a.active, "%s: cancel opens at or after recovery starts" % id)
	return 1


func _skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _skeleton(c)
		if s != null:
			return s
	return null


func _expect(cond: bool, what: String) -> void:
	if not cond:
		ok = false
		print("FAIL: ", what)
