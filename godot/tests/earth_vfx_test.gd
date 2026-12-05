extends SceneTree
## Earth VFX (lab Earth 06, 07-12, 15, 16) headless checks:
## 1. Port: every copied effect builds and runs through its whole life without errors.

const DIR := "res://vfx/earth/"
var ok := true


func _initialize() -> void:
	await _check_port()
	print("EARTH VFX %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("EARTH VFX FAIL: ", what)
		ok = false
	return cond


func _check_port() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	await process_frame # nodes added during _initialize are not ready until the tree runs
	for name in ["stone_fist", "mountain_sweep", "tectonic_overturn", "stone_bastion", "fault"]:
		var fx: Node3D = load(DIR + name + ".gd").new()
		stage.add_child(fx)
		fx.set_process(false)
		for i in 240:
			fx._process(1.0 / 60.0)
		_expect(is_equal_approx(fx._age, 4.0), "%s ran its life (%s)" % [name, fx._age])
	var drive: Node3D = load(DIR + "monument_drive.gd").new()
	stage.add_child(drive)
	drive.cast(Vector2(0, 0), Vector2.RIGHT)
	for i in 30:
		drive.advance(1.0)
		if i > 12:
			drive.travel(Vector2(i * 0.3, 0))
	drive.settled(Vector2(9, 0))
	for i in 60:
		drive.advance(1.0)
	drive.expired()
	for i in 60:
		drive.advance(1.0)
	var leap: Node3D = load(DIR + "seismic_leap.gd").new()
	stage.add_child(leap)
	leap.leap_start(Vector2.ZERO, Vector2.RIGHT)
	for i in 9:
		leap.rider(Vector2(i * 0.25, 0), (i + 1) / 9.0)
		leap.advance(1.0)
	leap.land(Vector2(2.25, 0), 70.0 / 40.0)
	for i in 60:
		leap.advance(1.0)
	var cata: Node3D = load(DIR + "cataclysm.gd").new()
	stage.add_child(cata)
	var seen := {}
	for a in 181:
		cata.sample(float(a))
		seen[a] = cata.erupted()
	_expect(seen[0] == 0 and seen[1] == 1 and seen[18] == 1 and seen[19] == 2 and seen[163] == 10 and seen[180] == 10,
		"cataclysm erupts at field ages 1 + 18k (%s, %s, %s, %s)" % [seen[1], seen[19], seen[163], seen[180]])
	await process_frame
	stage.free()
