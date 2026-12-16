extends Node
## Visual experiment: the lab's Arena 04 (floating island, cumulus sea) as a 3D layer under the
## 2D world. Same camera maths as water_view.sync_camera, at 100 px per metre. Presentation only.

const STAGE := preload("res://arena/arena_stage.tscn")
const PX := 100.0
const MAP_ID := "meadow" # the pack map the island is drawn for (sim.map_name())
const PILLAR_HEIGHT := 110.0 # view px: a ruin column (1.25 m), as main.gd's PILLAR_HEIGHT is for graybox pillars

var viewport := SubViewport.new()
var surface := Node2D.new()
var rect := TextureRect.new()
var stage: Node3D
var active := false # drawing and syncing only while the running map is MAP_ID
## 3D render size relative to the window's pixels. The layer is a painted background in its own
## viewport, so this leaves the 2D world, pawns and VFX at full resolution. --arena-scale=0.75
var render_scale := 1.0


func mount(world_canvas: Node2D) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--arena-scale="):
			render_scale = clampf(float(a.trim_prefix("--arena-scale=")), 0.25, 1.0)
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	add_child(viewport)
	stage = STAGE.instantiate()
	viewport.add_child(stage)
	surface.top_level = true
	surface.z_index = -4 # under the 2D floor (-3), which is hidden on this map
	world_canvas.add_child(surface)
	rect.texture = viewport.get_texture()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	surface.add_child(rect)


func set_active(on: bool) -> void:
	active = on
	surface.visible = on
	stage.set_process(on) # petals and drift
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


## xform, visible, pixels: as water_view.sync_camera.
func sync_camera(xform: Transform2D, visible: Vector2, pixels: Vector2i) -> void:
	if not active:
		return
	var render := Vector2i(roundi(visible.x * pixels.y / visible.y * render_scale), roundi(pixels.y * render_scale))
	if viewport.size != render:
		viewport.size = render
	rect.size = visible
	surface.transform = get_viewport().get_canvas_transform().affine_inverse()
	var k := Vector2(xform.x.x, xform.y.x).length()
	var right := Vector3(xform.x.x, 0.0, xform.y.x) / k
	var up := Vector3(-xform.x.y / k, 0.0, -xform.y.y / k)
	up.y = sqrt(maxf(1.0 - up.length_squared(), 0.0))
	up = (up - right * up.dot(right)).normalized()
	var center := xform.affine_inverse() * (visible / 2.0)
	var back := right.cross(up)
	stage.cam.size = visible.y / k / PX
	stage.cam.transform = Transform3D(Basis(right, up, back), Vector3(center.x / PX, 0.0, center.y / PX) + back * 80.0)


## Screen point (logical) of a ground point through the arena's camera (tests).
func project(p: Vector2) -> Vector2:
	var px: Vector2 = stage.cam.unproject_position(Vector3(p.x / PX, 0.0, p.y / PX))
	return px * rect.size / Vector2(viewport.size)
