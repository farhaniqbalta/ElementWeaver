extends CanvasLayer
## Renders raised elemental effects above actors and flat water on the arena floor.
## Both cameras share the same world and orthographic projection (64 px per 3D unit).

const FX := preload("res://vfx/water/water_fx.gd")
const PX := 64.0
const FIELDS := preload("res://vfx/water/water_fields.gd")
const EARTH := preload("res://vfx/earth/earth_fx.gd")
const AIR := preload("res://vfx/air/air_fx.gd")
const FIRE := preload("res://vfx/fire/fire_fx.gd")
const MOTION := preload("res://vfx/water/water_motion.gd")
const GROUND := preload("res://vfx/water/layers.gd").GROUND
const STAND_INS := preload("res://vfx/depth_stand_ins.gd")
const WATER_SHOTS := preload("res://vfx/ranged/water_shots.gd")
const FUSION := preload("res://vfx/fusion/fusion_fx.gd")
const SPELLS := preload("res://vfx/spells/spell_fx.gd")

var viewport := SubViewport.new()
var camera := Camera3D.new()
var rect := TextureRect.new()
var ground_viewport: SubViewport
var ground_camera: Camera3D
var ground_surface: Node2D
var ground_rect: TextureRect
var motion: Node3D
var fx: Node3D
var fields: Node3D = FIELDS.new()
var water_shots: Node3D # the ranged combo (Water 20), made with the first Water frame
var fusion: Node3D # the fusions' effects (M6.4f): magma seam, steam, mud trench
var spells: Node3D # the spells' effects (M6.5b): Void, Water Sphere, Lightning
var stand_ins: Node3D = STAND_INS.new() # pawns and cover, so effects behind them stay behind
var earth: Node3D # the Earth effects (earth_fx.gd), when enabled
var air: Node3D # the Air effects (air_fx.gd), when enabled
var fire: Node3D # the Fire effects (fire_fx.gd), when enabled
var warming := false # warm_up running: both layers render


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
	viewport.add_child(stand_ins)
	_setup_rect(rect, viewport)
	add_child(rect)


func mount_ground(world_canvas: Node2D) -> void:
	camera.cull_mask &= ~GROUND
	ground_viewport = SubViewport.new()
	ground_viewport.transparent_bg = true
	ground_viewport.world_3d = viewport.find_world_3d()
	ground_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(ground_viewport)
	ground_camera = Camera3D.new()
	ground_camera.projection = camera.projection
	ground_camera.near = camera.near
	ground_camera.far = camera.far
	ground_camera.cull_mask = GROUND
	ground_camera.current = true
	ground_viewport.add_child(ground_camera)
	ground_surface = Node2D.new()
	ground_surface.top_level = true
	ground_surface.z_index = -2
	world_canvas.add_child(ground_surface)
	ground_rect = TextureRect.new()
	_setup_rect(ground_rect, ground_viewport)
	ground_surface.add_child(ground_rect)


func _setup_rect(surface: TextureRect, render_view: SubViewport) -> void:
	surface.texture = render_view.get_texture()
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	surface.stretch_mode = TextureRect.STRETCH_SCALE
	surface.hide()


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
	if ground_viewport != null:
		if ground_viewport.size != render:
			ground_viewport.size = render
		ground_camera.size = camera.size
		ground_camera.transform = camera.transform
		ground_surface.transform = get_viewport().get_canvas_transform().affine_inverse()
		ground_rect.size = visible


## The map's cover, for the stand-ins (depth_stand_ins.gd set_cover).
func set_cover(colliders: Array, wall_height: float, pillar_height: float) -> void:
	stand_ins.set_cover(colliders, wall_height, pillar_height)


## The pawns, for the stand-ins (depth_stand_ins.gd show_pawns).
func show_pawns(buffer: PackedFloat32Array, stride: int, lifted := -1, lift := 0.0, hidden := -1) -> void:
	stand_ins.show_pawns(buffer, stride, lifted, lift, hidden)


## The player's 3D character, for the stand-ins (depth_stand_ins.gd show_character); null clears it.
func show_character(mask: Texture2D, foot: Vector2, lift := 0.0) -> void:
	stand_ins.show_character(mask, foot, lift)


## Whether a raised layer (the effects or the flame) draws this frame: the stand-ins matter only then.
func raised_live() -> bool:
	return rect.visible or (fire != null and fire.flame.layer.visible)


## Every effect the drivers create on a cast: warm_up draws each once.
const WARM_UP := [
	FX, WATER_SHOTS, MOTION.RAGING, MOTION.SKI, FIELDS.SPRING, FIELDS.BLOB, FIELDS.STORM,
	EARTH.BASTION, EARTH.FAULT, EARTH.CATACLYSM, EARTH.MONUMENT, EARTH.LEAP, EARTH.SHOTS, FIRE.SHOTS,
	preload("res://vfx/earth/stone_fist.gd"), preload("res://vfx/earth/mountain_sweep.gd"), preload("res://vfx/earth/tectonic_overturn.gd"),
	AIR.VEIL, AIR.BREATH, AIR.SPHERE, AIR.CURRENT, AIR.SHOTS, FUSION.EFFECTS["magma_seam"], FUSION.EFFECTS["steam"], FUSION.EFFECTS["mud_trench"]] # Fire moves feed the shared flame system: warm_up lights it


## Draws one of every effect for a few frames, then frees them, so each shader is compiled and
## each mesh built before play instead of stalling the first cast (first use measured up to 1.2 s
## on the Mac). The screen must be covered meanwhile: the effects draw in front of the camera.
func warm_up(frames := 4) -> void:
	var nodes: Array[Node3D] = []
	for script in WARM_UP:
		var node: Node3D = script.new()
		viewport.add_child(node)
		nodes.append(node)
	for node in nodes:
		_show_all(node)
	if fire != null:
		fire.flame.warm(_focus())
	warming = true
	_set_live()
	for i in frames:
		for node in nodes: # the game moves the camera meanwhile: keep them in view
			node.global_position = _focus()
		if fire != null:
			fire.flame.draw()
		await get_tree().process_frame
	warming = false
	for node in nodes:
		node.free()
	if fire != null:
		fire.flame.clear()
		fire.flame.draw()
	_set_live()


## The ground point at the middle of the view.
func _focus() -> Vector3:
	return camera.global_position - camera.global_basis.z * 20.0


## Every part of an effect drawn at once: hidden parts shown, empty multimeshes given one copy.
static func _show_all(node: Node) -> void:
	if node is Node3D:
		node.visible = true
	if node is MultiMeshInstance3D and node.multimesh != null and node.multimesh.transform_format == MultiMesh.TRANSFORM_3D:
		if node.multimesh.instance_count == 0:
			node.multimesh.instance_count = 1
			node.multimesh.set_instance_transform(0, Transform3D())
		node.multimesh.visible_instance_count = -1
	for child in node.get_children():
		_show_all(child)


## Screen point (logical) of a game point through the 3D camera.
func project(p: Vector2) -> Vector2:
	var px := camera.unproject_position(Vector3(p.x / PX, 0.0, p.y / PX))
	return px * rect.size / Vector2(viewport.size)


func effect_count() -> int:
	return 1 if fx != null else 0


## Whether the effect's breaker (the W03 wave) is showing.
func breaker_visible() -> bool:
	return fx != null and fx._breaker.visible


var _peak := {} # diagnostics peaks since the last world change


## Development diagnostics: live and dissipating effects per element, the shared particle
## pools, the overlay's nodes and the render passes drawing; with peaks since the last
## world change. Cheap enough for the dev HUD; not called in release play.
func diagnostics() -> Dictionary:
	var d := {"live": 0, "dissipating": 0, "nodes": _nodes(self), "passes": int(rect.visible) + (int(ground_rect.visible) if ground_rect != null else 0)}
	for driver in [earth, air, fire]:
		if driver != null:
			var gone: int = driver.dissipating()
			d.dissipating += gone
			d.live += driver.count() - gone
	d.live += fields.count() + effect_count()
	if spells != null:
		d.live += spells.count()
	for driver in [water_shots, fusion]:
		if driver != null:
			d.dissipating += driver.dissipating()
			d.live += driver.count() - driver.dissipating()
	if fire != null:
		var flame = fire.flame
		d.passes += int(flame.layer.visible)
		d.flames = flame.flames.size()
		d.hazard_flames = flame.hazard_live
		d.flames_refused = flame.dropped
		d.hazards_starved = flame.dropped_hazard
		d.live -= int(flame.live()) # the flame system is a pool, not an effect
	if motion != null and motion.raging != null:
		d.droplets = motion.raging._dp.size()
	for f in fields.storms():
		d.passes += 1 # each storm renders its cloud layer
	for key in d:
		_peak[key] = maxi(_peak.get(key, 0), d[key])
	d.peak = _peak
	return d


static func _nodes(n: Node) -> int:
	var k := 1
	for child in n.get_children():
		k += _nodes(child)
	return k


## Renders only while something is live.
func _set_live() -> void:
	var water_live: bool = warming or fx != null or fields.count() > 0 or (water_shots != null and water_shots.count() > 0) or (fusion != null and fusion.count() > 0) # fusions draw on the ground
	var live: bool = water_live or (motion != null and motion.has_airborne()) or (earth != null and earth.count() > 0) or (air != null and air.count() > 0) or (fire != null and fire.count() > 0) or (spells != null and spells.count() > 0)
	rect.visible = live
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_DISABLED
	if ground_viewport != null:
		var grounded: bool = water_live or (motion != null and motion.has_ground()) or (spells != null and spells.grounded())
		ground_rect.visible = grounded
		ground_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if grounded else SubViewport.UPDATE_DISABLED


func show_motion(records: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float) -> void:
	if motion == null:
		motion = MOTION.new()
		viewport.add_child(motion)
	motion.update(records, names, player, tick, fields.drawn)
	_set_live()


## W04-W06 from the phenomena buffer; player: {action, t, pos, aim_point}.
func show_fields(records: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float) -> void:
	fields.update(records, names, player, tick)
	if water_shots == null:
		water_shots = WATER_SHOTS.new()
		viewport.add_child(water_shots)
	water_shots.update(records, names, player, tick)
	_set_live()


## Drops every effect (world change).
func reset() -> void:
	if fx != null:
		fx.free()
		fx = null
	fields.reset()
	if water_shots != null:
		water_shots.reset()
	if fusion != null:
		fusion.reset()
	if spells != null:
		spells.reset()
	if motion != null:
		motion.free()
		motion = null
	if earth != null:
		earth.reset()
	if air != null:
		air.reset()
	if fire != null:
		fire.reset()
	_peak.clear()
	_set_live()


## The Earth effects share this overlay (one 3D render for every element).
## The fusions whose effects are on: names, a subset of FUSION.EFFECTS.
func enable_fusion(names: Array) -> void:
	fusion = FUSION.new()
	fusion.effects = {}
	for name in names:
		fusion.effects[name] = FUSION.EFFECTS[name]
	viewport.add_child(fusion)


func enable_spells() -> void:
	spells = SPELLS.new()
	spells.flame = fire.flame if fire != null else null # M6.5d: the fire spells draw into its buffer
	viewport.add_child(spells)


## The spells' effects; player: its action and decisions (spawned, ended), from main.
func show_spells(records: PackedFloat32Array, names: Dictionary, player: Dictionary, enemies: PackedVector2Array,
		tick: float, raw: float, big: bool) -> void:
	spells.update(records, names, player, player.spawned, player.ended, enemies, tick, raw, big)
	_set_live()


## The fusions from the phenomena buffer; player: its Vents (manips).
func show_fusion(records: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float) -> void:
	fusion.update(records, names, player, tick)
	_set_live()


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
