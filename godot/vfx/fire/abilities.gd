extends RefCounted
## Fire 15's ability emitters (lab fire-15-sunforge-abilities/stage.gd _emit_ab, _update_walls,
## _update_vents, _update_fronts): F04 Flame Rampart's curtain, F05 Vent's flashover, F06 Solar
## Inferno's front and the F04/F06 windups, each in its own frame (+X forward, metres), fitted to
## the game's fields. One call per game tick.

const RAMPART_ARC := deg_to_rad(34.0) # the lab curtain's half-angle
const RAMPART_HEIGHT := 1.0
const FRONT_COUNT := 1.5 # the game's front is about 2.9x the lab's 3 m half-width: thinner, within the flame cap
const A04 := 0.3 # the stage's commit times
const A06 := 4.2

var flame: Node3D


func _init(fire: Node3D) -> void:
	flame = fire


static func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


static func _win(a: float, b: float, x: float) -> float:
	return clampf((x - a) / (b - a), 0.0, 1.0)


static func _keys(x: float, keys: Array) -> Vector3:
	if x <= keys[0][0]:
		return keys[0][1]
	for i in range(1, keys.size()):
		if x <= keys[i][0]:
			var u: float = (x - keys[i - 1][0]) / (keys[i][0] - keys[i - 1][0])
			u = u * u * (3.0 - 2.0 * u)
			return (keys[i - 1][1] as Vector3).lerp(keys[i][1], u)
	return keys[keys.size() - 1][1]


## A Rampart wall on a flame_rampart field: frame at the field, +X away from the caster;
## half: the line's half-length (m). The lab's arc keeps its angle, its radius grows to span the line.
func wall(frame: Transform3D, half: float, age: float, life: float) -> Dictionary:
	var R := half / sin(RAMPART_ARC)
	var w := {"frame": frame, "R": R, "sag": R * (1.0 - cos(RAMPART_ARC)), "age": age, "life": life, "base": []}
	for u in [-0.8, -0.4, 0.0, 0.4, 0.8]: # scorched base under the curtain
		w.base.append(flame.mark(wall_point(w, u), 0.75, life + 1.0, 0.0))
	return w


## Point on the curtain (world), u in -1..1 from one open end to the other; the curve straddles
## the field's line, its middle half a sagitta ahead, its ends half a sagitta behind.
func wall_point(w: Dictionary, u: float) -> Vector3:
	var a := RAMPART_ARC * u
	return (w.frame as Transform3D) * Vector3(w.R * cos(a) - w.R + w.sag * 0.5, 0.0, w.R * sin(a))


## The field ended early: the body and light reduce over 0.4 s, the base cools.
func wall_end(w: Dictionary) -> void:
	w.life = minf(w.life, w.age + 0.4)
	for m in w.base:
		m.life = minf(m.life, m.age + 1.0)


## One tick of the curtain; false once it has burnt out.
func wall_tick(w: Dictionary, dt: float) -> bool:
	var rng: RandomNumberGenerator = flame.rng
	w.age += dt
	if w.age >= w.life:
		return false
	var fb: Basis = (w.frame as Transform3D).basis
	var grow := _ease_out(clampf(w.age / 0.4, 0.0, 1.0)) # ignition runs out from the middle
	var fade := 1.0 - smoothstep(w.life * 0.6, w.life, w.age) # body and light reduce toward expiry
	var hgt: float = lerpf(0.55, 1.0, _ease_out(clampf(w.age / 0.6, 0.0, 1.0))) * RAMPART_HEIGHT
	for j in int(40 * flame.intensity * grow * (0.3 + 0.7 * fade) + rng.randf()):
		var u := rng.randf_range(-1.0, 1.0) * grow
		var edge := 1.0 - 0.45 * absf(u)
		var p := wall_point(w, u) + fb * Vector3(rng.randf_range(-0.4, 0.4), 0.2, rng.randf_range(-0.2, 0.2))
		flame.puff(p, fb * Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(3.0, 5.0) * hgt * edge * fade, rng.randf_range(-0.3, 0.3)), 1.0, 0.5,
			rng.randf_range(1.0, 1.5) * edge * (0.6 + 0.4 * fade), 1.6, rng.randf_range(0.65, 1.0) * hgt, 1.0, 0.7, 0.03, 2.6, true)
	if w.age < 0.4: # bright ignition at the running ends
		for e in [-grow, grow]:
			flame.puff(wall_point(w, e) + Vector3(0, 0.25, 0), Vector3(0, 2.5, 0), 2.0, 0.3, 0.8, 1.0, 0.3, 1.0, 1.0, 0.3, 1.4, true)
	return true


## Vent at a source (frame at it, +X away from the caster): the source contracts and brightens,
## then flashes over into outward rolling combustion. size < 1 is the standalone flare (no contraction).
func vent(frame: Transform3D, along_wall: bool, size := 1.0) -> Dictionary:
	return {"frame": frame, "wall": along_wall, "size": size, "age": 0.0 if size >= 1.0 else 0.24, "fired": false}


## One tick of a vent; false once it is over.
func vent_tick(v: Dictionary, dt: float) -> bool:
	var rng: RandomNumberGenerator = flame.rng
	var fr: Transform3D = v.frame
	var c := fr.origin
	var k: float = v.size
	v.age += dt
	if v.age < 0.24: # contraction: hot licks drawn inward, core brightens
		for j in 4:
			var a := rng.randf() * TAU
			var r := rng.randf_range(0.9, 1.4)
			var d := Vector3(cos(a), 0, sin(a))
			flame.puff(c + d * r + Vector3(0, 0.3, 0), -d * r / 0.2, 0.0, 0.35, 0.15, 1.3, 0.2, 1.0, 1.0, 0.0, 0.0)
		flame.puff(c + Vector3(0, 0.4, 0), Vector3.ZERO, 0.0, 0.3, 0.5 + 3.0 * v.age, 1.0, 0.12, 1.0, 1.0, 0.0, 0.0)
		flame.fire_light.light_energy += 8.0 * dt
	elif not v.fired:
		v.fired = true
		flame.fire_light.light_energy += 6.0 * k
		for j in int(26 * k): # flashover column
			flame.puff(c + Vector3(rng.randf_range(-0.4, 0.4), 0.4, rng.randf_range(-0.4, 0.4)) * k, Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(5.0, 10.0), rng.randf_range(-1.5, 1.5)) * sqrt(k),
				2.5, 0.8 * k, rng.randf_range(1.8, 2.8) * k, 1.3, rng.randf_range(0.6, 0.9), 1.0, 1.0, 0.3, 2.0)
		for j in int(60 * k): # outward rolling combustion along the ground
			var a := rng.randf() * TAU
			var d := Vector3(cos(a), 0, sin(a))
			if v.wall and d.x < -0.3:
				d.x = -d.x * 0.5 # a curtain section rolls out forward and along itself, not back at the caster
			d = fr.basis * d
			flame.puff(c + d * 0.4 * k + Vector3(0, 0.3, 0), d * rng.randf_range(6.0, 10.0) * k + Vector3(0, rng.randf_range(0.5, 2.0), 0),
				3.0, 0.7 * k, rng.randf_range(1.4, 2.2) * k, 1.3, rng.randf_range(0.6, 0.95), 0.95, 0.75, 0.25, 3.5)
		for j in int(60 * k):
			flame.ember(c + Vector3(0, 0.5, 0), Vector3(rng.randf_range(-1, 1), rng.randf_range(0.5, 1.5), rng.randf_range(-1, 1)).normalized() * rng.randf_range(3, 8) * k, rng.randf_range(0.6, 1.5))
	return v.age <= 1.0


## A Solar Inferno front on an inferno_front field; half: its line's half-length (m).
func front(half: float) -> Dictionary:
	return {"frame": Transform3D(), "half": half, "age": 0.0, "spd": 12.0}


## One tick of the front at its field (frame at the field, +X its travel; spd m/s).
func front_tick(fr: Dictionary, dt: float) -> void:
	var rng: RandomNumberGenerator = flame.rng
	fr.age += dt
	var f: Transform3D = fr.frame
	var spd: float = fr.spd
	var ramp := _ease_out(clampf(fr.age / 0.5, 0.0, 1.0))
	var hw: float = lerpf(1.2, fr.half, ramp)
	for j in int(40 * flame.intensity * FRONT_COUNT):
		var z := rng.randf_range(-1.0, 1.0)
		var edge := 1.0 - 0.5 * z * z
		# launched faster than the front then dragged back while rising: the face rolls over itself
		flame.puff(f * Vector3(rng.randf_range(-0.3, 0.2), 0.3, z * hw), f.basis * Vector3(spd * rng.randf_range(1.0, 1.5), rng.randf_range(1.2, 6.0) * edge, z * rng.randf_range(0.0, 1.2)),
			2.4, 0.5, (rng.randf_range(0.9, 1.5) * edge) * ramp + 0.35, 1.6, rng.randf_range(0.45, 0.75), 0.9, 0.7, 0.05, 2.4, true)
	for j in int(14 * flame.intensity * FRONT_COUNT): # hot, grounded base along the leading edge
		flame.puff(f * Vector3(rng.randf_range(-0.2, 0.3), 0.25, rng.randf_range(-1, 1) * hw * 0.9), f.basis * Vector3(spd * 1.05, 0.4, 0), 1.0, 0.5,
			rng.randf_range(0.9, 1.3) * ramp + 0.3, 1.8, rng.randf_range(0.25, 0.4), 1.0, 0.9, 0.1, 0.3, true)


## The front's field ended: it sheds embers across its width.
func front_end(fr: Dictionary) -> void:
	var rng: RandomNumberGenerator = flame.rng
	var f: Transform3D = fr.frame
	for j in 80:
		flame.ember(f * Vector3(0, 0.8, rng.randf_range(-fr.half, fr.half)), f.basis * Vector3(rng.randf_range(0, 2), rng.randf_range(1, 4), rng.randf_range(-1, 1)), rng.randf_range(0.8, 1.8))


## F04's windup at the caster (ct: the stage's clock, A04 - 0.35 .. A04): palm-local ignition.
func f04_windup(frame: Transform3D, ct: float) -> void:
	if ct <= A04 - 0.25 or ct >= A04:
		return
	for side in [-1.0, 1.0]:
		var g := Vector3(0.2, 1.1, 0.28 * side)
		var p := _keys(ct, [[A04 - 0.35, g], [A04 - 0.08, Vector3(0.1, 1.0, 0.12 * side)], [A04 + 0.06, Vector3(0.72, 1.15, 0.14 * side)]])
		flame.puff(frame * p, frame.basis * Vector3(0.3, 0.4, 0), 3.0, 0.06, 0.2, 1.0, 0.2, 1.0, 0.5, 0.1)


## F06's windup at the caster (ct: the stage's clock, A06 .. A06 + 1.3): breath, then the
## rotational sweep generating flame that swirls up; the front's release flash at A06 + 1.3.
func f06_windup(frame: Transform3D, pct: float, ct: float) -> void:
	var rng: RandomNumberGenerator = flame.rng
	if ct > A06 and ct < A06 + 0.5 and rng.randf() < 0.6: # breath: small cosmetic flames around the caster
		var a := rng.randf() * TAU
		flame.puff(frame * Vector3(cos(a) * 0.55, 0.2, sin(a) * 0.55), Vector3(0, 1.0, 0), 1.0, 0.1, 0.35, 1.0, 0.35, 0.9, 0.7, 0.05, 2.0)
	if ct > A06 + 0.5 and ct < A06 + 1.25: # flame trails the sweeping hands and swirls up
		var u := _win(A06 + 0.5, A06 + 1.25, ct)
		var sweep := _win(A06 + 0.5, A06 + 1.2, ct)
		for side in [-1.0, 1.0]:
			var ang := lerpf(0.0, -TAU * 0.85, _ease_out(sweep)) + (0.0 if side > 0 else PI)
			var pp := Vector3(sin(ang) * 0.8, 1.0 + 0.25 * sweep, cos(ang) * 0.8)
			var tang := Vector3(-pp.z, 0, pp.x).normalized() * -3.0
			for j in int(2 + 4 * u):
				flame.puff(frame * (pp + Vector3(0, rng.randf_range(-0.1, 0.1), 0)), frame.basis * (tang + Vector3(0, rng.randf_range(0.5, 1.5), 0)), 2.5,
					0.25, rng.randf_range(0.5, 0.9) * (0.6 + 0.6 * u), 1.2, rng.randf_range(0.3, 0.45), 1.0, 0.9, 0.08, 1.5)
		for j in int(3 * u * flame.intensity):
			var a := rng.randf() * TAU
			var r := rng.randf_range(0.9, 1.6)
			flame.puff(frame * Vector3(cos(a) * r, 0.3, sin(a) * r), frame.basis * (Vector3(-sin(a), 0, cos(a)) * -3.5 + Vector3(0, 1.8, 0)), 1.5, 0.3,
				rng.randf_range(0.6, 1.0), 1.2, rng.randf_range(0.35, 0.55), 0.9, 0.8, 0.05, 2.0)
	if pct < A06 + 1.3 and ct >= A06 + 1.3:
		for side in [-1.0, 1.0]:
			flame.muzzle(frame * Vector3(1.05, 1.25, 0.3 * side), 1.2)
