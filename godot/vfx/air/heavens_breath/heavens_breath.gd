extends Node3D
## AH01 Heaven's Breath, presentation only, in Air 06's current-ribbon material (current.gdshader, refract,
## path.gdshaderinc copied; this spike adds path move 6). A broad torrent fans from the palms to the far edge of
## the hit arc, streams forward for as long as the channel holds, lags slightly at the far end while the caster
## steers, and tears into separate currents that drift on when the channel ends.
## The core owns the channel, the flow field and every push. 1 unit = 100 px (Air 04/06's dome scale).
## Local +X of this node is the aim; origin at the caster's feet.

const DIR := "res://vfx/air/heavens_breath/"
const STEPS := 56

@export var reach := 3.4             ## 340 px: the flow line's far end (330 px) plus a feathered tip
@export var palm := Vector3(0.35, 0.8, 0.0)
@export var veils := 48
@export var lines := 70
@export var width := 0.16
@export var gather_ticks := 8.0      ## the heavy's windup
@export var expand_ticks := 12.0
@export var disperse_ticks := 30.0   ## heaven_breath lifetime 30 after the last refresh
@export var steer_lag := 0.14        ## per tick: how fast the far end catches up with the aim

enum { IDLE, GATHER, LIVE, DISPERSE }
var _state := IDLE
var _t := 0.0
var _commit_t := 0.0
var _end_t := 0.0
var _aim := 0.0
var _lag := 0.0
var _root := Node3D.new()
var _mats: Array[ShaderMaterial] = []
var _motes: Array[Dictionary] = []


func _ready() -> void:
	add_child(_root)
	var mesh := _strands(veils, lines, 707)
	for kind in range(2):
		var m := ShaderMaterial.new()
		m.shader = load(DIR + ["current.gdshader", "refract.gdshader"][kind])
		m.render_priority = [1, -1][kind]
		m.set_shader_parameter("move", 6)
		m.set_shader_parameter("width", width)
		m.set_shader_parameter("palm", palm)
		var body := MeshInstance3D.new()
		body.mesh = mesh
		body.material_override = m
		body.custom_aabb = AABB(Vector3(-2, -1, -4), Vector3(8, 5, 8))
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(body)
		_mats.append(m)
	_build_motes()
	_root.visible = false


## Channel begins (heavy windup tick 0): currents coil at the palms.
func channel_start(origin: Vector2, aim: Vector2) -> void:
	_state = GATHER
	_t = 0.0
	_aim = aim.angle()
	_lag = _aim
	_root.visible = true
	follow(origin, aim)


## Every frame while channelling: the body stays attached to the caster and turns with the aim.
func follow(origin: Vector2, aim: Vector2) -> void:
	if _state == DISPERSE or _state == IDLE:
		return
	_aim = _lag + wrapf(aim.angle() - _lag, -PI, PI)
	_root.position = Vector3(origin.x, 0.0, origin.y)
	_root.rotation.y = -_aim


## The torrent commits (end of windup) and expands to full reach.
func commit() -> void:
	_state = LIVE
	_commit_t = _t


## Channel ends: wind generation stops; the body detaches and tears into currents that drift on.
func channel_end() -> void:
	if _state == IDLE:
		return
	if _state == GATHER:
		_commit_t = _t
	_state = DISPERSE
	_end_t = _t


## True once the torrent has dispersed (or never started).
func idle() -> bool:
	return _state == IDLE


func advance(dt: float) -> void:
	if _state == IDLE:
		return
	_t += dt
	_lag += (_aim - _lag) * (1.0 - pow(1.0 - steer_lag, dt))
	var age := (_t - (_commit_t if _state != GATHER else gather_ticks)) / 60.0
	var gather := smoothstep(0.0, gather_ticks + 4.0, _t)
	var length := lerpf(0.5, reach, 1.0 - pow(1.0 - clampf((_t - _commit_t) / expand_ticks, 0.0, 1.0), 3.0))
	var breakup := 0.0
	var presence := smoothstep(0.0, 3.0, _t)
	if _state == GATHER:
		length = 0.5
	elif _state == DISPERSE:
		var k := clampf((_t - _end_t) / disperse_ticks, 0.0, 1.0)
		breakup = smoothstep(0.0, 0.85, k)
		presence *= 1.0 - smoothstep(0.55, 1.0, k)
		_lag += (_aim - _lag) * 0.2
		if k >= 1.0:
			_state = IDLE
			_root.visible = false
			return
	for m in _mats:
		m.set_shader_parameter("age", age)
		m.set_shader_parameter("gather", gather)
		m.set_shader_parameter("breakup", breakup)
		m.set_shader_parameter("reach", length)
		m.set_shader_parameter("steer", _aim - _lag)
	_mats[0].set_shader_parameter("opacity", presence * lerpf(0.22, 1.0, gather))
	_mats[1].set_shader_parameter("strength", presence * gather * (1.0 - breakup) * 0.45)
	var shown := presence * smoothstep(0.3, 1.0, gather)
	for mote in _motes:
		_sample_mote(mote, length, shown, breakup)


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


# Air 06's vapor, grit and leaf sprites, cycling down the torrent while it lasts.
func _build_motes() -> void:
	var sheets := {"vapor": [4, 5, 17], "grit": [8, 1, 8], "leaf": [4, 1, 4]}
	var counts := {"vapor": 16, "grit": 14, "leaf": 8}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7707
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
			sprite.no_depth_test = kind != "leaf"
			sprite.render_priority = {"vapor": 0, "grit": 0, "leaf": 2}[kind]
			_root.add_child(sprite)
			_motes.append({"node": sprite, "kind": kind, "frames": sheets[kind][2],
				"u": (i + rng.randf()) / counts[kind], "a": rng.randf(), "b": rng.randf()})


func _sample_mote(mote: Dictionary, length: float, shown: float, breakup: float) -> void:
	var sprite: Sprite3D = mote.node
	var kind: String = mote.kind
	var a: float = mote.a
	var b: float = mote.b
	var life: float = {"vapor": 30.0, "grit": 22.0, "leaf": 34.0}[kind]
	var k := fposmod(_t / life + mote.u, 1.0)
	var x := lerpf(0.5, length + 0.3, k)
	var spread := 1.3 * pow(clampf(x / reach, 0.0, 1.0), 0.8)
	var height: float = {"vapor": 0.35 + a * 0.55, "grit": 0.12, "leaf": 0.15 + a * 0.7 + sin(k * PI) * 0.3}[kind]
	sprite.position = Vector3(x + breakup * 0.8, height, (a * 2.0 - 1.0) * spread)
	var fade := smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.6, 1.0, k)) * shown
	sprite.visible = fade > 0.01
	match kind:
		"vapor":
			sprite.frame = mini(16, int(k * 17.0))
			sprite.pixel_size = (0.0042 + 0.002 * a) * (0.75 + k * 0.6)
			sprite.modulate = Color(0.8, 0.84, 0.89, 0.3 * fade)
		"grit":
			sprite.frame = mini(7, int(k * 8.0))
			sprite.pixel_size = 0.0075
			sprite.modulate = Color(0.85, 0.85, 0.85, 0.4 * fade)
		"leaf":
			sprite.frame = int(_t * 0.35 + a * 4.0) % 4
			sprite.flip_h = int(_t * 0.12 + b * 2.0) % 2 == 0
			sprite.pixel_size = 0.0042 + 0.0022 * b
			sprite.modulate = Color(0.95, 0.95, 0.9, fade)
