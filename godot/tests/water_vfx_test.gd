extends SceneTree
## Water 08 (lab effect, presentation only), headless:
## 1. The copied effect loads and samples every tick of each chain ending.

const FX_PATH := "res://vfx/water/water_fx.gd"


func _initialize() -> void:
	call_deferred("_run") # the root is in the tree (nodes get _ready) only after _initialize


func _run() -> void:
	var ok := _check_effect()
	print("WATER VFX OK" if ok else "WATER VFX FAIL")
	quit(0 if ok else 1)


func _expect(cond: bool, what: String) -> bool:
	if not cond:
		printerr("WATER VFX FAIL: ", what)
	return cond


func _check_effect() -> bool:
	if not ResourceLoader.exists(FX_PATH):
		return _expect(false, "effect script missing")
	var fx_script: GDScript = load(FX_PATH)
	var ok := true
	var finishes := []
	for last in [1, 2, 3]:
		var fx: Node3D = fx_script.new()
		fx.last = last
		root.add_child(fx)
		var t: float = fx.start()
		while t <= fx.finish():
			fx.sample(t)
			t += 0.5
		finishes.append(fx.finish())
		fx.free()
	ok = _expect(finishes == [30.0, 46.0, 118.0], "finish() per ending %s" % [finishes]) and ok
	return ok
