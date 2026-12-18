extends Node3D
## One fused field's effect (M6.4f): what `fusion_fx.gd` tells it, and nothing it draws. Magma, Steam
## and Mud extend this. Positions are game px; 1 overlay unit is 64 px. Ages are the field's game
## ticks plus the frame's fraction, so a pause holds the effect.

const PX := 64.0

var shake := 0.0 # impulses this effect started since the driver last took them (0-1 each)
var spent := 0 # µs its last frame took, measured by the driver
var ended := -1.0 # the age its record went at; -1 while it lives


## The field fused, or was first seen (`age` > 0: found mid-life, with no fusion moment).
## at, contact: px. line: a line `extent` px each side of `at` along `angle`, `width` px wide;
## otherwise a circle of radius `extent`. contact: where the two touched (a line's: on the line).
## other_first: the field it fused with was there first. before: that field's age when they fused.
func begin(_at: Vector2, _angle: float, _line: bool, _extent: float, _width: float, _contact: Vector2,
		_other_first: bool, _before: float, _age: float) -> void:
	pass


## Every frame: where the record is and its age; after the record is gone, its last position with
## the age running on, so the ending plays.
func follow(_at: Vector2, _age: float) -> void:
	pass


## Once: the player vented this field (Fire Vent); its record ends this tick.
func vent(_age: float) -> void:
	pass


## Once: the record is gone, at this age.
func end(age: float) -> void:
	ended = age


## Steam only: the vent's wet_ground record, each frame it lives.
func residue(_age: float, _remaining: float) -> void:
	pass


## Its ending has played out: the driver frees it.
func finished() -> bool:
	return ended >= 0.0


func cost() -> int:
	return spent
