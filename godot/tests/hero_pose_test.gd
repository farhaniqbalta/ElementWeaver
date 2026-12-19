extends SceneTree
## M6.4d: HeroPose turns the player's snapshot action state into the wanderer's pose (hands, lean,
## twist, squash, glow). Pure: no nodes, no pack (timing comes in the state).

const TIMING := {"windup": 10, "active": 8, "recovery": 12}
const ANIMATED := {
	"strike": ["fire_strike_1", "fire_strike_2", "water_strike_1", "water_strike_2", "earth_strike_1", "earth_strike_2", "air_strike_1", "air_strike_2",
		"fire_ranged_1", "fire_ranged_2", "water_ranged_1", "water_ranged_2", "earth_ranged_1", "earth_ranged_2", "air_ranged_1", "air_ranged_2"],
	"finisher": ["fire_strike_3", "water_strike_3", "earth_strike_3", "air_strike_3",
		"fire_ranged_3", "water_ranged_3", "earth_ranged_3", "air_ranged_3"],
	"heavy": ["fire_strike_heavy", "water_strike_heavy", "earth_strike_heavy", "air_strike_heavy"],
	"cast": ["fire_patch", "fire_vent", "water_surge", "water_draw", "earth_shock", "earth_fault", "air_crosswind", "air_carry"],
	"ultimate": ["ult_fire", "ult_water", "ult_earth", "ult_air"],
	"dodge": ["dodge", "water_dodge", "earth_dodge"],
	"ride": ["air_dodge"],
}

var ok := true
var P


func _initialize() -> void:
	P = load("res://character/hero_pose.gd")
	_expect(P != null, "hero_pose.gd exists")
	if P == null:
		_done()
		return
	var n := 0
	for move in ANIMATED:
		for a in ANIMATED[move]:
			n += 1
			_expect(P.move_of(a) == move, "%s is a %s (got %s)" % [a, move, P.move_of(a)])
	_expect(n == 44, "all 44 animated actions mapped (%d)" % n)
	_expect(P.move_of("swarm_bite") == "" and P.move_of("") == "", "other actions have no move")

	var idle: Dictionary = P.pose(_s(""))
	_expect(_near(idle.h1, P.BASE1, 0.05) and _near(idle.h2, P.BASE2, 0.05), "idle hands at the base")
	_expect(is_zero_approx(idle.lean), "idle does not lean (%f)" % idle.lean)
	_expect(P.pose(_s("swarm_bite", 2, 12)).h1 == idle.h1, "an unknown action falls back to idle")

	var wind: Dictionary = P.pose(_s("fire_strike_1", 1, 10))
	_expect(wind.h1.z < P.BASE1.z and wind.lean < 0.0, "strike windup pulls back (z %f, lean %f)" % [wind.h1.z, wind.lean])
	var push: Dictionary = P.pose(_s("fire_strike_1", 2, 18))
	_expect(push.h1.z > 0.4 and push.lean > 10.0, "strike active pushes forward (z %f, lean %f)" % [push.h1.z, push.lean])
	var done: Dictionary = P.pose(_s("fire_strike_1", 3, 30))
	_expect(_near(done.h1, idle.h1, 0.05) and _near(done.h2, idle.h2, 0.05), "strike recovery settles to idle")
	_expect(P.pose(_s("fire_strike_1", 2, 13)) == P.pose(_s("fire_strike_1", 2, 13)), "the same tick gives the same pose (hitstop holds)")
	var fin: Dictionary = P.pose(_s("earth_strike_3", 2, 13))
	_expect(absf(fin.twist) > 10.0 and fin.lean > P.pose(_s("earth_strike_1", 2, 13)).lean, "the finisher twists and leans further")

	var glow0: float = P.pose(_s("fire_strike_heavy", 2, 10, 0)).glow
	var glow60: float = P.pose(_s("fire_strike_heavy", 2, 10, 60)).glow
	_expect(glow60 > glow0 and is_finite(glow60), "a held heavy gathers glow (%f -> %f)" % [glow0, glow60])
	_expect(P.pose(_s("fire_strike_heavy", 2, 10, 600)).glow < 10.0, "a long hold stays bounded")

	var ult: Dictionary = P.pose(_s("ult_water", 1, 10))
	_expect(ult.h1.y > 0.85 and ult.h2.y > 0.85, "ultimate windup raises the hands")
	_expect(P.pose(_s("earth_dodge", 2, 14)).lean > 15.0, "a dodge leans hard")
	_expect(P.pose(_s("air_dodge", 2, 10, 30)).lean > 15.0, "the air ride holds its lean")
	# M6.5b spells: Void raises as an ultimate; a charge holds the raise however long; its release throws forward
	_expect(P.move_of("void") == "ultimate" and P.pose(_s("void", 1, 10)).h1.y > 0.85, "Void raises the hands")
	for charge in ["water_sphere", "lightning"]:
		_expect(P.move_of(charge) == "charge", "%s is a charge (got %s)" % [charge, P.move_of(charge)])
		var held: Dictionary = P.pose(_s(charge, 2, 60, 60))
		_expect(held.h1.y > 0.85 and held.h2.y > 0.85, "%s holds the hands raised" % charge)
		for ph in [1, 2, 3]:
			_expect(P.pose(_s(charge, ph, 500, 500)) == held, "%s phase %d at 500 ticks is the pose at 60 (held)" % [charge, ph])
		for lv in [1, 2, 3]:
			_expect(P.move_of("%s_%d" % [charge, lv]) == "strike", "%s_%d throws forward" % [charge, lv])
	_expect(P.move_of("water_sphere_fly_1") == "", "a spell's field name has no move")
	# M6.5d spells
	for a in ["absolute_zero", "pressure_beam", "fire_meteor"]:
		_expect(P.move_of(a) == "ultimate", "%s raises the hands (got %s)" % [a, P.move_of(a)])
	_expect(P.move_of("boulder") == "charge" and P.move_of("boulder_3") == "strike", "the boulder is held, then thrown")
	_expect(P.move_of("star_pillar") == "cast", "Star Pillar is a cast (got %s)" % P.move_of("star_pillar"))
	var cast: Dictionary = P.pose(_s("water_surge", 2, 13))
	_expect(absf(cast.twist) > 10.0, "a cast sweeps across the body")

	var swap := _s("")
	swap.swap_age = 0.4
	var sp: Dictionary = P.pose(swap)
	_expect(absf(sp.h1.x) < 0.2 and absf(sp.h2.x) < 0.2, "a swap brings the hands together")
	var busy := _s("fire_strike_1", 2, 18)
	busy.swap_age = 0.4
	_expect(P.pose(busy).h1 == push.h1, "a swap never overrides a running move")
	var first := _s("fire_strike_1", 1, 0)
	first.swap_age = 0.4
	_expect(P.pose(first).h1.is_equal_approx(sp.h1), "a strike started mid-swap starts from the swap pose, no snap")

	var hit := _s("")
	hit.hit_age = 0.05
	_expect(P.pose(hit).lean < 0.0, "a hit flinches back")
	hit.hit_age = 0.5
	_expect(is_zero_approx(P.pose(hit).lean), "the flinch is over by 0.5 s")
	_done()


func _s(action: String, phase := 0, t := 0, ct := 0) -> Dictionary:
	return {"action": action, "phase": phase, "t": t, "ct": ct, "timing": TIMING, "speed": 0.0, "accel": 0.0,
		"time": 0.0, "swap_age": INF, "hit_age": INF}


func _near(a: Vector3, b: Vector3, d: float) -> bool:
	return a.distance_to(b) <= d


func _expect(cond: bool, msg: String) -> bool:
	if not cond:
		ok = false
		print("HERO POSE FAIL: ", msg)
	return cond


func _done() -> void:
	print("HERO POSE OK" if ok else "HERO POSE FAIL")
	quit(0 if ok else 1)
