extends Node3D
## The spells' effects (M6.5b): one effect per cast, keyed by the player's action serial. A charge
## (water_sphere, lightning) and the level action its release starts (water_sphere_2) are one cast; the
## cast's landing field is the field its action spawned whose name starts with the spell's (void,
## water_sphere_fly_2). Each frame every effect gets its state (spell_effect.gd); main takes the shake,
## the freeze and the combined screen.

const STRIDE := 14 # phenomena record, snapshot-v9.md
const BASE := preload("res://vfx/spells/spell_effect.gd")
const EFFECTS := { # spell (its first action) -> effect script
	"void": preload("res://vfx/spells/void.gd"),
	"water_sphere": preload("res://vfx/spells/sphere.gd"),
	"lightning": preload("res://vfx/spells/javelin.gd"),
	"absolute_zero": preload("res://vfx/spells/zero.gd"), # M6.5d
	"fire_meteor": preload("res://vfx/spells/meteor.gd"),
	"star_pillar": preload("res://vfx/spells/pillar.gd"),
	"pressure_beam": preload("res://vfx/spells/beam.gd"),
	"boulder": preload("res://vfx/spells/boulder.gd"),
}
const LENS := ["centre", "core", "lens", "pinch", "reach", "rim", "heat", "ring", "ring_amp"] # from one effect
const POST := ["focus", "tint", "lines", "clear", "seed", "vignette"]

var effects: Dictionary = EFFECTS # tests swap in a recorder
var shake := 0.0 # the strongest trauma level the effects want this frame
var freeze := 0.0 # ticks: the longest hitstop asked this frame
var snow := 0.0 # M6.5d: the most any effect turns the enemies snow white
var flame: Node3D # M6.5d: the game's flame system, for the effects that draw flame tongues (water_view sets it)
var screen := BASE.NEUTRAL.duplicate()
var cost := 0 # µs the last update took
## Each: {fx, spell, serials (serial -> true), level, key (Vector2i, or null), field, gone, cancelled}
var live: Array[Dictionary] = []


func _ready() -> void:
	EFFECTS.void.wisp_texture() # made now, in the game's warm-up, not on the first Void


func update(records: PackedFloat32Array, names: Dictionary, player: Dictionary, spawned: Dictionary, ended: Dictionary,
		enemies: PackedVector2Array, tick: float, raw: float, big: bool) -> void:
	var started := Time.get_ticks_usec()
	var frac := tick - floorf(tick)
	_cast(player)
	for key in spawned:
		for e in live:
			if e.key == null and e.serials.has(spawned[key].get("action", -1)):
				var r := _find(records, key)
				if r >= 0 and String(names.get(int(records[r + 2]), "")).begins_with(e.spell):
					e.key = key
	freeze = 0.0
	snow = 0.0
	screen = BASE.NEUTRAL.duplicate()
	var lens_best := 0.0
	var post_best := 0.0
	for e in live.duplicate():
		var mine: bool = e.serials.has(player.serial)
		if e.key != null:
			var r := _find(records, e.key)
			if r >= 0:
				var prev := Vector2(records[r + 6], records[r + 7])
				e.field = {"pos": prev.lerp(Vector2(records[r + 4], records[r + 5]), frac), "age": records[r + 10] + frac, "remaining": records[r + 9]}
			elif e.gone < 0.0:
				e.gone = floorf(tick)
				e.field.pos = ended.get(e.key, {}).get("pos", e.field.get("pos", Vector2.ZERO))
			if e.gone >= 0.0:
				e.field.age = e.field.get("age", 0.0) + (tick - e.get("last", tick))
		elif not mine and not e.cancelled:
			e.cancelled = true # the charge or the cast ended with no landing
			e.fx.cancel()
		e.last = tick
		var s := {"tick": tick, "raw": raw, "caster": player.pos, "aim": player.aim,
			"aim_point": player.get("aim_point", player.pos + player.aim * 410.0), "action": player.action if mine else "",
			"t": float(player.t) + frac if mine else 0.0, "level": e.level, "field": e.field, "field_gone": e.gone,
			"enemies": enemies, "big": big}
		var t0 := Time.get_ticks_usec()
		e.fx.update(s)
		e.fx.spent = Time.get_ticks_usec() - t0
		shake = maxf(shake, e.fx.shake)
		e.fx.shake = 0.0
		freeze = maxf(freeze, e.fx.freeze)
		e.fx.freeze = 0.0
		snow = maxf(snow, e.fx.snow)
		var sc: Dictionary = e.fx.screen
		for k in ["dark", "p_dark", "split", "p_split", "flash", "impact"]:
			screen[k] = maxf(screen[k], sc[k])
		screen.zoom *= sc.zoom
		var lens_power: float = sc.core + sc.pinch + sc.rim + sc.heat + sc.ring_amp
		if lens_power > lens_best:
			lens_best = lens_power
			for k in LENS:
				screen[k] = sc[k]
		var post_power: float = sc.lines + sc.tint + sc.vignette
		if post_power > post_best:
			post_best = post_power
			for k in POST:
				screen[k] = sc[k]
		if e.fx.finished():
			e.fx.free()
			live.erase(e)
	if flame != null:
		flame.spell_guests = live.filter(func(e): return e.fx.get("flamed")).size()
	cost = Time.get_ticks_usec() - started


## The player's cast this frame: starts an effect for a new one, joins a level action to its charge.
func _cast(player: Dictionary) -> void:
	var action: String = player.get("action", "")
	var serial: int = player.get("serial", -1)
	if action == "" or serial < 0:
		return
	var spell := action
	var level := 0
	var cut := action.rsplit("_", true, 1)
	if not effects.has(action) and cut.size() == 2 and cut[1].is_valid_int() and effects.has(cut[0]):
		spell = cut[0]
		level = int(cut[1])
	if not effects.has(spell):
		return
	for e in live:
		if e.serials.has(serial):
			return
	if level > 0:
		for e in live:
			if e.spell == spell and e.level == 0 and not e.cancelled and e.key == null:
				e.serials[serial] = true
				e.level = level
				return
	var fx: Node3D = effects[spell].new()
	fx.set("flame", flame)
	add_child(fx)
	live.append({"fx": fx, "spell": spell, "serials": {serial: true}, "level": level, "key": null,
		"field": {}, "gone": -1.0, "cancelled": false})


static func _find(records: PackedFloat32Array, key: Vector2i) -> int:
	for o in range(0, records.size(), STRIDE):
		if int(records[o]) == key.x and int(records[o + 1]) == key.y:
			return o
	return -1


## M6.5d: an effect draws on the ground layer.
func grounded() -> bool:
	return live.any(func(e): return e.fx.ground)


func count() -> int:
	return live.size()


func reset() -> void:
	for e in live:
		e.fx.free()
	live.clear()
	shake = 0.0
	freeze = 0.0
	snow = 0.0
	screen = BASE.NEUTRAL.duplicate()
