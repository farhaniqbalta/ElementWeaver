extends SceneTree
## M6.4f: the fusion effects on synthetic records, headless.
## 1. Driver: a transform starts one effect where the two touched, in the right order; it follows its
##    record (Water Draw), hears its Vent, ends with its record and passes on the vent's wet ground;
##    a field found mid-life starts with no fusion moment; two fusions keep their own partners.
## 2. Magma: the heat runs the seam's length, its parts stay on the seam, a pause holds them, a vent
##    erupts, and after its record it cools and is gone; the round pool stays round its middle.
## 4. Mud: the water soaks the trench's length and it opens, its mud stays on it, a pause holds it; it dries
##    and is gone after its record; the round pool stays round its middle.
## Where parts are drawn (MultiMesh instances) is only kept by a real renderer: those checks run when the test
## has a window (run it without --headless) and are reported as skipped in CI's headless run.
## 3. Steam: the cloud stays on its record, follows Draw the same frame, bursts see-through at a vent
##    out to the burst's radius, draws the wet ground till it dries, and when left alone thins away.

const FX := "res://vfx/fusion/fusion_fx.gd"
const STUB := preload("res://tests/fusion_stub.gd")
const NAMES := {0: "fault_line", 1: "heat_patch", 2: "wake", 3: "magma_seam", 4: "steam", 5: "mud_trench", 6: "wet_ground"}
const DEF := {"fault_line": 0, "heat_patch": 1, "wake": 2, "magma_seam": 3, "steam": 4, "mud_trench": 5, "wet_ground": 6}
var ok := true
var drawn := DisplayServer.get_name() != "headless" # instance positions are kept: a real renderer
var done := 0 # checks that ran to their end: a script error only leaves its function


func _initialize() -> void:
	await process_frame
	await _check_driver()
	_check_magma()
	_check_steam()
	_check_mud()
	if drawn:
		await _check_glow()
	_expect(done == (5 if drawn else 4), "every check ran (%d)" % done)
	print("FUSION VFX %s%s" % ["OK" if ok else "FAIL", "" if drawn else " (positions skipped: headless)"])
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

	# A fault that fuses on the tick it ruptures (never seen as a fault): the patch was there first.
	fx = _driver()
	fx.update(_rec(Vector2i(2, 0), "heat_patch", Vector2(1618, 1000), 60, 56), NAMES, _player(), 0)
	fx.update(_rec(Vector2i(6, 0), "magma_seam", Vector2(1490, 927), 0, 140, 44, 0.48), NAMES, _player(), 1)
	var quick: Array = _only(fx).calls("begin")[0]
	_expect(quick[7] == true and quick[8] == 60.0, "fused as it ruptured: the patch came first (%s, %s)" % [quick[7], quick[8]])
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


## Every visible instance of the effect's MultiMeshes, in the effect's own frame (+X along a line).
func _parts(e: Node3D) -> Array:
	var out := []
	for kid in e.get_children():
		if kid is MultiMeshInstance3D:
			var mm: MultiMesh = kid.multimesh
			for i in mm.visible_instance_count:
				out.append(kid.transform * mm.get_instance_transform(i).origin)
	return out


func _mags(e: Node3D) -> PackedInt32Array:
	var n := PackedInt32Array()
	for kid in e.get_children():
		if kid is MultiMeshInstance3D:
			n.append(kid.multimesh.visible_instance_count)
	return n


func _check_magma() -> void:
	var at := Vector2(500, 300)
	var e: Node3D = load("res://vfx/fusion/magma.gd").new()
	root.add_child(e)
	e.begin(at, 0.3, true, 140, 44, at + Vector2.from_angle(0.3) * 40.0, false, 30, 0)
	var half := 140.0 / 64.0
	var xf: Transform3D = e.transform
	_expect(xf.origin.is_equal_approx(Vector3(at.x, 0, at.y) / 64.0), "on the record (%s)" % xf.origin)
	for t in range(0, 41):
		e.follow(at, t)
	var open: float = e._floor.get_shader_parameter("open")
	var contact := 40.0 / 64.0
	_expect(open >= half + contact, "the heat has run the seam's length by 40 (%.2f)" % open)
	for t in range(41, 201):
		e.follow(at, t)
	var parts := _parts(e)
	_expect(parts.size() > 50, "the seam is alive at 200 (%d parts)" % parts.size())
	var off := parts.filter(func(p: Vector3) -> bool: return absf(p.x) > half + 1.5 or absf(p.z) > 22.0 / 64.0 + 1.5)
	_expect(not drawn or off.is_empty(), "every part on the seam (%d off, e.g. %s)" % [off.size(), off.slice(0, 3)])
	_expect(not drawn or parts.any(func(p: Vector3) -> bool: return absf(p.x) > half * 0.5), "parts along the seam, not heaped at its middle")
	var before := parts
	e.follow(at, 200)
	_expect(_parts(e) == before, "a pause holds it")
	# the same seam, vented at 250, and one left alone
	var calm: Node3D = load("res://vfx/fusion/magma.gd").new()
	root.add_child(calm)
	calm.begin(at, 0.3, true, 140, 44, at, false, 30, 0)
	for t in range(201, 251):
		e.follow(at, t)
	e.vent(250)
	e.end(250)
	_expect(e.shake > 0.5, "the vent shakes the camera (%.2f)" % e.shake)
	for t in range(251, 266):
		e.follow(at, t)
	calm.follow(at, 265)
	var fountain: int = _mags(e)[1] - _mags(calm)[1]
	_expect(fountain > 20, "the vent throws up a fountain (%d more molten blobs)" % fountain)
	var t := 266
	while not e.finished() and t < 250 + 121:
		e.follow(at, t)
		t += 1
	_expect(e.finished(), "cooled and finished within 120 ticks of its end (%d)" % t)
	_expect(Array(_mags(e)).max() == 0 and e._floor.get_shader_parameter("fade") == 0.0, "nothing left drawn: %s" % _mags(e))
	calm.end(420)
	t = 420
	while not calm.finished() and t < 420 + 121:
		calm.follow(at, t)
		t += 1
	_expect(calm.finished(), "a seam that ran out finishes within 120 ticks (%d)" % t)
	# the round pool
	var pool: Node3D = load("res://vfx/fusion/magma.gd").new()
	root.add_child(pool)
	pool.begin(at, 0.0, false, 64, 0, at, true, 30, 0)
	for t2 in range(0, 201):
		pool.follow(at, t2)
	parts = _parts(pool)
	off = parts.filter(func(p: Vector3) -> bool: return Vector2(p.x, p.z).length() > 1.6)
	_expect(parts.size() > 30 and (not drawn or off.is_empty()), "the pool's parts round its middle (%d, %d off)" % [parts.size(), off.size()])
	for n in [e, calm, pool]:
		n.free()
	done += 1


func _steam_parts(e: Node3D) -> Array:
	var mm: MultiMesh = e._steam
	var out := []
	for i in mm.visible_instance_count:
		out.append(mm.get_instance_transform(i).origin)
	return out


func _mean(ps: Array) -> Vector2:
	var m := Vector2.ZERO
	for p: Vector3 in ps:
		m += Vector2(p.x, p.z)
	return m / maxf(ps.size(), 1.0)


func _check_steam() -> void:
	var at := Vector2(700, 500)
	var e: Node3D = load("res://vfx/fusion/steam.gd").new()
	root.add_child(e)
	e.begin(at, 0.0, false, 72, 0, at + Vector2(30, 0), true, 80, 0)
	for t in range(0, 401):
		e.follow(at, t)
		if t in [60, 200, 400]:
			var ps := _steam_parts(e)
			_expect(ps.size() > 30 and (not drawn or _mean(ps).length() < 0.2), "the cloud on its record at %d (%d puffs, off %.2f)" % [t, ps.size(), _mean(ps).length()])
	# Water Draw: 4 px a tick
	var p := at
	for t in range(401, 431):
		p += Vector2(4, 0)
		e.follow(p, t)
		var want := (p - at) / 64.0
		_expect(Vector2(e.centre().x, e.centre().z).distance_to(want) < 0.01, "follows Draw the same frame (%s vs %s)" % [e.centre(), want])
	var here := (p - at) / 64.0
	var body := _steam_parts(e).filter(func(q: Vector3) -> bool: return Vector2(q.x, q.z).distance_to(here) < 72.0 / 64.0 + 0.3)
	_expect(not drawn or body.size() >= 40, "the drawn cloud's body is on its record, its trail behind (%d puffs on it)" % body.size())
	e.vent(430)
	e.end(430)
	_expect(e.shake > 0.8, "the burst shakes the camera (%.2f)" % e.shake)
	var widest := 0.0
	var burst := Vector3((p - at).x, 0, (p - at).y) / 64.0
	for t in range(431, 470):
		e.follow(p, t)
		for s in e._ring.get_surface_count():
			for v: Vector3 in e._ring.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				widest = maxf(widest, Vector2(v.x - burst.x, v.z - burst.z).length())
	_expect(widest >= 140.0 / 64.0 and widest < 140.0 / 64.0 + 0.5, "the shock ring reaches the burst's radius (%.2f)" % widest)
	# (see-through is custom data, which the headless server does not keep: the capture shows it)
	_expect(e._steam.visible_instance_count > 0, "the burst's steam is flung out")
	for r in range(0, 300):
		e.follow(p, 470 + r)
		e.residue(r, 300 - r)
		if r == 150:
			_expect(e._floor.get_shader_parameter("residue") > 0.5, "the wet ground is drawn")
		_expect(not e.finished(), "lives while its wet ground does (%d)" % r)
	e.follow(p, 770)
	_expect(e.finished(), "finished once the wet ground is gone")
	_expect(e._steam.visible_instance_count == 0 and e._floor.get_shader_parameter("residue") < 0.01, "nothing left drawn")
	# left alone: it thins away at the end of its life, with no burst
	var calm: Node3D = load("res://vfx/fusion/steam.gd").new()
	root.add_child(calm)
	calm.begin(at, 0.0, false, 72, 0, at, false, 20, 0)
	var t := 0
	while not calm.finished() and t < 560:
		calm.follow(at, t)
		if t == 480:
			calm.end(480)
		_expect(calm._ring.get_surface_count() == 0, "no burst when left alone")
		t += 1
	_expect(calm.finished() and t > 480, "it thins away after its 8 s (%d)" % t)
	e.free()
	calm.free()
	done += 1


## The glow is additive over a transparent overlay: its quad's dark corners add no alpha (no black box round it).
func _check_glow() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(64, 64)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.0
	cam.position = Vector3(0, 0, 5)
	view.add_child(cam)
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	quad.scale = Vector3(1.9, 1.9, 1.0)
	var glow := ShaderMaterial.new()
	glow.shader = load("res://vfx/fusion/glow.gdshader")
	quad.material_override = glow
	view.add_child(quad)
	for i in 4:
		await process_frame
	var img := view.get_texture().get_image()
	var corner := img.get_pixel(5, 5)
	var middle := img.get_pixel(32, 32)
	_expect(corner.a < 0.05, "a glow's corner stays clear (alpha %.2f)" % corner.a)
	_expect(middle.a > 0.3 and middle.r > 0.3, "a glow's middle glows (%s)" % middle)
	view.free()
	done += 1


func _check_mud() -> void:
	var at := Vector2(500, 300)
	var e: Node3D = load("res://vfx/fusion/mud.gd").new()
	root.add_child(e)
	e.begin(at, 0.3, true, 140, 44, at - Vector2.from_angle(0.3) * 40.0, true, 30, 0)
	var half := 140.0 / 64.0
	_expect(e.transform.origin.is_equal_approx(Vector3(at.x, 0, at.y) / 64.0), "on the record")
	_expect(e.shake > 0.3, "the fusion thumps (%.2f)" % e.shake)
	for t in range(0, 41):
		e.follow(at, t)
	_expect(e._floor.get_shader_parameter("open") >= half + 40.0 / 64.0, "the trench has opened its length by 40")
	for t in range(41, 201):
		e.follow(at, t)
	var parts := _parts(e)
	_expect(parts.size() > 20, "the trench is alive at 200 (%d parts)" % parts.size())
	var off := parts.filter(func(p: Vector3) -> bool: return absf(p.x) > half + 1.5 or absf(p.z) > 22.0 / 64.0 + 1.5)
	_expect(not drawn or off.is_empty(), "every part on the trench (%d off)" % off.size())
	var before := parts
	e.follow(at, 200)
	_expect(_parts(e) == before, "a pause holds it")
	for t in range(201, 360):
		e.follow(at, t)
	_expect(e._floor.get_shader_parameter("dry") > 0.9, "it has dried by the end of its life")
	e.end(360)
	var t := 360
	while not e.finished() and t < 360 + 41:
		e.follow(at, t)
		t += 1
	_expect(e.finished(), "gone within 40 ticks of its end (%d)" % t)
	_expect(Array(_mags(e)).max() == 0 and e._floor.get_shader_parameter("fade") == 0.0, "nothing left drawn: %s" % _mags(e))
	var pool: Node3D = load("res://vfx/fusion/mud.gd").new()
	root.add_child(pool)
	pool.begin(at, 0.0, false, 64, 0, at, false, 30, 0)
	for t2 in range(0, 201):
		pool.follow(at, t2)
	parts = _parts(pool)
	off = parts.filter(func(p: Vector3) -> bool: return Vector2(p.x, p.z).length() > 1.6)
	_expect(parts.size() > 10 and (not drawn or off.is_empty()), "the pool's parts round its middle (%d, %d off)" % [parts.size(), off.size()])
	e.free()
	pool.free()
	done += 1
