//! Horde benchmark workloads, spec v2 (docs/bench/horde-workload.md). Shared by the
//! headless Rust runner (`examples/horde_bench.rs`) and the Godot `--bench horde` scene,
//! so both replay the same deterministic player inputs against the same encounters.

use crate::command::{Command, CommandKind};
use crate::entity::EntityId;
use crate::pack::Pack;
use crate::world::World;
use std::sync::Arc;

/// v2: adds `dense_designed` (the tuned designed Dense fixture); v1 workloads unchanged.
/// v1 (PR #7 review): same workloads and windows; AI behaviour corrected (reservations,
/// clear-path attacks, encounter teardown) and device metrics corrected (per-tick samples,
/// whole-window frame stats). v0 results are historical.
pub const WORKLOAD_SPEC_VERSION: u32 = 2;

#[derive(Clone, Copy, Debug)]
pub struct Workload {
    pub name: &'static str,
    pub encounter: &'static str,
    /// Player roams in a slow circle (false: stands still, concentrated crowd).
    pub moving: bool,
}

pub const WORKLOADS: [Workload; 5] = [
    Workload {
        name: "horde300",
        encounter: "bench_300",
        moving: true,
    },
    Workload {
        name: "horde500",
        encounter: "bench_500",
        moving: true,
    },
    Workload {
        name: "concentrated300",
        encounter: "bench_concentrated",
        moving: false,
    },
    Workload {
        name: "dense",
        encounter: "bench_dense",
        moving: true,
    },
    // The designed Dense fixture as currently tuned (changes with pilot balancing; record
    // the pack commit with each capture).
    Workload {
        name: "dense_designed",
        encounter: "dense",
        moving: true,
    },
];

pub fn workload(name: &str) -> Option<Workload> {
    WORKLOADS.iter().copied().find(|w| w.name == name)
}

/// World built from the encounter's map with `bench_player` at the map's start and the
/// encounter running under the `default` pressure profile.
pub fn setup(pack: Arc<Pack>, w: Workload, seed: u32) -> Option<(World, EntityId)> {
    let enc = pack.encounter(w.encounter)?;
    let map = &pack.maps()[pack.encounters()[enc].map];
    let (map_name, start) = (map.name.clone(), map.player_start);
    let player = pack.archetype("bench_player")?;
    let pressure = pack.pressure("default");
    let mut world = World::from_map(pack, &map_name, seed)?;
    let p = world.spawn_actor(player, start);
    world.start_encounter(enc, pressure).then_some((world, p))
}

/// Benchmark-only cycling (spec v0): once every wave has run and at most `STRAGGLERS`
/// spawned actors remain, remove them and restart the encounter, so finite designed
/// encounters (dense) keep producing spawns and defeat bursts for the whole window.
/// Returns true on restart.
pub fn maintain(world: &mut World) -> bool {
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
    let (x, y) = if w.moving {
        let a = tick as f32 * 0.01;
        (a.cos() * 0.8, a.sin() * 0.8)
    } else {
        (0.0, 0.0)
    };
    push(CommandKind::Move { x, y });
    for (slot, every, phase) in [
        ("strike", 12, 0),
        ("manipulate", 45, 5),
        ("control", 75, 20),
        ("ultimate", 60, 30),
        ("dodge", 180, 90),
    ] {
        if tick % every == phase {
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
                let mut cmds = Vec::new();
                for t in 0..240 {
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
}
