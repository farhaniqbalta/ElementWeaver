extends Node3D
## One spell cast's effect (M6.5b): a lab effect driven by the game. spell_fx.gd makes one per cast and
## feeds it a state each frame; it reports shake, a freeze and the screen pass's numbers. Positions are
## game px; 1 overlay unit (the lab's metre) is 64 px.
## The state `s`:
##   tick: game ticks plus the frame's fraction (held during a freeze); raw: real ticks (60 a second,
##       running through a freeze: impact frames and flashes count these);
##   caster (px), aim (unit), aim_point (px): the player now (aim_point: where a point aim lands);
##   action, t: the player's action and its ticks while it is this cast's (charge or level action), else "";
##   level: the level cast (1-3), 0 before the release (and for a spell with no levels);
##   field: the landing field {pos (px), age (ticks), remaining}, {} before it spawns; after it ends, its
##       last position with the age running on;
##   field_gone: the tick it ended, -1 while it lives or before;
##   enemies: their positions (px); big: the Big hits setting (freezes, impact frames, flash, zoom).

const PX := 64.0
## screen.gdshader's uniforms at rest. Lens (Air 12): centre (screen UV), core, lens, reach, ring (screen
## heights), pinch, dark, rim, heat, ring_amp, split. Post (Lightning 06): focus (screen UV), p_dark, tint,
## lines, clear, seed, p_split, vignette. Both: flash, impact (1: the inverted impact frame), zoom (the
## camera's size: below 1 is closer).
const NEUTRAL := {"centre": Vector2(0.5, 0.5), "core": 0.0, "lens": 0.0, "pinch": 0.0, "reach": 0.3, "dark": 0.0,
	"rim": 0.0, "heat": 0.0, "ring": 0.0, "ring_amp": 0.0, "split": 0.0,
	"focus": Vector2(0.5, 0.5), "p_dark": 0.0, "tint": 0.0, "lines": 0.0, "clear": 0.25, "seed": 0.0, "p_split": 0.0,
	"vignette": 0.0, "flash": 0.0, "impact": 0.0, "zoom": 1.0}

var shake := 0.0 # the camera trauma this effect wants now (0-1): main raises trauma to it, as the lab holds its shake
var freeze := 0.0 # game ticks of hitstop asked for this frame (only when s.big)
var screen := NEUTRAL.duplicate()
var spent := 0 # µs its last frame took, measured by the driver
var snow := 0.0 # M6.5d: how far the enemies are turned snow white (0-1; the driver passes the most to the jellies)
var ground := false # M6.5d: it draws on the ground layer (under the actors), which then renders while it lives
var flame: Node3D # M6.5d: the game's flame system (fire_fx's), whose buffer colours flame tongues; null without Fire VFX
var flamed := false # M6.5d: it draws tongues into that buffer (FLAME_LAYER), which then renders while it lives
var _passes: Array[ColorRect] = []
var _copies: Array[BackBufferCopy] = [] # one before each screen-reading pass (see back_buffer)


func update(_s: Dictionary) -> void:
	pass


## The charge ended with no cast (a dodge, a cancelled touch, a stagger).
func cancel() -> void:
	pass


func finished() -> bool:
	return true


## A point in the overlay (units) on the screen, as UV; a game px point at height h (units).
func uv(p: Vector3) -> Vector2:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return Vector2(0.5, 0.5)
	return cam.unproject_position(p) / Vector2(get_viewport().size)


## One overlay unit at `p`, as a fraction of the screen's height (the lab's screen unit).
func unit(p: Vector3) -> float:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return 0.1
	return (cam.unproject_position(p + cam.global_basis.x) - cam.unproject_position(p)).length() / float(get_viewport().size.y)


## M6.5d: a lab stage's own full-screen pass (a canvas shader reading the screen), on main's spell screen layer under
## the HUD (the effect itself renders in the overlay's viewport, whose screen is not the frame); null without one (a
## bare test). It goes with the effect.
func screen_pass(shader: Shader) -> ShaderMaterial:
	var host := get_tree().get_first_node_in_group("spell_screen") if is_inside_tree() else null
	if host == null:
		return null
	var cover := ColorRect.new()
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.material = ShaderMaterial.new()
	cover.material.shader = shader
	back_buffer(host)
	host.add_child(cover)
	_passes.append(cover)
	return cover.material


## A fresh copy of the frame for the screen-reading item added next to `host`: without one, Godot's 2D renderer copies
## the screen once, at the layer's first screen-reading item, and every later one reads that stale copy (erasing what
## the passes before it drew: Void's lens under a Meteor's sky, one post under another).
func back_buffer(host: Node) -> void:
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	host.add_child(copy)
	_copies.append(copy)


func _exit_tree() -> void:
	for cover in _passes:
		if is_instance_valid(cover):
			cover.queue_free()
	for copy in _copies:
		if is_instance_valid(copy):
			copy.queue_free()


static func at(px: Vector2, h := 0.0) -> Vector3:
	return Vector3(px.x / PX, h, px.y / PX)
