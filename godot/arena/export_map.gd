extends SceneTree
## Dev tool: the pack's "meadow" boundary and solid-prop colliders, taken from the stage so the
## simulation and the picture cannot drift apart.
##   godot --headless --path godot -s res://arena/export_map.gd -- <out.json>
## Then paste the result into packs/gameplay/elemental/pack.json (maps -> meadow) with
## scripts/apply_meadow_map.py. Positions are world px (1 m = 100 px).

const INSET := 1.0 # metres inland of the rim: the playable edge (arena-02 proposal)
const STEP := 8 # one boundary point per 8 of the 1440 rim samples: 180 points, one per ~1 m
const ERODE := 24 # rim samples each side: the smallest bay or tooth the boundary follows (~3 m)
const SMOOTH := 8 # then averaged over this many each side (<= ERODE, so the average never passes the rim)


func _initialize() -> void:
	var stage: Node3D = load("res://arena/arena_stage.tscn").instantiate()
	root.add_child(stage)
	await process_frame # _ready builds the stage
	# Radial form (the rim is star-shaped around C): erode the rim's distance over a window so the
	# outline has no teeth or loops, take the inset, and sample every STEP. A radial outline is
	# always a simple polygon, which the Rust boundary requires.
	var n: int = stage.RHO_N
	var dist := PackedFloat32Array()
	for i in n:
		dist.append((stage.outline[i] - stage.C).length())
	var eroded := PackedFloat32Array()
	for i in n:
		var lo := INF
		for k in range(-ERODE, ERODE + 1):
			lo = minf(lo, dist[posmod(i + k, n)])
		eroded.append(lo)
	var points := []
	var poly := PackedVector2Array()
	for i in range(0, n, STEP):
		# Each eroded value in the window is <= the rim distance at i (the window of each reaches i),
		# so the mean is too: the outline stays inside the rim, with sharp corners rounded off. Round
		# corners matter: the Rust boundary closes convex corners with round caps, and a sharp reflex
		# corner would let a cap poke into the island.
		var sum := 0.0
		for k in range(-SMOOTH, SMOOTH + 1):
			sum += eroded[posmod(i + k, n)]
		var dir: Vector2 = (stage.outline[i] - stage.C).normalized() # the rim is an ellipse: its bearing is not the sample's angle
		var p: Vector2 = stage.C + dir * (sum / (2 * SMOOTH + 1) - INSET)
		poly.append(p)
		points.append([roundi(p.x * 100.0), roundi(p.y * 100.0)])
	var colliders := []
	for s in stage.solids:
		var p: Vector2 = s[0]
		if _well_inside(p, poly):
			colliders.append({"shape": "circle", "center": [roundi(p.x * 100.0), roundi(p.y * 100.0)], "radius": roundi(s[1] * 100.0), "kind": s[2]})
	var out := OS.get_cmdline_user_args()
	var f := FileAccess.open(out[0], FileAccess.WRITE)
	f.store_string(JSON.stringify({"boundary": points, "colliders": colliders, "player_start": [roundi(stage.C.x * 100.0), roundi(stage.C.y * 100.0)]}))
	f.close()
	print("export_map: %d boundary points, %d colliders" % [points.size(), colliders.size()])
	quit()


## Inside the outline by at least 10 cm: a prop on the line is half out of reach and its position
## would depend on rounding, so it is left out (tests/arena_test.gd applies the same rule).
static func _well_inside(p: Vector2, poly: PackedVector2Array) -> bool:
	if not Geometry2D.is_point_in_polygon(p, poly):
		return false
	for i in poly.size():
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])) < 0.1:
			return false
	return true
