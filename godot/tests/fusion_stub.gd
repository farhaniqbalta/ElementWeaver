extends "res://vfx/fusion/fusion_effect.gd"
## fusion_vfx_test: records what the driver tells an effect; finishes when `done` is set.

var log: Array = [] # [call, args...]
var done := false


func begin(at: Vector2, angle: float, line: bool, extent: float, width: float, contact: Vector2,
		other_first: bool, before: float, age: float) -> void:
	log.append(["begin", at, angle, line, extent, width, contact, other_first, before, age])


func follow(at: Vector2, age: float) -> void:
	log.append(["follow", at, age])


func vent(age: float) -> void:
	log.append(["vent", age])


func end(age: float) -> void:
	super(age)
	log.append(["end", age])


func residue(age: float, remaining: float) -> void:
	log.append(["residue", age, remaining])


func finished() -> bool:
	return done


func calls(name: String) -> Array:
	return log.filter(func(c: Array) -> bool: return c[0] == name)
