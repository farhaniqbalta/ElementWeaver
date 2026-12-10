extends RefCounted
## Enemy 02 body: one smooth surface of revolution, built once per variant (no seams, no
## crease between top and belly). Unit diameter, base on y = 0, faces +Z. The profile runs
## from the bottom pole to the top: the lower half is flatter and wider (a superellipse
## exponent that eases from `foot` at the bottom to 1 at the top), the top is round with a
## small tip. Shared vertices and wrapped longitude give smooth normals everywhere.

static func build(width := 1.0, height := 0.72, foot := 0.55, belly := 0.12, tip := 0.07, rings := 20, segments := 32) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r0 := width * 0.5
	var rows: Array = [] # per ring: [radius, y]
	for i in rings + 1:
		var phi := lerpf(-PI / 2.0, PI / 2.0, float(i) / rings)
		var s := sin(phi)
		var c := maxf(cos(phi), 0.0)
		var up := s * 0.5 + 0.5 # 0 bottom .. 1 top
		var e := lerpf(foot, 1.0, smoothstep(0.0, 1.0, up))
		var r := r0 * pow(c, e) * (1.0 + belly * (1.0 - up) * c)
		var y := height * (0.5 + 0.5 * s)
		y += tip * height * pow(maxf(s, 0.0), 8.0) # soft peak, smooth at the pole
		rows.append([r, y])
	# Vertices: bottom pole, rings 1..rings-1, top pole.
	st.set_smooth_group(0)
	var verts := PackedVector3Array()
	verts.append(Vector3(0, rows[0][1], 0))
	for i in range(1, rings):
		for j in segments:
			var a := TAU * j / segments
			verts.append(Vector3(sin(a) * rows[i][0], rows[i][1], cos(a) * rows[i][0]))
	verts.append(Vector3(0, rows[rings][1], 0))
	for v in verts:
		st.add_vertex(v)
	var top := verts.size() - 1
	var ring := func(i: int, j: int) -> int: return 1 + (i - 1) * segments + (j % segments)
	for j in segments: # bottom fan (Godot: clockwise front faces)
		st.add_index(0)
		st.add_index(ring.call(1, j))
		st.add_index(ring.call(1, j + 1))
	for i in range(1, rings - 1):
		for j in segments:
			var a: int = ring.call(i, j)
			var b: int = ring.call(i, j + 1)
			var c2: int = ring.call(i + 1, j)
			var d: int = ring.call(i + 1, j + 1)
			st.add_index(a); st.add_index(c2); st.add_index(b)
			st.add_index(b); st.add_index(c2); st.add_index(d)
	for j in segments: # top fan
		st.add_index(ring.call(rings - 1, j))
		st.add_index(top)
		st.add_index(ring.call(rings - 1, j + 1))
	st.generate_normals()
	return st.commit()
