extends Node3D
## Earth E01 Stone Fist: one faceted rock is torn from the ground, flies low, breaks on contact.
## Local -Z is the aim. Units are metres of the lab stage; 60 ticks per second.
signal hit

const PARTS = preload("res://vfx/earth/parts/boulder_parts.tscn")
@export var origin := Vector3(0, 0, -1.0)
@export var endpoint := Vector3(0, 0.42, -4.2)
@export var rock_size := 0.6
@export var auto_free := false
const EXTRACT := 14.0
const CONTACT := 32.0
const END := 90.0

var _age := 0.0
var _sample := -1
var _parts: Node3D
var _rock: MeshInstance3D
var _frags: Array[MeshInstance3D] = []
var _vel: Array[Vector3] = []
var _scar: Array[MeshInstance3D] = []
var _scar_mat := StandardMaterial3D.new()

func _ready() -> void:
	_parts = PARTS.instantiate()
	add_child(_parts)
	_rock = _make_rock(1, rock_size)
	for i in 6:
		var f := _make_rock(10 + i, rock_size * (.28 + .06 * (i % 3)))
		f.visible = false
		_frags.append(f)
		_vel.append(Vector3.ZERO)
	_scar_mat.albedo_color = Color("#26231f")
	_scar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_scar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Extraction scar: dark patch plus five short cracks, readable from the camera.
	var patch := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = rock_size * .95; disc.bottom_radius = disc.top_radius; disc.height = .01; disc.radial_segments = 7
	patch.mesh = disc
	patch.position = origin + Vector3.UP * .012
	_scar.append(patch)
	for i in 5:
		var crack := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(.05, .008, rock_size * (.7 + .5 * absf(sin(i * 2.3))))
		crack.mesh = box
		var angle := i * TAU / 5.0 + .4
		crack.rotation.y = angle
		crack.position = origin + Vector3(sin(angle), 0, cos(angle)) * rock_size * .85 + Vector3.UP * .014
		_scar.append(crack)
	for s in _scar:
		s.material_override = _scar_mat
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.visible = false
		add_child(s)
	_rock.visible = false

func _process(delta: float) -> void:
	_age += delta
	var tick := _age * 60.0
	while _sample < mini(floori(tick), int(END)):
		_sample += 1
		_cue(_sample)
	_update_rock(tick)
	_update_frags(tick)
	var scar_fade := 1.0 - smoothstep(CONTACT + 20, END, tick)
	_scar_mat.albedo_color.a = .85 * scar_fade * smoothstep(0, 4, tick)
	if auto_free and tick > END + 2:
		queue_free()

func _cue(tick: int) -> void:
	match tick:
		0:
			for s in _scar: s.visible = true
			_burst(origin + Vector3.UP * .1, .8)
		3:
			_burst(origin + Vector3(.25, .1, .1), .45)
		int(CONTACT):
			hit.emit()
			_burst(endpoint, 1.05)
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			for i in _frags.size():
				var a := TAU * i / _frags.size() + rng.randf_range(-.3, .3)
				_vel[i] = Vector3(sin(a) * 1.6, rng.randf_range(1.8, 3.0), cos(a) * .9 - 1.2 + rng.randf_range(-.4, .4))
				_frags[i].position = endpoint
				_frags[i].visible = true
			_rock.visible = false
		int(CONTACT) + 12:
			_burst(endpoint + Vector3.DOWN * .2, .6)

func _update_rock(tick: float) -> void:
	if tick >= CONTACT:
		return
	_rock.visible = true
	var up := smoothstep(0, EXTRACT, tick)
	var fly := clampf((tick - EXTRACT) / (CONTACT - EXTRACT), 0, 1)
	fly = fly * fly * (3.0 - 1.4 * fly) / 1.6 # accelerates into contact
	var base := origin.lerp(endpoint, fly)
	var hover := lerpf(-.28, .55, up) + sin(fly * PI) * -.1
	hover = lerpf(hover, endpoint.y, fly * fly)
	_rock.position = Vector3(base.x, hover, base.z) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * .012 * (1.0 - up)
	# Pitch back while torn out, then level so the blunt face leads; slow roll in flight.
	_rock.rotation = Vector3(lerpf(.9, 0.0, smoothstep(2, EXTRACT + 6, tick)), 0, fly * .9)

func _update_frags(tick: float) -> void:
	var dt := 1.0 / 60.0
	for i in _frags.size():
		var f := _frags[i]
		if not f.visible or tick < CONTACT: continue
		_vel[i].y -= 9.0 * dt
		f.position += _vel[i] * dt
		if f.position.y < .05:
			f.position.y = .05
			_vel[i] = Vector3(_vel[i].x * .35, absf(_vel[i].y) * .25, _vel[i].z * .35)
			if _vel[i].y < .3: _vel[i] = Vector3.ZERO
		f.rotation += Vector3(_vel[i].z, _vel[i].x, 0) * dt * 3.0
		f.scale = Vector3.ONE * (1.0 - smoothstep(END - 25, END, tick))

func _burst(at: Vector3, size: float) -> void:
	for layer in ["Dust", "Gravel"]:
		var e := _parts.get_node(layer).duplicate() as CPUParticles3D
		e.position = at
		e.scale = Vector3.ONE * size
		e.finished.connect(e.queue_free)
		add_child(e)
		e.restart()

# Faceted rock: jittered low-poly sphere, flat shading, front (-Z) cut into a blunt face.
func _make_rock(seed_id: int, size: float) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 7
	sphere.rings = 4
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var moved := PackedVector3Array()
	for v in verts:
		var h := fposmod(sin(v.snapped(Vector3.ONE * .01).dot(Vector3(12.9, 78.2, 37.7)) + seed_id * 3.1) * 43758.5, 1.0)
		var p := v * (.8 + .4 * h) * Vector3(1.0, .8, 1.15)
		p.z = maxf(p.z, -.38) # blunt leading face
		moved.append(p * size * 2.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, idx.size(), 3):
		var a := moved[idx[t]]; var b := moved[idx[t + 1]]; var c := moved[idx[t + 2]]
		var n := (b - a).cross(c - a).normalized()
		var tone := clampf(n.y * .5 + .8 + (fposmod(sin(t * 12.9 + seed_id) * 999.0, 1.0) - .5) * .35, 0, 1)
		var col := Color("#554f46").lerp(Color("#dcb882"), tone)
		if n.z < -.8: col = col.lightened(.18) # fresh-broken face
		for p in [a, b, c]:
			st.set_color(col)
			st.add_vertex(p)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mi.material_override = mat
	add_child(mi)
	return mi
