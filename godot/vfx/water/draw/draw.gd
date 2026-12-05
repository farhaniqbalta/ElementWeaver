extends "res://vfx/water/spring/spring.gd"
# Copied from ElementWeaver-Visual-Experiment 28683b2 (Water 11, lab/spikes/water-11-draw); paths, plus the constants marked "var:" made settable.
## W05 Draw on a Rising Spring pool. sample(t) takes ticks from the Draw cast.
## water_draw / flood_water.on_draw (main repo 0bca3f8): at tick 6 the whole field leaves for the aim point
## in a straight line at 200 px/s, then settles. With no eligible water: a 36 px pulse at the aim point.
## Staged on select mode S1 (source = first wet field along the aim ray, destination = aim point).

var FROM := Vector2(100.0, -60.0) # var: # source pool, px: 60 px off the aim ray, inside its 90 px radius
var TO := Vector2(300.0, 0.0) # var: # aim point
var SPEED := 200.0 / 60.0 # var: the field's Draw speed; # px per tick
var POOL_AGE := 120.0 # var: # the pool was already this old when Draw takes it
const TAIL := 220.0 # longer than the 209 px trip, so the stream stays on its source until it lands
const ROWS := 48
const PULSE := 36.0 / PX

@export var empty := false ## fallback: nothing eligible to draw

var _body: MeshInstance3D


func _ready() -> void:
	_rng.seed = 11
	_build_common()
	_body = _water_node()
	_mound = _water_node()
	var way := Vector3(TO.x - FROM.x, 0, TO.y - FROM.y).normalized()
	# droplets shed along the way
	for i in range(130):
		var born := _rng.randf_range(SPAWN + 2.0, arrive())
		var at := along(travelled(born) - _rng.randf_range(0.0, 90.0)) / PX
		_add_drop(born, Vector3(at.x, _rng.randf_range(0.3, 1.0), at.y) + Vector3(-way.z, 0, way.x) * _rng.randf_range(-0.45, 0.45),
				way * _rng.randf_range(0.4, 1.8) + Vector3(0, _rng.randf_range(0.0, 1.3), 0), _rng.randf_range(0.012, 0.028))
	# the deposit splash
	for i in range(90):
		var a := _rng.randf() * TAU
		_add_drop(arrive() + _rng.randf_range(-3.0, 5.0), Vector3(TO.x / PX, 0.1, TO.y / PX) + Vector3(cos(a), 0, sin(a)) * 0.4,
				Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.4, 1.8) + way * 0.8 + Vector3(0, _rng.randf_range(0.6, 2.0), 0), _rng.randf_range(0.014, 0.034))
	# the fallback pulse's own splash
	for i in range(50):
		var a := _rng.randf() * TAU
		_add_drop(1000.0 + SPAWN + _rng.randf_range(0.0, 3.0), Vector3(TO.x / PX, 0.1, TO.y / PX),
				Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.3, 1.2) + Vector3(0, _rng.randf_range(0.8, 2.0), 0), _rng.randf_range(0.012, 0.028))
	_finish_drops()
	sample(0.0)


func end() -> float:
	return SPAWN + LIFE - POOL_AGE


func arrive() -> float:
	return SPAWN + ceilf(FROM.distance_to(TO) / SPEED)


## Distance the field has covered, px.
func travelled(t: float) -> float:
	return clampf((t - SPAWN) * SPEED, 0.0, FROM.distance_to(TO))


func along(distance: float) -> Vector2:
	return FROM.move_toward(TO, maxf(distance, 0.0))


func field(t: float) -> Array:
	if empty:
		return [false, TO, 36.0]
	return [t < end(), along(travelled(t)), RADIUS * PX]


func sample(t: float) -> void:
	if empty:
		_sample_empty(t)
		return
	var land := arrive()
	var fade := 1.0 - smoothstep(end() - 24.0, end(), t)
	var head := along(travelled(t)) / PX
	# lifted while it travels: the pool under it thins, then refills as the water comes down
	var air := smoothstep(SPAWN, SPAWN + 10.0, t) * (1.0 - smoothstep(land - 6.0, land + 14.0, t))
	var entries := [Vector4(head.x, head.y, RADIUS, (0.92 - 0.22 * air) * fade)]
	# what the source leaves behind drains away: the core keeps no field there
	var left := 1.0 - smoothstep(SPAWN + 3.0, arrive(), t)
	if t >= SPAWN and left > 0.0:
		var src := FROM / PX
		entries.append(Vector4(src.x, src.y, RADIUS * (0.35 + 0.65 * left), 0.7 * left))
	set_floor(t, entries, 0.15 + 0.85 * (smoothstep(0.0, SPAWN, t) * (1.0 - smoothstep(land, land + 60.0, t))))
	_draw_body(t, land, air)
	var settle := smoothstep(land - 3.0, land + 2.0, t) * (1.0 - smoothstep(land + 5.0, land + 16.0, t))
	# the source heaves as it is taken; the deposit mounds up as it lands
	var heave := smoothstep(1.0, SPAWN, t) * (1.0 - smoothstep(SPAWN + 2.0, SPAWN + 10.0, t))
	var up := maxf(settle, heave)
	_mound.visible = up > 0.03
	if _mound.visible:
		var at := head if settle > heave else FROM / PX
		_mound.mesh = _dome(0.9, (0.3 if settle > heave else 0.14) * up, t, 0.3, 0.5)
		_mound.position = Vector3(at.x, 0, at.y)
		_mound.material_override.set_shader_parameter("flow", t)
	draw_drops(t)


# One coherent body: thick leading water over the moving field, thinning to nothing behind it.
func _draw_body(t: float, land: float, air: float) -> void:
	var done := smoothstep(land, land + 12.0, t)
	_body.visible = t > SPAWN and done < 1.0
	if not _body.visible:
		return
	var far := travelled(t)
	var back := lerpf(maxf(far - TAIL, 0.0), far, done)
	var out := smoothstep(SPAWN, SPAWN + 8.0, t) * (1.0 - done)
	var way := Vector3(TO.x - FROM.x, 0, TO.y - FROM.y).normalized()
	var side := Vector3(-way.z, 0, way.x)
	var front := along(far) / PX
	var rear := along(back) / PX
	# the head reaches a little past the field's centre
	var tip := Vector3(front.x, 0, front.y) + way * 0.75 * out
	var tail := Vector3(rear.x, 0, rear.y) - way * 0.35 * out
	var grid: Array[PackedVector3Array] = []
	var paint: Array[PackedColorArray] = []
	for i in range(ROWS + 1):
		var s := float(i) / ROWS
		var c := tail.lerp(tip, s)
		# rises off the source and pours down over the leading end
		c.y = 0.04 + 0.95 * air * pow(sin(PI * clampf(s * 0.92, 0.0, 1.0)), 1.4)
		var girth := (0.07 + 0.93 * pow(smoothstep(0.0, 0.8, s), 1.5)) * sqrt(maxf(1.0 - pow(maxf(s - 0.82, 0.0) / 0.18, 2.0), 0.0))
		girth *= (1.0 + 0.09 * sin(s * 14.0 - t * 0.5) + 0.05 * sin(s * 27.0 + t * 0.37)) * out
		var wave := side * sin(s * 7.0 - t * 0.28) * 0.1 * sin(PI * s)
		var ring := PackedVector3Array()
		var tint := PackedColorArray()
		for j in range(RING + 1):
			var a := TAU * j / RING
			var spot := c + wave + side * cos(a) * 0.82 * girth * (1.0 + 0.16 * sin(s * 21.0 - t * 0.7 + signf(cos(a)) * 2.0)) + Vector3.UP * (sin(a) * 0.17 + cos(a) * 0.2 * sin(s * 6.0 - t * 0.2)) * girth
			spot.y = maxf(spot.y, 0.015)
			var rim := pow(absf(cos(a)), 14.0) * smoothstep(0.1, 0.4, s)
			var ridge := pow(maxf(cos(a - 1.2), 0.0), 8.0) * smoothstep(0.35, 0.8, s) * (1.0 - smoothstep(0.92, 1.0, s))
			spot.y += ridge * 0.2 * out * pow(absf(sin(s * 31.0 - t * 0.9)), 0.6)
			ring.append(spot)
			tint.append(Color(clampf(smoothstep(0.78, 0.98, s) * 0.5 + ridge * 0.9 + rim * 0.75, 0.0, 1.0), maxf(sin(a), 0.0) * 0.7 + (1.0 - s) * 0.3, 0))
		grid.append(ring)
		paint.append(tint)
	var mesh := surface(grid, paint)
	_add_strand(mesh, grid, paint, 1.0, t, out)
	_add_strand(mesh, grid, paint, -1.0, t, out)
	_body.mesh = mesh
	_body.material_override.set_shader_parameter("flow", t)
	_body.material_override.set_shader_parameter("churn", 0.09)


# a thin current winding round the main body, part of the same water
func _add_strand(mesh: ArrayMesh, body: Array[PackedVector3Array], paint: Array[PackedColorArray], turn: float, t: float, out: float) -> void:
	var grid: Array[PackedVector3Array] = []
	var tint: Array[PackedColorArray] = []
	for i in range(body.size()):
		var s := float(i) / ROWS
		var j := int(fposmod((s * 1.3 - t * 0.012) * turn + 0.1, 1.0) * RING)
		var middle := Vector3.ZERO
		for p in body[i]:
			middle += p
		middle /= body[i].size()
		var core := middle + (body[i][j] - middle) * 1.18
		var thick := 0.085 * out * sin(PI * s)
		var ring := PackedVector3Array()
		var color := PackedColorArray()
		for k in range(9):
			var a := TAU * k / 8.0
			var spot := core + Vector3(0, sin(a), cos(a)) * thick
			spot.y = maxf(spot.y, 0.015)
			ring.append(spot)
			color.append(Color(maxf(paint[i][j].r, 0.25), 0.8, 0))
		grid.append(ring)
		tint.append(color)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface(grid, tint).surface_get_arrays(0))


func _sample_empty(t: float) -> void:
	_body.visible = false
	var at := TO / PX
	var age := t - SPAWN
	var fade := 1.0 - smoothstep(8.0, 40.0, age)
	set_floor(t, [Vector4(at.x, at.y, PULSE, 0.75 * fade)] if age >= 0.0 and fade > 0.0 else [], fade)
	var up := smoothstep(-1.0, 3.0, age) * (1.0 - smoothstep(4.0, 12.0, age))
	_mound.visible = up > 0.03
	if _mound.visible:
		_mound.mesh = _dome(PULSE * 0.8, 0.35 * up, t, 0.3, 0.8)
		_mound.position = Vector3(at.x, 0, at.y)
	draw_drops(t, -1000.0)


func guide(on: bool, t: float) -> void:
	var state := field(t)
	_mark(0, on and state[0], state[1] / PX, state[2] / PX)
	_mark(1, on and empty and t >= SPAWN and t < SPAWN + 8.0, TO / PX, PULSE)
