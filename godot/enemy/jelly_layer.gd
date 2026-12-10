extends Node3D
## The enemies as astral jellies (M6.4b; lab spike enemy-02). One MultiMesh instance per live enemy in the
## character layer's SubViewport, so they share the player's camera and light: a body and a contact shadow
## per variant (standard, heavy), a pooled dissolve for deaths and starlight motes. Presentation only: it
## reads the snapshot rows and events the game already has and never feeds the simulation.
## Hit recoil is the shader's hit code (custom.z); it stays 0 here until M6.4c (game juice), and so does a
## per-enemy hitstop freeze: a jelly in hitstop keeps hopping (M6.4c freezes the pose with recoil and flash).

const BodyMesh := preload("res://enemy/body_mesh.gd")
const PX := 100.0
const STRIDE := 20 # 3D transform 12 + colour 4 + custom (seed, speed, hit code, hit age) 4
const CAPACITY := 640 # bodies per variant to start with; grows (doubling) when more enemies are live, never shrinks
const DEATH_POOL := 128
const MOTES := 12 # per death
# Type colour is the body colour (no glow); none is an element hue. Unlisted archetypes (the player,
# bouncers) are not enemies here.
const KINDS := {
	"swarm": Color(0.7, 0.5, 0.94), # lavender
	"rusher": Color(0.92, 0.32, 0.58), # raspberry
	"spitter": Color(0.74, 0.9, 0.36), # acid lime
	"bulwark": Color(0.46, 0.32, 0.62), # dusk plum
	"dummy": Color(0.62, 0.64, 0.7), # a training dummy: plain grey-blue
	"carrier_fire": Color(0.78, 0.5, 0.3),
	"carrier_water": Color(0.78, 0.5, 0.3),
	"carrier_earth": Color(0.78, 0.5, 0.3),
	"carrier_air": Color(0.78, 0.5, 0.3),
}
const SPRINGS := [[], [0.08, 0.85, 0.24, 30.0, 9.0, 0.1, 16.0], [0.13, 1.0, 0.38, 22.0, 6.0, 0.22, 10.0]]

var kind_of := {} # archetype index -> kind name, from set_archetypes
var layers := {} # variant -> {mm, mat, smm, smat, dmm, dmat, next}
var motes := MultiMesh.new()
var mote_mat := ShaderMaterial.new()
var _next_mote := 0
var _last := {} # entity key -> {kind, pos, vel, facing, radius, seed}: the previous frame, for deaths
var live := 0 # bodies drawn this frame (diagnostics, tests)
var dissolving := 0 # deaths started since the layer was made
var _last_death := -INF # clock of the latest dissolve: the layer is busy until its motes are gone
const BUSY_AFTER_DEATH := 1.4 # seconds: the dissolve (0.9) and the last mote (start 0.29 + life 1.0)


func _ready() -> void:
	_add_layer("standard", BodyMesh.build(1.0, 0.74, 0.5, 0.12, 0.14), {})
	_add_layer("heavy", BodyMesh.build(1.0, 0.62, 0.42, 0.16, 0.08), {"body_height": 0.62, "eye_size": 0.15,
		"eye_height": 0.18, "hop_height": 0.12, "squash_strength": 0.7})
	motes.transform_format = MultiMesh.TRANSFORM_3D
	motes.use_colors = true
	motes.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	motes.mesh = q
	motes.instance_count = DEATH_POOL * MOTES
	for i in motes.instance_count:
		motes.set_instance_custom_data(i, Color(0, 0, 0, 0))
	motes.custom_aabb = AABB(Vector3(-5000, -5, -5000), Vector3(10000, 20, 10000))
	mote_mat.shader = preload("res://enemy/mote.gdshader")
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = motes
	mmi.material_override = mote_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


## archetype names by index (sim.archetype_name(i)); only the KINDS are drawn as jellies.
func set_archetypes(names: Array) -> void:
	kind_of.clear()
	for i in names.size():
		if KINDS.has(names[i]):
			kind_of[i] = names[i]


func is_jelly(archetype_name: String) -> bool:
	return KINDS.has(archetype_name)


func _multimesh(mesh: Mesh, count: int, mat: ShaderMaterial) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	mm.custom_aabb = AABB(Vector3(-5000, -5, -5000), Vector3(10000, 20, 10000)) # the arena is tens of metres
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm


func _add_layer(variant: String, mesh: Mesh, params: Dictionary) -> void:
	var a := [Vector4.ZERO]
	var b := [Vector4.ZERO]
	for s in SPRINGS.slice(1):
		a.append(Vector4(s[0], s[1], s[2], s[3]))
		b.append(Vector4(s[4], s[5], s[6], 0.0))
	var mats := []
	for shader in [preload("res://enemy/jelly_body.gdshader"), preload("res://enemy/jelly_shadow.gdshader"), preload("res://enemy/jelly_body.gdshader")]:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("juice_a", a)
		mat.set_shader_parameter("juice_b", b)
		for k in params:
			mat.set_shader_parameter(k, params[k])
		mats.append(mat)
	mats[2].set_shader_parameter("dying", true)
	var shadow := PlaneMesh.new()
	shadow.size = Vector2(1.4, 1.4)
	var smm := _multimesh(shadow, CAPACITY, mats[1]) # shadows first so the bodies draw over them
	var mm := _multimesh(mesh, CAPACITY, mats[0])
	var dmm := _multimesh(mesh, DEATH_POOL, mats[2])
	mm.visible_instance_count = 0
	smm.visible_instance_count = 0
	layers[variant] = {"mm": mm, "mat": mats[0], "smm": smm, "smat": mats[1], "dmm": dmm, "dmat": mats[2], "next": 0, "cap": CAPACITY}
	_free_deaths(layers[variant])


## Every dissolve slot free (custom.y < 3: the shader collapses it).
func _free_deaths(L: Dictionary) -> void:
	for i in DEATH_POOL:
		L.dmm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	L.next = 0


## Forget the old world (encounter restart, map switch, sandbox): its entities, every dissolve and mote in
## flight (their start times are on the old world's clock) and the pool cursors.
func reset() -> void:
	for v in layers:
		var L: Dictionary = layers[v]
		_free_deaths(L)
		L.mm.visible_instance_count = 0
		L.smm.visible_instance_count = 0
	for i in motes.instance_count:
		motes.set_instance_custom_data(i, Color(0, 0, 0, 0))
	_next_mote = 0
	_last.clear()
	live = 0
	_last_death = -INF


## Nothing to draw: no live jelly and no dissolve or mote still playing at `clock`.
func idle(clock: float) -> bool:
	return live == 0 and clock - _last_death > BUSY_AFTER_DEATH


static func _xform(pos: Vector2, facing: float, diameter: float) -> Transform3D:
	var s := diameter / PX
	return Transform3D(Basis(Vector3.UP, atan2(cos(facing), sin(facing))).scaled(Vector3(s, s, s)), Vector3(pos.x / PX, 0.0, pos.y / PX))


## One frame. ints/floats are the snapshot rows (strides given), `frac` the tick interpolation, `clock`
## seconds of sim time (a paused game holds the pose), `events` this frame's events (EV_DIED starts a dissolve).
func update(ints: PackedInt32Array, floats: PackedFloat32Array, int_stride: int, float_stride: int,
		frac: float, clock: float, events: PackedInt32Array, event_stride: int, ev_died: int, skip: Vector2i) -> void:
	var died := {}
	for o in range(0, events.size(), event_stride):
		if events[o] == ev_died:
			died[Vector2i(events[o + 1], events[o + 2])] = Vector2i(events[o + 3], events[o + 4])
	var bufs := {"standard": PackedFloat32Array(), "heavy": PackedFloat32Array()}
	var counts := {"standard": 0, "heavy": 0}
	for v in bufs:
		bufs[v].resize(layers[v].cap * STRIDE)
	var now := {}
	for i in ints.size() / int_stride:
		var o := i * int_stride
		var kind: String = kind_of.get(ints[o + 2], "")
		if kind == "":
			continue
		var key := Vector2i(ints[o], ints[o + 1])
		if key == skip:
			continue
		var f := i * float_stride
		var cur := Vector2(floats[f], floats[f + 1])
		var pos := Vector2(floats[f + 2], floats[f + 3]).lerp(cur, frac)
		var vel := Vector2(floats[f + 4], floats[f + 5])
		var info := {"kind": kind, "pos": pos, "vel": vel, "facing": floats[f + 6], "radius": floats[f + 7],
			"seed": float((ints[o] * 7 + ints[o + 1]) % 9973 + 1)}
		now[key] = info
		if died.has(key):
			continue
		var variant := "heavy" if kind == "bulwark" else "standard"
		var n: int = counts[variant]
		if n >= layers[variant].cap: # never drop a body: its 2D disc is hidden, so it would vanish
			layers[variant].cap *= 2
			bufs[variant].resize(layers[variant].cap * STRIDE)
		counts[variant] = n + 1
		var s: float = info.radius * 2.0 / PX
		var phi := atan2(cos(info.facing), sin(info.facing))
		var c := cos(phi) * s
		var sn := sin(phi) * s
		var tint: Color = KINDS[kind]
		var speed: float = vel.length()
		var vals := [c, 0.0, sn, pos.x / PX, 0.0, s, 0.0, 0.0, -sn, 0.0, c, pos.y / PX,
			tint.r, tint.g, tint.b, 1.0, info.seed, speed, 0.0, 0.0]
		var b: PackedFloat32Array = bufs[variant]
		var base := n * STRIDE
		for k in STRIDE:
			b[base + k] = vals[k]
	for key in died:
		var info = now.get(key, _last.get(key))
		if info != null:
			_dissolve(info, clock)
	live = counts.standard + counts.heavy
	for v in layers:
		var L: Dictionary = layers[v]
		for k in ["mm", "smm"]:
			if L[k].instance_count != L.cap:
				L[k].instance_count = L.cap # reallocates: only when the crowd outgrows it
			L[k].buffer = bufs[v]
			L[k].visible_instance_count = counts[v]
		for k in ["mat", "smat"]:
			L[k].set_shader_parameter("clock", clock)
		L.dmat.set_shader_parameter("now", clock)
	mote_mat.set_shader_parameter("now", clock)
	_last = now


func _dissolve(info: Dictionary, clock: float) -> void:
	var L: Dictionary = layers["heavy" if info.kind == "bulwark" else "standard"]
	var vel: Vector2 = info.vel
	var push := vel.angle() if vel.length() > 5.0 else float(info.facing)
	var x := _xform(info.pos, info.facing, info.radius * 2.0)
	var tint: Color = KINDS[info.kind]
	var dmm: MultiMesh = L.dmm
	dmm.set_instance_transform(L.next, x)
	dmm.set_instance_color(L.next, tint)
	dmm.set_instance_custom_data(L.next, Color(info.seed, 3.0, push, clock))
	L.next = (L.next + 1) % DEATH_POOL
	var mx := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * info.radius * 2.0 / PX), x.origin)
	for i in MOTES:
		motes.set_instance_transform(_next_mote, mx)
		motes.set_instance_color(_next_mote, tint)
		motes.set_instance_custom_data(_next_mote, Color(info.seed * 13.0 + i, clock + 0.12 + i * 0.015, push, 1.0))
		_next_mote = (_next_mote + 1) % motes.instance_count
	dissolving += 1
	_last_death = clock
