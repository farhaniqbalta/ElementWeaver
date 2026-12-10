extends SceneTree
## M6.4a: the ported rig and the four element clip kits load and build one library.

const RIG := "res://character/rig/Superhero_Male_FullBody.gltf"
## Clips the lab approved (Anim 03-07), one per move plus loop/transition variants.
const CORE := [
	"f01_flame_fist", "f02_flame_sweep", "f03_twin_inferno", "f04_flame_rampart", "f05_vent",
	"f06_solar_inferno", "fh01_in", "fh01_loop", "fh01_out", "fd01_forward", "fd01_back",
	"w01_rising_current", "w02_ebbing_current", "w03_breaking_tide", "w04_rising_spring", "w05_draw",
	"w06_torrential_dominion", "wh01_in", "wh01_out",
	"e01_stone_fist", "e02_mountain_sweep", "e03_tectonic_overturn", "e04_stone_bastion", "e05_fault",
	"e06_cataclysm", "eh01_monument_drive", "ed01_forward",
	"a01_wind_sweep", "a02_air_dome", "a03_spiral_gale", "a04_wandering_cyclone", "a05_carry",
	"a06_tempest", "ah01_in", "ah01_out", "guard",
]

var ok := true


func _initialize() -> void:
	var Lib = load("res://character/clip_library.gd")
	_expect(Lib != null, "clip_library.gd exists")
	if Lib == null:
		_done()
		return
	var rig: Node = (load(RIG) as PackedScene).instantiate()
	root.add_child(rig)
	var sk := _skeleton(rig)
	_expect(sk != null, "the rig has a skeleton")
	var lib: AnimationLibrary = Lib.build(sk, str(rig.get_path_to(sk)))
	for n in CORE:
		_expect(lib.has_animation(n), "clip %s is in the library" % n)
	for n in lib.get_animation_list():
		if n == "guard":
			_expect(lib.get_animation(n).loop_mode == Animation.LOOP_LINEAR, "guard loops")
		_expect(Lib.length_ticks(n) > 0, "%s has a length" % n)
		var want: float = Lib.length_ticks(n) / 60.0
		_expect(absf(lib.get_animation(n).length - want) < 1e-3, "%s length %.4f is %d ticks" % [n, lib.get_animation(n).length, Lib.length_ticks(n)])
	_expect(Lib.names().size() == lib.get_animation_list().size(), "names() lists the whole library")
	_done()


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


func _done() -> void:
	print("CHARACTER %s" % ("OK" if ok else "FAIL"))
	quit(0 if ok else 1)
