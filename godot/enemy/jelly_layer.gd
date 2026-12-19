extends Node3D
## The enemies as astral jellies (M6.4b; lab spike enemy-02, with Enemy 04's starry body since M6.4c). One MultiMesh instance per live enemy in the
## character layer's SubViewport, so they share the player's camera and light: a body and a contact shadow
## per variant (standard, heavy), a pooled dissolve for deaths and starlight motes. Presentation only: it
## reads the snapshot rows and events the game already has and never feeds the simulation.
## M6.4c hit juice: each EV_DAMAGED gives the jelly a reaction, the shader's hit code (custom.z = profile +
## push angle / TAU: 1 J01 standard, 2 J02 powerful) and age (custom.w, seconds): a flash, a squash along
## the push and an elastic recoil. The core's per-entity hitstop holds the reaction's age (the contact
## pose). A few starlight sparks from the motes' pool mark the contact side, capped per frame.
## shortcut: the core has no impact event, so periodic damage (fields, statuses) also squashes a little;
## upgrade with an Impact event in the core (elementweaver-enemy-juice-wip.patch) if that reads wrong.
## The bodies are see-through (Enemy 04, 70%): they are written back to front (ground x + y).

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
const REACTION_LIFE := [0.0, 0.45, 0.7] # seconds a J01 / J02 reaction lasts (lab enemy-04 SPRINGS[k][7])
const EV_DAMAGED := 2 # snapshot contract v9: [type, target, owner, credited, amount]
const POWERFUL_DAMAGE := 20 # presentation: a hit this strong plays J02 (finishers, heavies, ultimates)
const RETRIGGER := 0.08 # s: a same-profile hit inside this merges into the running reaction
const MAX_SPARK_HITS := 8 # hits a frame that get contact sparks; the rest still react
const SPARKS := 3
const SPARKS_STRONG := 6

var kind_of := {} # archetype index -> kind name, from set_archetypes
var layers := {} # variant -> {mm, mat, smm, smat, dmm, dmat, next}
var motes := MultiMesh.new()
var mote_mat := ShaderMaterial.new()
var _snow := 0.0
var _next_mote := 0
var _last := {} # entity key -> its row in the previous frame's snapshot (kept below), for deaths
var _last_ints := PackedInt32Array()
var _last_floats := PackedFloat32Array()
var _last_frac := 0.0
var _clock := 0.0
var _hits := {} # entity key -> [profile, push angle / TAU, age s]: the live hit reactions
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


## M6.5d: how far the bodies are turned snow white (Absolute Zero's snow; 0 = as drawn).
func set_snow(k: float) -> void:
	if k == _snow:
		return
	_snow = k
	for v in layers:
		layers[v].mat.set_shader_parameter("snow", k)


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
	mats[1].render_priority = -1 # contact shadows under the see-through bodies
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
	_hits.clear()
	_last.clear()
	_last_ints = PackedInt32Array()
	_last_floats = PackedFloat32Array()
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
	var hit := {} # target key -> [amount, owner key]: this frame's damage on any entity
	for o in range(0, events.size(), event_stride):
		if events[o] == ev_died:
			died[Vector2i(events[o + 1], events[o + 2])] = true
		elif events[o] == EV_DAMAGED:
			var t := Vector2i(events[o + 1], events[o + 2])
			var prev: Array = hit.get(t, [0, Vector2i(-1, -1)])
			if events[o + 7] >= prev[0]:
				hit[t] = [events[o + 7], Vector2i(events[o + 3], events[o + 4])]
	var dt := clampf(clock - _clock, 0.0, 0.1)
	_clock = clock
	var std: PackedFloat32Array = PackedFloat32Array()
	var hvy: PackedFloat32Array = PackedFloat32Array()
	var std_cap: int = layers.standard.cap
	var hvy_cap: int = layers.heavy.cap
	std.resize(std_cap * STRIDE)
	hvy.resize(hvy_cap * STRIDE)
	var n_std := 0
	var n_hvy := 0
	var now := {} # entity key -> its row this frame (a death whose row is gone next frame reads _last)
	var order := PackedInt64Array() # back to front: (ground x + y) in the high bits, the row in the low 20
	var owners := {} # attacker key -> its ground position, for the push direction
	if not hit.is_empty():
		for t in hit:
			owners[hit[t][1]] = null
		owners[skip] = null # the player: the fallback attacker
		for i in ints.size() / int_stride:
			var key := Vector2i(ints[i * int_stride], ints[i * int_stride + 1])
			if owners.has(key):
				owners[key] = Vector2(floats[i * float_stride], floats[i * float_stride + 1])
	for i in ints.size() / int_stride:
		var o := i * int_stride
		var kind: String = kind_of.get(ints[o + 2], "")
		if kind == "":
			continue
		var key := Vector2i(ints[o], ints[o + 1])
		if key == skip:
			continue
		now[key] = i
		if not died.has(key):
			var depth := floats[i * float_stride] + floats[i * float_stride + 1]
			order.append((int(depth * 4.0) + (1 << 24)) << 20 | i)
	order.sort()
	var sparked := 0
	# Hot loop, once per enemy per frame: no allocation in it beyond a new reaction (measured, M6.4b hardening).
	for k in order:
		var i := k & 0xFFFFF
		var o := i * int_stride
		var kind: String = kind_of[ints[o + 2]]
		var key := Vector2i(ints[o], ints[o + 1])
		var f := i * float_stride
		var px := lerpf(floats[f + 2], floats[f], frac) / PX
		var pz := lerpf(floats[f + 3], floats[f + 1], frac) / PX
		var s: float = floats[f + 7] * 2.0 / PX
		var facing: float = floats[f + 6]
		var phi := atan2(cos(facing), sin(facing))
		var c := cos(phi) * s
		var sn := sin(phi) * s
		var tint: Color = KINDS[kind]
		var b: PackedFloat32Array # shares the buffer (packed arrays are references in Godot 4)
		var base: int
		if kind == "bulwark":
			if n_hvy >= hvy_cap: # never drop a body: its 2D disc is hidden, so it would vanish
				hvy_cap *= 2
				hvy.resize(hvy_cap * STRIDE)
			base = n_hvy * STRIDE
			n_hvy += 1
			b = hvy
		else:
			if n_std >= std_cap:
				std_cap *= 2
				std.resize(std_cap * STRIDE)
			base = n_std * STRIDE
			n_std += 1
			b = std
		b[base] = c
		b[base + 2] = sn
		b[base + 3] = px
		b[base + 5] = s
		b[base + 8] = -sn
		b[base + 10] = c
		b[base + 11] = pz
		b[base + 12] = tint.r
		b[base + 13] = tint.g
		b[base + 14] = tint.b
		b[base + 15] = 1.0
		b[base + 16] = float((ints[o] * 7 + ints[o + 1]) % 9973 + 1)
		b[base + 17] = Vector2(floats[f + 4], floats[f + 5]).length()
		var r = _hits.get(key)
		if r != null and ints[o + 11] == 0: # the core's hitstop holds the contact pose
			r[2] += dt
			if r[2] > REACTION_LIFE[r[0]]:
				_hits.erase(key)
				r = null
		if hit.has(key):
			var profile := 2 if hit[key][0] >= POWERFUL_DAMAGE else 1
			if r == null or profile > r[0] or (profile == r[0] and r[2] > RETRIGGER):
				var from = owners.get(hit[key][1])
				if from == null:
					from = owners.get(skip)
				var at := Vector2(floats[f], floats[f + 1])
				var push: Vector2 = at - from if from != null else Vector2.RIGHT
				r = [profile, fposmod(push.angle() / TAU, 1.0), 0.0]
				_hits[key] = r
				if sparked < MAX_SPARK_HITS:
					sparked += 1
					_spark(at - push.normalized() * floats[f + 7], push.angle(), floats[f + 7], KINDS[kind], profile, b[base + 16])
		if r != null:
			b[base + 18] = r[0] + r[1]
			b[base + 19] = r[2]
	for key in died:
		if now.has(key):
			_dissolve(_info(ints, floats, int_stride, float_stride, now[key], frac))
		elif _last.has(key):
			_dissolve(_info(_last_ints, _last_floats, int_stride, float_stride, _last[key], _last_frac))
	if _hits.size() > now.size(): # reactions of entities gone (dead, despawned) are dropped
		for key in _hits.keys():
			if not now.has(key):
				_hits.erase(key)
	layers.standard.cap = std_cap
	layers.heavy.cap = hvy_cap
	live = n_std + n_hvy
	for v in layers:
		var L: Dictionary = layers[v]
		var buf: PackedFloat32Array = std if v == "standard" else hvy
		var count := n_std if v == "standard" else n_hvy
		for k in ["mm", "smm"]:
			if L[k].instance_count != L.cap:
				L[k].instance_count = L.cap # reallocates: only when the crowd outgrows it
			L[k].buffer = buf
			L[k].visible_instance_count = count
		L.buf = buf # this frame's body buffer (tests read it: the headless renderer keeps no instance data)
		for k in ["mat", "smat"]:
			L[k].set_shader_parameter("clock", clock)
		L.dmat.set_shader_parameter("now", clock)
	mote_mat.set_shader_parameter("now", clock)
	_last = now
	_last_ints = ints
	_last_floats = floats
	_last_frac = frac


## A dying enemy's record from its snapshot row.
func _info(ints: PackedInt32Array, floats: PackedFloat32Array, int_stride: int, float_stride: int, i: int, frac: float) -> Dictionary:
	var o := i * int_stride
	var f := i * float_stride
	return {"kind": kind_of[ints[o + 2]], "pos": Vector2(floats[f + 2], floats[f + 3]).lerp(Vector2(floats[f], floats[f + 1]), frac),
		"vel": Vector2(floats[f + 4], floats[f + 5]), "facing": floats[f + 6], "radius": floats[f + 7],
		"seed": float((ints[o] * 7 + ints[o + 1]) % 9973 + 1)}


func _dissolve(info: Dictionary) -> void:
	var clock := _clock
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


## Starlight sparks on the contact side of a hit, from the death motes' ring (a hit never takes more
## than SPARKS_STRONG of them; MAX_SPARK_HITS hits a frame spark).
func _spark(at: Vector2, push: float, radius: float, tint: Color, profile: int, seed: float) -> void:
	var mx := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * radius / PX), Vector3(at.x / PX, radius * 0.6 / PX, at.y / PX))
	for i in (SPARKS_STRONG if profile == 2 else SPARKS):
		motes.set_instance_transform(_next_mote, mx)
		motes.set_instance_color(_next_mote, tint.lightened(0.5))
		motes.set_instance_custom_data(_next_mote, Color(seed * 7.0 + i, _clock + i * 0.01, push, 1.0))
		_next_mote = (_next_mote + 1) % motes.instance_count
	_last_death = maxf(_last_death, _clock - 0.4) # keep the view drawing until the sparks fade
