extends RefCounted
## All four element kits as one AnimationLibrary (lab Anim 03-07). Each kit bakes its own
## clips plus a `guard` loop; the first `guard` wins. Lengths are authored in ticks (60 Hz).

const KITS := [
	preload("res://character/fire/fire_kit.gd"),
	preload("res://character/water/water_kit.gd"),
	preload("res://character/earth/earth_kit.gd"),
	preload("res://character/air/air_kit.gd"),
	preload("res://character/locomotion_kit.gd"),
]


static var _ticks := {}


static func build(skeleton: Skeleton3D, track_root: String) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	for kit in KITS:
		var part: AnimationLibrary = kit.build(skeleton, track_root)
		for n in part.get_animation_list():
			if not lib.has_animation(n):
				lib.add_animation(n, part.get_animation(n))
				_ticks[n] = roundi(part.get_animation(n).length * 60.0)
	return lib


## Length of a clip in ticks (60 Hz) as built; 0 for unknown names. Valid after `build`.
static func length_ticks(clip: String) -> int:
	return _ticks.get(clip, 0)


static func names() -> PackedStringArray:
	return PackedStringArray(_ticks.keys())
