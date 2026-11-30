//! Headless magic stress cases (M5 hardening review), outside the workload spec: they
//! probe resolver and field-store worst cases rather than representative play. Mac
//! numbers are relative indicators only, never device results (ADR 0003).
//!
//! Usage: cargo run --release -p game-core --example magic_stress [-- <case|all> [seconds]]
//! Cases: dense_overlap, saturation, full_store, carry_churn, ult_full_store.

use game_core::field::Origin;
use game_core::world::Hit;
use game_core::{Command, CommandKind, EntityId, Pack, Vec2, World};
use std::sync::Arc;
use std::time::Instant;

const PACK: &str = include_str!("../../../packs/gameplay/elemental/pack.json");

struct Lcg(u64);
impl Lcg {
    fn next(&mut self) -> f32 {
        self.0 = self
            .0
            .wrapping_mul(6364136223846793005)
            .wrapping_add(1442695040888963407);
        ((self.0 >> 40) as f32) / (1u64 << 24) as f32
    }
}

fn pct(v: &mut [f32], q: f32) -> f32 {
    v.sort_by(f32::total_cmp);
    v[((v.len() - 1) as f32 * q) as usize]
}

fn put(w: &mut World, name: &str, pos: Vec2, o: Origin) {
    let def = w.pack().phenomenon(name).unwrap();
    w.spawn_field(def, pos, o);
}

fn press(w: &mut World, p: EntityId, slot: &str, aim: Vec2) {
    let slot = w.pack().slot(slot).unwrap();
    let tick = w.tick();
    w.submit(Command {
        tick,
        actor: p,
        kind: CommandKind::SlotPress {
            slot,
            aim_x: aim.x,
            aim_y: aim.y,
        },
    });
    w.submit(Command {
        tick,
        actor: p,
        kind: CommandKind::SlotRelease { slot },
    });
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let secs: u64 = args.get(1).and_then(|s| s.parse().ok()).unwrap_or(20);
    let pack = Arc::new(Pack::from_json(PACK).expect("shipped pack"));
    // Ordinary spawns stop at the effective cap (reserved slots are for sources).
    let cap = (pack.rules().max_phenomena - pack.rules().reserved_phenomena) as usize;
    println!("magic_stress window={secs}s max_phenomena={cap} (sim only, relative)");
    for case in [
        "dense_overlap",
        "saturation",
        "full_store",
        "carry_churn",
        "ult_full_store",
    ] {
        if args.first().is_some_and(|a| a != "all" && a != case) {
            continue;
        }
        let mut w = World::from_map(pack.clone(), "graybox", 42).unwrap();
        let start = w.map().unwrap().player_start;
        let p = w.spawn_actor(pack.archetype("player").unwrap(), start);
        if case == "carry_churn" {
            w.set_loadout(p, &[pack.element("air").unwrap()]);
        }
        if case == "ult_full_store" {
            let els = ["water", "fire"].map(|e| pack.element(e).unwrap());
            w.set_loadout(p, &els);
        }
        let o = Origin {
            owner: p,
            owner_team: w.entity(p).map(|e| e.team),
            credited: p,
            lineage: 0,
        };
        let enemy = Origin {
            owner: EntityId::NONE,
            owner_team: Some(game_core::TeamId(1)),
            credited: EntityId::NONE,
            lineage: 0,
        };
        let mut rng = Lcg(7);
        let centre = start + Vec2::new(0.0, -250.0);
        let far = start + Vec2::new(-500.0, -500.0);
        let mut tick_us = Vec::new();
        let mut fields = 0usize;
        let mut casts = 0usize; // Ultimate sources created
        let (mut starts, mut peak_sources, mut peak_fields) = (0usize, 0usize, 0usize);
        let ticks = secs * 60;
        for t in 0..ticks {
            match case {
                // Keep the store near its cap with heat/wake packed into a 300 px square:
                // nearly every pair overlaps, so discovery and admission run at their bound.
                "dense_overlap" | "saturation" => {
                    while w.fields().iter().count() < cap - 4 {
                        let pos = centre
                            + Vec2::new(rng.next() * 300.0 - 150.0, rng.next() * 300.0 - 150.0);
                        let kind = if rng.next() < 0.5 {
                            "heat_patch"
                        } else {
                            "wake"
                        };
                        put(&mut w, kind, pos, o);
                    }
                    // Saturation: fault lines (signatures, priority 10) keep arriving among
                    // hundreds of lower-priority Steam candidates.
                    if case == "saturation" && t % 10 == 0 {
                        let pos = centre
                            + Vec2::new(rng.next() * 300.0 - 150.0, rng.next() * 300.0 - 150.0);
                        put(&mut w, "fault_line", pos, o);
                    }
                }
                // The store is full of inert fillers; heat patches at the pool keep asking for
                // Steam that has no room (capacity-blocked deferral churn).
                "full_store" => {
                    if t == 0 {
                        put(&mut w, "pool", centre, Origin::ENVIRONMENT);
                        for k in 0..12 {
                            let a = k as f32 * 0.52;
                            put(
                                &mut w,
                                "heat_patch",
                                centre + Vec2::new(a.cos() * 110.0, a.sin() * 110.0),
                                o,
                            );
                        }
                    }
                    while w.fields().iter().count() < cap {
                        put(&mut w, "crosswind", far, Origin::ENVIRONMENT);
                    }
                }
                // Enemy bolts keep appearing in front of an Air player who carries (turns)
                // them every 15 ticks.
                "carry_churn" => {
                    while w.fields().iter().count() < 120 {
                        let pos =
                            start + Vec2::new(60.0 + rng.next() * 220.0, rng.next() * 160.0 - 80.0);
                        put(&mut w, "spit_bolt", pos, enemy);
                    }
                    if t % 15 == 0 {
                        press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0));
                    }
                }
                // The store is kept full of inert fields while Ultimates are cast into a
                // dummy crowd every 2 s, alternating elements: sources take the reserved
                // slots, their children are skipped.
                "ult_full_store" => {
                    while w.fields().iter().count() < cap {
                        put(&mut w, "crosswind", far, Origin::ENVIRONMENT);
                    }
                    if t % 120 == 0 {
                        let dummy = pack.archetype("dummy").unwrap();
                        let d = w.spawn_actor(dummy, centre);
                        let team = w.entity(p).map(|e| e.team);
                        w.deal_damage(Hit {
                            target: d,
                            amount: 100,
                            owner: p,
                            owner_team: team,
                            credited: p,
                            meter: true,
                        });
                        w.submit(Command {
                            tick: w.tick(),
                            actor: p,
                            kind: CommandKind::SelectElement {
                                index: ((t / 120) % 2) as u8,
                            },
                        });
                        press(&mut w, p, "ultimate", Vec2::new(0.0, -0.7));
                    }
                }
                _ => unreachable!(),
            }
            let t0 = Instant::now();
            w.step();
            tick_us.push(t0.elapsed().as_secs_f32() * 1e6);
            fields += w.fields().iter().count();
            let mut ev = Vec::new();
            w.drain_events(&mut ev);
            starts += ev
                .iter()
                .filter(|e| {
                    matches!(e, game_core::world::Event::ActionStarted { action, .. }
                        if pack.action_def(*action).is_some_and(|d| d.name.starts_with("ult_")))
                })
                .count();
            peak_fields = peak_fields.max(w.fields().len());
            peak_sources = peak_sources.max(
                w.fields()
                    .iter()
                    .filter(|(_, f)| pack.phenomenon_def(f.def).is_some_and(|d| d.source))
                    .count(),
            );
            casts += ev
                .iter()
                .filter(|e| {
                    matches!(e, game_core::world::Event::FieldSpawned { def, .. }
                        if pack.phenomenon_def(*def).is_some_and(|d| d.source))
                })
                .count();
        }
        let (ex, tr, dr, cl) = w.reaction_counters();
        let seams = pack
            .phenomenon("magma_seam")
            .map_or(0, |d| w.fields().iter().filter(|(_, f)| f.def == d).count());
        println!(
            "{case:14} fields avg={:.0} | tick_us p50={:.0} p99={:.0} max={:.0} | reactions={ex} truncated={tr} dropped={dr} cascade_limited={cl} capacity_blocked={} | live seams={seams} ults={starts} sources={casts} peak_sources={peak_sources} peak_fields={peak_fields} refused={} | hash={:x}",
            fields as f32 / ticks as f32,
            pct(&mut tick_us, 0.5),
            pct(&mut tick_us, 0.99),
            pct(&mut tick_us, 1.0),
            w.reaction_capacity_blocked(),
            w.refused_fields(),
            w.state_hash()
        );
    }
}
