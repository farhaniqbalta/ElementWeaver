extends Node3D
## AD01 Whirling Sphere, presentation only, in Air 06's current-ribbon material (current.gdshader, refract,
## path.gdshaderinc copied; this spike adds path move 7). A compact ball of circulating air forms under the rider,
## rolls with the travel, stretches and leans with speed and turns, scuffs ground grit, and tears apart fast at the
## dismount. Hold-capable: call ride() every frame for as long as the core keeps the dodge going.
## No glow or rim marks invulnerability. 1 unit = 100 px (Air 04/06's dome scale).

const DIR := "res://vfx/air/whirling_sphere/"
const STEPS := 40

@export var ball := 0.42             ## sphere radius (42 px)
@export var veils := 24
@export var lines := 72
@export var width := 0.06
@export var mount_ticks := 4.0       ## no added latency: it forms while the lunge starts
@export var dismount_ticks := 10.0
@export var full_speed := 0.07       ## units per tick at which the stretch peaks (420 px/s)

var _riding := false
var _alive := false
var _t := 0.0
var _end_t := 0.0
var _spin := 0.0
var _heading := 0.0
var _turn := 0.0
var _speed := 0.0
var _vel := Vector2.ZERO
var _pos := Vector2.ZERO
var _root := Node3D.new()
var _lean := Node3D.new()
var _mats: Array[ShaderMaterial] = []
var _motes: Array[Dictionary] = []


func _ready() -> void:
	add_child(_root)
	_root.add_child(_lean)
	var mesh := _strands(veils, lines, 808)
	for kind in range(2):
		var m := ShaderMaterial.new()
		m.shader = load(DIR + ["current.gdshader", "refract.gdshader"][kind])
		m.render_priority = [1, -1][kind]
		m.set_shader_parameter("move", 7)
		m.set_shader_parameter("width", width)
		m.set_shader_parameter("sphere_r", ball)
		var body := MeshInstance3D.new()
		body.mesh = mesh
		body.material_override = m
		body.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lean.add_child(body)
		_mats.append(m)
	_build_motes()
	_root.visible = false


## Dodge tick 0: the sphere starts forming beneath the rider at once.
func ride_start(pos: Vector2, dir: Vector2) -> void:
	_riding = true
	_alive = true
	_t = 0.0
	_heading = dir.angle()
	_turn = 0.0
	_pos = pos
	_vel = Vector2.ZERO
	_root.visible = true
	_place()


## Every frame while the dodge lasts: the rider's position and velocity (units per tick) from the core.
func ride(pos: Vector2, vel: Vector2) -> void:
	if not _riding:
		return
	_pos = pos
	_vel = vel
	if vel.length() > 0.002:
		var h := _heading + wrapf(vel.angle() - _heading, -PI, PI)
		_turn = lerpf(_turn, h - _heading, 0.5)
		_heading = h


## Dismount (release or interruption): the ball tears apart and is gone within dismount_ticks.
func ride_end() -> void:
	if _riding:
		_riding = false
		_end_t = _t


## True once the sphere has torn apart (or never formed).
func idle() -> bool:
	return not _alive


func advance(dt: float) -> void:
	if not _alive:
		return
	_t += dt
	var gather := smoothstep(0.0, mount_ticks, _t)
	var breakup := 0.0
	var presence := 1.0
	if not _riding:
		var k := clampf((_t - _end_t) / dismount_ticks, 0.0, 1.0)
		breakup = smoothstep(0.0, 0.8, k)
		presence = 1.0 - smoothstep(0.4, 1.0, k)
		_pos += _vel * dt * (1.0 - k)   # the loose air carries on a little
		_vel *= pow(0.85, dt)
		if k >= 1.0:
			_alive = false
			_root.visible = false
			for mote in _motes:
				mote.node.visible = false
			return
	_speed = lerpf(_speed, _vel.length(), 1.0 - pow(0.6, dt))
	_spin += _speed * dt / ball
	_turn *= pow(0.8, dt)
	_place()
	var s := clampf(_speed / full_speed, 0.0, 1.0)
	_lean.scale = Vector3(1.0 + 0.18 * s, 1.0 - 0.12 * s, 1.0 - 0.05 * s)
	_lean.rotation = Vector3(clampf(_turn * 3.0, -0.35, 0.35), 0.0, -0.12 * s)
	for m in _mats:
		m.set_shader_parameter("age", _t / 60.0)
		m.set_shader_parameter("gather", gather)
		m.set_shader_parameter("breakup", breakup)
		m.set_shader_parameter("sphere_roll", _spin)
	_mats[0].set_shader_parameter("opacity", presence * lerpf(0.3, 1.0, gather))
	_mats[1].set_shader_parameter("strength", presence * gather * (1.0 - breakup) * 0.35)
	for mote in _motes:
		_sample_mote(mote, s * presence, dt)


func _place() -> void:
	_root.position = Vector3(_pos.x, ball, _pos.y)
	_root.rotation.y = -_heading


# One mesh of ribbon strips; the shader places every vertex (Air 04/06's builder).
func _strands(n_veils: int, n_lines: int, seed_value: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in range(n_veils + n_lines):
		var random := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		var tag := Vector2(1.0 if i < n_veils else 0.0, rng.randf())
		var base := vertices.size()
		for step in range(STEPS + 1):
			for side in range(2):
				vertices.append(Vector3.ZERO)
				uvs.append(Vector2(float(step) / STEPS, side))
				uv2s.append(tag)
				colors.append(random)
		for step in range(STEPS):
			var v := base + step * 2
			indices.append_array([v, v + 1, v + 2, v + 1, v + 3, v + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# Air 06's grit and vapor sprites: scuffed from the contact point and left behind, short-lived.
func _build_motes() -> void:
	var sheets := {"vapor": [4, 5, 17], "grit": [8, 1, 8]}
	var counts := {"vapor": 6, "grit": 10}
	var rng := RandomNumberGenerator.new()
	rng.seed = 8808
	for kind: String in sheets:
		var path := DIR + "bake/%s.png" % kind
		var texture: Texture2D = load(path) # imported here (the lab read the untracked PNGs at runtime)
		for i in range(counts[kind]):
			var sprite := Sprite3D.new()
			sprite.texture = texture
			sprite.hframes = sheets[kind][0]
			sprite.vframes = sheets[kind][1]
			sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sprite.shaded = false
			sprite.no_depth_test = true
			sprite.visible = false
			add_child(sprite)
			_motes.append({"node": sprite, "kind": kind, "life": 14.0 if kind == "grit" else 18.0,
				"age": -float(i) / counts[kind] * (14.0 if kind == "grit" else 18.0), "a": rng.randf(), "at": Vector3.ZERO, "go": Vector3.ZERO, "k": 0.0})


func _sample_mote(mote: Dictionary, strength: float, dt: float) -> void:
	var sprite: Sprite3D = mote.node
	mote.age += dt
	if mote.age >= mote.life or mote.age < 0.0:
		if mote.age >= mote.life:
			mote.age -= mote.life
		if mote.age >= 0.0:  # respawn at the contact, thrown back and out
			var back := -Vector3(cos(_heading), 0.0, sin(_heading))
			var side: Vector3 = Vector3(-back.z, 0.0, back.x) * (mote.a * 2.0 - 1.0)
			mote.at = Vector3(_pos.x, 0.04, _pos.y) + back * ball * 0.6 + side * ball * 0.5
			mote.go = (back * 0.025 + side * 0.012) * (0.6 + mote.a)
			mote.k = strength
	if mote.age < 0.0:
		sprite.visible = false
		return
	var k: float = mote.age / mote.life
	mote.at += mote.go * dt
	sprite.position = mote.at + Vector3(0, (0.15 + 0.2 * mote.a) * k if mote.kind == "vapor" else 0.06, 0)
	var fade: float = smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.5, 1.0, k)) * mote.k
	sprite.visible = fade > 0.01
	if mote.kind == "grit":
		sprite.frame = mini(7, int(k * 8.0))
		sprite.pixel_size = 0.0045
		sprite.modulate = Color(0.85, 0.85, 0.85, 0.45 * fade)
	else:
		sprite.frame = mini(16, int(k * 17.0))
		sprite.pixel_size = 0.0022 + 0.001 * mote.a
		sprite.modulate = Color(0.8, 0.84, 0.89, 0.3 * fade)
