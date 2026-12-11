extends Node2D
## Presentation-only combat feedback (ADR 0008). Reads snapshots/events (snapshot-v9.md) and
## never changes gameplay: hitstop and knockback are core-owned (they arrive via the
## snapshot as frozen/moved entities); everything here is visual/audio decoration.
##
## M4 additions, all bounded per frame:
## - enemy telegraphs: windup ramps in a warm colour; committed lunges show their
##   direction and distance as a lane (the rusher's reason to dodge);
## - decorative defeats: a short, noninteractive grey ring at the defeated actor's last
##   rendered position. The authoritative death already happened at the event's tick
##   (threat, targeting and hitboxes are gone); this only stages the aftermath. Positions
##   come from the previous frame's snapshot keyed by (index, generation). Fallback: an
##   actor that spawned and died between two frames has no cached position and gets no ring.
## - impact sounds are capped per frame and scaled by how many hits landed.
##
## shortcut: placeholder shapes and procedurally generated sounds, no assets; replaced by
## the production presentation later, driven by the same events.

const INT_STRIDE := 12
const FLOAT_STRIDE := 11
const EVENT_STRIDE := 8
const EV_DAMAGED := 2
const EV_DIED := 3
const EV_ACTION_STARTED := 4
const EV_REACTION := 9
const EV_MANIPULATE := 10
const FIELD_STRIDE := 14 # phenomena record, unchanged since contract v7
const MAX_CUES := 48
const PHASE_WINDUP := 1
const PHASE_ACTIVE := 2
const MAX_POPS := 192
const POP_SECONDS := 0.35
const MAX_SOUNDS_PER_FRAME := 3

# --- tunables / accessibility settings ---
var shake_scale := 1.0 # 0 disables camera impulses
var flash_seconds := 0.09
var sound_volume_db := -6.0
var max_shake_px := 14.0
var health_bars := true # damaged actors only (default); benchmarked on and off
var health_bars_all := false # benchmark worst case: a bar for every actor
var defeat_rings := true

var sim
var camera: Camera2D
var pad
var player_key := Vector2i(-1, -1)

var trauma := 0.0
var flashes := {} # entity key -> seconds left
var self_flashing := {} # archetype index -> true: drawn by a layer with its own hit flash and death (the jellies)
var trails := {} # entity key -> PackedVector2Array of recent positions
var hitbox_cache := {} # action id -> Dictionary
var players: Array[AudioStreamPlayer] = []
var thump: AudioStreamWAV
var next_player := 0
# Decorative defeat rings: ring buffer of [pos, radius, age].
var pops: Array = []
var next_pop := 0

var ints := PackedInt32Array()
var floats := PackedFloat32Array()
var prev_ints := PackedInt32Array()
var prev_floats := PackedFloat32Array()

# Cost of this layer, for the HUD and benchmarks.
var update_usec := 0.0
var draw_usec := 0.0

# M5a: phenomena (fields) and magic cues. Placeholder, presentation-only.
var fields := PackedFloat32Array()
var cues: Array = [] # ring buffer of [pos, kind (0 reaction, 1 manipulate), age]
var next_cue := 0
var manip_slot := -1



func setup(p_sim, p_camera: Camera2D, p_pad) -> void:
	sim = p_sim
	camera = p_camera
	pad = p_pad
	thump = _make_thump()
	for i in 8:
		var a := AudioStreamPlayer.new()
		a.stream = thump
		add_child(a)
		players.append(a)


## One low cue when the player's Ultimate starts (same bounded voice pool).
func _ultimate_cue() -> void:
	if not is_inside_tree():
		return # headless tests
	var a := players[next_player]
	next_player = (next_player + 1) % players.size()
	a.volume_db = sound_volume_db
	a.pitch_scale = 0.45
	a.play()


## Drop per-world decoration (new encounter or world).
func reset() -> void:
	fields = PackedFloat32Array()
	cues.clear()
	next_cue = 0
	flashes.clear()
	trails.clear()
	pops.clear()
	next_pop = 0
	prev_ints = PackedInt32Array()
	prev_floats = PackedFloat32Array()
	ints = PackedInt32Array()
	floats = PackedFloat32Array()


func _hitbox(action: int) -> Dictionary:
	if not hitbox_cache.has(action):
		hitbox_cache[action] = sim.action_hitbox(action)
	return hitbox_cache[action]


static func _key(index: int, generation: int) -> int:
	return (index << 20) ^ generation


## Called once per frame after the simulation advanced.
func update_frame(delta: float, events: PackedInt32Array, p_ints: PackedInt32Array, p_floats: PackedFloat32Array, p_player: Vector2i) -> void:
	var t0 := Time.get_ticks_usec()
	prev_ints = ints
	prev_floats = floats
	ints = p_ints
	floats = p_floats
	player_key = p_player
	var landed := 0
	var strongest := 0.0
	var felt := -1.0 # strongest hit this frame dealt or taken by the player (-1: none)
	var dead := {} # key -> true, resolved against the previous frame below
	for i in range(0, events.size(), EVENT_STRIDE):
		var t := events[i]
		if t == EV_DAMAGED:
			var amount := events[i + 7]
			flashes[_key(events[i + 1], events[i + 2])] = flash_seconds
			var strength := clampf(amount / 30.0, 0.15, 1.0)
			strongest = maxf(strongest, strength)
			landed += 1
			# Camera impulses only for hits the player deals or takes (readability in hordes).
			if Vector2i(events[i + 3], events[i + 4]) == player_key or Vector2i(events[i + 1], events[i + 2]) == player_key:
				felt = maxf(felt, strength)
		elif t == EV_DIED and defeat_rings:
			dead[_key(events[i + 1], events[i + 2])] = true
		elif t == EV_ACTION_STARTED and Vector2i(events[i + 1], events[i + 2]) == player_key:
			if _hitbox(events[i + 7]).get("ultimate", false):
				_ultimate_cue()
		elif t == EV_REACTION or t == EV_MANIPULATE:
			# Position travels in the event's c pair.
			_cue(Vector2(events[i + 5], events[i + 6]), 0 if t == EV_REACTION else 1)
	# One impulse a frame from its strongest such hit (M6.4c): a sweep through a crowd shakes like one
	# hit, a finisher (strength 1) harder than a jab; the shake is trauma squared, so jabs barely nudge.
	if felt >= 0.0:
		trauma = minf(1.0, trauma + 0.2 + 0.6 * felt * felt)
	if not dead.is_empty():
		_spawn_pops(dead)
	# Bounded audio: at most a few voices per frame; more simultaneous hits = louder.
	for k in mini(landed, MAX_SOUNDS_PER_FRAME) if is_inside_tree() else 0: # headless tests
		var a := players[next_player]
		next_player = (next_player + 1) % players.size()
		var crowd := clampf(log(1.0 + landed) / log(30.0), 0.0, 1.0)
		a.volume_db = sound_volume_db + linear_to_db(0.4 + 0.6 * maxf(strongest, crowd))
		a.pitch_scale = (1.25 - 0.45 * strongest) * (1.0 - 0.06 * k)
		a.play()
	for k in flashes.keys():
		flashes[k] -= delta
		if flashes[k] <= 0.0:
			flashes.erase(k)
	for p in pops:
		p[2] += delta
	for c in cues:
		c[2] += delta
	fields = sim.phenomena_buffer()
	trauma = maxf(0.0, trauma - delta * 2.5)
	if camera:
		var s := trauma * trauma * max_shake_px * shake_scale
		camera.offset = Vector2(randf_range(-s, s), randf_range(-s, s))
	_update_trails()
	queue_redraw()
	update_usec = Time.get_ticks_usec() - t0


func _cue(pos: Vector2, kind: int) -> void:
	var c := [pos, kind, 0.0]
	if cues.size() < MAX_CUES:
		cues.append(c)
	else:
		cues[next_cue] = c
		next_cue = (next_cue + 1) % MAX_CUES


## Fields are drawn by an instanced MultiMesh (main.gd, field.gdshader). Here only the
## direction line of fields moving under Water Draw (few at a time).
func _draw_fields() -> void:
	for r in fields.size() / FIELD_STRIDE:
		var o := r * FIELD_STRIDE
		if fields[o + 11] < 0.5:
			continue
		var pos := Vector2(fields[o + 4], fields[o + 5])
		var v := Vector2(fields[o + 4] - fields[o + 6], fields[o + 5] - fields[o + 7])
		draw_line(pos, pos + v.normalized() * (fields[o + 8] + 18.0), Color(0.75, 0.9, 1.0, 0.8), 3.0)


## Rings at the last rendered position of each defeated actor (previous frame snapshot).
func _spawn_pops(dead: Dictionary) -> void:
	for r in prev_ints.size() / INT_STRIDE:
		var o := r * INT_STRIDE
		if not dead.has(_key(prev_ints[o], prev_ints[o + 1])) or self_flashing.has(prev_ints[o + 2]):
			continue # the jelly layer stages its own deaths (dissolve and motes)
		var f := r * FLOAT_STRIDE
		var pop := [Vector2(prev_floats[f], prev_floats[f + 1]), prev_floats[f + 7], 0.0]
		if pops.size() < MAX_POPS:
			pops.append(pop)
		else:
			pops[next_pop] = pop # oldest ring is replaced
			next_pop = (next_pop + 1) % MAX_POPS


## Short fading trails for actors that are lunging/dodging or in an active phase.
func _update_trails() -> void:
	var live := {}
	for r in ints.size() / INT_STRIDE:
		var o := r * INT_STRIDE
		var acting := ints[o + 6] >= 0
		if not acting and trails.is_empty():
			continue
		var key := _key(ints[o], ints[o + 1])
		var moving := acting and Vector2(floats[r * FLOAT_STRIDE + 4], floats[r * FLOAT_STRIDE + 5]).length() > 350.0
		var on := acting and (ints[o + 7] == PHASE_ACTIVE or moving)
		if on or trails.has(key):
			live[key] = true
			var t: PackedVector2Array = trails.get(key, PackedVector2Array())
			if on:
				t.append(Vector2(floats[r * FLOAT_STRIDE], floats[r * FLOAT_STRIDE + 1]))
			if t.size() > 10 or (t.size() > 0 and not on):
				t.remove_at(0)
			if t.is_empty():
				trails.erase(key)
			else:
				trails[key] = t
	for k in trails.keys():
		if not live.has(k):
			trails.erase(k)


func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	_draw_fields()
	for c in cues:
		var k: float = c[2] / 0.5
		if k < 1.0:
			var cc := Color(1.0, 0.9, 0.5) if c[1] == 0 else Color(0.8, 0.95, 1.0)
			draw_arc(c[0], 20.0 + 70.0 * k, 0, TAU, 24, Color(cc, 0.9 * (1.0 - k)), 3.0)
	# Defeat rings first and in grey, so live threats and telegraphs read on top.
	for p in pops:
		var k: float = p[2] / POP_SECONDS
		if k < 1.0:
			draw_arc(p[0], p[1] + 4.0 + 16.0 * k, 0, TAU, 16, Color(0.75, 0.75, 0.75, 0.55 * (1.0 - k)), 2.0)
	for t in trails.values():
		for j in range(1, t.size()):
			draw_line(t[j - 1], t[j], Color(0.6, 0.9, 1.0, float(j) / t.size() * 0.7), 2.0 + 6.0 * j / t.size())
	for r in ints.size() / INT_STRIDE:
		var o := r * INT_STRIDE
		var hp := ints[o + 4]
		var max_hp := ints[o + 5]
		var action := ints[o + 6]
		var key := _key(ints[o], ints[o + 1])
		var flashing := flashes.has(key) and not self_flashing.has(ints[o + 2])
		var bar := health_bars_all or (health_bars and hp < max_hp)
		if action < 0 and not flashing and not bar:
			continue # common case in a horde: nothing to draw for this actor
		var f := r * FLOAT_STRIDE
		var pos := Vector2(floats[f], floats[f + 1])
		var rad := floats[f + 7]
		if flashing:
			draw_arc(pos, rad + 3.0, 0, TAU, 24, Color(1, 1, 1, clampf(flashes[key] / flash_seconds, 0.0, 1.0)), 3.0)
		if bar:
			var w := maxf(24.0, rad * 2.0)
			var view := global_transform
			draw_set_transform_matrix(view.affine_inverse() * Transform2D(0.0, view * pos))
			var top := Vector2(-w / 2.0, -rad * 2.1 - 8.0)
			draw_rect(Rect2(top, Vector2(w, 4)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(top, Vector2(w * float(hp) / max_hp, 4)), Color(0.3, 1.0, 0.4))
			draw_set_transform_matrix(Transform2D.IDENTITY)
		if action >= 0:
			var enemy := Vector2i(ints[o], ints[o + 1]) != player_key and ints[o + 3] != 0
			_draw_action(_hitbox(action), pos, Vector2(floats[f + 8], floats[f + 9]), floats[f + 10], ints[o + 7], ints[o + 8], enemy)
	_draw_targeting()
	draw_usec = Time.get_ticks_usec() - t0


## Anticipation: windup telegraph ramps up; active flashes bright and sweeps arcs; recovery
## fades. Enemy telegraphs use a warm colour; a committed lunge shows its lane.
func _draw_action(hb: Dictionary, pos: Vector2, aim: Vector2, reach: float, phase: int, t: int, enemy: bool) -> void:
	if not hb.has("shape"):
		return
	var windup: int = maxi(1, hb.windup)
	var alpha := 0.12
	var col := Color(1.0, 0.6, 0.15) if enemy else Color(1, 1, 1)
	if phase == PHASE_WINDUP:
		alpha = 0.1 + 0.35 * float(t) / windup
	elif phase == PHASE_ACTIVE:
		col = Color(1.0, 0.2, 0.25) if enemy else Color(1.0, 0.35, 0.3)
		alpha = 0.6
	elif enemy:
		alpha = 0.0 # recovery: the enemy is open; no threat shape
	var c := Color(col, alpha)
	var lunge: float = hb.get("lunge_dist", 0.0)
	if enemy and lunge > 40.0 and phase == PHASE_WINDUP:
		# Direction and distance of the coming lunge; brightens as the commitment nears.
		var k := float(t) / windup
		var side := Vector2(-aim.y, aim.x) * (rad_of(hb) * 0.9)
		var end := pos + aim * (lunge + rad_of(hb))
		draw_colored_polygon(PackedVector2Array([pos + side, end + side, end - side, pos - side]), Color(1.0, 0.25, 0.2, 0.12 + 0.3 * k))
		draw_line(pos, end, Color(1.0, 0.3, 0.2, 0.5 + 0.5 * k), 3.0)
		draw_arc(pos, 22.0 + 10.0 * (1.0 - k), 0, TAU, 24, Color(1.0, 0.3, 0.2, 0.9), 3.0)
		return
	if alpha <= 0.0:
		return
	var origin := pos + aim * reach
	# Authoritative progressive geometry (R51-C01): windup previews the start, the active
	# phase draws exactly what the core tests this tick; a faint outline shows the path.
	var p := 0.0
	if phase == PHASE_ACTIVE:
		p = progress(t - windup, int(hb.active))
	var g := geometry_at(hb, p)
	if hb.shape == "circle":
		if hb.get("offset_to", hb.offset) != hb.offset:
			draw_line(origin + aim * float(hb.offset), origin + aim * float(hb.offset_to), Color(col, alpha * 0.6), float(hb.radius) * 0.5)
		draw_circle(origin + aim * g.offset, g.radius, c)
		if phase == PHASE_WINDUP:
			draw_arc(origin + aim * g.offset, g.radius, 0, TAU, 32, Color(col, 0.6), 2.0)
			var end := geometry_at(hb, 1.0) # where it will finish
			draw_arc(origin + aim * float(end.offset), float(end.radius), 0, TAU, 32, Color(col, 0.35), 1.5)
	else:
		var half := deg_to_rad(float(hb.angle_deg)) / 2.0
		var a: float = aim.angle() + g.rot
		var inner: float = maxf(0.0, g.range - float(hb.get("band", 0.0))) if float(hb.get("band", 0.0)) > 0.0 else 0.0
		var pts := PackedVector2Array()
		for k in 17:
			pts.append(origin + Vector2.from_angle(a - half + 2.0 * half * k / 16.0) * g.range)
		if inner > 0.0:
			for k in 17:
				pts.append(origin + Vector2.from_angle(a + half - 2.0 * half * k / 16.0) * inner)
		else:
			pts.append(origin)
		draw_colored_polygon(pts, c)
		if phase == PHASE_WINDUP:
			# Full swept footprint, so the player can predict reach and sweep.
			var end := geometry_at(hb, 1.0)
			var s := deg_to_rad(absf(float(hb.get("sweep_deg", 0.0)))) / 2.0
			draw_arc(origin, float(end.range), aim.angle() - half - s, aim.angle() + half + s, 24, Color(col, 0.35), 1.5)


## Ends of a line output's preview: centred `preview_offset` along the aim, oriented at
## the output's turn from the aim.
static func front_preview(p: Vector2, aim: Vector2, hb: Dictionary) -> PackedVector2Array:
	var dir := aim.normalized()
	var offset := float(hb.preview_offset)
	if hb.get("preview_at_aim_point", false) and hb.get("aim_mode", "") == "point":
		offset += minf(aim.length(), 1.0) * float(hb.point_range)
	var at := p + dir * offset
	var half := dir.rotated(float(hb.get("preview_turn", 0.0))) * float(hb.preview_length) / 2.0
	return PackedVector2Array([at - half, at + half])


## Aim guide for a line output: to the line's centre when it lands at the chosen spot,
## else a long guide along the aim (a front thrown forward, e.g. the Fire Ultimate).
static func aim_guide_end(p: Vector2, aim: Vector2, hb: Dictionary, line: PackedVector2Array) -> Vector2:
	if hb.get("preview_at_aim_point", false) and hb.get("aim_mode", "") == "point":
		return (line[0] + line[1]) * 0.5
	return p + aim.normalized() * 400.0


## Furthest point the hitbox reaches during its active phase (mirrors Hitbox::reach).
static func reach_of(hb: Dictionary) -> float:
	if hb.get("shape", "") == "circle":
		return maxf(absf(float(hb.offset)), absf(float(hb.get("offset_to", hb.offset)))) + maxf(float(hb.radius), float(hb.get("radius_from", hb.radius)))
	if hb.get("shape", "") == "arc":
		return maxf(float(hb.range), float(hb.get("range_from", hb.range)))
	return 140.0


## Mirrors game-core Hitbox::progress: 0 on the first active tick, 1 on the last.
static func progress(k: int, active: int) -> float:
	return 1.0 if active <= 1 else minf(float(k) / float(active - 1), 1.0)


## Mirrors game-core Hitbox::at: {offset, radius, range, rot} at progress p.
static func geometry_at(hb: Dictionary, p: float) -> Dictionary:
	if hb.get("shape", "") == "circle":
		return {
			"offset": lerpf(float(hb.offset), float(hb.get("offset_to", hb.offset)), p),
			"radius": lerpf(float(hb.get("radius_from", hb.radius)), float(hb.radius), p),
		}
	return {
		"range": lerpf(float(hb.get("range_from", hb.range)), float(hb.range), p),
		"rot": deg_to_rad(float(hb.get("sweep_deg", 0.0)) * (p - 0.5)),
	}


static func rad_of(hb: Dictionary) -> float:
	return float(hb.get("radius", hb.get("range", 16.0)))


## Targeting indicator: reticle on what a Strike tap would hit; aim line while dragging.
func _draw_targeting() -> void:
	if not sim.player_alive():
		return
	var p: Vector2 = sim.player_position()
	var preview: Dictionary = sim.player_preview_aim(0)
	if preview.get("has_target", false):
		var tp: Vector2 = preview.target_pos
		draw_arc(tp, 22.0, 0, TAU, 24, Color(1.0, 0.85, 0.3, 0.8), 2.0)
	_draw_manipulate_preview()
	for d in pad.drags():
		var hb := _hitbox(sim.player_slot_action(d.slot))
		var dir: Vector2 = d.aim.normalized()
		if hb.has("preview_length"):
			var line := front_preview(p, d.aim, hb)
			draw_line(p, aim_guide_end(p, d.aim, hb, line), Color(1, 1, 1, 0.5), 3.0)
			draw_line(line[0], line[1], Color(1, 1, 1, 0.8), 4.0)
		elif hb.get("aim_mode", "") == "point":
			# Point actions: show the chosen spot (|aim| = fraction of range).
			var spot: Vector2 = p + dir * d.aim.length() * float(hb.point_range)
			draw_line(p, spot, Color(1, 1, 1, 0.4), 2.0)
			draw_arc(spot, float(hb.get("preview_radius", hb.get("radius", 30.0))), 0, TAU, 48, Color(1, 1, 1, 0.7), 2.0)
		else:
			draw_line(p, p + dir * maxf(140.0, float(hb.get("preview_reach", reach_of(hb)))), Color(1, 1, 1, 0.5), 3.0)


## Manipulate preview: the source the same resolver would pick (tap or current drag),
## and the Draw destination. Same rules as execution (ADR 0007 pattern).
func _draw_manipulate_preview() -> void:
	if manip_slot < 0:
		for i in sim.slot_count():
			if sim.slot_name(i) == "manipulate":
				manip_slot = i
	if manip_slot < 0:
		return
	var aim := Vector2.ZERO
	for d in pad.drags():
		if d.slot == manip_slot:
			aim = d.aim
	var m: Dictionary = sim.player_preview_manipulate(manip_slot, aim)
	if m.is_empty():
		return
	if m.has_source:
		var sp: Vector2 = m.source_pos
		for k in 8: # dashed highlight ring
			draw_arc(sp, 26.0, TAU * k / 8.0, TAU * (k + 0.55) / 8.0, 6, Color(1, 1, 1, 0.9), 3.0)
		if m.verb == "draw":
			var dp: Vector2 = m.dest
			draw_line(sp, dp, Color(0.6, 0.85, 1.0, 0.6), 2.0)
			draw_arc(dp, 12.0, 0, TAU, 16, Color(0.6, 0.85, 1.0, 0.9), 2.0)
	elif aim != Vector2.ZERO:
		draw_arc(m.dest, 16.0, 0, TAU, 16, Color(1, 1, 1, 0.35), 2.0) # standalone: nothing eligible


## Placeholder impact sound: 70 ms decaying low sine with a noise click.
func _make_thump() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.07)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var env := exp(-t * 55.0)
		var v := sin(TAU * 110.0 * t) * env * 0.8 + randf_range(-1.0, 1.0) * exp(-t * 300.0) * 0.4
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	return s
