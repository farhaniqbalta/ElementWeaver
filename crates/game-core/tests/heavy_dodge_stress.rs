//! PR #18 review: the M6.1b heavies and dodges under the `horde500` fixture, each run
//! twice for replay. Ability use is checked in authoritative state and events, not
//! assumed from the input script. Not part of the benchmark workload list, so existing
//! workloads and baselines are unchanged; not a device gate (M6.5). For timings:
//! `cargo test --release -p game-core --test heavy_dodge_stress -- --nocapture`

use game_core::field::Origin;
use game_core::workload::{self, Workload};
use game_core::{Command, CommandKind, EntityId, Event, Pack, Vec2, World};
use std::sync::Arc;
use std::time::Instant;

const SHIPPED: &str = include_str!("../../../packs/gameplay/elemental/pack.json");
const SEED: u32 = 42;

#[derive(Clone, Copy, PartialEq, Debug)]
enum Case {
    FireBreath,
    WaterBarrage,
    AirHeavyCrowdedFields,
    AirDodgeRide,
    EarthDodgeWalls,
    EarthMonument,
}

#[derive(Default)]
struct Tally {
    hash: u64,
    /// Ticks the expected action was the player's current action.
    in_action: u64,
    /// Starts of the expected action.
    starts: u32,
    hits_dealt: u32,
    peak_fields: usize,
    peak_projectiles: usize,
    peak_enemies: usize,
    /// Ticks with the Air heavy's attached wind live.
    wind: u64,
    /// Times a finished Earth leap left the player inside a wall.
    stuck: u32,
    /// EH01: stones launched, walls settled, most standing at once, and bodies found
    /// inside one.
    launched: u32,
    settled: u32,
    /// Spawns of any field refused because the store was full.
    capacity_refused: u64,
    peak_walls: usize,
    inside: u32,
    tick_us: Vec<f32>,
}

/// Cadences from the pack (M6.4a: action timing follows the animation): a leap is pressed as soon
/// as the last one has landed; a heavy is held 20 ticks for the upgrade, then runs its whole length
/// before the next press. Returns (leap cycle, heavy cycle) in ticks.
fn cycles(pack: &Pack) -> (u64, u64) {
    let total = |name: &str| pack.action_def(pack.action(name).unwrap()).unwrap().total() as u64;
    (
        total("earth_dodge") + 10,
        20 + total("earth_strike_heavy") + 8,
    )
}

fn run(case: Case, ticks: u64) -> Tally {
    let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
    let wl = Workload {
        name: "m61b",
        encounter: "bench_500",
        moving: true,
        magic: false,
        player: "bench_mage",
        seed_fields: case == Case::AirHeavyCrowdedFields,
        top_up_meter: false,
        moves: workload::Moves::None,
    };
    let (mut w, p): (World, EntityId) = workload::setup(pack.clone(), wl, SEED).unwrap();
    let (element, slot, expect) = match case {
        Case::FireBreath => ("fire", "strike", "fire_strike_heavy"),
        Case::WaterBarrage => ("water", "strike", "water_strike_heavy"),
        Case::AirHeavyCrowdedFields => ("air", "strike", "air_strike_heavy"),
        Case::AirDodgeRide => ("air", "dodge", "air_dodge"),
        Case::EarthDodgeWalls => ("earth", "dodge", "earth_dodge"),
        Case::EarthMonument => ("earth", "strike", "earth_strike_heavy"),
    };
    let monument_wall = pack.phenomenon("monument_wall").unwrap();
    let monument = pack.phenomenon("monument").unwrap();
    w.set_loadout(p, &[pack.element(element).unwrap()]);
    let slot = pack.slot(slot).unwrap();
    let wall = pack.phenomenon("stone_bastion").unwrap();
    let breath = pack.phenomenon("heaven_breath").unwrap();
    let projectiles: Vec<_> = (0..pack.phenomena().len())
        .filter(|&i| pack.phenomena()[i].projectile.is_some())
        .map(|i| game_core::phenomena::PhenomenonId(i as u16))
        .collect();
    let (leap_cycle, heavy_cycle) = cycles(&pack);
    let leap_total = leap_cycle - 10;
    let mut t = Tally::default();
    let mut events = Vec::new();
    for tick in 0..ticks {
        workload::maintain(&mut w, wl);
        let send = |w: &mut World, kind| {
            w.submit(Command {
                tick,
                actor: p,
                kind,
            })
        };
        let turn = Vec2::from_angle(tick as f32 * 0.03);
        match case {
            Case::EarthDodgeWalls => {
                // A wall across the path every 40 ticks, then a leap at it every leap_cycle.
                let ahead = Vec2::from_angle(tick as f32 * 0.01);
                if tick % 40 == 0 {
                    let at = w.entity(p).unwrap().pos + ahead * 80.0;
                    let angle = ahead.y.atan2(ahead.x) + std::f32::consts::FRAC_PI_2;
                    w.spawn_field_oriented(wall, at, angle, Origin::ENVIRONMENT);
                }
                if tick % leap_cycle == 0 {
                    send(
                        &mut w,
                        CommandKind::SlotPress {
                            slot,
                            aim_x: ahead.x,
                            aim_y: ahead.y,
                        },
                    );
                    send(&mut w, CommandKind::SlotRelease { slot });
                }
            }
            Case::EarthMonument => {
                // A heavy every heavy_cycle ticks (held 20 for the upgrade), aimed like a player at
                // the nearest enemy (M6.4a: the 32-tick windup leaves few casts in a short debug run,
                // so a turning aim could miss the arriving horde with all of them).
                if tick % heavy_cycle == 0 {
                    let me = w.entity(p).unwrap().pos;
                    let near = w
                        .entities()
                        .iter()
                        .filter(|(id, _)| *id != p)
                        .map(|(_, e)| e.pos - me)
                        .min_by(|a, b| a.length().total_cmp(&b.length()));
                    let dir = near
                        .filter(|d| d.length() > 1.0)
                        .map_or(turn, |d| d * (1.0 / d.length()));
                    let aim = CommandKind::SlotPress {
                        slot,
                        aim_x: dir.x,
                        aim_y: dir.y,
                    };
                    send(&mut w, aim);
                }
                if tick % heavy_cycle == 20 {
                    send(&mut w, CommandKind::SlotRelease { slot });
                }
                // Like a player, step back toward the middle when the crowd shoves you to an edge
                // (M6.4a: the longer windup gives the horde time to pin a player who stands still).
                let to =
                    Vec2::new(w.config().width, w.config().height) * 0.5 - w.entity(p).unwrap().pos;
                let step = if to.length() > 300.0 {
                    to.normalize_or(Vec2::ZERO)
                } else {
                    Vec2::ZERO
                };
                send(
                    &mut w,
                    CommandKind::Move {
                        x: step.x,
                        y: step.y,
                    },
                );
            }
            _ => {
                // Hold from the first tick; steer by drag (heavies) or movement (ride).
                if tick == 0 {
                    send(
                        &mut w,
                        CommandKind::SlotPress {
                            slot,
                            aim_x: 1.0,
                            aim_y: 0.0,
                        },
                    );
                }
                if case == Case::AirDodgeRide {
                    send(
                        &mut w,
                        CommandKind::Move {
                            x: turn.x,
                            y: turn.y,
                        },
                    );
                } else if tick % 4 == 0 {
                    send(
                        &mut w,
                        CommandKind::SlotAim {
                            slot,
                            aim_x: turn.x,
                            aim_y: turn.y,
                        },
                    );
                }
            }
        }
        let start = Instant::now();
        w.step();
        t.tick_us.push(start.elapsed().as_secs_f32() * 1e6);
        w.drain_events(&mut events);
        for e in &events {
            match *e {
                Event::ActionStarted { actor, action, .. } if actor == p => {
                    t.starts += u32::from(pack.action_def(action).unwrap().name == expect);
                }
                Event::Damaged { credited, .. } if credited == p => t.hits_dealt += 1,
                Event::FieldSpawned { def, .. } if def == monument_wall => t.settled += 1,
                Event::FieldSpawned { def, .. } if def == monument => t.launched += 1,
                _ => {}
            }
        }
        let cur = w
            .entity(p)
            .and_then(|e| e.actions.as_ref())
            .and_then(|a| a.current.as_ref())
            .map(|c| pack.action_def(c.action).unwrap().name.as_str());
        t.in_action += u64::from(cur == Some(expect));
        // Sampled just after each leap has landed.
        if case == Case::EarthDodgeWalls
            && tick % leap_cycle == leap_total + 1
            && inside_a_wall(&w, p, wall)
        {
            t.stuck += 1;
        }
        t.wind += u64::from(w.fields().iter().any(|(_, f)| f.def == breath));
        t.peak_fields = t.peak_fields.max(w.fields().len());
        let live = w
            .fields()
            .iter()
            .filter(|(_, f)| projectiles.contains(&f.def))
            .count();
        t.peak_projectiles = t.peak_projectiles.max(live);
        if case == Case::EarthMonument {
            let walls: Vec<_> = w
                .fields()
                .iter()
                .filter(|(_, f)| f.def == monument_wall)
                .collect();
            t.peak_walls = t.peak_walls.max(walls.len());
            // Every tick, outside the timed step.
            for (_, e) in w.entities().iter() {
                t.inside += walls
                    .iter()
                    .filter(|(_, f)| {
                        let axis = Vec2::from_angle(f.angle);
                        let along = (e.pos - f.pos).dot(axis).clamp(-90.0, 90.0);
                        (e.pos - (f.pos + axis * along)).length() < 35.0 + e.radius() - 0.5
                    })
                    .count() as u32;
            }
        }
        t.peak_enemies = t.peak_enemies.max(w.entities().len().saturating_sub(1));
    }
    t.capacity_refused = w.refused_fields();
    t.hash = w.state_hash();
    t
}

/// Stone Bastion: half-length 130, half-width 40 (capsule); player radius 14.
fn inside_a_wall(w: &World, p: EntityId, wall: game_core::phenomena::PhenomenonId) -> bool {
    let pos = w.entity(p).unwrap().pos;
    w.fields()
        .iter()
        .filter(|(_, f)| f.def == wall)
        .any(|(_, f)| {
            let axis = Vec2::from_angle(f.angle);
            let along = (pos - f.pos).dot(axis).clamp(-130.0, 130.0);
            (pos - (f.pos + axis * along)).length() < 40.0 + 14.0 - 0.5
        })
}

#[test]
fn heavies_and_dodges_under_a_500_horde_replay() {
    // Short in debug (check.sh); 3600 ticks (one minute) with --release.
    let ticks = if cfg!(debug_assertions) { 300 } else { 3600 };
    let (leap_cycle, heavy_cycle) = cycles(&Pack::from_json(SHIPPED).unwrap());
    for case in [
        Case::FireBreath,
        Case::WaterBarrage,
        Case::AirHeavyCrowdedFields,
        Case::AirDodgeRide,
        Case::EarthDodgeWalls,
        Case::EarthMonument,
    ] {
        let mut t = run(case, ticks);
        let again = run(case, ticks);
        t.tick_us.sort_by(f32::total_cmp);
        let q = |p: f32| t.tick_us[((t.tick_us.len() - 1) as f32 * p) as usize];
        println!(
            "m61b_stress {case:?} ticks={ticks} in_action={} starts={} hits={} wind={} launched={} rejected_no_room={} capacity_refused={} settled={} peak_walls={} inside={} peak_fields={} peak_projectiles={} peak_enemies={} stuck={} tick_us p50={:.0} p99={:.0} max={:.0} hash={:016x} replay={}",
            t.in_action,
            t.starts,
            t.hits_dealt,
            t.wind,
            t.launched,
            // EH01: a cast that launched nothing, less any the store refused.
            if case == Case::EarthMonument {
                (u64::from(t.starts.saturating_sub(t.launched))).saturating_sub(t.capacity_refused)
            } else {
                0
            },
            t.capacity_refused,
            t.settled,
            t.peak_walls,
            t.inside,
            t.peak_fields,
            t.peak_projectiles,
            t.peak_enemies,
            t.stuck,
            q(0.5),
            q(0.99),
            q(1.0),
            t.hash,
            t.hash == again.hash
        );
        assert_eq!(t.hash, again.hash, "{case:?}: replay");
        match case {
            Case::EarthDodgeWalls => {
                assert!(
                    t.starts as u64 >= ticks / leap_cycle - 1,
                    "{case:?}: leaps {}",
                    t.starts
                );
                assert_eq!(t.stuck, 0, "{case:?}: a leap ended inside a wall");
            }
            Case::EarthMonument => {
                assert!(
                    t.starts as u64 >= ticks / heavy_cycle - 1,
                    "{case:?}: casts {}",
                    t.starts
                );
                // A cast with no room in front places nothing; every stone launched settles.
                assert!(
                    t.launched * 2 >= t.starts,
                    "{case:?}: launched {}",
                    t.launched
                );
                assert!(
                    t.settled + 1 >= t.launched,
                    "{case:?}: settled {}",
                    t.settled
                );
                assert_eq!(t.peak_walls, 1, "{case:?}: one wall per caster");
                assert_eq!(t.inside, 0, "{case:?}: a body inside a monument wall");
            }
            _ => {
                // Held from tick 0: only the hold-upgrade lead-in (strike_1 + windup)
                // is outside the channel.
                assert_eq!(t.starts, 1, "{case:?}: one held action for the whole run");
                assert!(
                    t.in_action >= ticks - 30,
                    "{case:?}: held {} ticks",
                    t.in_action
                );
            }
        }
        match case {
            // The wind blows the crowd out of its 280 px damage arc: check the wind.
            Case::AirHeavyCrowdedFields => {
                assert!(t.wind >= ticks - 40, "{case:?}: wind live {} ticks", t.wind)
            }
            Case::AirDodgeRide => {}
            _ => assert!(t.hits_dealt > 0, "{case:?}: the ability hit the horde"),
        }
        if case == Case::WaterBarrage {
            assert!(t.peak_projectiles >= 5, "{case:?}: barrage live");
        }
        if case == Case::AirHeavyCrowdedFields {
            assert!(t.peak_fields >= 150, "{case:?}: field storage populated");
        }
    }
}
