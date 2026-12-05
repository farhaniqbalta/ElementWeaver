extends CanvasLayer
## Draws the Water 08 lab effect over the 2D game: a transparent SubViewport whose
## top-down orthographic Camera3D matches the game's Camera2D (64 px per 3D unit, game
## (x, y) -> 3D (x, 0, y)). Presentation only. Holds the basic combo (at most one effect)
## and the W04-W06 field effects (water_fields.gd).

const FX := preload("res://vfx/water/water_fx.gd")
const PX := 64.0
const FIELDS := preload("res://vfx/water/water_fields.gd")
const EARTH := preload("res://vfx/earth/earth_fx.gd")
const AIR := preload("res://vfx/air/air_fx.gd")
const FIRE := preload("res://vfx/fire/fire_fx.gd")

var viewport := SubViewport.new()
var camera := Camera3D.new()
var rect := TextureRect.new()
var fx: Node3D
var fields: Node3D = FIELDS.new()
var earth: Node3D # the Earth effects (earth_fx.gd), when enabled
var air: Node3D # the Air effects (air_fx.gd), when enabled
var fire: Node3D # the Fire effects (fire_fx.gd), when enabled


func _ready() -> void:
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	var environment := Environment.new() # the lab stage's ambient and sun
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.56, 0.78)
	environment.ambient_light_energy = 0.55
	var world := WorldEnvironment.new()
	world.environment = environment
	viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_color = Color(0.82, 0.84, 1)
	sun.light_energy = 0.75
	viewport.add_child(sun)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation.x = -PI / 2.0 # looking down: screen right = +X, screen down = +Z
	camera.near = 0.05
	camera.far = 100.0
	camera.current = true
	viewport.add_child(camera)
	viewport.add_child(fields)
	rect.texture = viewport.get_texture()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Logical size, not the texture's pixel size (on the iPad the render is ~1.6x larger).
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.visible = false
	add_child(rect)


## xform: the transform the game draws the world with (world -> screen: the canvas transform,
## so camera shake, limits and smoothing are in it, times any view transform such as the
## isometric one); visible: logical visible size; pixels:
## the window's pixel size. The SubViewport renders at the window's height with the
## visible area's exact shape, so the image is never stretched.
func sync_camera(xform: Transform2D, visible: Vector2, pixels: Vector2i) -> void:
	var render := Vector2i(roundi(visible.x * pixels.y / visible.y), pixels.y)
	if viewport.size != render:
		viewport.size = render
	rect.size = visible
	# An orthographic camera that lays the ground (y = 0) out exactly as xform does: its right
	# axis is the screen's x along the ground, its up axis takes the screen's y and tilts out of
	# the ground (top-down: straight up; the isometric view's halved depth: 30 degrees down).
	var k := Vector2(xform.x.x, xform.y.x).length() # screen px per ground px
	var right := Vector3(xform.x.x, 0.0, xform.y.x) / k
	var up := Vector3(-xform.x.y / k, 0.0, -xform.y.y / k)
	up.y = sqrt(maxf(1.0 - up.length_squared(), 0.0))
	up = (up - right * up.dot(right)).normalized()
	var center := xform.affine_inverse() * (visible / 2.0)
	camera.size = visible.y / k / PX
	var back := right.cross(up)
	camera.transform = Transform3D(Basis(right, up, back), Vector3(center.x / PX, 0.0, center.y / PX) + back * 20.0)


## Screen point (logical) of a game point through the 3D camera.
func project(p: Vector2) -> Vector2:
	var px := camera.unproject_position(Vector3(p.x / PX, 0.0, p.y / PX))
	return px * rect.size / Vector2(viewport.size)


func effect_count() -> int:
	return 1 if fx != null else 0


## Whether the effect's breaker (the W03 wave) is showing.
func breaker_visible() -> bool:
	return fx != null and fx._breaker.visible


## Renders only while something is live.
func _set_live() -> void:
	var live: bool = fx != null or fields.count() > 0 or (earth != null and earth.count() > 0) or (air != null and air.count() > 0) or (fire != null and fire.count() > 0)
	rect.visible = live
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_DISABLED


## W04-W06 from the phenomena buffer; player: {action, t, pos, aim_point}.
func show_fields(records: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float) -> void:
	fields.update(records, names, player, tick)
	_set_live()


## Drops every effect (world change).
func reset() -> void:
	if fx != null:
		fx.free()
		fx = null
	fields.reset()
	if earth != null:
		earth.reset()
	if air != null:
		air.reset()
	if fire != null:
		fire.reset()
	_set_live()


## The Earth effects share this overlay (one 3D render for every element).
func enable_earth() -> void:
	earth = EARTH.new()
	viewport.add_child(earth)


## Earth from the phenomena buffer and the player's record; player: {action, t, pos, prev, aim}.
func show_earth(records: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float) -> void:
	earth.update(records, names, player, tick)
	_set_live()


## The Air effects share this overlay too.
func enable_air() -> void:
	air = AIR.new()
	viewport.add_child(air)


## The Fire effects share this overlay too; the flame's density buffer mirrors its camera.
func enable_fire() -> void:
	fire = FIRE.new()
	viewport.add_child(fire)
	fire.bind(camera)


## Fire from the phenomena buffer and the player's record; player: {action, t, pos, prev, aim, aim_point}.
func show_fire(records: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float) -> void:
	fire.update(records, names, player, tick)
	_set_live()


## Air from the phenomena buffer and the player's record; player: {action, t, pos, prev, aim}.
func show_air(records: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float) -> void:
	air.update(records, names, player, tick)
	_set_live()


func field_count() -> int:
	return fields.count()


func field_effect(key) -> Node3D:
	return fields.effect_for(key)


func storms() -> Array:
	return fields.storms()


func show_chain(state: Dictionary, caster: Vector2) -> void:
	if not state.active:
		if fx != null:
			fx.free()
			fx = null
			_set_live()
		return
	if state.started or fx == null:
		if fx != null:
			fx.free()
		fx = FX.new()
		fx.first = state.first
		fx.top_down = true # seen straight down here
		viewport.add_child(fx)
		_set_live()
	fx.last = state.last
	# Anchored to the caster until the release; from W03 it stays where it was cast, as
	# the real crest and wake do.
	if state.clock < 28.0 or not fx.has_meta("anchor"):
		fx.set_meta("anchor", caster)
	var at: Vector2 = fx.get_meta("anchor")
	fx.position = Vector3(at.x / PX, 0.0, at.y / PX)
	fx.rotation.y = -state.aim.angle()
	fx.sample(state.clock)
