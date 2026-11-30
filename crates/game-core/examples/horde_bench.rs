//! Headless horde benchmark (workload spec v7, docs/bench/horde-workload.md).
//! Simulation only: no rendering, bridge or presentation. Mac numbers are relative
//! indicators, never device results (ADR 0003).
//!
//! Usage: cargo run --release -p game-core --example horde_bench
//!        [-- <workload|all> [seconds] [warmup ticks]]
//! `20 180` reproduces the device window (3 s warm-up, 20 s).

use game_core::workload::{self, WORKLOADS};
use game_core::{Event, Pack};
use std::sync::Arc;
use std::time::Instant;

const PACK: &str = include_str!("../../../packs/gameplay/elemental/pack.json");
const WARMUP_TICKS: u64 = 600;
const SEED: u32 = 42;

fn pct(v: &mut [f32], q: f32) -> f32 {
    v.sort_by(f32::total_cmp);
    v[((v.len() - 1) as f32 * q) as usize]
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let secs: u64 = args.get(1).and_then(|s| s.parse().ok()).unwrap_or(60);
    let warmup: u64 = args
        .get(2)
        .and_then(|s| s.parse().ok())
        .unwrap_or(WARMUP_TICKS);
    let pack = Arc::new(Pack::from_json(PACK).expect("shipped pack"));
    println!(
        "horde_bench spec=v{} seed={SEED} warmup={warmup} ticks window={secs}s (sim only)",
        workload::WORKLOAD_SPEC_VERSION
    );
    for wl in WORKLOADS
        .iter()
        .filter(|w| args.first().is_none_or(|a| a == "all" || a == w.name))
    {
        let (mut w, p) = workload::setup(pack.clone(), *wl, SEED).expect("workload");
        let (mut cmds, mut ev) = (Vec::new(), Vec::new());
        let (mut tick_us, mut live, mut evs, mut fields) =
            (Vec::new(), Vec::new(), Vec::new(), Vec::new());
        let (mut deaths, mut max_near, mut max_enclosure) = (0u64, 0u32, 0u32);
        let mut ults = 0u32; // element Ultimates started in the window
                             // Whole run: Ultimate sources created, and peaks.
        let (mut sources, mut peak_sources, mut peak_fields) = (0u32, 0usize, 0usize);
        let window = secs * 60;
        let mut rebuilds_at_warmup = (0, 0.0);
        for t in 0..warmup + window {
            workload::maintain(&mut w, *wl);
            workload::player_commands(&pack, *wl, t, p, &mut cmds);
            for c in &cmds {
                w.submit(*c);
            }
            let start = Instant::now();
            w.step();
            let us = start.elapsed().as_secs_f32() * 1e6;
            w.drain_events(&mut ev);
            if t == warmup {
                rebuilds_at_warmup = (
                    w.diagnostics.nav_rebuilds,
                    w.diagnostics.nav_rebuild_us_total,
                );
            }
            sources += ev
                .iter()
                .filter(|e| {
                    matches!(e, Event::FieldSpawned { def, .. }
                        if pack.phenomenon_def(*def).is_some_and(|d| d.source))
                })
                .count() as u32;
            peak_fields = peak_fields.max(w.fields().len());
            peak_sources = peak_sources.max(
                w.fields()
                    .iter()
                    .filter(|(_, f)| pack.phenomenon_def(f.def).is_some_and(|d| d.source))
                    .count(),
            );
            if t >= warmup {
                tick_us.push(us);
                live.push(w.encounter_status().unwrap().live as f32);
                fields.push(w.fields().len() as f32);
                evs.push(ev.len() as f32);
                deaths += ev
                    .iter()
                    .filter(|e| matches!(e, Event::Died { .. }))
                    .count() as u64;
                ults += ev
                    .iter()
                    .filter(|e| {
                        matches!(e, Event::ActionStarted { actor, action, .. }
                            if *actor == p && pack.action_def(*action).is_some_and(|d| d.name.starts_with("ult_")))
                    })
                    .count() as u32;
                let (near, enc) = workload::pressure_metrics(&w, p, 60.0);
                max_near = max_near.max(near);
                max_enclosure = max_enclosure.max(enc);
            }
        }
        let d = w.diagnostics;
        let n_rb = d.nav_rebuilds - rebuilds_at_warmup.0;
        let avg_rb = (d.nav_rebuild_us_total - rebuilds_at_warmup.1) / n_rb.max(1) as f64;
        let avg = |v: &[f32]| v.iter().sum::<f32>() / v.len() as f32;
        println!(
            "{:<16} live avg={:.0} min={:.0} fields avg={:.0} reactions={} ults={ults} | run: sources={sources} peak_sources={peak_sources} peak_fields={peak_fields} refused={} blocked={} | tick_us p50={:.0} p99={:.0} max={:.0} | nav rebuilds={} ({:.1}/s) avg={:.0}us max={:.0}us | events/tick avg={:.1} max={:.0} | deaths={} | near60 max={} enclosure max={}/8 | hash={:016x}",
            wl.name,
            avg(&live),
            pct(&mut live.clone(), 0.0),
            avg(&fields),
            w.reaction_counters().0,
            w.refused_fields(),
            w.reaction_capacity_blocked(),
            pct(&mut tick_us, 0.5),
            pct(&mut tick_us, 0.99),
            pct(&mut tick_us, 1.0),
            n_rb,
            n_rb as f32 / secs as f32,
            avg_rb,
            d.nav_rebuild_us_max,
            avg(&evs),
            pct(&mut evs, 1.0),
            deaths,
            max_near,
            max_enclosure,
            w.state_hash()
        );
    }
}
