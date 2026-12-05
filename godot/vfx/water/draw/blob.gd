extends "res://vfx/water/draw/draw.gd"
# Copied from ElementWeaver-Visual-Experiment 28683b2 (Water 12, lab/spikes/water-12-draw-blob); paths, plus the constants marked "var:" made settable.
## W05 Draw, revision after owner review: the pool balls up and travels as one heavy blob, then drops in.
## Core movement and the no-water case are Water 11's.

const COLS := 48
const LENGTH := 0.82 # half extents, units
const WIDTH := 0.74
const HEIGHT := 0.57


func _ready() -> void:
	_rng.seed = 12
	_build_common()
	_body = _water_node()
	_mound = _water_node()
	var way := Vector3(TO.x - FROM.x, 0, TO.y - FROM.y).normalized()
	# only a few heavy drips fall from the underside: no spray
	for i in range(9):
		var born := SPAWN + 14.0 + i * 5.0
		var at := along(travelled(born) - 20.0) / PX
		_add_drop(born, Vector3(at.x, 0.4, at.y) + Vector3(-way.z, 0, way.x) * _rng.randf_range(-0.35, 0.35), way * 1.2, _rng.randf_range(0.03, 0.045))
	# a short, low splash where it drops in
	for i in range(36):
		var a := _rng.randf() * TAU
		_add_drop(arrive() + _rng.randf_range(-2.0, 3.0), Vector3(TO.x / PX, 0.1, TO.y / PX) + Vector3(cos(a), 0, sin(a)) * 0.6,
				Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.5, 1.3) + Vector3(0, _rng.randf_range(0.5, 1.4), 0), _rng.randf_range(0.02, 0.045))
	for i in range(50): # Water 11's fallback pulse
		var a := _rng.randf() * TAU
		_add_drop(1000.0 + SPAWN + _rng.randf_range(0.0, 3.0), Vector3(TO.x / PX, 0.1, TO.y / PX),
				Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.3, 1.2) + Vector3(0, _rng.randf_range(0.8, 2.0), 0), _rng.randf_range(0.012, 0.028))
	_finish_drops()
	sample(0.0)


## 0 flat in the pool -> 1 balled up.
func formed(t: float) -> float:
	return smoothstep(SPAWN - 3.0, SPAWN + 11.0, t) * (1.0 - smoothstep(arrive() - 7.0, arrive() + 7.0, t))


func sample(t: float) -> void:
	if empty:
		_sample_empty(t)
		return
	var land := arrive()
	var fade := 1.0 - smoothstep(end() - 24.0, end(), t)
	var up := formed(t)
	var head := along(travelled(t)) / PX
	# the pool gathers into the blob; its footprint stays under it as the live field
	var entries := [Vector4(head.x, head.y, RADIUS, (0.92 - 0.35 * up) * fade)]
	var left := 1.0 - smoothstep(SPAWN, SPAWN + 14.0, t)
	if t >= SPAWN and left > 0.0:
		var src := FROM / PX
		entries.append(Vector4(src.x, src.y, RADIUS * (0.3 + 0.7 * left), 0.8 * left))
	set_floor(t, entries, 0.15 + 0.85 * smoothstep(land - 4.0, land + 2.0, t) * (1.0 - smoothstep(land, land + 60.0, t)))
	_draw_body(t, land, up)
	var splash := smoothstep(land - 3.0, land + 3.0, t) * (1.0 - smoothstep(land + 5.0, land + 16.0, t))
	_mound.visible = splash > 0.03
	if _mound.visible:
		_mound.mesh = _dome(1.0, 0.2 * splash, t, 0.3, 0.45)
		_mound.position = Vector3(head.x, 0, head.y)
		_mound.material_override.set_shader_parameter("flow", t)
	draw_drops(t)


# One rounded, wobbling mass: blunt front, slightly drawn-out rear, no tail, strands or spray.
func _draw_body(t: float, land: float, up: float) -> void:
	_body.visible = t > SPAWN - 3.0 and t < land + 7.0
	if not _body.visible:
		return
	var way := Vector3(TO.x - FROM.x, 0, TO.y - FROM.y).normalized()
	var side := Vector3(-way.z, 0, way.x)
	var at := along(travelled(t)) / PX
	# flattened and wide while it leaves and rejoins the ground
	var height := lerpf(0.06, HEIGHT, up) * (1.0 + 0.08 * sin(t * 0.42))
	var wide := lerpf(1.35, 1.0, up) * (1.0 - 0.05 * sin(t * 0.42))
	var float_y := up * (0.72 + 0.07 * sin(t * 0.21))
	var centre := Vector3(at.x, maxf(float_y, height * 0.35), at.y)
	var grid: Array[PackedVector3Array] = []
	var paint: Array[PackedColorArray] = []
	for i in range(ROWS + 1):
		var u := lerpf(0.02, PI - 0.02, float(i) / ROWS) # rear pole -> front pole
		var back := maxf(cos(u), 0.0)
		var ring := PackedVector3Array()
		var tint := PackedColorArray()
		for j in range(COLS + 1):
			var a := TAU * j / COLS
			var wobble := 1.0 + 0.09 * sin(3.0 * a + t * 0.23) * sin(u) * sin(2.0 * u - t * 0.17) + 0.06 * sin(4.0 * u - t * 0.36) * sin(u)
			var spot := centre - way * cos(u) * LENGTH * wide * (1.0 + 0.18 * back * back * up) * wobble
			spot += (side * cos(a) * WIDTH * wide + Vector3.UP * sin(a) * height) * sin(u) * wobble * (1.0 - 0.1 * back * up)
			spot.y = maxf(spot.y, 0.015)
			ring.append(spot)
			var shoulder := smoothstep(0.55, 0.95, -cos(u)) * maxf(sin(a), 0.0)
			tint.append(Color(0.55 * shoulder + 0.4 * (1.0 - up), 0.25 + 0.4 * maxf(-sin(a), 0.0), 0))
		grid.append(ring)
		paint.append(tint)
	_body.mesh = surface(grid, paint)
	_body.material_override.set_shader_parameter("flow", t)
	_body.material_override.set_shader_parameter("churn", 0.05)
