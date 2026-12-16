extends CanvasLayer
## The player's 3D character (M6.4d: the Hero 02 wanderer), drawn over the 2D world (M6.4a). A transparent SubViewport with an
## orthographic camera laid out exactly like the game's world transform (the water_view.sync_camera
## maths), 100 px per metre. Presentation only: the simulation never reads it.

const Hero := preload("res://character/hero.gd")
const STAND_INS := preload("res://vfx/depth_stand_ins.gd")
const PX := 100.0
const HERO_SCALE := 0.28 # the lab's game-camera wanderer: a 28 px hem (the collision disc), ~50 px tall; presentation only

var available := false # false without the hero (--no-character): the disc stays
var hero_enabled := true
var enemy_model := true # the enemies' jelly layer shares this viewport, camera and light (M6.4b)
var enemies: Node3D # the jelly layer, when enemy_model
var current_move := "" # the HeroPose move shown, for tests

var viewport := SubViewport.new()
var camera := Camera3D.new()
var rect := TextureRect.new()
var hero: Node3D # hero.gd, when hero_enabled
var stand_ins: Node3D = STAND_INS.new() # the map's cover in depth only: walls in front of the model hide it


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
	camera.rotation.x = -PI / 2.0
	camera.near = 0.05
	camera.far = 100.0
	camera.current = true
	viewport.add_child(camera)
	stand_ins.px = PX
	viewport.add_child(stand_ins)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.texture = viewport.get_texture()
	rect.hide()
	add_child(rect)
	if enemy_model:
		enemies = preload("res://enemy/jelly_layer.gd").new()
		viewport.add_child(enemies)
		_show_view()
	if hero_enabled:
		hero = Hero.new()
		viewport.add_child(hero)
		available = true
		_show_view()


func _show_view() -> void:
	rect.show()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## The map's cover (depth_stand_ins.gd set_cover): the 2D cover shows where it is nearer than the model.
func set_cover(colliders: Array, wall_height: float, pillar_height: float) -> void:
	stand_ins.set_cover(colliders, wall_height, pillar_height)


## Show or hide the player's hero alone (the jellies in the same view are unaffected).
func set_player_shown(on: bool) -> void:
	if hero != null:
		hero.visible = on


## Show or hide the character; hidden, its viewport stops rendering.
func set_shown(on: bool) -> void:
	var drives := available or enemies != null # the hero or the jellies render through the viewport
	if on == visible and (not drives or (viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS) == on):
		return # unchanged: no visibility or render-mode change
	visible = on
	if drives:
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


## xform: world -> screen as the game draws it (canvas transform times the isometric view);
## visible: logical visible size; pixels: window size. Same projection as water_view.sync_camera.
func sync_camera(xform: Transform2D, visible: Vector2, pixels: Vector2i) -> void:
	var render := Vector2i(roundi(visible.x * pixels.y / visible.y), pixels.y)
	if viewport.size != render:
		viewport.size = render
	rect.size = visible
	var k := Vector2(xform.x.x, xform.y.x).length()
	var right := Vector3(xform.x.x, 0.0, xform.y.x) / k
	var up := Vector3(-xform.x.y / k, 0.0, -xform.y.y / k)
	up.y = sqrt(maxf(1.0 - up.length_squared(), 0.0))
	up = (up - right * up.dot(right)).normalized()
	var center := xform.affine_inverse() * (visible / 2.0)
	camera.size = visible.y / k / PX
	var back := right.cross(up)
	camera.transform = Transform3D(Basis(right, up, back), Vector3(center.x / PX, 0.0, center.y / PX) + back * 20.0)


## Put the character at ground point `pos` (px) facing `facing` (radians, the sim's).
func place(pos: Vector2, facing: float) -> void:
	if hero == null:
		return
	var dir := Vector2.from_angle(facing)
	hero.transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)).scaled(Vector3.ONE * HERO_SCALE), Vector3(pos.x / PX, 0.0, pos.y / PX)) # the hero faces +Z


## Pose the hero (`pose`: HeroPose.pose()) in element colour `col`; `time` (s) runs its scarf.
func show_hero(pose: Dictionary, col: Color, time: float) -> void:
	if hero == null:
		return
	current_move = pose.get("name", "")
	hero.apply(pose, col, time)


## Where `pos` (a ground point, px) lands in the logical (visible) space; for tests.
func foot_screen(pos: Vector2) -> Vector2:
	var px: Vector2 = camera.unproject_position(Vector3(pos.x / PX, 0.0, pos.y / PX))
	return px * (rect.size.y / float(viewport.size.y))
