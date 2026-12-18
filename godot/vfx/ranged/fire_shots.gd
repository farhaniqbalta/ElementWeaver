extends "res://vfx/ranged/shots.gd"
## Fire 22 Full Blasts (lab, Pending, the latest Fire spike) on the live ranged combo: fire gathers in the
## casting palm (for the torrent, a column of fire is drawn up out of the ground into the hands); the shot
## is a thick blast of flame streaks with a bright head, its whole body travelling the line the head took on
## the shot's record; where the core ends it, tongues of flame burst forward and up, and a scorch mark
## stays. Every tongue is placed on the GPU (fire_blast.gdshader) and drawn into the game's flame buffer
## (flame.gd), so the blasts merge with the rest of the fire. 1 unit = 64 px, as in the lab.

const BLAST := preload("res://vfx/ranged/fire_blast.gdshader")
const FLAME_LAYER := 4 # flame.gd: drawn by the flame buffer's camera
const PXM := 30.0 # px per metre of the shared flame system
## Per hit: the lab's lag (ticks the body takes to pour in after landing), the body's length (px: the lab's, about
## 20 px a tick of its head's path; the game's slower shots would pack the streaks twice as thick, a white slab),
## body and head widths, streaks, heads, burst tongues.
const LAG := [12.0, 12.0, 17.0]
const BODY := [240.0, 240.0, 340.0]
const W0 := [0.72, 0.72, 1.15]
const W1 := [0.95, 0.95, 1.5]
const STREAKS := [340, 340, 420]
const HEADS := [14, 14, 26]
const BURSTS := [26, 26, 90]
const COLUMN := 110

var flame: Node3D # fire_fx's flame system: its buffer, embers and marks
var _pools: Array = [[], [], []] # per hit number: its tongue sets, pooled (building one stalls ~6 ms)
var _blasts: Array[MultiMeshInstance3D] = [] # this frame's, one per shot in shots' order
var _cast: MultiMeshInstance3D
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	element = "fire"
	after = 70.0


func _ready() -> void:
	_rng.seed = 22
	_cast = _multimesh(-1)
	_cast.visible = false
	for n in 3: # held Ranged overlaps two shots of a hit at most
		for i in 2:
			_pools[n].append(_multimesh(n))
			_pools[n][i].visible = false


## A tongue set for hit n (0-2): its body streaks, head and burst; with n = -1, the cast's ball and column.
func _multimesh(n: int) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19 + n
	var items: Array = [] # [kind, m0, m1, m2]
	var k := maxi(n, 0)
	var torrent := n == 2
	if n >= 0:
		for i in STREAKS[k]:
			items.append([0, Vector3(rng.randf(), sqrt(rng.randf()), rng.randf() * TAU), Vector3(rng.randf_range(0.3, 0.6), rng.randf_range(0.34, 0.56), rng.randf()), rng.randf_range(0.8, 1.2)])
		for i in BURSTS[k]:
			var a := rng.randf_range(-1.0, 1.0) * (PI if torrent else 1.4)
			var d := Vector3(cos(a) * (0.8 if torrent else 1.0), rng.randf_range(0.25, 1.1), sin(a)).normalized()
			items.append([2, d, Vector3(rng.randf_range(1.6, 3.2) * (1.5 if torrent else 1.0), rng.randf_range(0.14, 0.3) * (1.6 if torrent else 1.0), rng.randf()),
				rng.randf_range(0.3, 0.55) * (1.4 if torrent else 1.0)])
	for i in HEADS[k]: # the head in flight, or the ball in the hand
		items.append([1 if n >= 0 else 3, Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).limit_length(1.0),
			Vector3(rng.randf_range(0.7, 1.15), rng.randf_range(0.4, 0.65), rng.randf()), 0.0])
	if n < 0:
		for i in HEADS[2] - HEADS[0]:
			items.append([3, Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).limit_length(1.0),
				Vector3(rng.randf_range(0.7, 1.15), rng.randf_range(0.4, 0.65), rng.randf()), 0.0])
		for i in COLUMN:
			items.append([4, Vector3(rng.randf(), sqrt(rng.randf()), rng.randf() * TAU), Vector3(rng.randf(), 0, 0), 0.0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = items.size()
	for i in items.size():
		var it: Array = items[i]
		mm.set_instance_transform(i, Transform3D(Basis(it[1], it[2], Vector3(it[3], 0, 0)), Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(0, 0, 0, it[0]))
	var paint := ShaderMaterial.new()
	paint.shader = BLAST
	paint.render_priority = 2
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = paint
	node.layers = FLAME_LAYER
	node.custom_aabb = AABB(Vector3(-1e4, -10, -1e4), Vector3(2e4, 40, 2e4))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _landed(s: Dictionary) -> void:
	if flame == null:
		return
	var at := Vector3(s.pos.x / PXM, 0.0, s.pos.y / PXM)
	var big: bool = s.n == 3
	flame.mark(at, 2.33 if big else 0.87, 2.5 if big else 1.5, 0.0)
	for i in 44 if big else 14: # sparks thrown from the strike
		var a := _rng.randf_range(0.0, TAU)
		flame.ember(at + Vector3(0, 0.1 * 64.0 / PXM, 0), (Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.5, 2.0) + Vector3(0, _rng.randf_range(0.8, 2.4), 0)) * 64.0 / PXM, 0.8)


func _draw(_ticks: int) -> void:
	_draw_cast()
	var used := [0, 0, 0]
	_blasts.clear()
	for s in shots.values():
		var n: int = s.n - 1
		if used[n] == _pools[n].size():
			_pools[n].append(_multimesh(n))
		var node: MultiMeshInstance3D = _pools[n][used[n]]
		used[n] += 1
		_blasts.append(node)
		node.visible = s.ended < 0.0 or now - s.ended < LAG[n] + 60.0
		var paint := node.material_override as ShaderMaterial
		var lag: float = LAG[n]
		var age: float = now - s.ended if s.ended >= 0.0 else -1.0
		var head: float = s.travelled / 64.0 + maxf(age, 0.0) * BODY[n] / lag / 64.0 # it pours in over `lag` ticks
		paint.set_shader_parameter("origin", Vector3(s.from.x / 64.0, 0.0, s.from.y / 64.0))
		paint.set_shader_parameter("dir", s.dir)
		paint.set_shader_parameter("head", head)
		paint.set_shader_parameter("land", s.travelled / 64.0 if s.ended >= 0.0 else 1e6)
		paint.set_shader_parameter("body", BODY[n] / 64.0)
		paint.set_shader_parameter("flown", now - s.born)
		paint.set_shader_parameter("age", age if s.hit else -1.0)
		paint.set_shader_parameter("erode", smoothstep(-1.0, lag + 4.0, age) if age >= 0.0 else 0.0)
		_clock(paint, n)
	for n in 3:
		for i in range(used[n], _pools[n].size()):
			_pools[n][i].visible = false
	if flame != null:
		flame.guests = _blasts.size() + int(_cast.visible)


func _clock(paint: ShaderMaterial, n: int) -> void:
	paint.set_shader_parameter("clock", now / 60.0)
	paint.set_shader_parameter("t", now)
	paint.set_shader_parameter("torrent", 1.0 if n == 2 else 0.0)
	paint.set_shader_parameter("w0", W0[n])
	paint.set_shader_parameter("w1", W1[n])


## The cast: fire gathers in the palm over its last 5 ticks; the torrent's column rises through its windup.
func _draw_cast() -> void:
	var g := gather()
	_cast.visible = g >= 0.0
	if not _cast.visible:
		return
	var n: int = cast.n - 1
	var paint := _cast.material_override as ShaderMaterial
	var side := 0.0 if n == 2 else (0.12 if n == 0 else -0.12)
	var hand := Vector3(0.3 if n == 2 else HAND / 64.0, 0.55, side)
	paint.set_shader_parameter("origin", Vector3(cast.at.x / 64.0, 0.0, cast.at.y / 64.0))
	paint.set_shader_parameter("dir", cast.aim)
	paint.set_shader_parameter("hand", hand)
	paint.set_shader_parameter("flown", -1.0)
	paint.set_shader_parameter("age", -1.0)
	var r: float = W1[n] * 0.42 * smoothstep(cast.w - 5.0, cast.w - 0.5, cast.t)
	if n == 2:
		r = lerpf(0.12, W1[2] * 0.36, smoothstep(0.55, 0.95, g)) * smoothstep(0.5, 0.56, g)
	paint.set_shader_parameter("gather", r)
	paint.set_shader_parameter("draw_up", g if n == 2 else 0.0)
	_clock(paint, n)


func reset() -> void:
	super.reset()
	_draw(0)
