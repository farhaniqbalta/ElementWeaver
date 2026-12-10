extends RefCounted
## The core's action timing, read once from the pack through the bridge (sim.action_hitbox), so the
## VFX drivers and the character follow the shipped windups instead of copies of them (M6.4a: the
## timing follows the animation). No table of its own: every value comes from the pack.

static var _by_name := {} # action name -> {windup, active, recovery, lunge_ticks, channel}


## Read every action from `sim`. Without one (a driver unit test), a throwaway Sim is made.
static func read_pack(sim = null) -> void:
	if sim == null:
		sim = ClassDB.instantiate("Sim")
	_by_name.clear()
	for a in 256:
		var n: String = sim.action_name(a)
		if n == "":
			break
		var h: Dictionary = sim.action_hitbox(a)
		_by_name[n] = {"windup": int(h.get("windup", 0)), "active": int(h.get("active", 0)),
			"recovery": int(h.get("recovery", 0)), "lunge_ticks": int(h.get("lunge_ticks", 0)), "channel": bool(h.get("channel", false))}


static func _of(action: String) -> Dictionary:
	if _by_name.is_empty():
		read_pack()
	return _by_name.get(action, {})


## Ticks to the action's effect (its first active tick).
static func windup(action: String) -> int:
	return _of(action).get("windup", 0)


## The first recovery tick: where its active phase (and a released channel) ends.
static func active_end(action: String) -> int:
	var d := _of(action)
	return d.get("windup", 0) + d.get("active", 0)


static func total(action: String) -> int:
	var d := _of(action)
	return d.get("windup", 0) + d.get("active", 0) + d.get("recovery", 0)


static func lunge_ticks(action: String) -> int:
	return _of(action).get("lunge_ticks", 0)


## A lab effect timeline authored with its own contact beat (`lab_contact` ticks), played on the
## game action's tick `t`: the lead-in stretches or squeezes onto the game windup, so the contact
## lands on the core's, and everything after it runs at the lab's own pace.
static func lab_tick(action: String, t: float, lab_contact: float) -> float:
	var w := float(windup(action))
	if w <= 0.0:
		return lab_contact + t
	return t * lab_contact / w if t < w else lab_contact + (t - w)
