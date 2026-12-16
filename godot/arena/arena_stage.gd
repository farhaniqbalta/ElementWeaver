extends Node3D
## Arena 04 (Cumulus Sea) from the visual-experiment lab, adapted to live inside arena_view.gd:
## the lab's own viewport, camera sync, args and placeholder player are removed; the camera is
## driven by the view. 72 x 48 m world, 1 unit = 1 m = 100 world px, placement in metres.

const DIR := "res://arena/"
const MAP := Vector2(72.0, 48.0) # 7200 x 4800 px; MAX_WORLD is 16384
const C := Vector2(36.0, 24.0)
const R := Vector2(31.0, 20.5)
const RHO_N := 1440
const ZOOM := 1.2
const GAME_H := 1024.0 / ZOOM / 100.0 # 8.53 m visible height
const OVERVIEW_H := 46.0
const SUN := Vector3(0.75, -1.0, 0.15)
const TOWARD_CAM := Vector2(0.70710678, 0.70710678)
const FIELD_RECT := Rect2(-20.0, -20.0, 112.0, 88.0) # m: the baked meadow fields cover the island and the clouds' cliff hug
const FIELD_PX := 8.0 # texels per metre
const CHUNK := 6.0 # m: grass, flowers, foliage and rocks are one MultiMesh per cell, so the camera culls them
const GRASS_SECTORS := 48 # the rim band's grass in arcs of ~3.5 m, one MultiMesh each: cheaper to bucket than 110k tufts by cell
const SMALL_LOBE := 0.1 # m: vine clumps, blossoms and shrub lobes under this radius use the low-poly sphere
const IVORY := Color("#CFC3A6")
const GOLD := Color("#C9A85E")
const STONE := Color("#8A8478")

var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var world: Node = self # lab leftover: everything is added to the stage
var frame_size := Vector2i(1280, 720)
var view := "game"
var focus := Vector2.INF # --focus=x,z: game-zoom camera on a ground point instead of the player
var cloud_mode := "relief" # puffs (Arena 02) | plane | slices | relief | hybrid (relief + haze)
var shot_path := ""
var frames := 0
var cam: Camera3D
var rho := PackedFloat32Array()
var rho_tex: ImageTexture
var outline := PackedVector2Array()
var normals := PackedVector2Array()
var player := Vector2.ZERO
var cam_target := Vector3.ZERO
var wet := {}
var lobes := [] # [pos, radius, color] for every leaf clump, one MultiMesh
var stones := [] # [pos, radius]
var solids: Array = [] # props the player cannot walk through: [ground point in m, radius in m, kind]; export_map.gd turns them into the pack's colliders
var ground_mat: ShaderMaterial
var cliff_mat: ShaderMaterial
var cloud_mat: ShaderMaterial
var field_tex: Texture2D # meadow_bake.gdshader's output: edge_sdf, broad fbm, wind-phase fbm
var toon_cache := {}
var sphere := SphereMesh.new()
var small_sphere := SphereMesh.new()
var drift: Array[Node3D] = []
var petals: Array[Transform3D] = [] # one MultiMesh, moved on the CPU (bounded, see _process)
var petal_mm := MultiMesh.new()


func _ready() -> void:
	rng.seed = 21
	noise.seed = 9
	noise.frequency = 1.0
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 24
	sphere.rings = 12
	small_sphere.radius = 1.0
	small_sphere.height = 2.0
	small_sphere.radial_segments = 12
	small_sphere.rings = 6
	_island_shape()
	_bake_fields()
	ground_mat = _shader("ground")
	_field_params(ground_mat)
	cliff_mat = _shader("cliff")
	cloud_mat = _shader("cloud")
	cloud_mat.set_shader_parameter("sun_dir", -SUN.normalized())
	var e := rim(0.78, 0.0)
	player = e[0] - (e[0] - C).normalized() * 8.0 # layout anchor for streams and clearings
	_camera()
	_lighting()
	_landmass(outline, normals, 7.0, 0.0)
	_underside()
	_streams()
	_scenery()
	_grass()
	_flowers()
	_foliage()
	_rocks(stones, STONE)
	_clouds()
	_petals()


const DRIFT_SWAY := 1.5 # m: a drifting object oscillates about its home (0.05 m/s peak), never wanders off
const DRIFT_RATE := 0.0333 # rad/s
const PETAL_Y := Vector2(0.3, 2.2) # petals live in a box of PETAL_HALF metres around the player spot and recycle inside it
const PETAL_HALF := 9.0
var elapsed := 0.0
var drift_home: Array[float] = []


func _process(delta: float) -> void:
	elapsed += delta
	for i in drift.size():
		drift[i].position.x = drift_home[i] + DRIFT_SWAY * sin(elapsed * DRIFT_RATE)
	if petals.is_empty():
		return
	var spin := Vector3(0.3, 1.0, 0.5).normalized()
	for i in petals.size():
		var p := petals[i]
		p.origin += Vector3(0.35, -0.12, 0.12) * delta
		# Out of the box: re-enter on the opposite side (x, z) or at the top (y), so the count and
		# density stay constant however long the game runs.
		if p.origin.x > player.x + PETAL_HALF:
			p.origin.x -= 2.0 * PETAL_HALF
		if p.origin.z > player.y + PETAL_HALF:
			p.origin.z -= 2.0 * PETAL_HALF
		if p.origin.y < PETAL_Y.x:
			p.origin.y = PETAL_Y.y
		p.basis = Basis(spin, delta * (1.0 + i % 3)) * p.basis # as Node3D.rotate
		petals[i] = p
		petal_mm.set_instance_transform(i, p)


# --- island shape ---------------------------------------------------------------------

## Rim radius in ellipse units at angle t: an asymmetric outline with bays and a promontory.
func _rho_at(t: float) -> float:
	var r := 1.0 + 0.11 * noise.get_noise_2d(cos(t) * 1.6, sin(t) * 1.6) + 0.045 * noise.get_noise_2d(cos(t) * 5.0 + 20.0, sin(t) * 5.0)
	r += 0.09 * pow(maxf(cos(t + 2.4), 0.0), 6.0) # a western promontory
	return minf(r, 1.14)


func _island_shape() -> void:
	var img := Image.create(RHO_N, 1, false, Image.FORMAT_RF)
	for i in RHO_N:
		var t := ((i + 0.5) / RHO_N - 0.5) * TAU
		var r := _rho_at(t)
		rho.append(r)
		img.set_pixel(i, 0, Color(r, 0, 0))
		outline.append(C + Vector2(cos(t), sin(t)) * R * r)
	rho_tex = ImageTexture.create_from_image(img)
	for i in RHO_N:
		var tg := outline[(i + 1) % RHO_N] - outline[(i - 1 + RHO_N) % RHO_N]
		var o := Vector2(tg.y, -tg.x).normalized()
		if o.dot(outline[i] - C) < 0.0:
			o = -o
		normals.append(o)


## The ground, grass and cloud shaders' static fields, rendered once into a half-float target by
## the same maths they used to run per pixel (meadow.gdshaderinc).
func _bake_fields() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(FIELD_RECT.size * FIELD_PX)
	vp.use_hdr_2d = true # RGBA16F: signed distances and unclamped values
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var m := ShaderMaterial.new()
	m.shader = load(DIR + "meadow_bake.gdshader")
	m.set_shader_parameter("island_rho", rho_tex)
	m.set_shader_parameter("rect", Vector4(FIELD_RECT.position.x, FIELD_RECT.position.y, FIELD_RECT.size.x, FIELD_RECT.size.y))
	var r := ColorRect.new()
	r.size = Vector2(vp.size)
	r.material = m
	vp.add_child(r)
	add_child(vp)
	field_tex = vp.get_texture()


func _field_params(m: ShaderMaterial) -> void:
	m.set_shader_parameter("meadow_field", field_tex)
	m.set_shader_parameter("meadow_field_rect", Vector4(FIELD_RECT.position.x, FIELD_RECT.position.y, FIELD_RECT.size.x, FIELD_RECT.size.y))


## Signed distance (m) to the movement boundary, 1 m inside the rim (same as meadow.gdshaderinc).
func sdf(p: Vector2) -> float:
	var q := (p - C) / R
	var rr := maxf(q.length(), 0.0001)
	var t := atan2(q.y, q.x)
	var u := (t / TAU + 0.5) * RHO_N - 0.5
	var i0 := int(floor(u))
	var rb := lerpf(rho[posmod(i0, RHO_N)], rho[posmod(i0 + 1, RHO_N)], u - i0)
	return (rr - rb) * (q / rr * R).length() + 1.0


## The rim point at angle t (radians, ellipse space), moved `inset` metres inland. Returns [point, outward normal].
func rim(t: float, inset: float) -> Array:
	var i := posmod(int(round((t / TAU + 0.5) * RHO_N - 0.5)), RHO_N)
	return [outline[i] - normals[i] * inset, normals[i]]


# --- camera ---------------------------------------------------------------------------

func _camera() -> void:
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 1.0
	cam.far = 220.0
	world.add_child(cam)
	cam.current = true


func _to_view(g: Vector2) -> Vector2:
	return Vector2(0.70710678 * (g.x - g.y), 0.35355339 * (g.x + g.y))


func _from_view(v: Vector2) -> Vector2:
	var d := v.x / 0.70710678
	var s := v.y / 0.35355339
	return Vector2((s + d) * 0.5, (s - d) * 0.5)


func _lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(SUN, Vector3.UP)
	sun.light_color = Color("#FFE2B8")
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.72
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 110.0
	world.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#4F93C9")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8E9CCB")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)


# --- land -----------------------------------------------------------------------------

func _shader(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(DIR + n + ".gdshader")
	return m


## Shared per colour: the stage asks for the same few dozen colours hundreds of times.
func _toon(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not toon_cache.has(key):
		toon_cache[key] = _new_toon(c)
	return toon_cache[key]


func _new_toon(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	return m


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0: # Godot front faces wind clockwise
		var t := b
		b = c
		c = t
	st.set_normal(n)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


## A floating landmass: a flat top in `pts` and a tapering, faceted rock skirt below it.
func _landmass(pts: PackedVector2Array, nrm: PackedVector2Array, depth: float, haze: float, y0 := 0.0) -> void:
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx := Geometry2D.triangulate_polygon(pts)
	for k in range(0, idx.size(), 3):
		var a := pts[idx[k]]
		var b := pts[idx[k + 1]]
		var c := pts[idx[k + 2]]
		_tri(top, Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(c.x, y0, c.y), Vector3.UP)
	var gm := ground_mat.duplicate() as ShaderMaterial
	gm.set_shader_parameter("haze_amount", haze)
	var mi := MeshInstance3D.new()
	mi.mesh = top.commit()
	mi.material_override = gm
	world.add_child(mi)
	var rings := 9
	var n := pts.size()
	var grid := []
	var s := 0.0
	for i in n:
		if i > 0:
			s += pts[i].distance_to(pts[i - 1])
		var d := depth * (1.0 + noise.get_noise_1d(s * 0.12 + 300.0) * 0.5)
		var col := []
		for j in rings + 1:
			var f := float(j) / rings
			var inset := f * d * 0.25 + pow(f, 2.5) * d * 0.55
			var p := pts[i] - nrm[i] * (inset + (0.0 if j == 0 else rng.randf_range(-0.08, 0.08)))
			col.append(Vector3(p.x, y0 - f * d + (0.0 if j == 0 else rng.randf_range(-0.05, 0.05)), p.y))
		grid.append(col)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var i2 := (i + 1) % n
		var out := Vector3(nrm[i].x, 0.0, nrm[i].y)
		for j in rings:
			var a: Vector3 = grid[i][j]
			var b: Vector3 = grid[i2][j]
			var c: Vector3 = grid[i2][j + 1]
			var d2: Vector3 = grid[i][j + 1]
			for t in [[a, b, c], [a, c, d2]]:
				var fn: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
				if fn.dot(out) < 0.0:
					fn = -fn
				_tri(st, t[0], t[1], t[2], fn)
	var cm := cliff_mat.duplicate() as ShaderMaterial
	cm.set_shader_parameter("haze_amount", haze)
	var ci := MeshInstance3D.new()
	ci.mesh = st.commit()
	ci.material_override = cm
	world.add_child(ci)


## Rock roots hanging under the island, for its silhouette from afar.
func _underside() -> void:
	for k in 26:
		var t := rng.randf() * TAU
		var f := rng.randf_range(0.35, 0.8)
		var p := C + Vector2(cos(t), sin(t)) * R * _rho_at(t) * f
		var c := CylinderMesh.new()
		c.top_radius = rng.randf_range(4.0, 8.0) * (1.1 - f)
		c.bottom_radius = 0.3
		c.height = rng.randf_range(6.0, 16.0) * (1.2 - f * 0.6)
		c.radial_segments = 9
		c.rings = 3
		var mi := _mesh(c, Vector3(p.x, -5.5 - c.height * 0.5, p.y), cliff_mat, Basis(Vector3.UP, rng.randf() * TAU))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # already under the island's own shadow


func _rocks(list: Array, c: Color) -> void:
	if list.is_empty():
		return
	var m := SphereMesh.new()
	m.radial_segments = 7
	m.rings = 4
	m.radius = 1.0
	m.height = 2.0
	var cells := {}
	for i in list.size():
		var r: float = list[i][1]
		_bucket(cells, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r * 1.3, r * 0.6, r)), list[i][0]))
	_chunked(m, cells, false, _toon(c), true)


## Instances bucketed by CHUNK cell (of their origin) as they are made: cell -> [transforms, colours].
func _bucket(cells: Dictionary, x: Transform3D, c := Color.WHITE) -> void:
	var key := Vector2i(floori(x.origin.x / CHUNK), floori(x.origin.z / CHUNK))
	var cell = cells.get(key)
	if cell == null:
		var xs: Array[Transform3D] = []
		var cs: Array[Color] = []
		cell = [xs, cs]
		cells[key] = cell
	cell[0].append(x)
	cell[1].append(c)


## One MultiMesh per cell (cell -> [Array[Transform3D], Array[Color]]), so each has a tight AABB
## and the camera and the shadow pass skip the cells they cannot see.
func _chunked(mesh: Mesh, cells: Dictionary, colored: bool, mat: Material, shadows: bool) -> void:
	for key in cells:
		var xs: Array[Transform3D] = cells[key][0]
		var cs: Array[Color] = cells[key][1]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = colored
		mm.mesh = mesh
		mm.instance_count = xs.size()
		for j in xs.size(): # the engine's per-instance setters beat a buffer filled float by float in GDScript
			mm.set_instance_transform(j, xs[j])
			if colored:
				mm.set_instance_color(j, cs[j])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		if not shadows:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)


## Hanging growth: a chain of leaf clumps, sometimes ending in wisteria-like blossom.
## Hanging growth: an irregular curtain of leaf clumps, sometimes ending in wisteria-like blossom.
func _vine(at: Vector3, n: Vector2) -> void:
	var length := rng.randf_range(0.4, 2.0)
	var out := Vector3(n.x, 0, n.y)
	var side := Vector3(-n.y, 0, n.x)
	var leaf := Color("#4F8558").lerp(Color("#79A866"), rng.randf())
	var y := 0.0
	while y < length:
		var f := y / length
		lobes.append([at + out * rng.randf_range(0.04, 0.14) + side * rng.randf_range(-0.2, 0.2) + Vector3.DOWN * y, rng.randf_range(0.035, 0.075) * (1.0 - f * 0.4), leaf.darkened(f * 0.2 + rng.randf() * 0.08)])
		y += rng.randf_range(0.03, 0.12)
	if rng.randf() < 0.45:
		var bloom := Color("#8F74C4").lerp(Color("#B39BDB"), rng.randf())
		for k in rng.randi_range(3, 6):
			lobes.append([at + out * 0.12 + side * rng.randf_range(-0.1, 0.1) + Vector3.DOWN * length * rng.randf_range(0.7, 1.1), rng.randf_range(0.04, 0.07), bloom.lightened(rng.randf() * 0.1)])


# --- meadow ---------------------------------------------------------------------------

func _is_wet(p: Vector2) -> bool:
	return wet.has(Vector2i(floori(p.x * 4.0), floori(p.y * 4.0)))


## Blades only in the rim band: the combat space stays a calm painted surface.
func _grass() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var a := TAU * k / 3.0 + 0.3
		var side := Vector3(cos(a), 0, sin(a)) * 0.5
		var lean := Vector3(-sin(a), 0, cos(a)) * 0.15
		st.add_vertex(-side)
		st.add_vertex(side)
		st.add_vertex(Vector3(0, 1, 0) + lean)
	var sectors := []
	for s in GRASS_SECTORS:
		var a: Array[Transform3D] = []
		sectors.append(a)
	for k in 150000:
		var i := rng.randi() % RHO_N
		var p := outline[i] - normals[i] * rng.randf_range(0.05, 4.5) + Vector2(normals[i].y, -normals[i].x) * rng.randf_range(-0.2, 0.2)
		var d := sdf(p)
		if _is_wet(p) or rng.randf() > smoothstep(-3.5, -1.5, d):
			continue
		var e := smoothstep(-3.0, -0.2, d)
		var w := lerpf(0.07, 0.13, e) * rng.randf_range(0.8, 1.2)
		var h := lerpf(0.07, 0.22, e) * rng.randf_range(0.7, 1.3)
		sectors[i * GRASS_SECTORS / RHO_N].append(Transform3D(Basis.from_scale(Vector3(w, h, w)), Vector3(p.x, 0.0, p.y)))
	var m := _shader("grass")
	_field_params(m)
	var cells := {}
	for s in GRASS_SECTORS:
		var none: Array[Color] = []
		cells[s] = [sectors[s], none]
	_chunked(st.commit(), cells, false, m, false)


func _flowers() -> void:
	var palette := [Color("#D48FAE"), Color("#9C85C8"), Color("#E9DFC8"), Color("#E0B85C"), Color("#C9739A")]
	var items := []
	for c in 520:
		var i := rng.randi() % RHO_N
		var p := outline[i] - normals[i] * rng.randf_range(0.3, 3.0)
		var col: Color = palette[rng.randi() % palette.size()]
		for f in rng.randi_range(8, 22):
			var q := p + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 0.6
			if _is_wet(q) or sdf(q) > 0.6:
				continue
			items.append([Vector3(q.x, rng.randf_range(0.1, 0.2), q.y), rng.randf_range(0.03, 0.05), col.lightened(rng.randf_range(-0.05, 0.12))])
	for s in 1400: # small field accents
		var q := Vector2(rng.randf_range(0, MAP.x), rng.randf_range(0, MAP.y))
		if sdf(q) < -1.0:
			items.append([Vector3(q.x, 0.07, q.y), rng.randf_range(0.02, 0.028), palette[2 + rng.randi() % 2]])
	var m := SphereMesh.new()
	m.radial_segments = 6
	m.rings = 3
	m.radius = 1.0
	m.height = 1.2
	var cells := {}
	for it in items:
		_bucket(cells, Transform3D(Basis.from_scale(Vector3.ONE * it[1]), it[0]), it[2])
	var mat := _new_toon(Color.WHITE) # not the shared white: this one takes the instance colour
	mat.vertex_color_use_as_albedo = true
	_chunked(m, cells, true, mat, false)


# --- water ----------------------------------------------------------------------------

func _streams() -> void:
	# Springs inland, each meandering out over a rim as a waterfall.
	_stream(player + Vector2(-5.0, -6.0), 0.95, 0.36, 1.6)
	_stream(C + Vector2(-14.0, 4.0), 2.05, 0.3, 2.2)
	_stream(C + Vector2(6.0, -9.0), -0.55, 0.32, 1.8)
	_stream(C + Vector2(-4.0, 12.0), 1.45, 0.28, 1.4)


func _stream(spring: Vector2, exit_t: float, width: float, wiggle: float) -> void:
	var e: Vector2 = rim(exit_t, -2.0)[0]
	var ctrl: Array[Vector3] = []
	var dir := (e - spring).normalized()
	var side := Vector2(-dir.y, dir.x)
	for k in 9:
		var f := k / 8.0
		var p := spring.lerp(e, f) + side * sin(f * 9.0 + exit_t) * wiggle * sin(f * PI)
		ctrl.append(Vector3(p.x, 0.0, p.y))
	var pts: Array[Vector3] = []
	for i in ctrl.size() - 1:
		var p0 := ctrl[maxi(i - 1, 0)]
		var p1 := ctrl[i]
		var p2 := ctrl[i + 1]
		var p3 := ctrl[mini(i + 2, ctrl.size() - 1)]
		for k in 12:
			var t := k / 12.0
			var p := 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t)
			if not Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), outline):
				_ribbon(pts, width)
				_waterfall(pts[pts.size() - 1], _rim_normal(pts[pts.size() - 1]), width)
				return
			pts.append(Vector3(p.x, 0.015, p.z))
	_ribbon(pts, width)
	# The spring: a small ivory basin.
	_slab(Vector3(spring.x, 0.0, spring.y) - Vector3(dir.x, 0, dir.y) * 0.5, atan2(dir.y, dir.x))


func _rim_normal(p: Vector3) -> Vector3:
	var best := 0
	for i in outline.size():
		if outline[i].distance_squared_to(Vector2(p.x, p.z)) < outline[best].distance_squared_to(Vector2(p.x, p.z)):
			best = i
	return Vector3(normals[best].x, 0.0, normals[best].y)


func _ribbon(pts: Array[Vector3], width: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dist := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var da := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var db := (pts[mini(i + 2, pts.size() - 1)] - pts[i]).normalized()
		var sa := Vector3(-da.z, 0, da.x) * width * 0.5
		var sb := Vector3(-db.z, 0, db.x) * width * 0.5
		var la := a.distance_to(b)
		var v0 := dist / width
		var v1 := (dist + la) / width
		for q in [[a - sa, 0.0, v0], [a + sa, 1.0, v0], [b + sb, 1.0, v1], [a - sa, 0.0, v0], [b + sb, 1.0, v1], [b - sb, 0.0, v1]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(q[1], q[2]))
			st.add_vertex(q[0])
		dist += la
		for k in 5: # mark the water's cells, with a margin for the tufts' sway
			var m := a.lerp(b, k / 5.0)
			for ox in range(-2, 3):
				for oz in range(-2, 3):
					wet[Vector2i(floori(m.x * 4.0) + ox, floori(m.z * 4.0) + oz)] = true
		if rng.randf() < 0.55:
			stones.append([a + sa * rng.randf_range(1.15, 1.5) * (1.0 if rng.randf() < 0.5 else -1.0), rng.randf_range(0.04, 0.08)])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := _shader("water")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)


func _waterfall(rim_p: Vector3, d: Vector3, width: float) -> void:
	var side := Vector3(-d.z, 0, d.x) * width * 0.45
	var path := [rim_p + Vector3(0, 0.015, 0), rim_p + d * 0.22 + Vector3(0, -0.12, 0), rim_p + d * 0.4 + Vector3(0, -0.8, 0), rim_p + d * 0.5 + Vector3(0, -2.8, 0), rim_p + d * 0.55 + Vector3(0, -6.0, 0)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var v0 := float(i) / (path.size() - 1)
		var v1 := float(i + 1) / (path.size() - 1)
		var wa := side * (1.0 + v0 * 0.5)
		var wb := side * (1.0 + v1 * 0.5)
		for q in [[a - wa, 0.0, v0], [a + wa, 1.0, v0], [b + wb, 1.0, v1], [a - wa, 0.0, v0], [b + wb, 1.0, v1], [b - wb, 0.0, v1]]:
			st.set_normal(d)
			st.set_uv(Vector2(q[1], q[2]))
			st.add_vertex(q[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := _shader("water")
	m.set_shader_parameter("fall", 1.0)
	m.render_priority = 1
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	if cloud_mode != "puffs": # the cloud beds gather at the cliff base instead
		return
	var mist := []
	for k in 10:
		mist.append([rim_p + d * rng.randf_range(0.4, 1.4) + side * rng.randf_range(-2.0, 2.0) + Vector3(0, rng.randf_range(-5.6, -4.6), 0), rng.randf_range(0.3, 0.6), 0.7])
	_puffs(mist, -2.0)


# --- scenery --------------------------------------------------------------------------

func _scenery() -> void:
	var a: Array = rim(-2.35, 5.0)
	_ancient_tree(_v3(a[0]))
	# Rim flora in clusters with open gaps; tall trees only where the rim faces away from the camera.
	for i in range(0, RHO_N, 22):
		if noise.get_noise_2d(i * 0.02, 7.0) < -0.12:
			continue
		var facing := normals[i].dot(TOWARD_CAM)
		var p := outline[i] - normals[i] * rng.randf_range(1.2, 3.8)
		if _is_wet(p) or p.distance_to(player) < 3.0:
			continue
		if facing < -0.15 and rng.randf() < 0.7:
			var trunk_h := rng.randf_range(0.9, 1.6)
			var crown := rng.randf_range(0.6, 1.0)
			solids.append([p, crown * 0.18, "tree"])
			_tree(_v3(p), trunk_h, crown, _flora_colors())
		else:
			_tree(_v3(p), 0.12, rng.randf_range(0.26, 0.4), [Color("#3F8C8A"), Color("#5AA197"), Color("#8F7CC0")], 5)
	# Vines and rim stones.
	for i in range(0, RHO_N, 3):
		if rng.randf() < 0.12:
			stones.append([_v3(outline[i] - normals[i] * 0.15) + Vector3.UP * 0.02, rng.randf_range(0.06, 0.16)])
		if normals[i].dot(TOWARD_CAM) > 0.15 and rng.randf() < 0.28:
			_vine(_v3(outline[i]), normals[i])
	# Far-side ruins near the rim.
	for t in [-1.6, -2.95, -0.35]:
		var r: Array = rim(t, 3.5)
		var n: Vector2 = r[1]
		_arch(_v3(r[0]), Vector3(-n.y, 0, n.x))
	var row: Array = rim(-1.15, 4.0)
	var tg := Vector3(-row[1].y, 0, row[1].x)
	for k in 4:
		_column(_v3(row[0]) + tg * (k * 1.6 - 2.4), [1.4, 0.9, 1.6, 0.5][k])
	# Sparse permanent obstacles inland (proposal).
	for o in [C + Vector2(-11.0, -3.0), C + Vector2(9.0, -6.0), player + Vector2(-8.0, 1.5), C + Vector2(-2.0, 9.0)]:
		_obstacle(_v3(o))
	# Low pieces at the camera-facing rims, so nothing tall stands in front of the combat space.
	for t in [0.25, 0.55, 1.05, 1.3, 1.75, 2.3, 2.7]:
		var r: Array = rim(t, rng.randf_range(1.4, 2.4))
		if rng.randf() < 0.5:
			_column(_v3(r[0]), rng.randf_range(0.25, 0.4))
		else:
			_slab(_v3(r[0]), rng.randf() * PI)
	var ring: Array = rim(1.2, 2.6)
	_ring(_v3(ring[0]))
	# Floating fragments and distant islands.
	for k in 34:
		var i := rng.randi() % RHO_N
		var p := outline[i] + normals[i] * rng.randf_range(1.5, 9.0)
		_fragment(Vector3(p.x, rng.randf_range(-4.5, -0.6), p.y), rng.randf_range(0.18, 0.4))
	for k in 8:
		var t := TAU * k / 8.0 + rng.randf_range(-0.3, 0.3)
		var p := C + Vector2(cos(t), sin(t)) * (R * _rho_at(t) + Vector2.ONE * rng.randf_range(9.0, 20.0))
		_islet(Vector3(p.x, rng.randf_range(-9.0, -4.0), p.y), rng.randf_range(1.4, 3.2), rng.randf_range(0.4, 0.6))


func _v3(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y)


func _flora_colors() -> Array:
	return [
		[Color("#3F8C8A"), Color("#56A39B"), Color("#2F7376")],
		[Color("#8F7CC0"), Color("#A895D2"), Color("#7564A8")],
		[Color("#4A8C6A"), Color("#61A37C"), Color("#3F8C8A")],
		[Color("#C98AA6"), Color("#DDA9BF"), Color("#A86D8B")],
	][rng.randi() % 4]


func _mesh(mesh: Mesh, at: Vector3, mat: Material, basis := Basis()) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = Transform3D(basis, at)
	mi.material_override = mat
	world.add_child(mi)
	return mi


func _tree(at: Vector3, trunk_h: float, r: float, cols: Array, n := 8) -> void:
	var t := CylinderMesh.new()
	t.top_radius = r * 0.1
	t.bottom_radius = r * 0.18
	t.height = trunk_h + r * 0.3
	_mesh(t, at + Vector3.UP * t.height * 0.5, _toon(Color("#6E5A4E")))
	_canopy(at + Vector3.UP * (trunk_h + r * 0.45), r, cols, n * 3)


## Clumped foliage: a darker core under many lumpy lobes, lighter toward the top.
func _canopy(c: Vector3, r: float, cols: Array, n: int) -> void:
	var base: Color = cols[0]
	lobes.append([c, r * 0.75, base.darkened(0.2)])
	for k in n:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.35, 1.0), rng.randf_range(-1, 1)).normalized()
		var col: Color = cols[k % cols.size()]
		col = col.darkened(0.14) if d.y < 0.0 else col.lightened(d.y * 0.12)
		lobes.append([c + Vector3(d.x * r * 0.78, d.y * r * 0.55, d.z * r * 0.78), r * rng.randf_range(0.26, 0.4), col])


## Lobes under SMALL_LOBE (a few screen pixels) use a 12 x 6 sphere instead of 24 x 12 and cast
## no shadow; the canopies keep the full sphere and their shadows.
func _foliage() -> void:
	var mat := _shader("foliage")
	var big := {}
	var small := {}
	for l in lobes:
		var r: float = l[1]
		_bucket(small if r < SMALL_LOBE else big, Transform3D(Basis.from_scale(Vector3.ONE * r), l[0]), l[2])
	_chunked(sphere, big, true, mat, true)
	_chunked(small_sphere, small, true, mat, false)


func _ancient_tree(at: Vector3) -> void:
	solids.append([Vector2(at.x, at.z), 0.55, "ancient_tree"])
	var bark := _toon(Color("#7A6252"))
	for k in 3: # twisting trunk strands
		var c := CylinderMesh.new()
		c.top_radius = 0.18
		c.bottom_radius = 0.4
		c.height = 2.6
		var dir := Vector3(cos(k * 2.1), 0, sin(k * 2.1))
		_mesh(c, at + dir * 0.18 + Vector3.UP * 1.2, bark, Basis(dir.cross(Vector3.UP).normalized(), 0.12))
	for k in 7: # roots over the grass
		var a := TAU * k / 7.0 + 0.4
		var c := CylinderMesh.new()
		c.top_radius = 0.14
		c.bottom_radius = 0.04
		c.height = rng.randf_range(1.0, 1.6)
		var dir := Vector3(cos(a), 0, sin(a))
		_mesh(c, at + dir * c.height * 0.45 + Vector3.UP * 0.07, bark, Basis(dir.cross(Vector3.UP).normalized(), -1.35))
	_canopy(at + Vector3.UP * 2.4, 1.2, [Color("#3F8C8A"), Color("#4FA39C")], 18)
	_canopy(at + Vector3.UP * 3.0, 1.8, [Color("#D08AAA"), Color("#E3AFC4"), Color("#B9708F"), Color("#EBC6D3")], 60)


func _column(at: Vector3, h: float) -> void:
	if h >= 0.9: # low stumps and slabs are walked over
		solids.append([Vector2(at.x, at.z), 0.23, "column"])
	var stone := _toon(IVORY)
	var plinth := BoxMesh.new()
	plinth.size = Vector3(0.46, 0.12, 0.46)
	_mesh(plinth, at + Vector3.UP * 0.06, _toon(IVORY.darkened(0.12)))
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.15
	shaft.bottom_radius = 0.16
	shaft.height = h
	shaft.radial_segments = 12
	_mesh(shaft, at + Vector3.UP * (0.12 + h * 0.5), stone)


func _obstacle(at: Vector3) -> void:
	_column(at, 1.25)
	_column(at + Vector3(0.6, 0, 0.3), 0.45)
	_drum(at + Vector3(-0.5, 0, 0.6), 0.6)
	_slab(at + Vector3(0.9, 0, 0.9), 0.25)


func _drum(at: Vector3, length: float) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.15
	c.bottom_radius = 0.15
	c.height = length
	c.radial_segments = 12
	_mesh(c, at + Vector3.UP * 0.12, _toon(IVORY.darkened(0.04)), Basis(Vector3(1, 0, 0.4).normalized(), PI / 2))


func _slab(at: Vector3, yaw: float) -> void:
	var b := BoxMesh.new()
	b.size = Vector3(0.9, 0.08, 0.55)
	_mesh(b, at + Vector3.UP * 0.02, _toon(IVORY.darkened(0.06)), Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.04))
	var ring := TorusMesh.new() # restrained astronomical inlay
	ring.inner_radius = 0.13
	ring.outer_radius = 0.16
	_mesh(ring, at + Vector3.UP * 0.065, _toon(GOLD), Basis(Vector3.UP, yaw).scaled(Vector3(1, 0.2, 1)))


func _ring(at: Vector3) -> void:
	var t := TorusMesh.new()
	t.inner_radius = 0.5
	t.outer_radius = 0.62
	_mesh(t, at + Vector3.UP * 0.32, _toon(IVORY.lerp(GOLD, 0.25)), Basis(Vector3(1, 0, -1).normalized(), 1.1))


func _arch(at: Vector3, dir: Vector3) -> void:
	for s in [-1.0, 1.0]:
		solids.append([Vector2(at.x, at.z) + Vector2(dir.x, dir.z) * 0.7 * s, 0.2, "arch"])
	var stone := _toon(IVORY)
	var pillar := BoxMesh.new()
	pillar.size = Vector3(0.32, 1.2, 0.32)
	for s in [-1.0, 1.0]:
		_mesh(pillar, at + dir * 0.7 * s + Vector3.UP * 0.6, stone)
	var n := dir.cross(Vector3.UP).normalized()
	var seg := BoxMesh.new()
	seg.size = Vector3(0.34, 0.3, 0.34)
	for k in 6: # a broken arc: only part of the span survives
		var a := PI * (k + 0.5) / 9.0
		var t := (-sin(a) * dir + cos(a) * Vector3.UP).normalized()
		_mesh(seg, at + Vector3.UP * 1.2 + dir * cos(a) * 0.7 + Vector3.UP * sin(a) * 0.7, stone, Basis(t, t.cross(n), n))


func _fragment(at: Vector3, s: float) -> void:
	var c := CylinderMesh.new()
	c.top_radius = s
	c.bottom_radius = s * 0.15
	c.height = s * 2.0
	c.radial_segments = 7
	c.rings = 2
	# Small and off the island, over an unshaded cloud bed: their shadows land on nothing visible.
	var rock := _mesh(c, at, cliff_mat, Basis(Vector3.UP, rng.randf() * TAU))
	rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := CylinderMesh.new()
	g.top_radius = s * 0.95
	g.bottom_radius = s
	g.height = 0.06
	g.radial_segments = 7
	var turf := _mesh(g, at + Vector3.UP * s, _toon(Color("#5F8F52")))
	turf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _islet(at: Vector3, r: float, haze: float) -> void:
	var pts := PackedVector2Array()
	for i in 120:
		var t := TAU * i / 120.0
		pts.append(Vector2(at.x, at.z) + Vector2(cos(t), sin(t) * 0.8) * r * (1.0 + 0.18 * noise.get_noise_2d(cos(t) * 2.0 + at.x, sin(t) * 2.0)))
	var nrm := PackedVector2Array()
	for i in 120:
		var tg := pts[(i + 1) % 120] - pts[(i + 119) % 120]
		var o := Vector2(tg.y, -tg.x).normalized()
		nrm.append(o if o.dot(pts[i] - Vector2(at.x, at.z)) > 0.0 else -o)
	_landmass(pts, nrm, r * 1.4, haze, at.y)
	var leaf := Color("#3F8C8A").lerp(Color("#9DBFE0"), haze)
	_tree(at + Vector3(r * 0.2, 0, -r * 0.1), 0.6, 0.6, [leaf, leaf.lightened(0.1)], 5)


# --- sky ------------------------------------------------------------------------------

func _puffs(list: Array, haze_top: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sphere
	mm.instance_count = list.size()
	for i in list.size():
		var r: float = list[i][1]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(r, r * list[i][2], r)), list[i][0]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := cloud_mat.duplicate() as ShaderMaterial
	m.set_shader_parameter("haze_top", haze_top)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	drift.append(mi)
	drift_home.append(mi.position.x)


## Cloud beds are Inspector-editable nodes in stage.tscn; "puffs" keeps Arena 02's spheres for comparison.
func _clouds() -> void:
	var beds := $Clouds
	remove_child(beds)
	if cloud_mode == "puffs":
		beds.free()
		_puff_clouds()
		return
	world.add_child(beds)
	var keep: Array = {"plane": ["SeaPlane"], "slices": ["Sea"], "relief": ["SeaRelief"], "hybrid": ["SeaRelief", "Haze"]}[cloud_mode]
	for bed in beds.get_children():
		if bed.name in keep:
			bed.own_material()
			_field_params(bed.material)
			bed.material.set_shader_parameter("sun_dir", -SUN.normalized())
		else:
			bed.free()


func _puff_clouds() -> void:
	# The cloud sea far below: cumulus banks with open blue gaps.
	var sea := []
	var x := -40.0
	while x < 112.0:
		var z := -40.0
		while z < 90.0:
			var n := noise.get_noise_2d(x * 0.035 + 40.0, z * 0.035) + noise.get_noise_2d(x * 0.12, z * 0.12 + 7.0) * 0.25
			if n > -0.02 and sdf(Vector2(x, z)) > -2.0 and rng.randf() < 0.8:
				var px := x + rng.randf_range(-1.0, 1.0)
				var pz := z + rng.randf_range(-1.0, 1.0)
				var k := smoothstep(-0.02, 0.4, n) # bank interior builds up into cumulus
				var y := -9.0 + k * 2.5
				sea.append([Vector3(px, y, pz), rng.randf_range(1.6, 2.8) * (0.6 + k * 0.6), 0.55])
				if k > 0.35 and rng.randf() < 0.6:
					sea.append([Vector3(px + rng.randf_range(-0.8, 0.8), y + 1.2 * k, pz + rng.randf_range(-0.8, 0.8)), rng.randf_range(1.0, 1.8), 0.8])
			z += 1.8
		x += 1.8
	_puffs(sea, -6.5)
	var floor_ := []
	x = -50.0
	while x < 125.0:
		var z := -50.0
		while z < 100.0:
			if noise.get_noise_2d(x * 0.03 - 50.0, z * 0.03) > -0.05:
				floor_.append([Vector3(x + rng.randf_range(-1, 1), -20.0 + rng.randf_range(-1, 1), z + rng.randf_range(-1, 1)), rng.randf_range(2.4, 3.6), 0.45])
			z += 3.0
		x += 3.0
	_puffs(floor_, -9.0)
	var hug := []
	for i in range(0, outline.size(), 3):
		if rng.randf() < 0.5:
			var p := outline[i] + normals[i] * rng.randf_range(0.3, 2.2)
			hug.append([Vector3(p.x, rng.randf_range(-5.4, -3.6), p.y), rng.randf_range(0.7, 1.4), 0.7])
	_puffs(hug, -3.6)
	var near := []
	for i in range(0, outline.size(), 2):
		var p := outline[i] + normals[i] * rng.randf_range(2.0, 9.0)
		if noise.get_noise_2d(p.x * 0.12, p.y * 0.12 + 90.0) > -0.1:
			near.append([Vector3(p.x, rng.randf_range(-5.0, -3.2), p.y), rng.randf_range(0.8, 1.6), 0.65])
	_puffs(near, -3.6)


func _petals() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.045)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color("#E4A6C0")
	for i in 70:
		var p := player + Vector2(rng.randf_range(-9, 9), rng.randf_range(-9, 9))
		if p.distance_to(player) < 1.5:
			continue
		var at := Vector3(p.x, rng.randf_range(0.3, 2.2), p.y)
		petals.append(Transform3D(Basis(Vector3(rng.randf(), rng.randf(), rng.randf()).normalized(), rng.randf() * TAU), at))
	petal_mm.transform_format = MultiMesh.TRANSFORM_3D
	petal_mm.mesh = q
	petal_mm.instance_count = petals.size()
	for i in petals.size():
		petal_mm.set_instance_transform(i, petals[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = petal_mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
