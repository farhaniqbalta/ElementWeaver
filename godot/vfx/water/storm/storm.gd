extends Node3D
# Copied from ElementWeaver-Visual-Experiment 28683b2 (Water 09, lab/spikes/water-09-torrential-dominion); paths, plus the constants marked "var:" made settable.
## W06 Torrential Dominion. sample(t) draws any tick (60/s, t from the cast); +X is the aim, +Z the caster's right.
## Storm, pools and floods follow ult_water / torrent in the main repo's pack.json (379642d); presentation only.

const PX := 64.0
const HERE := "res://vfx/water/storm/"
const MIST := "res://vfx/water/storm/mist.png" # AetherFX, optional
const SPAWN := 24 # windup
const LIFE := 721
const EXPIRY := SPAWN + LIFE
const RADIUS := 300.0
const AIM_DIST := 340.0 # point aim, inside the 360 px range
const HEIGHT := 4.2 # cloud base, units
const END := 1180 # the last flood has gone
const RAIN_COUNT := 6500
const SPLASH_COUNT := 900
const PUFFS := 150
const CLOUD_OPACITY := 0.6 # the whole mass is 40% see-through (owner request)
const CLOUD_LAYER := 2 # render layer bit the cloud lives on
const POOL_AT := [Vector2(170, 0), Vector2(85, 147), Vector2(-85, 147), Vector2(-170, 0), Vector2(-85, -147), Vector2(85, -147)]
const FLOOD_AT := [Vector2(0, 0), Vector2(-150, 120), Vector2(150, -120)]
## [first tick, phase name from the animation doc]
const PHASES := [[0, "Anchor"], [4, "Gather"], [14, "Expand"], [24, "Release · downpour"], [40, "Recover · storm holds"],
		[745, "Expiry"], [850, "Aftermath"]]

var children: Array[Dictionary] = [] # born, at (px, storm frame), radius px, life, flood
var _rain: ShaderMaterial
var _splash: ShaderMaterial
var _floor: ShaderMaterial
var _cloud: ShaderMaterial
var _mist: Array[Dictionary] = []
var _view: SubViewport # the cloud is drawn alone here, then laid over the scene as one translucent layer
var _eye: Camera3D


func _init() -> void:
	children = schedule()


## The core's emitter rule: at field age a >= start with (a - start) % every == 0, one position, cycling.
static func schedule() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rule: Array in [[45, 1, POOL_AT, 70.0, 270, false], [180, 180, FLOOD_AT, 90.0, 420, true]]:
		var k := 0
		for age in range(rule[1], LIFE + 1, rule[0]):
			out.append({"born": SPAWN + age, "at": rule[2][k % rule[2].size()], "radius": rule[3], "life": rule[4], "flood": rule[5]})
			k += 1
	out.sort_custom(func(a, b): return a.born < b.born)
	return out


func centre() -> Vector3:
	return Vector3(AIM_DIST / PX, 0, 0)


## How far the downpour has spread, units, and its strength 0..1.
func rain_cover(t: float) -> float:
	return RADIUS / PX * (0.35 + 0.65 * smoothstep(14.0, SPAWN, t))


func rain_density(t: float) -> float:
	return smoothstep(SPAWN - 3.0, SPAWN + 14.0, t) * (1.0 - smoothstep(EXPIRY - 2.0, EXPIRY + 12.0, t))


func cloud_amount(t: float) -> float:
	return smoothstep(0.0, 16.0, t) * (1.0 - smoothstep(EXPIRY, EXPIRY + 90.0, t))


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6

	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (RADIUS / PX * 2.0 + 3.0)
	_floor = _material("floor", -8)
	var ground := MeshInstance3D.new()
	ground.layers = preload("res://vfx/water/layers.gd").GROUND
	ground.mesh = plane
	ground.material_override = _floor
	ground.position = centre() + Vector3(0, 0.012, 0)
	add_child(ground)

	# batched rainfall and ground splashes: static seeds, animated in the shader from the tick
	var streak := QuadMesh.new()
	streak.size = Vector2(1, 1)
	_rain = _material("rain", 3)
	_scatter(rng, streak, _rain, RAIN_COUNT)
	var flat := PlaneMesh.new()
	flat.size = Vector2(1, 1)
	_splash = _material("splash", -4)
	_scatter(rng, flat, _splash, SPLASH_COUNT)

	# the storm mass: puffs, heavy on the far side and the top so the near half stays readable
	_cloud = _material("cloud", 6)
	var puffs: Array[Array] = []
	while puffs.size() < PUFFS:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * RADIUS / PX
		var spot := Vector2(cos(a), sin(a)) * r
		if spot.y > -1.2 and rng.randf() > (0.1 if spot.y < 2.0 else 0.03):
			continue
		var near := clampf(spot.y / (RADIUS / PX) + 0.5, 0.0, 1.0)
		var tower := maxf(1.0 - Vector2(spot.x + 0.6, spot.y + 2.4).length() / 3.2, 0.0)
		puffs.append([Vector3(spot.x, HEIGHT + rng.randf_range(-0.2, 0.35) + tower * rng.randf_range(0.0, 1.7), spot.y),
				rng.randf_range(1.2, 2.3) * (1.0 - near * 0.4), rng.randf(), near, tower])
	puffs.sort_custom(func(a, b): return a[0].z + a[0].y * 0.8 < b[0].z + b[0].y * 0.8) # far first
	var cloud := MultiMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.use_custom_data = true
	cloud.mesh = streak
	cloud.instance_count = PUFFS
	for i in range(PUFFS):
		var p: Array = puffs[i]
		cloud.set_instance_transform(i, Transform3D(Basis(), p[0]))
		cloud.set_instance_custom_data(i, Color(p[1], p[2], p[3], p[4]))
	var mass := _batch(cloud, _cloud)
	mass.position = centre()
	mass.layers = CLOUD_LAYER
	_add_cloud_layer()

	if FileAccess.file_exists(MIST):
		var image := Image.load_from_file(ProjectSettings.globalize_path(MIST))
		image.generate_mipmaps()
		var texture := ImageTexture.create_from_image(image)
		for i in range(26):
			var sprite := Sprite3D.new()
			sprite.texture = texture
			sprite.hframes = 4
			sprite.vframes = 5
			sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sprite.render_priority = 2
			add_child(sprite)
			var a := i * 2.399
			_mist.append({"node": sprite, "at": Vector2(cos(a), sin(a)) * sqrt((i + 0.5) / 26.0) * 4.3, "phase": rng.randf(), "size": rng.randf_range(0.8, 1.3)})
	else:
		push_warning("No mist bake: run air-01 bake_mist.py for the ground mist")
	sample(0.0)


# Fading each puff would wash the shape out, so the finished cloud is faded instead.
# shortcut: the layer covers the host's whole screen and hides layer 2 from its camera; a game
# would composite this in its own render pipeline.
func _add_cloud_layer() -> void:
	_view = SubViewport.new()
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_eye = Camera3D.new()
	_eye.cull_mask = CLOUD_LAYER
	_view.add_child(_eye)
	var layer := CanvasLayer.new()
	layer.layer = 0 # under the HUD
	add_child(layer)
	var picture := TextureRect.new()
	picture.texture = _view.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	picture.material = blend
	picture.modulate = Color(CLOUD_OPACITY, CLOUD_OPACITY, CLOUD_OPACITY, CLOUD_OPACITY)
	layer.add_child(picture)


func _follow_camera() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	camera.cull_mask &= ~CLOUD_LAYER
	_view.size = Vector2i(get_viewport().size)
	_eye.projection = camera.projection
	_eye.size = camera.size
	_eye.fov = camera.fov
	_eye.near = camera.near
	_eye.far = camera.far
	_eye.global_transform = camera.global_transform
	_eye.current = true


func _process(_delta: float) -> void:
	_follow_camera()


func sample(t: float) -> void:
	if is_inside_tree():
		_follow_camera()
	var cover := rain_cover(t)
	var rain := rain_density(t)
	for material: ShaderMaterial in [_rain, _splash]:
		material.set_shader_parameter("flow", t)
		material.set_shader_parameter("cover", cover)
		material.set_shader_parameter("density", rain)
		material.set_shader_parameter("height", HEIGHT)

	_cloud.set_shader_parameter("flow", t)
	_cloud.set_shader_parameter("amount", cloud_amount(t))
	_cloud.set_shader_parameter("spread", 0.18 + 0.67 * smoothstep(12.0, 28.0, t) + 0.15 * smoothstep(28.0, 90.0, t) + 0.25 * smoothstep(EXPIRY, EXPIRY + 90.0, t))

	var live := PackedVector4Array()
	var ages := PackedFloat32Array()
	for child in children:
		var age: float = t - child.born
		if age < 0.0 or age >= child.life:
			continue
		# full radius from the spawn tick: the field is real immediately, only its surface fades in and out
		var alpha: float = (0.55 + 0.45 * smoothstep(0.0, 10.0, age)) * (1.0 - smoothstep(child.life - 20.0, child.life, age))
		live.append(Vector4(child.at.x / PX, child.at.y / PX, child.radius / PX, alpha))
		ages.append(1.0 if child.flood else 0.0)
	_floor.set_shader_parameter("count", live.size())
	live.resize(16)
	ages.resize(16)
	_floor.set_shader_parameter("pools", live)
	_floor.set_shader_parameter("flood", ages)
	_floor.set_shader_parameter("flow", t)
	_floor.set_shader_parameter("cover", cover)
	_floor.set_shader_parameter("rain", rain)
	_floor.set_shader_parameter("shade", cloud_amount(t) * smoothstep(8.0, SPAWN, t))
	# the soaked ground dries after the storm
	_floor.set_shader_parameter("damp", smoothstep(SPAWN, SPAWN + 120.0, t) * (1.0 - smoothstep(EXPIRY + 60.0, END, t)))

	for item in _mist:
		var sprite: Sprite3D = item.node
		var phase := fposmod(t / 90.0 + item.phase, 1.0)
		sprite.visible = rain > 0.02
		sprite.position = centre() + Vector3(item.at.x + phase * 0.25, 0.2 + phase * 0.2, item.at.y)
		sprite.frame = clampi(int(3.0 + phase * 11.0), 0, 14)
		sprite.pixel_size = (1.5 + phase) * item.size / 256.0
		sprite.modulate = Color(0.62, 0.76, 0.9, rain * sin(phase * PI) * 0.3 * smoothstep(0.0, 1.0, cover - item.at.length()))


## The orange hit-area overlay: the storm's circle and every live child field.
func guide(on: bool) -> void:
	_floor.set_shader_parameter("guide", RADIUS / PX if on else 0.0)
	if on: # see through the storm to check the areas under it
		_cloud.set_shader_parameter("amount", 0.2 * float(_cloud.get_shader_parameter("amount")))


func _scatter(rng: RandomNumberGenerator, mesh: Mesh, material: ShaderMaterial, count: int) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count
	for i in range(count):
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * RADIUS / PX
		many.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(a) * r, 0, sin(a) * r)))
		many.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	_batch(many, material).position = centre()


func _batch(mesh: MultiMesh, material: ShaderMaterial) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-8, -1, -8), Vector3(16, 9, 16))
	add_child(node)
	return node


func _material(name_: String, priority: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(HERE + name_ + ".gdshader")
	material.render_priority = priority
	return material
