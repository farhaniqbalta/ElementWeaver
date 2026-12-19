extends "res://vfx/spells/spell_effect.gd"
## A recorder for the spell driver's tests: keeps every state it was given, and asks for a freeze and a
## darkening when told to.

var states: Array[Dictionary] = []
var cancelled := false
static var cancels := 0 # every stub's cancel() calls
var want_freeze := 0.0
var want_dark := 0.0
var done := false


func update(s: Dictionary) -> void:
	states.append(s)
	freeze = want_freeze
	screen.dark = want_dark


func cancel() -> void:
	cancelled = true
	cancels += 1
	done = true


func finished() -> bool:
	return done
