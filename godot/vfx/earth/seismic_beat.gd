extends Node3D
## One beat of the Earth 05 seismic combo. The spike played all three on its own clock; here
## the game starts each beat and supplies the tick (in the spike's numbering).

const PARTS = preload("res://vfx/earth/boulder_parts.tscn")
const PX := 64.0
const ERUPTION := Vector3(0, 0, -170.0 / PX)
const OFFSET := [0, 13, 25] # spike tick at which each game action starts
const CUES := [Vector2i(7, 13), Vector2i(21, 22), Vector2i(34, 40)] # first and last cue per beat
const END := [13, 41, 66] # last scripted tick per beat

var beat := 1 # 1-3, set before add_child
var _sample := 0
var _parts: Node3D
var _fliers: Array[CPUParticles3D] = []
var _slabs: Array[CPUParticles3D] = []
var _rim_stones: Array[CPUParticles3D] = []
var _ring := ImmediateMesh.new()
var _ring_material := StandardMaterial3D.new()


static func spike_tick(p_beat: int, action_tick: float) -> float:
	return action_tick + OFFSET[p_beat - 1]


func _ready() -> void:
	_sample = CUES[beat - 1].x - 1
	_parts = PARTS.instantiate()
	add_child(_parts)
	var stone := _parts.get_node("Boulder") as CPUParticles3D
	stone.one_shot = true
	stone.use_fixed_seed = true
	for index in (3 if beat == 1 else 0):
		var flier := stone.duplicate() as CPUParticles3D
		flier.seed = 20 + index
		add_child(flier)
		_fliers.append(flier)
	for index in (5 if beat == 2 else 0):
		var slab := stone.duplicate() as CPUParticles3D
		slab.seed = 11 + index
		add_child(slab)
		_slabs.append(slab)
	for index in (14 if beat == 3 else 0):
		var fragment := stone.duplicate() as CPUParticles3D
		fragment.seed = 60 + index
		fragment.anim_offset_min = index / 15.0
		fragment.anim_offset_max = fragment.anim_offset_min
		add_child(fragment)
		_rim_stones.append(fragment)
	if beat != 3:
		return
	var mesh := MeshInstance3D.new()
	mesh.mesh = _ring
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring_material.vertex_color_use_as_albedo = true
	mesh.material_override = _ring_material
	add_child(mesh)


## Plays every cue up to `tick` once, and poses the scripted motion at `tick`.
func advance_to(tick: float) -> void:
	while _sample < mini(floori(tick), CUES[beat - 1].y):
		_sample += 1
		_cue(_sample)
	for i in _fliers.size():
		var launch := 7.0 + i
		var travel := clampf((tick - launch) / 6.0, 0, 1)
		var side: float = [0.0, -.27, .24][i]
		var exit := smoothstep(.78, 1.0, travel)
		_fliers[i].position = Vector3(side * (.45 + travel), .70 + sin(travel * PI) * .26 + i * .13, -lerpf(40, 220, travel) / PX)
		_fliers[i].rotation = Vector3(-travel * 4.0, side, travel * side)
		_fliers[i].scale = Vector3.ONE * (1.38 - i * .27) * (1.0 - exit)
		_fliers[i].visible = tick >= launch and travel < 1.0
	for i in _slabs.size():
		var angle := i * TAU / 4.0 + .72
		var outward := Vector3(cos(angle), 0, sin(angle)) if i > 0 else Vector3.ZERO
		var rise := smoothstep(21, 25 + i * .55, tick)
		var settle := smoothstep(28, 41, tick)
		var lift := 1.72 if i == 0 else 1.32 - (i % 2) * .22
		_slabs[i].position = ERUPTION + outward * (.22 + .55 * rise) + Vector3.UP * (-.75 + lift * rise - settle * 1.65)
		_slabs[i].scale = Vector3(1.75, 3.65 if i == 0 else 2.8, 1.55)
		_slabs[i].rotation = Vector3(outward.z * .44 * rise, angle, -outward.x * .44 * rise)
	_update_rim_stones(tick)
	if beat == 3:
		_ground(tick)

func _cue(tick: int) -> void:
	match tick:
		7, 8, 9:
			_fliers[tick - 7].restart()
		13:
			_burst(Vector3(0, .65, -220.0 / PX), .85)
		21:
			for slab in _slabs:
				slab.restart()
		22:
			_burst(ERUPTION + Vector3.UP * .18, 1.55)
			for i in 4:
				var angle := TAU * i / 4.0
				_burst(ERUPTION + Vector3(cos(angle), .12, sin(angle)) * .70, 1.05)
		34:
			_burst(Vector3.ZERO, 1.05)
		36:
			for i in 6:
				_burst(_radial(i, 6) * (130.0 / PX), .54)
		38:
			for fragment in _rim_stones:
				fragment.restart()
		40:
			for i in 12:
				var outward := _radial(i, 12)
				_burst(outward * (207.0 / PX) + Vector3.UP * .13, 1.12, outward)

func _update_rim_stones(tick: float) -> void:
	for i in _rim_stones.size():
		var age := clampf((tick - 38.0 - float(i % 3)) / (15.0 + i % 4), 0, 1)
		var outward := _radial(i, _rim_stones.size()).rotated(Vector3.UP, .11 * sin(i * 4.4))
		var fragment := _rim_stones[i]
		var lift := (.45 + .42 * absf(sin(i * 1.7))) * 4.0 * age * (1.0 - age)
		fragment.visible = age > 0.0 and age < 1.0
		fragment.position = outward * (3.03 + age * (.65 + .55 * absf(cos(i * 2.1)))) + Vector3.UP * (.09 + lift)
		fragment.rotation = Vector3(age * 4.0, i * 1.6, age * 2.7)
		fragment.scale = Vector3(1.12, .78, .92) * (.42 + .48 * absf(sin(i * 2.5))) * (1.0 - smoothstep(.76, 1.0, age))

func _burst(at: Vector3, size: float, outward := Vector3.ZERO) -> void:
	for layer in ["Dust", "Gravel"]:
		var emitter := _parts.get_node(layer).duplicate() as CPUParticles3D
		emitter.position = at
		emitter.scale = Vector3.ONE * size
		if outward != Vector3.ZERO:
			emitter.direction = (outward + Vector3.UP * .38).normalized()
			emitter.spread = 35.0
			emitter.initial_velocity_min += .75
			emitter.initial_velocity_max += 1.1
		emitter.finished.connect(emitter.queue_free)
		add_child(emitter)
		emitter.restart()

func _ground(tick: float) -> void:
	_ring.clear_surfaces()
	if tick < 34 or tick >= 66:
		return
	_ring.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var travel := clampf((tick - 34) / 4.0, 0, 1)
	var radius := lerpf(50, 210, travel) / PX
	var crest := smoothstep(34, 38, tick) * (1.0 - smoothstep(41, 56, tick))
	var residue := 1.0 - smoothstep(51, 66, tick)
	var fracture := smoothstep(36, 45, tick) * residue
	var base := Vector3.UP * .016
	for i in 64:
		var direction := _radial(i, 64)
		var next_dir := _radial(i + 1, 64)
		var r := radius - .07 * (1.0 + sin(i * 2.41))
		var next_r := radius - .07 * (1.0 + sin(((i + 1) % 64) * 2.41))
		var seam_width := (.035 + .075 * crest) * residue
		var seam := Color("#3e2d25").lerp(Color("#b98149"), crest * .82)
		_quad(direction * (r - seam_width) + base, next_dir * (next_r - seam_width) + base, direction * r + base, next_dir * next_r + base, seam)
		if i % 4 == 0:
			var reach := (.46 + .62 * absf(sin(i * 2.17))) * fracture
			var knee := direction * (r + .44 * reach) + next_dir.cross(Vector3.UP) * .14 * fracture
			var tip := next_dir * (r + reach)
			var fork := _radial(i - 1, 64) * (r + .82 * reach)
			_fissure(direction * (r - .05), knee, .052 * residue)
			_fissure(knee, tip, .036 * residue)
			_fissure(knee, fork, .025 * residue)
	if crest > .01:
		for i in 26:
			_rim_plate(i, radius, crest)
	_ring.surface_end()

func _rim_plate(index: int, radius: float, crest: float) -> void:
	var angle := TAU * index / 26.0 + .036 * sin(index * 4.8)
	var side := (.065 + .031 * absf(sin(index * 2.8))) * smoothstep(0, .8, crest)
	var left := Vector3(cos(angle - side), 0, sin(angle - side))
	var right := Vector3(cos(angle + side), 0, sin(angle + side))
	var outer := radius - .08 - .16 * absf(sin(index * 3.1))
	var width := (.30 + .34 * absf(cos(index * 2.0))) * crest
	var height := (.24 + .52 * absf(sin(index * 1.8))) * crest
	var base := Vector3.UP * .022
	var inner_left := left * (outer - width) + base
	var inner_right := right * (outer - width * .68) + base
	var edge_left := left * outer + Vector3.UP * height
	var edge_right := right * (outer - .08) + Vector3.UP * height * .58
	var ochre := Color("#bb895c").darkened(.24 * absf(sin(index * 3.0)))
	_triangle(inner_left, inner_right, edge_left, ochre)
	_triangle(edge_left, inner_right, edge_right, ochre.darkened(.25))
	_quad(edge_left, edge_right, left * (outer + .11) + base, right * (outer + .05) + base, Color("#533829"))

func _radial(index: int, count: int) -> Vector3:
	var angle := TAU * index / count
	return Vector3(cos(angle), 0, sin(angle))

func _fissure(from: Vector3, to: Vector3, width: float) -> void:
	var offset := (to - from).cross(Vector3.UP).normalized() * width
	var lift := Vector3.UP * .024
	_quad(from - offset + lift, from + offset + lift, to + lift, to + lift, Color("#6d4c36"))

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_ring.surface_set_color(color)
	for vertex in [a, b, c, c, b, d]:
		_ring.surface_add_vertex(vertex)

func _triangle(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_ring.surface_set_color(color)
	_ring.surface_add_vertex(a)
	_ring.surface_add_vertex(b)
	_ring.surface_add_vertex(c)
