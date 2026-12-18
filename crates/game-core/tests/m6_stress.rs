//! M6 headless stress: the shipped fixtures with special enemies, driven so that swaps,
//! orb claims, held heavies and repeat holds all actually happen, in both hold modes, and
//! replayed. Not a device or sustained-performance gate. For timings:
//! `cargo test --release -p game-core --test m6_stress -- --nocapture`
//!
//! Not part of the benchmark workload list, so existing workloads and baselines are
//! unchanged.

use game_core::offer::OfferEnd;
use game_core::workload::{self, Workload};
use game_core::{Command, CommandKind, EntityId, Event, Pack, Vec2, World};
use std::collections::BTreeSet;
use std::sync::Arc;
use std::time::Instant;

const SHIPPED: &str = include_str!("../../../packs/gameplay/elemental/pack.json");
const TICKS: u64 = 7200; // M6.5: enemies have 4x the health, so a carrier takes longer to drop its orb
const SEED: u32 = 42;
/// (press period, ticks held) per hold mode: Heavy needs >= 12 held ticks.
const HOLDS: [(u64, u64); 2] = [(60, 40), (120, 100)];

#[derive(Default)]
struct Tally {
    presses: u32,
    strikes: u32,
    heavies: u32,
    dropped: u32,
    taken: u32,
    swaps: u64,
    elements: BTreeSet<u16>,
    hash: u64,
    tick_us: Vec<f32>,
}

/// Walk to the nearest orb, else the nearest special enemy, else the nearest enemy.
fn steer(w: &World, p: EntityId) -> Vec2 {
    let me = w.entity(p).expect("bench player survives");
    let nearest = |points: Vec<Vec2>| {
        points
            .into_iter()
            .map(|at| at - me.pos)
            .min_by(|a, b| a.length_squared().total_cmp(&b.length_squared()))
    };
    let enemies = |special: bool| {
        w.entities()
            .iter()
            .filter(|(_, e)| e.team != me.team)
            .filter(|(_, e)| {
                !special
                    || w.pack()
                        .archetype_def(e.archetype)
                        .is_some_and(|a| a.offers_element.is_some())
            })
            .map(|(_, e)| e.pos)
            .collect::<Vec<_>>()
    };
    let to = nearest(w.offers().iter().map(|o| o.pos).collect())
        .or_else(|| nearest(enemies(true)))
        .or_else(|| nearest(enemies(false)));
    to.map_or(Vec2::ZERO, |d| d.normalize_or(Vec2::ZERO))
}

fn run(pack: &Arc<Pack>, encounter: &'static str, mode: u8) -> Tally {
    let wl = Workload {
        name: "m6",
        encounter,
        moving: true,
        magic: false,
        player: "bench_mage",
        seed_fields: false,
        top_up_meter: false,
        moves: workload::Moves::None,
    };
    let (w, p) = workload::setup(pack.clone(), wl, SEED).expect("shipped fixture");
    let mut w = w.with_strike_hold(mode);
    let strike = pack.slot("strike").unwrap();
    let (period, held) = HOLDS[mode as usize];
    let mut t = Tally::default();
    let mut events = Vec::new();
    let mut claims = 0u8;
    for tick in 0..TICKS {
        workload::maintain(&mut w, wl);
        let send = |w: &mut World, kind| {
            w.submit(Command {
                tick,
                actor: p,
                kind,
            })
        };
        let dir = steer(&w, p);
        send(&mut w, CommandKind::Move { x: dir.x, y: dir.y });
        if tick % period == 0 {
            t.presses += 1;
            send(
                &mut w,
                CommandKind::SlotPress {
                    slot: strike,
                    aim_x: 0.0,
                    aim_y: 0.0,
                },
            );
        }
        if tick % period == held {
            send(&mut w, CommandKind::SlotRelease { slot: strike });
        }
        if tick % 90 == 45 {
            send(&mut w, CommandKind::CycleElement);
        }
        if let Some(o) = w.eligible_offer(p) {
            let replace = claims % 2;
            send(
                &mut w,
                CommandKind::AcceptOffer {
                    serial: o.serial,
                    replace,
                },
            );
        }
        let start = Instant::now();
        w.step();
        t.tick_us.push(start.elapsed().as_secs_f32() * 1e6);
        w.drain_events(&mut events);
        for e in &events {
            match *e {
                Event::ActionStarted {
                    actor,
                    action,
                    element,
                    ..
                } if actor == p => {
                    let name = &pack.action_def(action).unwrap().name;
                    t.strikes += u32::from(name.contains("strike"));
                    t.heavies += u32::from(name.ends_with("_strike_heavy"));
                    t.elements.extend(element.map(|e| e.0));
                }
                Event::OfferDropped { .. } => t.dropped += 1,
                Event::OfferEnded {
                    element,
                    reason: OfferEnd::Taken,
                    actor,
                    replaced,
                    ..
                } if actor == p => {
                    t.taken += 1;
                    claims += 1;
                    // The transition is in authoritative state, not only announced.
                    let loadout = w.entity(p).unwrap().loadout.as_ref().unwrap();
                    assert!(loadout.elements().contains(&element));
                    assert!(!loadout.elements().contains(&replaced.unwrap()));
                }
                _ => {}
            }
        }
    }
    t.swaps = w.diagnostics.swaps;
    t.hash = w.state_hash();
    t
}

#[test]
fn m6_mechanics_run_in_the_shipped_fixtures_and_replay() {
    let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
    for encounter in ["small_swarm", "swarm_rusher", "lanes"] {
        for mode in [0u8, 1] {
            let mut t = run(&pack, encounter, mode);
            let again = run(&pack, encounter, mode);
            let at = format!("{encounter} mode {mode}");
            assert_eq!(t.hash, again.hash, "{at}: replay");
            assert!(
                t.taken >= 1 && t.dropped >= t.taken,
                "{at}: orbs {}",
                t.taken
            );
            assert!(t.swaps >= 10, "{at}: swaps {}", t.swaps);
            assert!(t.elements.len() >= 3, "{at}: elements {:?}", t.elements);
            if mode == 0 {
                assert!(t.heavies >= 10, "{at}: heavies {}", t.heavies);
            } else {
                assert_eq!(t.heavies, 0, "{at}");
                assert!(
                    t.strikes > 2 * t.presses,
                    "{at}: {} strikes from {} holds",
                    t.strikes,
                    t.presses
                );
            }
            t.tick_us.sort_by(f32::total_cmp);
            let q = |p: f32| t.tick_us[((t.tick_us.len() - 1) as f32 * p) as usize];
            println!(
                "{at}: holds={} strikes={} heavies={} dropped={} taken={} swaps={} tick_us p50={:.0} p99={:.0} max={:.0} hash={:016x}",
                t.presses, t.strikes, t.heavies, t.dropped, t.taken, t.swaps,
                q(0.5), q(0.99), q(1.0), t.hash
            );
        }
    }
}
