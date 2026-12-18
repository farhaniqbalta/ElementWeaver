extends SceneTree
## M6.4f: the fusion effects on synthetic records, headless.
## 1. Driver: a transform starts one effect where the two touched, in the right order; it follows its
##    record (Water Draw), hears its Vent, ends with its record and passes on the vent's wet ground;
##    a field found mid-life starts with no fusion moment; two fusions keep their own partners.

const FX := "res://vfx/fusion/fusion_fx.gd"
const STUB := preload("res://tests/fusion_stub.gd")
const NAMES := {0: "fault_line", 1: "heat_patch", 2: "wake", 3: "magma_seam", 4: "steam", 5: "mud_trench", 6: "wet_ground"}
const DEF := {"fault_line": 0, "heat_patch": 1, "wake": 2, "magma_seam": 3, "steam": 4, "mud_trench": 5, "wet_ground": 6}
var ok := true
var done := 0 # checks that ran to their end: a script error only leaves its function


func _initialize() -> void:
	await process_frame
	await _check_driver()
	_expect(done == 1, "every check ran (%d)" % done)
	print("FUSION VFX %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("FUSION VFX FAIL: ", what)
		ok = false
	return cond


func _player(manips := []) -> Dictionary:
	return {"action": "", "phase": 0, "t": 0, "pos": Vector2.ZERO, "prev": Vector2.ZERO, "aim": Vector2.RIGHT,
		"serial": -1, "manips": manips, "spawned": {}, "ended": {}}


## One phenomena record (snapshot v9, stride 14).
func _rec(key: Vector2i, name: String, pos: Vector2, age: float, extent: float, width := 0.0, angle := 0.0,
		prev = null, remaining := 300.0) -> PackedFloat32Array:
	var p: Vector2 = pos if prev == null else prev
	return PackedFloat32Array([key.x, key.y, DEF[name], 0, pos.x, pos.y, p.x, p.y, extent, remaining, age, 0, angle, width])


func _driver() -> Node3D:
	var fx: Node3D = load(FX).new()
	fx.effects = {"magma_seam": STUB, "steam": STUB, "mud_trench": STUB}
	root.add_child(fx)
	return fx


func _only(fx: Node3D) -> Node3D:
	var kids := fx.get_children()
	_expect(kids.size() == 1, "one effect (%d)" % kids.size())
	return kids[0] if kids.size() > 0 else STUB.new()


func _check_driver() -> void:
	# A fault meets a heat patch that was there first: a magma seam where they touched.
	var fx := _driver()
	var a := Vector2i(1, 0)
	var b := Vector2i(2, 0)
	var at := Vector2(400, 400)
	var dir := Vector2.from_angle(0.3)
	var patch := at + dir * 50.0 + dir.orthogonal() * 30.0
	for t in 20:
		var recs := _rec(a, "fault_line", at, t, 140, 40, 0.3)
		recs.append_array(_rec(b, "heat_patch", patch, 30 + t, 56))
		fx.update(recs, NAMES, _player(), t)
	_expect(fx.get_child_count() == 0, "no effect before the fusion")
	fx.update(_rec(a, "magma_seam", at, 0, 140, 44, 0.3), NAMES, _player(), 20)
	var e := _only(fx)
	var begins: Array = e.calls("begin")
	if _expect(begins.size() == 1, "one begin (%d)" % begins.size()):
		var c: Array = begins[0]
		_expect(c[1] == at and is_equal_approx(c[2], 0.3) and c[3] == true and c[4] == 140.0 and c[5] == 44.0,
			"the seam's shape from its record: %s" % [c.slice(1, 6)])
		var contact: Vector2 = c[6]
		_expect(absf((contact - at).dot(dir.orthogonal())) < 0.5, "the contact is on the line (%s)" % contact)
		_expect(contact.distance_to(at + dir * 50.0) < 1.0, "the contact is the patch's projection (%s)" % contact)
		_expect(c[7] == true, "the patch came first")
		_expect(c[8] == 49.0, "before: the patch's last age (%s)" % c[8])
		_expect(c[9] == 0.0, "born at age 0 (%s)" % c[9])
	fx.update(_rec(a, "magma_seam", at, 1, 140, 44, 0.3), NAMES, _player(), 21)
	_expect(e.calls("begin").size() == 1, "begin once only")
	fx.free()

	# A wake that was there first steams when a heat patch meets it; Draw moves it; Vent ends it with
	# wet ground, which the steam's effect draws.
	fx = _driver()
	var w := Vector2i(3, 0)
	var h := Vector2i(4, 0)
	for t in 5:
		var recs := _rec(w, "wake", Vector2(900, 400), 100 + t, 40)
		recs.append_array(_rec(h, "heat_patch", Vector2(940, 410), t, 56))
		fx.update(recs, NAMES, _player(), t)
	fx.update(_rec(w, "steam", Vector2(900, 400), 0, 72), NAMES, _player(), 5)
	e = _only(fx)
	var s: Array = e.calls("begin")[0] if e.calls("begin").size() > 0 else []
	_expect(s.size() > 0 and s[3] == false and s[6] == Vector2(940, 410) and s[7] == false,
		"steam: a circle, touched at the patch, the wake first: %s" % [s])
	var p := Vector2(900, 400)
	for t in range(1, 30):
		p += Vector2(4, 0)
		fx.update(_rec(w, "steam", p, t, 72, 0, 0, p - Vector2(4, 0)), NAMES, _player(), 5 + t + 0.5)
		var f: Array = e.calls("follow").back()
		_expect(f[1].distance_to(p - Vector2(2, 0)) < 0.01 and is_equal_approx(f[2], t + 0.5),
			"follows Draw the same frame: %s at age %s (tick %d)" % [f[1], f[2], t])
	var g := Vector2i(9, 0)
	var vent := {"serial": 1, "verb": 0, "source": w, "pos": p}
	fx.update(_rec(g, "wet_ground", p, 0, 84, 0, 0, null, 300), NAMES, _player([vent]), 35)
	fx.update(_rec(g, "wet_ground", p, 1, 84, 0, 0, null, 299), NAMES, _player([vent]), 36)
	_expect(e.calls("vent").size() == 1 and e.calls("vent")[0][1] == 30.0, "one vent, at age 30: %s" % [e.calls("vent")])
	_expect(e.calls("end").size() == 1 and e.calls("end")[0][1] == 30.0, "ends with its record: %s" % [e.calls("end")])
	var r: Array = e.calls("residue")
	_expect(r.size() == 2 and r[1][1] == 1.0 and r[1][2] == 299.0, "the wet ground goes to the steam: %s" % [r])
	_expect(e.calls("follow").back()[2] == 31.0 and e.calls("follow").back()[1] == p, "the ending runs on where it was")
	_expect(fx.count() == 1 and fx.dissipating() == 1, "ending: counted, dissipating (%d, %d)" % [fx.count(), fx.dissipating()])
	e.done = true
	fx.update(PackedFloat32Array(), NAMES, _player(), 37)
	_expect(fx.count() == 0 and fx.get_child_count() == 0, "freed when finished")
	# Wet ground nobody vented draws nothing.
	fx.update(_rec(Vector2i(10, 0), "wet_ground", Vector2(200, 200), 0, 84), NAMES, _player(), 38)
	_expect(fx.get_child_count() == 0, "stray wet ground: no effect")
	fx.free()

	# Ends by itself: end, never vent. Found mid-life: no partner, no order.
	fx = _driver()
	var m := Vector2i(5, 0)
	fx.update(_rec(m, "mud_trench", Vector2(100, 100), 200, 140, 44), NAMES, _player(), 0)
	e = _only(fx)
	var mid: Array = e.calls("begin")[0]
	_expect(mid[6] == Vector2(100, 100) and mid[7] == false and mid[8] == 0.0 and mid[9] == 200.0,
		"mid-life: contact at the field, age 200: %s" % [mid])
	fx.update(PackedFloat32Array(), NAMES, _player(), 1)
	_expect(e.calls("end").size() == 1 and e.calls("vent").is_empty(), "ends by itself with no vent")
	fx.reset()
	await process_frame
	_expect(fx.count() == 0 and fx.get_child_count() == 0, "reset frees it")
	fx.free()

	# Two fusions on one tick, 300 px apart: each touched by its own patch.
	fx = _driver()
	var keys := [Vector2i(1, 0), Vector2i(2, 0)]
	var xs := [300.0, 600.0]
	var hits := [Vector2(310, 1020), Vector2(590, 1020)]
	var recs := PackedFloat32Array()
	for i in 2:
		recs.append_array(_rec(keys[i], "fault_line", Vector2(xs[i], 1000), 5, 140, 40))
		recs.append_array(_rec(Vector2i(7 + i, 0), "heat_patch", hits[i], 9, 56))
	fx.update(recs, NAMES, _player(), 0)
	recs = PackedFloat32Array()
	for i in 2:
		recs.append_array(_rec(keys[i], "magma_seam", Vector2(xs[i], 1000), 0, 140, 44))
	fx.update(recs, NAMES, _player(), 1)
	var contacts := []
	for kid in fx.get_children():
		contacts.append(kid.calls("begin")[0][6])
	_expect(contacts.size() == 2 and Vector2(310, 1000) in contacts and Vector2(590, 1000) in contacts,
		"each seam its own contact: %s" % [contacts])
	fx.free()
	done += 1
