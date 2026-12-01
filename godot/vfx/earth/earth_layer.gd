extends Node2D
## M6.5 trial: the Earth VFX spikes on a transparent 3D layer over the 2D game.
## Presentation only: reads the same events and snapshot buffers as feedback.gd.

const PX := 64.0 # game pixels per 3D unit, as in the spikes
const PITCH_DEG := 54.0 # spike camera tilt, below horizontal
const CAMERA_DISTANCE := 40.0
const BEAT := preload("res://vfx/earth/seismic_beat.gd")
const ERUPTION := preload("res://vfx/earth/cataclysm_strike.gd")
# Snapshot strides and codes (docs/contracts/snapshot-v8.md).
const INT_STRIDE := 12
const FLOAT_STRIDE := 11
const EVENT_STRIDE := 8
const FIELD_STRIDE := 14
const EV_ACTION_STARTED := 4
const EV_FIELD_SPAWNED := 6
const MAX_CASTS := 8 # remembered Cataclysm origins, newest last
const PHASE_RECOVERY := 3
const TAIL_TICKS := 120.0 # particles outlive a beat's last scripted tick

var stage := Node3D.new() # parent of every effect
var beats: Array = [] # live strikes: {node, actor, action, windup, tick, seen, attached}
var eruptions: Array = [] # live Cataclysm eruption nodes
var _strikes := {} # action id -> beat number
var _casts: Array = [] # [origin, angle] of recent Cataclysms
var _crater := -1 # phenomenon ids
var _cataclysm := -1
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
	for a in 64:
		var n: String = _sim.action_name(a)
		if n == "":
			break
		for beat in [1, 2, 3]:
			if n == "earth_strike_%d" % beat:
				_strikes[a] = beat
	var d := 0
	while not _sim.phenomenon_info(d).is_empty():
		match _sim.phenomenon_info(d).name:
			"crater":
				_crater = d
			"cataclysm":
				_cataclysm = d
		d += 1
	_show_if_busy()


static func to_world(game: Vector2) -> Vector3:
	return Vector3(game.x / PX, 0.0, game.y / PX)


## Rotation about Y that turns a spike's local -Z along a game-space aim.
static func yaw_for(aim: Vector2) -> float:
	return atan2(-aim.x, -aim.y)


## Game coordinates where a 3D point appears on screen.
func canvas_point(world: Vector3) -> Vector2:
	return _sprite.global_transform * _camera.unproject_position(world)


func update_frame(delta: float, events: PackedInt32Array, ints: PackedInt32Array, floats: PackedFloat32Array, fields: PackedFloat32Array) -> void:
	_follow_view()
	for i in range(0, events.size(), EVENT_STRIDE):
		if events[i] == EV_ACTION_STARTED:
			_action_started(Vector2i(events[i + 1], events[i + 2]), events[i + 7])
		elif events[i] == EV_FIELD_SPAWNED:
			_field_spawned(Vector2i(events[i + 1], events[i + 2]), events[i + 7], fields)
	_update_beats(delta, ints, floats)
	_show_if_busy()


## Drop every live effect (new world).
func reset() -> void:
	for effect in stage.get_children():
		_drop(effect)
	beats.clear()
	_casts.clear()
	_show_if_busy()


## Whether the layer is drawing: it renders nothing while no effect is alive.
func rendering() -> bool:
	return _sprite.visible


## A Cataclysm leaves one crater field at each eruption; its own field marks where it began.
func _field_spawned(id: Vector2i, def: int, fields: PackedFloat32Array) -> void:
	if def != _crater and def != _cataclysm:
		return
	for o in range(0, fields.size(), FIELD_STRIDE):
		if int(fields[o]) != id.x or int(fields[o + 1]) != id.y:
			continue
		var pos := Vector2(fields[o + 4], fields[o + 5])
		var angle := fields[o + 12]
		if def == _cataclysm:
			_casts.append([pos, angle])
			if _casts.size() > MAX_CASTS:
				_casts.pop_front()
			return
		var node := ERUPTION.new()
		node.order = _path_order(pos, angle)
		node.yaw = yaw_for(Vector2.from_angle(angle))
		node.position = to_world(pos)
		node.tree_exiting.connect(func() -> void: eruptions.erase(node))
		eruptions.append(node)
		stage.add_child(node)
		return


## How far along its cast's path an eruption is (0-1), for the growing column height.
func _path_order(pos: Vector2, angle: float) -> float:
	var aim := Vector2.from_angle(angle)
	# shortcut: overlapping same-direction casts may swap column heights; add a source id to
	# the event if it ever matters.
	for i in range(_casts.size() - 1, -1, -1):
		var offset: Vector2 = pos - _casts[i][0]
		var along := offset.dot(aim)
		if absf(angle_difference(_casts[i][1], angle)) < 0.001 and along >= 100.0 and along <= 800.0 and absf(offset.dot(aim.orthogonal())) <= 160.0:
			return clampf((along - 120.0) / 660.0, 0.0, 1.0)
	return 0.32 # no known cast: about the spike's normal height


func _show_if_busy() -> void:
	var busy := stage.get_child_count() > 0
	_sprite.visible = busy
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if busy else SubViewport.UPDATE_DISABLED


func _drop(effect: Node) -> void:
	stage.remove_child(effect)
	effect.queue_free()


func _action_started(actor: Vector2i, action: int) -> void:
	for b in beats:
		if b.actor == actor:
			b.attached = false # a new action replaces whatever the actor was doing
	if not _strikes.has(action):
		return
	var node := BEAT.new()
	node.beat = _strikes[action]
	stage.add_child(node)
	beats.append({"node": node, "actor": actor, "action": action, "windup": int(_sim.action_hitbox(action).windup),
		"tick": float(BEAT.spike_tick(node.beat, 0.0)), "seen": -1, "attached": true})


## An attached beat runs on its action's tick (so hitstop holds it) and follows the actor
## until recovery. A detached one finishes on its own clock, unless it never struck.
func _update_beats(delta: float, ints: PackedInt32Array, floats: PackedFloat32Array) -> void:
	if beats.is_empty():
		return
	var rows := {}
	for row in ints.size() / INT_STRIDE:
		rows[Vector2i(ints[row * INT_STRIDE], ints[row * INT_STRIDE + 1])] = row
	for b in beats.duplicate():
		var node: Node3D = b.node
		if b.attached:
			var row: int = rows.get(b.actor, -1)
			var o := row * INT_STRIDE
			if row >= 0 and ints[o + 6] == b.action and ints[o + 8] >= b.seen:
				b.seen = ints[o + 8]
				b.tick = BEAT.spike_tick(node.beat, b.seen)
				if ints[o + 7] != PHASE_RECOVERY:
					_place(node, floats, row * FLOAT_STRIDE)
			else:
				b.attached = false
		if not b.attached:
			if b.seen < b.windup or b.tick > BEAT.END[node.beat - 1] + TAIL_TICKS:
				_drop(node)
				beats.erase(b)
				continue
			b.tick += delta * 60.0
		node.advance_to(b.tick)


func _place(node: Node3D, floats: PackedFloat32Array, f: int) -> void:
	var aim := Vector2(floats[f + 8], floats[f + 9])
	node.position = to_world(Vector2(floats[f], floats[f + 1]) + aim * floats[f + 10])
	if aim != Vector2.ZERO:
		node.rotation.y = yaw_for(aim)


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
