extends "res://vfx/ranged/shots.gd"
## Water 20 ranged combo (lab, Pending, the latest Water spike) on the live ranged combo: water gathers in
## the palm during the cast; the shot is a stream that flows out of the hand along the shot's record, its
## body swinging to one side (R01 left, R02 right; the head stays on the record), the last one a thick
## twisting torrent; where the core ends it, a crown, a ring as wide as the burst and a puddle. The tubes
## and crowns are bent on the GPU from fixed meshes (water_stream / water_crown.gdshader).
## 1 unit = 64 px, as in the lab. The floor is drawn in the ground pass, under the pawns.

const STREAM := preload("res://vfx/ranged/water_stream.gdshader")
const CROWN := preload("res://vfx/ranged/water_crown.gdshader")
const FLOOR := preload("res://vfx/ranged/water_floor.gdshader")
const SKIN := preload("res://vfx/water/water.gdshader")
const GROUND := preload("res://vfx/water/layers.gd").GROUND
const ROWS := 40
const RING := 12
## Per hit: body radius, crown size, the lab's body over its head speed (ticks of path the body spans), Water 20's
## `arc` (R01 bends left of the aim, R02 right, R03 straight)
const RADIUS := [0.12, 0.13, 0.25]
const BIG := [1.0, 1.1, 2.0]
const LAG := [17.7, 16.4, 32.7]
const BOW := [-2.0, 2.0, 0.0]
## The lab's body lengths (px): its heads flew 26-30 px a tick against the game's 9-12, so the lag alone would leave
## a short body showing only the arc's steep end, a hook at the head
const BODY := [530.0, 460.0, 850.0]
const NO_TARGET := 5.0 # units: where a path with no one ahead comes back onto its line
const SPLASH := 45.0 # px, the ring when a shot leaves no burst
const FADE := 70.0 # ticks the puddle takes to go
const G := 16.0
const MAX_DROPS := 256

static var _tube: ArrayMesh
static var _cup: ArrayMesh

var _sets: Array[Dictionary] = [] # pooled per shot: stream, strands, crown, floor (+ their materials)
var _ball: Dictionary # the cast's gathering water
var _drops: Array[Dictionary] = []
var _dots := MultiMesh.new()
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	element = "water"
	after = FADE + 5.0


func _ready() -> void:
	_rng.seed = 20
	if _tube == null:
		_tube = _grid(ROWS, RING)
		_cup = _grid(48, 10)
	_ball = _new_set()
	var drop := SphereMesh.new()
	drop.radius = 1.0
	drop.height = 2.0
	drop.radial_segments = 10
	drop.rings = 6
	var paint := ShaderMaterial.new()
	paint.shader = SKIN
	paint.set_shader_parameter("churn", 0.035)
	_dots.transform_format = MultiMesh.TRANSFORM_3D
	_dots.use_colors = true
	_dots.mesh = drop
	_dots.instance_count = MAX_DROPS
	_dots.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _dots
	node.material_override = paint
	node.custom_aabb = AABB(Vector3(-1e4, -10, -1e4), Vector3(2e4, 40, 2e4))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_draw(0)


## A fixed grid, placed by its shader: UV.x 0..1 one way, UV.y 0..1 the other.
static func _grid(along: int, round: int) -> ArrayMesh:
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in along + 1:
		for k in round + 1:
			uv.append(Vector2(float(j) / along, float(k) / round))
	for j in along:
		for k in round:
			var p := j * (round + 1) + k
			idx.append_array([p, p + 1, p + round + 1, p + 1, p + round + 2, p + round + 1])
	var verts := PackedVector3Array()
	verts.resize(uv.size()) # placed by the shader
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = AABB(Vector3(-2, -1, -3), Vector3(12, 4, 6))
	return mesh


func _node(mesh: Mesh, shader: Shader) -> MeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter("churn", 0.035)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)
	return node


func _new_set() -> Dictionary:
	var plane := PlaneMesh.new()
	plane.size = Vector2(16.0, 10.0)
	var floor := _node(plane, FLOOR)
	floor.layers = GROUND
	floor.material_override.render_priority = -8
	var set := {"stream": _node(_tube, STREAM), "strands": [_node(_tube, STREAM), _node(_tube, STREAM)], "crown": _node(_cup, CROWN), "floor": floor}
	set.strands[0].material_override.set_shader_parameter("mode", 3)
	set.strands[1].material_override.set_shader_parameter("mode", 4)
	return set


func _fired(s: Dictionary) -> void:
	var i: int = s.n - 1
	s.lag = LAG[i]
	s.reach = s.target / 64.0 if s.target > 20.0 else NO_TARGET
	for k in 8: # drops shed by the stream as it flies
		_drops.append({"born": s.born + _rng.randf_range(3.0, 30.0), "shot": s, "a": _rng.randf_range(0.0, TAU),
			"speed": _rng.randf_range(0.3, 0.9), "up": _rng.randf_range(0.4, 1.4), "size": _rng.randf()})


func _landed(s: Dictionary) -> void:
	if s.travelled / 64.0 < s.reach - 0.2: # it struck before the target it curved toward: end the path where it landed
		s.reach = s.travelled / 64.0
	var big: float = BIG[s.n - 1]
	var ahead: float = s.dir.angle()
	var at: Vector2 = s.pos / 64.0
	for k in 36 if s.n == 3 else 22: # the splash, thrown forward
		_drops.append({"born": s.ended + _rng.randf_range(0.0, 4.0), "at": Vector3(at.x, 0.15, at.y), "a": ahead + _rng.randf_range(-1.3, 1.3),
			"speed": _rng.randf_range(0.6, 3.4) * big, "up": _rng.randf_range(2.5, 6.0) * sqrt(big), "size": _rng.randf()})


func _draw(_ticks: int) -> void:
	_draw_ball()
	var used := 0
	for s in shots.values():
		if not s.has("lag"):
			continue
		while _sets.size() <= used:
			_sets.append(_new_set())
		_draw_shot(_sets[used], s)
		used += 1
	for i in range(used, _sets.size()):
		_hide(_sets[i])
	_draw_drops()


func _hide(set: Dictionary) -> void:
	for node: Node3D in [set.stream, set.crown, set.floor] + set.strands:
		node.visible = false


## The water gathering in the palm (both palms' ball for the torrent) during the cast.
func _draw_ball() -> void:
	var g := gather()
	_hide(_ball)
	if g < 0.0:
		return
	var size := (0.2 if cast.n == 3 else 0.13) * g
	var side := 0.0 if cast.n == 3 else (0.12 if cast.n == 1 else -0.12)
	var node: MeshInstance3D = _ball.stream
	node.visible = size > 0.01
	node.transform = frame(cast.at, cast.aim)
	var paint := node.material_override as ShaderMaterial
	paint.set_shader_parameter("mode", 2)
	paint.set_shader_parameter("tail", HAND / 64.0 - size)
	paint.set_shader_parameter("head", HAND / 64.0 + size)
	paint.set_shader_parameter("radius", size)
	paint.set_shader_parameter("lift", 0.55)
	paint.set_shader_parameter("flow", now)
	node.position += node.basis.z * side


func _draw_shot(set: Dictionary, s: Dictionary) -> void:
	var i: int = s.n - 1
	var xf := frame(s.from, s.dir)
	var head: float = s.travelled / 64.0
	var pour := 0.0
	var tail := maxf(head - BODY[i] / 64.0, 0.0)
	if s.ended >= 0.0:
		pour = clampf((now - s.ended) / s.lag, 0.0, 1.0)
		if not s.has("left"):
			s.left = head - tail
		tail = head - s.left * (1.0 - pour)
	var node: MeshInstance3D = set.stream
	node.visible = pour < 1.0 and head - tail > 0.01
	node.transform = xf
	var paint := node.material_override as ShaderMaterial
	for p in [paint, set.strands[0].material_override, set.strands[1].material_override]:
		p.set_shader_parameter("tail", tail)
		p.set_shader_parameter("head", head)
		p.set_shader_parameter("radius", RADIUS[i])
		p.set_shader_parameter("pour", pour)
		p.set_shader_parameter("bow", BOW[i])
		p.set_shader_parameter("reach", s.reach)
		p.set_shader_parameter("flow", now)
	paint.set_shader_parameter("mode", 1 if s.n == 3 else 0)
	for strand: MeshInstance3D in set.strands:
		strand.visible = node.visible and s.n == 3
		strand.transform = xf
	var a: float = now - s.ended if s.ended >= 0.0 else -1.0
	var big: float = BIG[i]
	var crown: MeshInstance3D = set.crown
	crown.visible = s.hit and a >= 0.0 and a < 6.0 + 24.0 * sqrt(big)
	crown.transform = Transform3D(xf.basis, Vector3(s.pos.x / 64.0, 0.0, s.pos.y / 64.0))
	var skin := crown.material_override as ShaderMaterial
	skin.set_shader_parameter("age", a)
	skin.set_shader_parameter("big", big)
	skin.set_shader_parameter("flow", now)
	skin.set_shader_parameter("erode", smoothstep(8.0, 30.0 * sqrt(big), a))
	var floor: MeshInstance3D = set.floor
	floor.visible = true
	floor.transform = xf.translated_local(Vector3(6.0, 0.004 + 0.001 * i, 0.0))
	var ground := floor.material_override as ShaderMaterial
	var tip := xf * Vector3(head, 0.0, arc(s, head))
	var y := lerpf(0.55, 0.32, smoothstep(0.0, 2.5, head))
	var flying := 1.0 - smoothstep(0.0, 8.0, a) if a >= 0.0 else 1.0
	ground.set_shader_parameter("flow", now)
	ground.set_shader_parameter("shadow", Vector4(tip.x, tip.z, (0.12 + y * 0.15) * maxf(RADIUS[i] / 0.12, 1.0), 0.45 * flying))
	var end: float = (s.splash if s.splash > 0.0 else SPLASH) / 64.0
	var landed := Vector2(s.pos.x, s.pos.y) / 64.0
	ground.set_shader_parameter("ring", Vector4(landed.x, landed.y, 0.2 + (end - 0.2) * _out(a / 26.0), (1.0 - smoothstep(6.0, 30.0, a)) if s.hit and a >= 0.0 else 0.0))
	ground.set_shader_parameter("puddle", Vector4(landed.x, landed.y, 0.62 * big * _out(a / 14.0), (1.0 - smoothstep(FADE - 30.0, FADE, a)) if s.hit and a >= 0.0 else 0.0))


func _draw_drops() -> void:
	_drops = _drops.filter(func(d): return (now - d.born) / 60.0 < 1.2 and (not d.has("shot") or shots.values().has(d.shot)))
	var n := 0
	for d in _drops:
		var age: float = (now - d.born) / 60.0
		if age <= 0.0 or n >= MAX_DROPS:
			continue
		var from: Vector3
		if d.has("shot"):
			if not d.has("from"): # the stream's head when it was shed
				if d.shot.ended >= 0.0:
					continue # it landed first
				var p: Vector2 = d.shot.pos / 64.0
				d.from = Vector3(p.x, 0.45, p.y)
			from = d.from
		else:
			from = d.at
		var at: Vector3 = from + Vector3(cos(d.a), 0.0, sin(d.a)) * d.speed * age + Vector3(0, d.up * age - 0.5 * G * age * age, 0)
		if at.y <= 0.0:
			continue
		_dots.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * (0.016 + 0.02 * d.size)), at))
		_dots.set_instance_color(n, Color.WHITE)
		n += 1
	_dots.visible_instance_count = n


## The path's sideways offset at x units along the shot (water_stream.gdshader's arc()).
static func arc(s: Dictionary, x: float) -> float:
	return BOW[s.n - 1] * (0.2 + 0.07 * s.reach) * sin(PI * clampf(x / maxf(s.reach, 0.001), 0.0, 1.0))


static func _out(x: float) -> float:
	var k := clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - k, 3.0)


func reset() -> void:
	super.reset()
	_drops.clear()
	_draw(0)


func has_ground() -> bool:
	return not shots.is_empty()
