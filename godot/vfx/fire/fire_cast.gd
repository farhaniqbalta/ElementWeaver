extends Node3D

# Fire spike 08 (spike 07's Fire on 3D geometry) in the game: the same heat textures and flame
# geometry, drawn from `sim`, an object shaped like the spike's fixture sim but filled from the
# live game (live_fire.gd). Redrawn whenever `refresh()` is called.

const SHADER := preload("res://vfx/fire/flame3d.gdshader")
const TEXTURES := "res://vfx/fire/textures/"
const PX := 64.0 # game px per scene unit, as in Fire 09 and Earth 05
const HIGH := 28.0 # flames travel at casting height
const PATCH_LIFE := 420
const PATCH_RADIUS := 56.0
# Grid of each baked sheet (from the spike's gen.mjs layout)
const SHEETS := {
	"strip": {"w": 768, "h": 224, "frames": 8, "cols": 1, "rows": 8},
	"sweep": {"w": 768, "h": 256, "frames": 8, "cols": 1, "rows": 8},
	"head": {"w": 288, "h": 240, "frames": 12, "cols": 4, "rows": 3},
	"lick": {"w": 208, "h": 128, "frames": 32, "cols": 8, "rows": 4},
	"burst": {"w": 240, "h": 240, "frames": 12, "cols": 4, "rows": 3},
	"molten": {"w": 256, "h": 256, "frames": 8, "cols": 4, "rows": 2},
	"blaze": {"w": 224, "h": 288, "frames": 16, "cols": 8, "rows": 2},
	"surge": {"w": 256, "h": 384, "frames": 16, "cols": 8, "rows": 2},
	"smoke": {"w": 128, "h": 128, "frames": 4, "cols": 4, "rows": 1},
}
# The layer's camera (earth_layer.gd): pitched 54 degrees, no turn.
static var VIEW := Basis.from_euler(Vector3(deg_to_rad(-54.0), 0.0, 0.0))
const BANDS := [Color("#701a2a"), Color("#c82c28"), Color("#f25620"), Color("#fd8c26"), Color("#ffc844"), Color("#fff1c0")]
const MOLTEN := [Color("#2b0f1a"), Color("#6c1a1c"), Color("#c23418"), Color("#f4641a"), Color("#ffaa30"), Color("#ffe490")]
const FUMES := [Color(0.13, 0.07, 0.19, 0.34), Color(0.23, 0.14, 0.3, 0.28), Color(0.37, 0.23, 0.39, 0.22), Color(0.52, 0.33, 0.42, 0.14)]
const DEEP := [Color("#3a0a18"), Color("#6e121e"), Color("#aa1e1c"), Color("#de3e18"), Color("#fa6e1e"), Color("#ffa032")]
const GUIDE := Color(0.78, 0.6, 0.45, 0.8)
# presentation size of the finisher in lab px; the hit shape stays the pack's 40 px radius
const WALL_HALF := 106.0
const WALL_TALL := 178.0

# draw order of the flame stacks, back to front
enum { GROUND, SMOKE, REAR, BODY, CREST }

var sim: RefCounted
var sheets := {}
var stacks: Array[Array] = [[], [], [], [], []]
var pools: Array[Array] = [] # [ground centre, radius px, colour]; the spike lit its floor with these, the game layer has no lit floor
var scorches: Array[Array] = []
var rings: Array[Array] = []
var sparks: Array[Array] = [] # [from, to, width px, colour]

var _flames := ArrayMesh.new()
var _under := ImmediateMesh.new() # scorch, mixed
var _marks := ImmediateMesh.new() # ring and guides, additive, under the fire
var _glints := ImmediateMesh.new() # sparks, additive, over the fire
var _materials := {}
var _noise: ImageTexture


func _ready() -> void:
	_load_sheets()
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.016
	noise.fractal_octaves = 2
	_noise = ImageTexture.create_from_image(noise.get_seamless_image(256, 256))
	_surface(_flames)
	for pair: Array in [[_under, false, -60], [_marks, true, -30], [_glints, true, 40]]:
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if pair[1] else BaseMaterial3D.BLEND_MODE_MIX
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		paint.render_priority = pair[2]
		_surface(pair[0]).material_override = paint


func _surface(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _load_sheets() -> void:
	for key: String in SHEETS:
		var sheet: Dictionary = SHEETS[key].duplicate()
		sheet.tex = load(TEXTURES + key + ".png")
		sheets[key] = sheet


## Rebuild this tick's geometry from the sim.
func refresh() -> void:
	for stack in stacks:
		stack.clear()
	pools.clear()
	scorches.clear()
	rings.clear()
	sparks.clear()
	if not sheets.is_empty():
		for patch: Dictionary in sim.patches:
			_patch(patch)
		for cast: Dictionary in sim.casts:
			if not cast.has("release"):
				if sim.action and is_same(sim.action.cast, cast):
					_charge(cast)
				continue
			var t: float = sim.tick - cast.release - cast.held
			match cast.stage:
				0: _stream(cast, t)
				1: _arc(cast, t)
				2: _flare(cast, t)
		for wave: Dictionary in sim.waves:
			_wave(wave, sim.tick - wave.start)
		for hit: Dictionary in sim.hits:
			_impact(hit, sim.tick - hit.tick)
	_commit_flames()
	_commit_paint()


# ---- attacks (timing and sizes from spike 07)

func _charge(cast: Dictionary) -> void:
	var windup: int = cast.windup
	var p := clampf(float(sim.tick - cast.start + 1) / windup, 0.0, 1.0)
	var ground := Vector2(cast.hand.x, cast.hand.y)
	var high: float = cast.hand.z
	var big: float = [1.35, 1.5, 2.2][cast.stage]
	for arm in range(2): # two tongues of the same flame winding into the hand
		var spine := PackedVector3Array()
		var halves := PackedFloat32Array()
		var tears := PackedFloat32Array()
		for i in range(15):
			var w := i / 14.0
			var a: float = sim.tick * 0.42 + arm * PI + w * 4.4
			var radius := (1.0 - w * 0.86) * (50.0 - 22.0 * p) * big
			spine.append(_w(ground + Vector2.from_angle(a) * radius, high + sin(a * 1.3) * radius * 0.3))
			halves.append((4.0 + 17.0 * sin(w * PI * 0.85)) * big * (0.55 + 0.45 * p))
			tears.append((1.0 - w) * 0.5)
		_ribbon(BODY, "strip", sim.tick / 3 + arm, spine, halves, tears, 190.0, -sim.tick * 0.07 + arm * 0.5, 0.45)
	_card(CREST, "head", sim.tick / 2, _w(ground, high), Vector2(48, 40) * big * p, cast.aim, 0.0, Vector2(0.68, 0.5))
	pools.append([ground, 60.0 * big * p, Color(1.0, 0.4, 0.1, 0.35)])


func _stream(cast: Dictionary, t: float) -> void:
	if t > 32.0:
		return
	var forward := Vector2.from_angle(cast.aim)
	var side := forward.orthogonal()
	var reach := lerpf(50.0, 165.0, _ease((t + 0.6) / 3.6)) + 44.0 * clampf((t - 3.0) / 16.0, 0.0, 1.0)
	var hand := Vector2(cast.hand.x, cast.hand.y)
	var tip: Vector2 = cast.origin + forward * reach
	var fade := 1.0 - smoothstep(10.0, 30.0, t)
	pools.append([cast.origin.lerp(tip, 0.65), 120.0, Color(1.0, 0.36, 0.07, 0.8 * fade)])
	var from := smoothstep(6.0, 30.0, t) * 0.92
	var thin := 1.0 - 0.55 * smoothstep(8.0, 30.0, t)
	var spine := PackedVector3Array()
	var halves := PackedFloat32Array()
	var tears := PackedFloat32Array()
	for i in range(25):
		var w := lerpf(from, 1.0, i / 24.0)
		var wobble := sin(w * 6.5 - sim.tick * 0.55) * 7.0 * sin(w * PI)
		spine.append(_w(hand.lerp(tip, w) + side * wobble, lerpf(cast.hand.z, HIGH, w) + wobble * 0.6))
		halves.append(lerpf(13.0, 68.0, pow(w, 0.7)) * thin * minf(1.0, 0.4 + t * 0.25))
		tears.append(smoothstep(8.0, 29.0, t) * (1.15 - 0.55 * w) + (1.0 - smoothstep(0.0, 0.12, i / 24.0)) * 0.45)
	_ribbon(BODY, "strip", sim.tick / 3, spine, halves, tears, 400.0, -sim.tick * 0.045 + from * hand.distance_to(tip) / 400.0, 0.62)
	if t < 24.0:
		_card(CREST, "head", sim.tick / 2, _w(tip + forward * 8.0, HIGH), Vector2(160, 108) * (1.0 - 0.4 * smoothstep(8.0, 24.0, t)),
			cast.aim, smoothstep(9.0, 23.0, t), Vector2(0.8, 0.5))
	for i in range(5):
		var j := 4 + i * 4
		var flip := 1.0 if i % 2 else -1.0
		var offset := Vector3(side.x, 0, side.y) * flip * halves[j] * 0.18 / PX
		_card(BODY, "lick", i % 4 * 8 + (sim.tick / 2 + i) % 8, spine[j] + offset,
			Vector2(40, 26) + Vector2(84, 50) * halves[j] / 70.0, cast.aim + PI - flip * 0.52, tears[j], Vector2(0.1, 0.5))
	for i in range(4):
		_puff(cast.start + i, t - 10.0 - i * 2.0, spine[6 + i * 5], 44.0)
	_burst(cast.start, t, tip, HIGH, cast.aim, 0.7, 26, 5.5, 24)


func _arc(cast: Dictionary, t: float) -> void:
	if t > 32.0:
		return
	var center: Vector2 = cast.origin
	var head_a: float = cast.aim + deg_to_rad(lerpf(70.0, -70.0, clampf(t / 4.0, 0.0, 1.0)) - 20.0 * smoothstep(4.0, 15.0, t))
	var tail_a: float = cast.aim + deg_to_rad(100.0 - 185.0 * _ease((t - 5.0) / 24.0))
	var rim := 116.0 + 32.0 * _ease(t / 16.0)
	var fade := 1.0 - smoothstep(10.0, 30.0, t)
	for i in range(2):
		pools.append([center + Vector2.from_angle(lerpf(head_a, tail_a, 0.25 + 0.4 * i)) * rim * 0.85, 120.0, Color(1.0, 0.36, 0.07, 0.65 * fade)])
	if tail_a - head_a > 0.08:
		var outer := PackedVector3Array()
		var inner := PackedVector3Array()
		var foot := PackedVector3Array()
		var crown := PackedVector3Array()
		var tears := PackedFloat32Array()
		var thin := (1.0 - 0.4 * smoothstep(8.0, 29.0, t)) * minf(1.0, 0.5 + t * 0.2)
		for i in range(33):
			var s := i / 32.0
			var out := Vector2.from_angle(lerpf(tail_a, head_a, s))
			var band := (20.0 + 146.0 * pow(s, 0.55)) * thin * (1.0 - 0.72 * smoothstep(0.8, 1.0, s))
			outer.append(_w(center + out * (rim + band * 0.32), HIGH))
			inner.append(_w(center + out * (rim - band * 0.68), HIGH))
			# the standing face of the sweep: rim low, tongues rising and leaning inward
			foot.append(_w(center + out * (rim + band * 0.08), maxf(2.0, HIGH - band * 0.16)))
			crown.append(_w(center + out * (rim - band * 0.16), HIGH + band * 0.52))
			tears.append(smoothstep(7.0, 28.0, t) * (1.15 - 0.6 * s) + (1.0 - smoothstep(0.0, 0.16, s)) * 0.5)
		var u0: float = -sim.tick * 0.04 - tail_a * rim / 300.0
		_between(BODY, "sweep", sim.tick / 3, outer, inner, tears, 300.0, u0)
		_between(BODY, "sweep", sim.tick / 3 + 3, foot, crown, tears, 270.0, u0 + 0.37)
	if t < 10.0:
		# the sweep is drawn out of the hand: a tether of the same flame runs to the leading end
		var hand := Vector2(cast.hand.x, cast.hand.y)
		var tip := center + Vector2.from_angle(head_a) * (rim - 10.0)
		var bow := Vector2.from_angle((cast.aim + head_a) * 0.5) * 30.0
		var spine := PackedVector3Array()
		var halves := PackedFloat32Array()
		var tears := PackedFloat32Array()
		for i in range(13):
			var w := i / 12.0
			spine.append(_w(hand.lerp(tip, w) + bow * sin(w * PI), lerpf(cast.hand.z, HIGH, w)))
			halves.append(lerpf(10.0, 30.0, w) * (1.0 - smoothstep(4.0, 10.0, t)))
			tears.append(smoothstep(3.0, 10.0, t))
		_ribbon(BODY, "strip", sim.tick / 3 + 2, spine, halves, tears, 260.0, -sim.tick * 0.06, 0.6)
	for i in range(4):
		var s := 0.3 + i * 0.19
		var a := lerpf(tail_a, head_a, s)
		_card(CREST, "lick", i % 4 * 8 + (sim.tick / 2 + i * 3) % 8, _w(center + Vector2.from_angle(a) * (rim + 6.0), HIGH + 8.0),
			Vector2(72, 38) * (0.55 + 0.5 * s), a + PI / 2.0 - 0.6, smoothstep(8.0, 24.0, t), Vector2(0.1, 0.5))
		_puff(cast.start + i * 3, t - 11.0 - i, _w(center + Vector2.from_angle(lerpf(cast.aim + 1.2, cast.aim - 1.4, s)) * rim, HIGH + 20.0), 46.0)
		var spray: float = cast.aim + deg_to_rad(60.0 - 42.0 * i)
		_burst(cast.start + i * 11, t - i, center + Vector2.from_angle(spray) * rim, HIGH, spray - 0.7, 0.8, 9, 4.0, 22)


func _flare(cast: Dictionary, t: float) -> void:
	if t > 11.0:
		return
	var forward := Vector2.from_angle(cast.aim)
	var ground: Vector2 = cast.origin + forward * 66.0
	var tear := smoothstep(4.0, 11.0, t)
	_flat(BODY, "burst", int(t * 0.8), ground + forward * 12.0, 8.0, Vector2(170, 170), cast.aim, tear, 1.0)
	_card(BODY, "burst", int(t * 0.8), _w(ground, HIGH), Vector2(180, 180), cast.aim, tear, Vector2(0.4, 0.5))
	pools.append([ground, 170.0, Color(1.0, 0.5, 0.12, 1.0 - t / 14.0)])
	_burst(cast.start + 5, t, ground, HIGH, cast.aim, 1.9, 34, 6.0, 26)


## A wall of fire, not a swell: it erupts upward, towers over the caster, rakes backward as it
## charges and leaves burning ground and black smoke behind it.
func _wave(wave: Dictionary, age: int) -> void:
	if age > 60:
		return
	var forward := Vector2.from_angle(wave.aim)
	var side := forward.orthogonal()
	var reach := 130.0 + 8.0 * mini(age, 35) + 2.0 * maxi(age - 35, 0)
	var erupt := 0.4 + 0.6 * _ease(age / 7.0)
	var swell := 1.0 + 0.22 * smoothstep(8.0, 30.0, age)
	var dying := smoothstep(34.0, 58.0, age)
	var ground: Vector2 = wave.from + forward * reach
	pools.append([ground + forward * 30.0, 210.0, Color(1.0, 0.3, 0.04, 1.0 - dying)])
	for flip: float in [-1.0, 1.0]:
		pools.append([ground - forward * 40.0 + side * flip * 55.0, 160.0, Color(1.0, 0.45, 0.08, 0.9 * (1.0 - dying))])
	var tall := WALL_TALL * erupt * swell * (1.0 - 0.7 * dying)
	var half := WALL_HALF * (0.55 + 0.45 * erupt)
	# rear rank: higher, darker, raked back; front rank: bright, ragged and a little lower
	for rank in range(2):
		var count := 7 if rank == 0 else 8
		for k in range(count):
			var u := float(k) / (count - 1) * 2.0 - 1.0 # -1 .. 1 across the wall
			var beat := 0.84 + 0.16 * sin(sim.tick * (0.55 + 0.07 * k) + k * 2.3 + rank * 1.7)
			var bow := 34.0 * (1.0 - u * u) + 4.0 - (34.0 if rank == 0 else 0.0)
			var spot := ground + forward * bow + side * u * half * (0.9 if rank == 0 else 1.0)
			var height := tall * beat * (1.0 - 0.34 * u * u) * (1.08 if rank == 0 else 0.84)
			_upright(REAR if rank == 0 else BODY, "surge", sim.tick / 2 + k * 5 + rank * 3, spot, height, dying * 1.15,
				-forward * (0.34 if rank == 0 else 0.16) + side * u * 0.16)
	# a searing base along the leading edge
	var spine := PackedVector3Array()
	var halves := PackedFloat32Array()
	var tears := PackedFloat32Array()
	for i in range(17):
		var u := i / 8.0 - 1.0
		spine.append(_w(ground + forward * (46.0 - 34.0 * u * u) + side * u * half * 1.08, 12.0))
		halves.append((8.0 + 26.0 * (1.0 - u * u)) * erupt)
		tears.append(dying * 1.2 + u * u * 0.25)
	_ribbon(CREST, "strip", sim.tick / 2, spine, halves, tears, 260.0, -sim.tick * 0.09, 0.7)
	# burning ground dragged out behind it
	var start := maxf(132.0, reach - 210.0)
	if reach - 40.0 > start:
		for flip: float in [-1.0, 0.0, 1.0]:
			var trail := PackedVector3Array()
			var wide := PackedFloat32Array()
			var torn := PackedFloat32Array()
			for i in range(15):
				var w := i / 14.0
				var along := lerpf(start, reach - 30.0, w)
				var spread := flip * (14.0 + 46.0 * w) + sin(w * 6.0 - sim.tick * 0.5 + flip * 2.0) * 10.0
				trail.append(_w(wave.from + forward * along + side * spread, 8.0))
				wide.append((10.0 + 28.0 * w) * erupt)
				torn.append(dying * 1.2 + (1.0 - w) * 0.55)
			_ribbon(REAR, "strip", sim.tick / 3 + int(flip) + 1, trail, wide, torn, 300.0, -sim.tick * 0.06 + flip * 0.31, 0.9)
		for i in range(6):
			var along := lerpf(start + 20.0, reach - 70.0, i / 5.0)
			var spot: Vector2 = wave.from + forward * along + side * (i % 3 - 1) * 42.0
			_upright(BODY, "blaze", sim.tick / 2 + i * 3, spot, (28.0 + 9.0 * i) * erupt * (1.0 - dying), dying + 0.12, -forward * 0.3)
	for i in range(11):
		var born := 3 + i * 3
		_puff(wave.start + i, age - born - 3, _w(wave.from + forward * (100.0 + 8.0 * born) + side * (i % 3 - 1) * 46.0,
			110.0 + 14.0 * (i % 4)), 96.0)
	for i in range(8):
		var born := i * 5
		_burst(wave.start + i * 5, age - born, wave.from + forward * (150.0 + 8.0 * born) + side * (i % 3 - 1) * 40.0,
			40.0 + 20.0 * (i % 4), wave.aim + PI, 2.2, 22, 3.6, 30)


func _patch(patch: Dictionary) -> void:
	var age: int = sim.tick - patch.start
	if age > PATCH_LIFE + 20:
		return
	var at: Vector2 = patch.at
	var radius := PATCH_RADIUS
	var born := smoothstep(0.0, 12.0, age)
	var risen := smoothstep(14.0, 34.0, age) # flames stand up once the wave has passed over
	var cooling := smoothstep(PATCH_LIFE - 70.0, PATCH_LIFE + 18.0, age)
	var strength := born * (1.0 - 0.2 * smoothstep(120.0, 360.0, age)) * (1.0 - cooling)
	var glow := born * (1.0 - cooling)
	scorches.append([at, radius * 1.55, Color(0.03, 0.0, 0.02, 0.8 * born * (1.0 - smoothstep(PATCH_LIFE - 20.0, PATCH_LIFE + 20.0, age)))])
	_flat(GROUND, "molten", age / 7, at, 1.0, Vector2.ONE * radius * 2.14, patch.start * 0.37,
		0.06 * smoothstep(120.0, 360.0, age) + cooling * 0.75, born)
	pools.append([at, radius * (2.8 + 0.14 * sin(age * 0.23)), Color(1.0, 0.38, 0.07, glow)])
	rings.append([at, radius, age * 0.035, glow])
	if strength <= 0.02:
		return
	# one rising fire with smaller ones round it, merged by the band order into a single mound
	var bloom := 1.0 + 0.38 * smoothstep(18.0, 30.0, age) * (1.0 - smoothstep(36.0, 80.0, age))
	var fires: Array[Vector4] = [Vector4(0, 4, 136, 0), Vector4(-25, -8, 76, 5), Vector4(26, 14, 56, 11)] # x, y, height, phase
	for i in range(7):
		var spot := Vector2.from_angle(TAU * i / 7.0 + 0.7) * radius * 0.72
		fires.append(Vector4(spot.x, spot.y, 30.0 + 7.0 * (i % 3), i * 7 + 2))
	for fire in fires:
		var breath := 0.9 + 0.1 * sin(age * (0.05 + 0.004 * fire.w) + fire.w)
		_upright(BODY, "blaze", sim.tick / 3 + int(fire.w), at + Vector2(fire.x, fire.y), fire.z * breath * bloom * strength * risen, cooling)
	for i in range(3):
		var local := (age + i * 31) % 93
		_puff(patch.start + i, local * 0.5, _w(at + Vector2((i - 1) * 22.0, 0), 90.0 + local * 0.6), 36.0 * strength)
	for i in range(4):
		var local := (age + i * 9) % 36
		_burst(patch.start + i * 17 + (age + i * 9) / 36, local, at + Vector2((i - 1.5) * 19.0, 0), 14.0, -PI / 2.0, PI, 5, 1.2, 35)


func _impact(hit: Dictionary, age: int) -> void:
	if age > 22:
		return
	var big: float = [70.0, 80.0, 72.0][hit.stage]
	_card(BODY if hit.stage == 2 else CREST, "burst", int(age * 0.6), _w(hit.at, 17.0), Vector2.ONE * big, hit.aim,
		smoothstep(10.0, 21.0, age), Vector2(0.36, 0.5))
	pools.append([hit.at, 75.0, Color(1.0, 0.6, 0.18, 1.0 - age / 22.0)])
	_burst(hit.tick * 13 + hit.index, age, hit.at, 17.0, hit.aim, 1.4, 14, 4.2, 22)


# ---- flame geometry

static func _w(ground: Vector2, high := 0.0) -> Vector3:
	return Vector3(ground.x, high, ground.y) / PX


static func _ease(u: float) -> float:
	var v := 1.0 - clampf(u, 0.0, 1.0)
	return 1.0 - v * v


func _cell(sheet: Dictionary, frame: int, uv: Vector2) -> Vector2:
	var index := posmod(frame, int(sheet.frames))
	return (Vector2(index % int(sheet.cols), index / int(sheet.cols)) + uv) / Vector2(sheet.cols, sheet.rows)


## A textured quad: `across` and `down` are the full texture axes in scene units, pivot lands on `at`.
func _quad(stack: int, key: String, frame: int, at: Vector3, across: Vector3, down: Vector3, pivot: Vector2,
		tear: float, alpha: float) -> void:
	if tear >= 1.35 or across.length_squared() < 0.0002 or alpha <= 0.01:
		return
	var sheet: Dictionary = sheets[key]
	if key == "burst":
		frame = clampi(frame, 0, int(sheet.frames) - 1)
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var inset := Vector2(0.5 / sheet.w, 0.5 / sheet.h)
	for corner: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)]:
		points.append(at + across * (corner.x - pivot.x) + down * (corner.y - pivot.y))
		uvs.append(_cell(sheet, frame, corner.clamp(inset, Vector2.ONE - inset)))
	var tint := Color(clampf(tear, 0.0, 1.0), float(posmod(frame, 7)) / 7.0, 0, alpha)
	stacks[stack].append({"key": key, "points": points, "uvs": uvs, "colors": PackedColorArray([tint, tint, tint, tint]),
		"indices": PackedInt32Array([0, 1, 2, 0, 2, 3])})


## A camera-facing card whose texture points along the ground direction `angle`, painted side up.
func _card(stack: int, key: String, frame: int, at: Vector3, size: Vector2, angle: float, tear: float, pivot: Vector2) -> void:
	var view := -VIEW.z
	var along := Vector3(cos(angle), 0, sin(angle))
	along = (along - view * along.dot(view)).normalized()
	var up := view.cross(along)
	if up.dot(VIEW.y) < 0.0:
		up = -up
	_quad(stack, key, frame, at, along * size.x / PX, -up * size.y / PX, pivot, tear, 1.0)


## A standing fire facing the camera, its root on the floor. `tall` is the painted height in lab px.
func _upright(stack: int, key: String, frame: int, ground: Vector2, tall: float, tear: float, lean := Vector2.ZERO) -> void:
	var sheet: Dictionary = sheets[key]
	var painted := 320.0 if key == "surge" else 224.0 # the sheets leave room around the flame
	var size := Vector2(sheet.w, sheet.h) * tall / painted / PX
	var root := _w(ground) + Vector3.UP * (0.12 * size.y * VIEW.y.y)
	# lean shears the top over, as a share of the height, along the ground direction given
	var top := VIEW.y * size.y + Vector3(lean.x, 0, lean.y) * size.y
	_quad(stack, key, frame, root, VIEW.x * size.x, -top, Vector2(0.5, 0.88), tear, 1.0)


## A quad lying on (or hovering flat above) the floor, its texture +x along `angle`.
func _flat(stack: int, key: String, frame: int, ground: Vector2, high: float, size: Vector2, angle: float,
		tear: float, alpha: float) -> void:
	var along := Vector3(cos(angle), 0, sin(angle))
	_quad(stack, key, frame, _w(ground, high), along * size.x / PX, along.cross(Vector3.DOWN) * size.y / PX,
		Vector2(0.5, 0.5), tear, alpha)


## A band between two edges (v = 0 along `outer`), u running along it at `period` lab px per repeat.
func _between(stack: int, key: String, frame: int, outer: PackedVector3Array, inner: PackedVector3Array,
		tears: PackedFloat32Array, period: float, u0: float) -> void:
	var sheet: Dictionary = sheets[key]
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var along := 0.0
	var top := _cell(sheet, frame, Vector2(0, 0.5 / sheet.h)).y
	var bottom := _cell(sheet, frame, Vector2(0, 1.0 - 0.5 / sheet.h)).y
	for i in range(outer.size()):
		if i:
			along += (outer[i] + inner[i]).distance_to(outer[i - 1] + inner[i - 1]) * 0.5 * PX
		points.append(outer[i])
		points.append(inner[i])
		uvs.append(Vector2(u0 + along / period, top))
		uvs.append(Vector2(u0 + along / period, bottom))
		var tint := Color(clampf(tears[i], 0.0, 1.0), 0.37, 0, 1)
		colors.append(tint)
		colors.append(tint)
		if i:
			var b := i * 2
			indices.append_array([b - 2, b - 1, b + 1, b - 2, b + 1, b])
	stacks[stack].append({"key": key, "points": points, "uvs": uvs, "colors": colors, "indices": indices})


## Two crossed bands along a spine, one lying flat and one standing, so it has a body from any angle.
func _ribbon(stack: int, key: String, frame: int, spine: PackedVector3Array, halves: PackedFloat32Array,
		tears: PackedFloat32Array, period: float, u0: float, standing: float) -> void:
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	var top := PackedVector3Array()
	var bottom := PackedVector3Array()
	for i in range(spine.size()):
		var tangent := spine[mini(i + 1, spine.size() - 1)] - spine[maxi(i - 1, 0)]
		var side := tangent.cross(Vector3.UP).normalized() * halves[i] / PX
		left.append(spine[i] + side)
		right.append(spine[i] - side)
		var rise := halves[i] * standing / PX
		top.append(spine[i] + Vector3.UP * rise)
		var low := spine[i] - Vector3.UP * rise
		low.y = maxf(low.y, 0.03) # the floor would otherwise cut a hard edge through it
		bottom.append(low)
	_between(stack, key, frame, left, right, tears, period, u0)
	_between(stack, key, frame + 3, top, bottom, tears, period, u0 + 0.43)


func _puff(seed_value: int, age: float, at: Vector3, size: float) -> void:
	if age < 0.0 or age > 46.0 or size < 4.0:
		return
	var grown := size * (0.9 + age / 30.0)
	_quad(SMOKE, "smoke", seed_value, at + Vector3(sin(seed_value * 2.1) * 6.0, age * 0.8, 0) / PX,
		VIEW.x * grown * 1.2 / PX, -VIEW.y * grown / PX, Vector2(0.5, 0.5), 0.1 + smoothstep(6.0, 46.0, age) * 0.9, smoothstep(0.0, 8.0, age))


## Sparks thrown from one moment, in closed form from their age.
func _burst(seed_value: int, age: float, ground: Vector2, high: float, aim: float, spread: float, count: int,
		speed: float, life: int) -> void:
	if age < 0.0 or age > life:
		return
	for i in range(count):
		var r1 := _rand(seed_value, i * 3)
		var r2 := _rand(seed_value, i * 3 + 1)
		var r3 := _rand(seed_value, i * 3 + 2)
		var mine := life * (0.45 + 0.55 * r3)
		if age > mine:
			continue
		var flat := Vector2.from_angle(aim + (r1 - 0.5) * 2.0 * spread) * speed * (0.35 + r2)
		var rise := (r2 * 0.7 + r3 * 1.6) * 1.4
		var travel := func(a: float) -> Vector3:
			return _w(ground + flat * a / (1.0 + a * 0.075), maxf(1.0, high + rise * a - a * a * 0.045))
		var p: float = age / mine
		var tint := Color("#ffc24a").lerp(Color("#ff4a18"), minf(1.0, p * 1.5))
		tint.a = 1.0 - p * p
		sparks.append([travel.call(maxf(0.0, age - 2.2)), travel.call(age), 2.4 * (1.0 - 0.6 * p), tint])


static func _rand(a: int, b: int) -> float:
	return float(hash(Vector2i(a, b)) & 0xffff) / 65535.0


# ---- commit to the scene

func _material(stack: int, band: int, key: String) -> ShaderMaterial:
	var id := "%d/%d/%s" % [stack, band, key]
	if not _materials.has(id):
		var paint := ShaderMaterial.new()
		paint.shader = SHADER
		var colors: Array = [MOLTEN, FUMES, DEEP, BANDS, BANDS][stack]
		paint.set_shader_parameter("tint", colors[band])
		paint.set_shader_parameter("threshold", (band + 0.5) / 6.0)
		paint.set_shader_parameter("warp", [0.006, 0.04, 0.026, 0.016, 0.012][stack])
		paint.set_shader_parameter("heat_tex", sheets[key].tex)
		paint.set_shader_parameter("noise_tex", _noise)
		paint.render_priority = [-45, -32, -16, 0, 20][stack] + band
		_materials[id] = paint
	return _materials[id]


# shortcut: rebuilds one surface per band and texture every tick; pool the meshes if this ever ships
func _commit_flames() -> void:
	_flames.clear_surfaces()
	for stack in range(stacks.size()):
		var groups := {}
		for item: Dictionary in stacks[stack]:
			if not groups.has(item.key):
				groups[item.key] = [PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
			var group: Array = groups[item.key]
			var base: int = group[0].size()
			var indices: PackedInt32Array = item.indices.duplicate()
			for i in range(indices.size()):
				indices[i] += base
			group[0].append_array(item.points)
			group[1].append_array(item.uvs)
			group[2].append_array(item.colors)
			group[3].append_array(indices)
		for key: String in groups:
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = groups[key][0]
			arrays[Mesh.ARRAY_TEX_UV] = groups[key][1]
			arrays[Mesh.ARRAY_COLOR] = groups[key][2]
			arrays[Mesh.ARRAY_INDEX] = groups[key][3]
			for band in range(4 if stack == SMOKE else 6):
				_flames.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				var paint := _material(stack, band, key)
				paint.set_shader_parameter("clock", sim.tick / 60.0)
				_flames.surface_set_material(_flames.get_surface_count() - 1, paint)


func _commit_paint() -> void:
	_under.clear_surfaces()
	_marks.clear_surfaces()
	_glints.clear_surfaces()
	var verts: Array = []
	for scorch: Array in scorches:
		var tint: Color = scorch[2]
		for i in range(32):
			verts.append([_w(scorch[0], 0.4), tint])
			for j in [i, i + 1]:
				verts.append([_w(scorch[0] + Vector2.from_angle(TAU * j / 32.0) * scorch[1], 0.4), Color(tint, 0.0)])
	_triangles(_under, verts)
	verts = []
	for ring: Array in rings:
		var alpha: float = ring[3]
		_arc_strip(verts, ring[0], ring[1] * 1.08, 0.0, TAU, 1.4, Color(1.0, 0.45, 0.1, 0.34 * alpha))
		for i in range(3): # brighter runs chase each other round it
			var from: float = ring[2] + TAU * i / 3.0
			_arc_strip(verts, ring[0], ring[1] * 1.08, from, from + 0.95, 2.2, Color(1.0, 0.7, 0.24, 0.75 * alpha))
			_arc_strip(verts, ring[0], ring[1] * 1.22, -from, -from + 0.6, 1.2, Color(1.0, 0.4, 0.08, 0.3 * alpha))
	_triangles(_marks, verts)
	verts = []
	for spark: Array in sparks:
		var from: Vector3 = spark[0]
		var to: Vector3 = spark[1]
		var width: float = spark[2]
		var across: Vector3 = (to - from).cross(-VIEW.z).normalized() * width * 0.5 / PX
		for corner: Vector3 in [from - across * 0.3, to - across, to + across, from - across * 0.3, to + across, from + across * 0.3]:
			verts.append([corner, spark[3]])
	_triangles(_glints, verts)


func _triangles(mesh: ImmediateMesh, verts: Array) -> void:
	if verts.is_empty():
		return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for vert: Array in verts:
		mesh.surface_set_color(vert[1])
		mesh.surface_add_vertex(vert[0])
	mesh.surface_end()


func _arc_strip(verts: Array, center: Vector2, radius: float, from: float, to: float, width: float, tint: Color) -> void:
	var steps := maxi(4, int((to - from) * 12.0))
	for i in range(steps):
		var a := Vector2.from_angle(lerpf(from, to, float(i) / steps))
		var b := Vector2.from_angle(lerpf(from, to, float(i + 1) / steps))
		var inner := radius - width * 0.5
		var outer := radius + width * 0.5
		for corner: Vector2 in [a * inner, a * outer, b * outer, a * inner, b * outer, b * inner]:
			verts.append([_w(center + corner, 2.0), tint])
