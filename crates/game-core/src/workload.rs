//! Horde benchmark workloads, spec v7 (docs/bench/horde-workload.md). Shared by the
//! headless Rust runner (`examples/horde_bench.rs`) and the Godot `--bench horde` scene,
//! so both replay the same deterministic player inputs against the same encounters.

use crate::command::{Command, CommandKind};
use crate::entity::EntityId;
use crate::pack::Pack;
use crate::world::World;
use std::sync::Arc;

/// v11 (M6.4d): action timing back to the pre-M6.4a pack (the owner's "faster one"; the rigged
/// character it was retuned for is gone), so the move and magic workloads play v9's tick patterns
/// again; the arena-edge slide from v10 stays.
/// v10 (M6.4a): action timing follows the character animation (windup, active start, recovery and
/// cancel windows of every element action, see docs/presentation/animation/timing.md). The move and
/// magic workloads therefore play different tick patterns than v9 and earlier; graybox horde
/// workloads with no element casters are unchanged. Also: a body held against the arena edge slides
/// round a wall's end instead of being clamped back into it (`Collider::slide_along_edge`).
/// v9 (M6.3): adds the four meadow workloads (`meadow300`, `meadow500`, `meadow_walls300`,
/// `meadow_walls500`): the 300 and 500 crowds on the 72 x 48 m island map (33,750 nav
/// cells, a 180-point boundary, 23 prop colliders), the walls pair with a Stone Bastion
/// across the Earth leap's path every 40 ticks. Earlier workloads unchanged.
/// v8 (M6.1b/EH01): adds the six move workloads (`heavy500_fire`, `heavy500_water`,
/// `heavy500_air`, `dodge500_air`, `dodge500_earth`, `monument500`), each one move used
/// the way `tests/heavy_dodge_stress.rs` uses it in the 500 crowd. Earlier workloads
/// unchanged.
/// v7 (R51-C02): element Ultimates replace the shared one for element casters (content
/// change in the magic workloads); adds `ult500_fw` / `ult500_ea`. M4 workloads are
/// unchanged (their player has no element, so it casts the base Ultimate).
/// v6 (M5 hardening): adds `horde500_fw` / `horde500_ea` (progressive strikes in the 500
/// crowd). Fix: `setup` now honours `Workload::player`; before, every magic workload
/// used `bench_mage`, so `concentrated_force` (v4, v5) actually ran Fire/Water, not the
/// intended Earth/Air. Other workload results are unchanged.
/// v5 (R51-C01): same schedule; element strikes changed (Fire/Water streams, sweeps and
/// finisher waves; Earth/Air fronts), so `overlap` and `concentrated_force` content differs
/// from v4 and earlier device numbers for them predate it.
/// v4 (M5b): adds `concentrated_force` (Earth/Air force primitives in the packed
/// crowd); earlier workloads unchanged.
/// v3 (M5a): adds `overlap` (bench_mage, seeded overlapping fields); earlier workloads
/// unchanged (their player carries no elements, so no fields spawn).
/// v2: adds `dense_designed` (the tuned designed Dense fixture); v1 workloads unchanged.
/// v1 (PR #7 review): same workloads and windows; AI behaviour corrected (reservations,
/// clear-path attacks, encounter teardown) and device metrics corrected (per-tick samples,
/// whole-window frame stats). v0 results are historical.
pub const WORKLOAD_SPEC_VERSION: u32 = 11;

#[derive(Clone, Copy, Debug)]
pub struct Workload {
    pub name: &'static str,
    pub encounter: &'static str,
    /// Player roams in a slow circle (false: stands still, concentrated crowd).
    pub moving: bool,
    /// M5 magic load: the player switches its two elements every 40 ticks; with
    /// `seed_fields`, overlapping heat/wake pairs keep ~`OVERLAP_FIELDS` fields live.
    pub magic: bool,
    /// Player archetype (`bench_player` carries no elements, so no fields spawn).
    pub player: &'static str,
    pub seed_fields: bool,
    /// Refill the player's meter on a schedule so element Ultimates keep casting
    /// (benchmark upkeep only: no command or bridge path can do this).
    pub top_up_meter: bool,
    /// One move used throughout instead of the standard tap schedule (spec v8).
    pub moves: Moves,
}

/// Scripted use of one M6.1b/EH01 move. `element` is the index in the caster's two.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Moves {
    /// The standard tap schedule.
    None,
    /// Strike held from tick 0 (the heavy channel), its aim turning.
    HeavyHold { element: u8 },
    /// Dodge held from tick 0 (the Air ride), steered by movement in a slow turn.
    DodgeRide { element: u8 },
    /// A Stone Bastion across the path every 40 ticks; a dodge (the Earth leap) at it
    /// every 30.
    LeapAtWalls { element: u8 },
    /// Strike held 20 ticks then released (the Earth heavy) every 60, aim turning.
    HeavyEvery60 { element: u8 },
}

/// Target live fields for magic workloads (below the default cap of 256).
pub const OVERLAP_FIELDS: usize = 200;

pub const WORKLOADS: [Workload; 21] = [
    Workload {
        name: "horde300",
        encounter: "bench_300",
        moving: true,
        magic: false,
        player: "bench_player",
        seed_fields: false,
        top_up_meter: false,
        moves: Moves::None,
    },
    Workload {
        name: "horde500",
        encounter: "bench_500",
        moving: true,
        magic: false,
        player: "bench_player",
        seed_fields: false,
        top_up_meter: false,
        moves: Moves::None,
    },
    Workload {
        name: "concentrated300",
        encounter: "bench_concentrated",
        moving: false,
        magic: false,
        player: "bench_player",
        seed_fields: false,
        top_up_meter: false,
        moves: Moves::None,
    },
    Workload {
        name: "dense",
        encounter: "bench_dense",
        moving: true,
        magic: false,
        player: "bench_player",
        seed_fields: false,
        top_up_meter: false,
        moves: Moves::None,
    },
    // The designed Dense fixture as currently tuned (changes with pilot balancing; record
    // the pack commit with each capture).
    Workload {
        name: "dense_designed",
        encounter: "dense",
        moving: true,
        magic: false,
        player: "bench_player",
        seed_fields: false,
        top_up_meter: false,
        moves: Moves::None,
    },
    // M5 overlap (spec v3): many overlapping fields and reactions around a crowd.
    Workload {
        name: "overlap",
        encounter: "bench_overlap",
        moving: true,
        magic: true,
        player: "bench_mage",
        seed_fields: true,
        top_up_meter: false,
        moves: Moves::None,
    },
    // M5b (spec v4): the concentrated crowd with the real force primitives (Earth Fault
    // and ground shock, Air Carry) cast into it by a stationary Earth/Air player.
    Workload {
        name: "concentrated_force",
        encounter: "bench_concentrated",
        moving: false,
        magic: true,
        player: "bench_earth",
        seed_fields: false,
        top_up_meter: false,
        moves: Moves::None,
    },
    // Post-merge review (spec v6): progressive element strikes (streams, sweeps,
    // fronts, finisher waves and the Earth ring) inside the 500-enemy crowd. The player
    // switches its two elements every 40 ticks.
    Workload {
        name: "horde500_fw",
        encounter: "bench_500",
        moving: true,
        magic: true,
        player: "bench_mage",
        seed_fields: false,
        top_up_meter: false,
        moves: Moves::None,
    },
    Workload {
        name: "horde500_ea",
        encounter: "bench_500",
        moving: true,
        magic: true,
        player: "bench_earth",
        seed_fields: false,
        top_up_meter: false,
        moves: Moves::None,
    },
    // R51-C02 (spec v7): the 500 crowd with each caster's two element Ultimates cast in
    // turn, the meter refilled by upkeep.
    Workload {
        name: "ult500_fw",
        encounter: "bench_500",
        moving: true,
        magic: true,
        player: "bench_mage",
        seed_fields: false,
        top_up_meter: true,
        moves: Moves::None,
    },
    Workload {
        name: "ult500_ea",
        encounter: "bench_500",
        moving: true,
        magic: true,
        player: "bench_earth",
        seed_fields: false,
        top_up_meter: true,
        moves: Moves::None,
    },
    // M6.1b/EH01 (spec v8): one move each in the 500 crowd, standing (the ride moves).
    move_workload(
        "heavy500_fire",
        "bench_mage",
        false,
        Moves::HeavyHold { element: 0 },
    ),
    move_workload(
        "heavy500_water",
        "bench_mage",
        false,
        Moves::HeavyHold { element: 1 },
    ),
    // The Air heavy among ~200 seeded fields (its wind moves fields).
    move_workload(
        "heavy500_air",
        "bench_earth",
        true,
        Moves::HeavyHold { element: 1 },
    ),
    move_workload(
        "dodge500_air",
        "bench_earth",
        false,
        Moves::DodgeRide { element: 1 },
    ),
    move_workload(
        "dodge500_earth",
        "bench_earth",
        false,
        Moves::LeapAtWalls { element: 0 },
    ),
    move_workload(
        "monument500",
        "bench_earth",
        false,
        Moves::HeavyEvery60 { element: 0 },
    ),
    meadow_crowd("meadow300", "bench_meadow_300"),
    meadow_crowd("meadow500", "bench_meadow_500"),
    meadow_walls("meadow_walls300", "bench_meadow_300"),
    meadow_walls("meadow_walls500", "bench_meadow_500"),
];

const fn move_workload(
    name: &'static str,
    player: &'static str,
    seed_fields: bool,
    moves: Moves,
) -> Workload {
    Workload {
        name,
        encounter: "bench_500",
        moving: false,
        magic: true,
        player,
        seed_fields,
        top_up_meter: false,
        moves,
    }
}

/// A meadow crowd with the Earth leap and a Stone Bastion in its path (see `Moves::LeapAtWalls`).
const fn meadow_walls(name: &'static str, encounter: &'static str) -> Workload {
    Workload {
        name,
        encounter,
        moving: false,
        magic: true,
        player: "bench_earth",
        seed_fields: false,
        top_up_meter: false,
        moves: Moves::LeapAtWalls { element: 0 },
    }
}

const fn meadow_crowd(name: &'static str, encounter: &'static str) -> Workload {
    Workload {
        name,
        encounter,
        moving: true,
        magic: false,
        player: "bench_player",
        seed_fields: false,
        top_up_meter: false,
        moves: Moves::None,
    }
}

pub fn workload(name: &str) -> Option<Workload> {
    WORKLOADS.iter().copied().find(|w| w.name == name)
}

/// World built from the encounter's map with `bench_player` at the map's start and the
/// encounter running under the `default` pressure profile.
pub fn setup(pack: Arc<Pack>, w: Workload, seed: u32) -> Option<(World, EntityId)> {
    let enc = pack.encounter(w.encounter)?;
    let map = &pack.maps()[pack.encounters()[enc].map];
    let (map_name, start) = (map.name.clone(), map.player_start);
    let player = pack.archetype(w.player)?;
    let pressure = pack.pressure("default");
    let mut world = World::from_map(pack, &map_name, seed)?;
    let p = world.spawn_actor(player, start);
    world.start_encounter(enc, pressure).then_some((world, p))
}

/// Benchmark-only per-tick upkeep, called before each step:
/// - cycling (spec v0): once every wave has run and at most `STRAGGLERS` spawned actors
///   remain, the encounter restarts (tearing them down), so finite designed encounters
///   keep producing spawns and defeat bursts for the whole window;
/// - magic workloads (spec v3): seed overlapping heat/wake pairs (environment-owned) at
///   deterministic positions until `OVERLAP_FIELDS` fields are live, at most 8 per tick.
///
/// Returns true when the encounter restarted.
pub fn maintain(world: &mut World, w: Workload) -> bool {
    if w.seed_fields {
        seed_overlap(world);
    }
    if w.top_up_meter && world.tick() % TOP_UP_EVERY == TOP_UP_PHASE {
        top_up_meter(world, w.player);
    }
    if matches!(w.moves, Moves::LeapAtWalls { .. }) && world.tick().is_multiple_of(40) {
        wall_ahead(world, w.player);
    }
    const STRAGGLERS: u32 = 2;
    match (world.encounter_status(), world.encounter_index()) {
        (Some(st), Some(enc)) if st.waves_done && st.live <= STRAGGLERS => {
            // start_encounter tears down the stragglers (transition policy).
            let pressure = world.pressure_index();
            world.start_encounter(enc, pressure)
        }
        _ => false,
    }
}

/// The meter refills one tick before an Ultimate press; the element alternates between
/// refills (ticks 30, 390, 750, … use slots 0, 1, 0).
const TOP_UP_EVERY: u64 = 360;
const TOP_UP_PHASE: u64 = 29;
/// Around a refilled press, other slots are not pressed so the cast can start.
const TOP_UP_CLEAR: u64 = 60;

fn top_up_meter(world: &mut World, archetype: &str) {
    let Some(a) = world.pack().archetype(archetype) else {
        return;
    };
    let full = world.pack().rules().meter_max;
    for e in world.entities.iter_mut() {
        if e.archetype == a {
            if let Some(actions) = e.actions.as_mut() {
                actions.meter = full;
            }
        }
    }
}

/// A Stone Bastion 80 px ahead of the caster, across its leap direction.
fn wall_ahead(world: &mut World, archetype: &str) {
    let (Some(a), Some(wall)) = (
        world.pack().archetype(archetype),
        world.pack().phenomenon("stone_bastion"),
    ) else {
        return;
    };
    let Some(pos) = world
        .entities()
        .iter()
        .find(|(_, e)| e.archetype == a)
        .map(|(_, e)| e.pos)
    else {
        return;
    };
    let ahead = leap_aim(world.tick());
    let angle = ahead.y.atan2(ahead.x) + std::f32::consts::FRAC_PI_2;
    let o = crate::field::Origin::ENVIRONMENT;
    world.spawn_field_oriented(wall, pos + ahead * 80.0, angle, o);
}

fn leap_aim(tick: u64) -> crate::vec2::Vec2 {
    crate::vec2::Vec2::from_angle(tick as f32 * 0.01)
}

fn seed_overlap(world: &mut World) {
    let (Some(heat), Some(wake)) = (
        world.pack().phenomenon("heat_patch"),
        world.pack().phenomenon("wake"),
    ) else {
        return;
    };
    let tick = world.tick();
    for k in 0..4u64 {
        if world.fields().len() + 2 > OVERLAP_FIELDS {
            break;
        }
        // Deterministic positions in the crowd area around the map's player start.
        let h = (tick.wrapping_mul(2_654_435_761) ^ k.wrapping_mul(40_503))
            .wrapping_mul(0x9E37_79B9_7F4A_7C15);
        let x = 800.0 + (h % 800) as f32;
        let y = 700.0 + ((h >> 20) % 600) as f32;
        let o = crate::field::Origin::ENVIRONMENT;
        world.spawn_field(heat, crate::vec2::Vec2::new(x, y), o);
        world.spawn_field(wake, crate::vec2::Vec2::new(x + 70.0, y), o);
    }
}

/// Scripted player input for `tick` (taps: press and release on the same tick).
pub fn player_commands(
    pack: &Pack,
    w: Workload,
    tick: u64,
    actor: EntityId,
    out: &mut Vec<Command>,
) {
    out.clear();
    let mut push = |kind| out.push(Command { tick, actor, kind });
    if w.moves != Moves::None {
        move_commands(pack, w.moves, tick, &mut push);
        return;
    }
    let (x, y) = if w.moving {
        let a = tick as f32 * 0.01;
        (a.cos() * 0.8, a.sin() * 0.8)
    } else {
        (0.0, 0.0)
    };
    push(CommandKind::Move { x, y });
    if w.magic && tick.is_multiple_of(40) {
        push(CommandKind::SelectElement {
            index: ((tick / 40) % 2) as u8,
        });
    }
    for (slot, every, phase) in [
        ("strike", 12, 0),
        ("manipulate", 45, 5),
        ("control", 75, 20),
        ("ultimate", 60, 30),
        ("dodge", 180, 90),
    ] {
        let held_back = w.top_up_meter && slot != "ultimate" && tick % TOP_UP_EVERY < TOP_UP_CLEAR;
        if tick % every == phase && !held_back {
            if let Some(slot) = pack.slot(slot) {
                push(CommandKind::SlotPress {
                    slot,
                    aim_x: 0.0,
                    aim_y: 0.0,
                });
                push(CommandKind::SlotRelease { slot });
            }
        }
    }
}

fn move_commands(pack: &Pack, moves: Moves, tick: u64, push: &mut impl FnMut(CommandKind)) {
    let (Some(strike), Some(dodge)) = (pack.slot("strike"), pack.slot("dodge")) else {
        return;
    };
    let turn = crate::vec2::Vec2::from_angle(tick as f32 * 0.03);
    let (Moves::HeavyHold { element }
    | Moves::DodgeRide { element }
    | Moves::LeapAtWalls { element }
    | Moves::HeavyEvery60 { element }) = moves
    else {
        return;
    };
    if tick == 0 {
        push(CommandKind::SelectElement { index: element });
    }
    let press = |slot, aim: crate::vec2::Vec2| CommandKind::SlotPress {
        slot,
        aim_x: aim.x,
        aim_y: aim.y,
    };
    match moves {
        Moves::HeavyHold { .. } => {
            if tick == 0 {
                push(press(strike, crate::vec2::Vec2::new(1.0, 0.0)));
            } else if tick.is_multiple_of(4) {
                push(CommandKind::SlotAim {
                    slot: strike,
                    aim_x: turn.x,
                    aim_y: turn.y,
                });
            }
        }
        Moves::DodgeRide { .. } => {
            if tick == 0 {
                push(press(dodge, crate::vec2::Vec2::new(1.0, 0.0)));
            }
            push(CommandKind::Move {
                x: turn.x,
                y: turn.y,
            });
        }
        Moves::LeapAtWalls { .. } => {
            if tick.is_multiple_of(30) {
                push(press(dodge, leap_aim(tick)));
                push(CommandKind::SlotRelease { slot: dodge });
            }
        }
        Moves::HeavyEvery60 { .. } => match tick % 60 {
            0 => push(press(strike, turn)),
            20 => push(CommandKind::SlotRelease { slot: strike }),
            _ => {}
        },
        Moves::None => {}
    }
}

/// Close-range pressure measures around `actor` (realized pressure, not only admission):
/// enemies within `radius`, and how many of 8 directions are blocked by an enemy body
/// within `radius` (enclosure; 8 = fully surrounded).
pub fn pressure_metrics(world: &World, actor: EntityId, radius: f32) -> (u32, u32) {
    let Some(p) = world.entity(actor) else {
        return (0, 0);
    };
    let (mut near, mut sectors) = (0u32, 0u8);
    for (_, e) in world.entities().iter() {
        if e.team == p.team || e.brain.is_none() {
            continue;
        }
        let d = e.pos - p.pos;
        if d.length() <= radius + e.radius() {
            near += 1;
            let s = ((d.y.atan2(d.x) / std::f32::consts::TAU * 8.0).round() as i32).rem_euclid(8);
            sectors |= 1 << s;
        }
    }
    (near, sectors.count_ones())
}

/// Enemy attacks currently committed (windup or active) by AI actors.
pub fn committed_attacks(world: &World) -> u32 {
    let pack = world.pack();
    world
        .entities()
        .iter()
        .filter(|(_, e)| e.brain.is_some())
        .filter_map(|(_, e)| e.actions.as_ref()?.current.as_ref())
        .filter(|c| {
            matches!(
                pack.action_def(c.action).and_then(|d| d.phase_at(c.t)),
                Some(crate::action::Phase::Windup) | Some(crate::action::Phase::Active)
            )
        })
        .count() as u32
}

#[cfg(test)]
mod tests {
    use super::*;

    const SHIPPED: &str = include_str!("../../../packs/gameplay/elemental/pack.json");

    #[test]
    fn shipped_workloads_build_and_replay_identically() {
        let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
        for wl in WORKLOADS {
            let run = || {
                let (mut w, p) = setup(pack.clone(), wl, 7).expect(wl.name);
                assert_eq!(
                    w.entity(p).unwrap().archetype,
                    pack.archetype(wl.player).unwrap(),
                    "{} uses its declared player",
                    wl.name
                );
                let mut cmds = Vec::new();
                for t in 0..240 {
                    maintain(&mut w, wl);
                    player_commands(&pack, wl, t, p, &mut cmds);
                    for c in &cmds {
                        w.submit(*c);
                    }
                    w.step();
                }
                (w.state_hash(), w.encounter_status().unwrap().live)
            };
            let (h, live) = run();
            assert!(live > 0, "{} spawns enemies", wl.name);
            assert_eq!(run().0, h, "{} replays identically", wl.name);
        }
    }

    /// The move workloads keep their move going in authoritative state (spec v8).
    #[test]
    fn move_workloads_use_their_move() {
        let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
        let ticks = 600u64;
        for (name, action, min_ticks, min_starts) in [
            ("heavy500_fire", "fire_strike_heavy", ticks - 40, 1),
            ("heavy500_water", "water_strike_heavy", ticks - 40, 1),
            ("heavy500_air", "air_strike_heavy", ticks - 40, 1),
            ("dodge500_air", "air_dodge", ticks - 10, 1),
            ("dodge500_earth", "earth_dodge", 1, ticks / 60 - 1), // one 50-tick leap every 60 ticks (M6.4a; was 30)
            ("monument500", "earth_strike_heavy", 1, ticks / 120 - 1), // ~110-tick cycle (M6.4a; was 60)
        ] {
            let wl = workload(name).unwrap();
            let (mut w, p) = setup(pack.clone(), wl, 7).unwrap();
            let (mut cmds, mut ev) = (Vec::new(), Vec::new());
            let (mut in_action, mut starts) = (0u64, 0u64);
            for t in 0..ticks {
                maintain(&mut w, wl);
                player_commands(&pack, wl, t, p, &mut cmds);
                for c in &cmds {
                    w.submit(*c);
                }
                w.step();
                w.drain_events(&mut ev);
                for e in ev.drain(..) {
                    if let crate::world::Event::ActionStarted {
                        actor, action: a, ..
                    } = e
                    {
                        starts +=
                            u64::from(actor == p && pack.action_def(a).unwrap().name == action);
                    }
                }
                let cur = w
                    .entity(p)
                    .and_then(|e| e.actions.as_ref()?.current.as_ref().map(|c| c.action));
                in_action +=
                    u64::from(cur.is_some_and(|a| pack.action_def(a).unwrap().name == action));
            }
            assert!(
                in_action >= min_ticks,
                "{name}: in {action} for {in_action} ticks"
            );
            assert!(
                starts >= min_starts,
                "{name}: {action} started {starts} times"
            );
        }
    }

    /// The magic workloads must actually cast their caster's elements, not only spawn the
    /// right archetype (PR #12 review): count the element-variant actions that start.
    #[test]
    fn magic_workloads_execute_their_elements_actions() {
        let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
        for (name, want, forbid) in [
            ("ult500_fw", ["ult_fire", "ult_water"], ["earth_", "air_"]),
            ("ult500_ea", ["ult_earth", "ult_air"], ["fire_", "water_"]),
            (
                "concentrated_force",
                ["earth_", "air_"],
                ["fire_", "water_"],
            ),
            ("horde500_ea", ["earth_", "air_"], ["fire_", "water_"]),
            ("horde500_fw", ["fire_", "water_"], ["earth_", "air_"]),
            ("overlap", ["fire_", "water_"], ["earth_", "air_"]),
        ] {
            let wl = workload(name).unwrap();
            let (mut w, p) = setup(pack.clone(), wl, 7).unwrap();
            let (mut cmds, mut ev) = (Vec::new(), Vec::new());
            let mut started: Vec<String> = Vec::new();
            let mut sources = 0usize;
            for t in 0..900 {
                maintain(&mut w, wl);
                player_commands(&pack, wl, t, p, &mut cmds);
                for c in &cmds {
                    w.submit(*c);
                }
                w.step();
                w.drain_events(&mut ev);
                sources += ev
                    .iter()
                    .filter(|e| {
                        matches!(e, crate::world::Event::FieldSpawned { def, .. }
                            if pack.phenomenon_def(*def).is_some_and(|d| d.source))
                    })
                    .count();
                for e in ev.drain(..) {
                    if let crate::world::Event::ActionStarted { actor, action, .. } = e {
                        if actor == p {
                            started.push(pack.action_def(action).unwrap().name.clone());
                        }
                    }
                }
            }
            // Every Ultimate that started also created its source (a successful cast;
            // the last one may still be winding up when the window closes).
            let ults = started.iter().filter(|n| n.starts_with("ult_")).count();
            assert!(
                sources == ults || sources + 1 == ults,
                "{name}: {ults} Ultimates started, {sources} sources"
            );
            for prefix in want {
                assert!(
                    started.iter().any(|n| n.starts_with(prefix)),
                    "{name}: no {prefix}* action started ({started:?})"
                );
            }
            for prefix in forbid {
                assert!(
                    !started.iter().any(|n| n.starts_with(prefix)),
                    "{name}: unexpected {prefix}*"
                );
            }
        }
    }
}
