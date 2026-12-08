extends Node
## Rewired for the game: emits into the shared flame system (var flame, flame.gd) instead of
## extending its own copy; the driver calls advance(dt) once per game tick and steps the flame.
## FD01 Flame Jet, presentation only, on the approved Fire 14/15 flame (fire_flame.gd).
## Two short, concentrated, high-pressure jets from the palms, thrown opposite the authoritative displacement:
## a brief white-gold core inside a turbulent orange body, a few embers, a flash of ground light, and nothing left
## behind once the displacement completes. Cosmetic only: no damage, heat field or residue.
## Set flame first, then jet_start, jets(palm_l, palm_r, move_dir) every frame, jet_end.

@export var jet_speed := 17.0     ## m/s the jet leaves the palm at
@export var jet_drag := 7.5       ## reach is about speed / drag (2.3 m)
@export var rate := 420.0         ## puffs per second per palm
@export var spread := 8.0         ## degrees

var _on := false
var _palms: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _back := Vector3.LEFT
var _acc := [0.0, 0.0]


## Dodge tick 0 (no added latency): both jets ignite at once with a short burst.
func jet_start(palm_l: Vector3, palm_r: Vector3, move_dir: Vector3) -> void:
	_on = true
	jets(palm_l, palm_r, move_dir)
	flame.fire_light.light_energy += 3.0
	for p in _palms:
		for i in 16:
			_jet_puff(p, 1.25)


## Every frame while the displacement lasts: palm positions and the authoritative displacement direction.
func jets(palm_l: Vector3, palm_r: Vector3, move_dir: Vector3) -> void:
	_palms[0] = palm_l
	_palms[1] = palm_r
	_back = -Vector3(move_dir.x, 0.0, move_dir.z).normalized()


## Displacement complete: the jets cut out; what was thrown dissipates within a few frames.
func jet_end() -> void:
	_on = false


var flame: Node3D # the shared flame system
var rng := RandomNumberGenerator.new()


func advance(delta: float) -> void:
	if _on:
		for i in 2:
			_acc[i] += rate * delta
			while _acc[i] >= 1.0:
				_acc[i] -= 1.0
				_jet_puff(_palms[i], 1.0)


func _jet_puff(p: Vector3, boost: float) -> void:
	var a := deg_to_rad(rng.randf_range(-spread, spread))
	var d := (_back.rotated(Vector3.UP, a) + Vector3(0, rng.randf_range(-0.12, 0.08), 0)).normalized()
	var hot := rng.randf() < 0.45
	if hot:  # concentrated core
		flame.puff(p, d * jet_speed * rng.randf_range(0.9, 1.15) * boost, jet_drag, 0.2, rng.randf_range(0.55, 0.75), 1.9,
			rng.randf_range(0.14, 0.2), 1.0, 1.0, 0.04, 0.4)
	else:    # turbulent outer body
		flame.puff(p, d * jet_speed * rng.randf_range(0.6, 0.85) * boost, jet_drag, 0.28, rng.randf_range(0.85, 1.15), 1.4,
			rng.randf_range(0.2, 0.28), rng.randf_range(0.6, 0.8), 0.85, 0.05, 1.2)
