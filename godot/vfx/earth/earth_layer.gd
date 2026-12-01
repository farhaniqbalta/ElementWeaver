extends Node2D
## M6.5 trial: the Earth VFX spikes on a transparent 3D layer over the 2D game.
## Presentation only: reads the same events and snapshot buffers as feedback.gd.

const PX := 64.0 # game pixels per 3D unit, as in the spikes
const PITCH_DEG := 54.0 # spike camera tilt, below horizontal
const CAMERA_DISTANCE := 40.0

var stage := Node3D.new() # parent of every effect
var _sim
var _viewport := SubViewport.new()
var _camera := Camera3D.new()
var _sprite := Sprite2D.new()


func setup(p_sim) -> void:
	_sim = p_sim
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.use_hdr_2d = true # without it the Mobile renderer keeps 2 bits of alpha: dust fades in steps
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.rotation_degrees.x = -PITCH_DEG
	_viewport.add_child(_camera)
	_viewport.add_child(stage)
	add_child(_viewport)
	_sprite.centered = false
	_sprite.texture = _viewport.get_texture()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://vfx/earth/composite.gdshader")
	_sprite.material = mat
	add_child(_sprite)


static func to_world(game: Vector2) -> Vector3:
	return Vector3(game.x / PX, 0.0, game.y / PX)


## Rotation about Y that turns a spike's local -Z along a game-space aim.
static func yaw_for(aim: Vector2) -> float:
	return atan2(-aim.x, -aim.y)


## Game coordinates where a 3D point appears on screen.
func canvas_point(world: Vector3) -> Vector2:
	return _sprite.global_transform * _camera.unproject_position(world)


func update_frame(_delta: float, _events: PackedInt32Array, _ints: PackedInt32Array, _floats: PackedFloat32Array, _fields: PackedFloat32Array) -> void:
	_follow_view()


## The rendered 3D picture, for captures.
func picture() -> Texture2D:
	return _viewport.get_texture()


## Lines the 3D ground up with the 2D game: the picture is rendered sin(pitch) as tall and
## stretched back, which cancels the tilt's foreshortening of the ground plane.
func _follow_view() -> void:
	var view := get_viewport()
	var rect: Rect2 = view.get_canvas_transform().affine_inverse() * view.get_visible_rect()
	var k := sin(deg_to_rad(PITCH_DEG))
	var size := Vector2i(roundi(rect.size.x), roundi(rect.size.y * k))
	if _viewport.size != size:
		_viewport.size = size
	_camera.size = size.x / PX
	var shown := Vector2(size.x, size.y / k) # game area the stretched picture covers
	var forward := Vector3(0.0, -k, -cos(deg_to_rad(PITCH_DEG)))
	_camera.position = to_world(rect.position + shown / 2.0) - forward * CAMERA_DISTANCE
	_sprite.global_position = rect.position
	_sprite.scale = Vector2(1.0, 1.0 / k)
