extends RefCounted
## Hero 02 · astral wanderer meshes, built in code (ported from the lab, M6.4d). Local frame: body diameters (the robe hem
## is about 1 wide), y up from the hem, faces +Z. UV.x is the angle around (0 = front), UV.y
## the height along the sweep (0 hem .. 1 tip).


## Linear interpolation through (h, r) keys (smooth normals hide the corners).
static func _profile(keys: PackedVector2Array, h: float) -> float:
	for i in keys.size() - 1:
		var a := keys[i]
		var b := keys[i + 1]
		if h <= b.x:
			return lerpf(a.y, b.y, clampf((h - a.x) / maxf(b.x - a.x, 0.0001), 0.0, 1.0))
	return keys[keys.size() - 1].y


## A surface of revolution swept along `spine(h)`; rings stay perpendicular to the spine. The
## hem below `wave_top` ripples with `wave` (fraction of the radius), five folds around.
static func sweep(keys: PackedVector2Array, spine: Callable, wave := 0.0, wave_top := 0.15, rings := 56, segments := 40) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rings + 1:
		var h := float(i) / rings
		var p: Vector3 = spine.call(h)
		var tan: Vector3 = (spine.call(minf(h + 0.01, 1.0)) - spine.call(maxf(h - 0.01, 0.0))).normalized()
		var u := tan.cross(Vector3(0, 0, 1)).normalized()
		var v := u.cross(tan).normalized()
		var r := _profile(keys, h)
		for j in segments + 1:
			var a := TAU * j / segments
			var rr := r * (1.0 + wave * maxf(1.0 - h / wave_top, 0.0) * sin(5.0 * a + 0.4))
			st.set_uv(Vector2(float(j) / segments, h))
			st.add_vertex(p + (u * sin(a) + v * cos(a)) * rr)
	for i in rings:
		for j in segments:
			var a := i * (segments + 1) + j
			var b := a + 1
			var c := a + segments + 1
			var d := c + 1
			st.add_index(a); st.add_index(b); st.add_index(c)
			st.add_index(b); st.add_index(d); st.add_index(c)
	st.generate_normals()
	return st.commit()


## Concept A: one piece from flared hem to a deep pointed hood whose tip falls back.
const WANDERER_HEIGHT := 1.7
const WANDERER_FACE_Y := 1.13 # face centre, for robe.gdshader

static func wanderer() -> ArrayMesh:
	var keys := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.004, 0.47), Vector2(0.1, 0.43), Vector2(0.32, 0.34),
		Vector2(0.48, 0.25), Vector2(0.54, 0.22), Vector2(0.6, 0.27), Vector2(0.67, 0.29), Vector2(0.75, 0.24),
		Vector2(0.86, 0.13), Vector2(0.95, 0.05), Vector2(1.0, 0.0)])
	var spine := func(h: float) -> Vector3:
		var bend := pow(smoothstep(0.7, 1.0, h), 1.6)
		return Vector3(0.06 * bend, WANDERER_HEIGHT * h - 0.3 * bend, -0.5 * bend)
	return sweep(keys, spine, 0.06)


## Concept B: a short bell robe with shoulders; the glass head sits on top.
const VESSEL_HEIGHT := 0.66

static func vessel_robe() -> ArrayMesh:
	var keys := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.006, 0.48), Vector2(0.18, 0.44), Vector2(0.55, 0.36),
		Vector2(0.8, 0.31), Vector2(0.93, 0.22), Vector2(1.0, 0.0)])
	var spine := func(h: float) -> Vector3:
		return Vector3(0.0, VESSEL_HEIGHT * h, 0.0)
	return sweep(keys, spine, 0.05, 0.2, 32, 40)


## A ribbon scarf from the neck, trailing back with a lazy S. Two-sided, UV.x along its length.
## Motion (cast_stage.gd rebuilds it each frame): `phase` runs a travelling wave down the scarf,
## `swing` scales its side-to-side, `droop` how far it hangs (0 = streams straight back when moving).
static func scarf(from: Vector3, length := 0.95, width := 0.12, steps := 24, phase := 0.0, swing := 1.0, droop := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []
	for i in steps + 1:
		var t := float(i) / steps
		var side := 0.28 * sin(t * 3.4 - phase) * t * swing + 0.12 * t
		var down := (-0.18 * t * t - 0.05 * sin(t * 6.0 - phase * 1.3) * t * swing) * droop
		pts.append(from + Vector3(side, down, -length * t))
	for i in steps + 1:
		var t := float(i) / steps
		var p: Vector3 = pts[i]
		var tan: Vector3 = (pts[mini(i + 1, steps)] - pts[maxi(i - 1, 0)]).normalized()
		var twist := 0.9 * sin(t * 4.0)
		var side := tan.cross(Vector3.UP).normalized().rotated(tan, twist)
		var w := width * lerpf(1.0, 0.45, t)
		st.set_uv(Vector2(t, 0.0)); st.add_vertex(p - side * w * 0.5)
		st.set_uv(Vector2(t, 1.0)); st.add_vertex(p + side * w * 0.5)
	for i in steps:
		var a := i * 2
		st.add_index(a); st.add_index(a + 1); st.add_index(a + 2)
		st.add_index(a + 1); st.add_index(a + 3); st.add_index(a + 2)
	st.generate_normals()
	return st.commit()
