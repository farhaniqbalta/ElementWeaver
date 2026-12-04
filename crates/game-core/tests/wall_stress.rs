//! PR #17 review: Stone Bastion under horde pressure. The `horde500` fixture with walls
//! raised around the player on a schedule (environment-owned, so no cooldown limits them):
//! walls repeatedly rise on the crowd, overlap and expire, each change rebuilding the
//! navigation fields. Not part of the benchmark workload list, so existing workloads and
//! baselines are unchanged; not a device gate. For timings:
//! `cargo test --release -p game-core --test wall_stress -- --nocapture`

use game_core::field::Origin;
use game_core::workload;
use game_core::{Command, Pack, Vec2, World};
use std::sync::Arc;
use std::time::Instant;

const SHIPPED: &str = include_str!("../../../packs/gameplay/elemental/pack.json");
const SEED: u32 = 42;
/// A new wall every 20 ticks with a 150-tick lifetime: up to 8 standing at once.
const EVERY: u64 = 20;

struct Tally {
    hash: u64,
    walls: u32,
    peak_solids: usize,
    peak_enemies: usize,
    nav_rebuilds: u64,
    nav_us_max: f32,
    nav_us_total: f64,
    tick_us: Vec<f32>,
}

fn run(ticks: u64) -> Tally {
    let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
    let wl = workload::workload("horde500").unwrap();
    let (mut w, p): (World, _) = workload::setup(pack.clone(), wl, SEED).unwrap();
    let wall = pack.phenomenon("stone_bastion").unwrap();
    let mut cmds: Vec<Command> = Vec::new();
    let mut t = Tally {
        hash: 0,
        walls: 0,
        peak_solids: 0,
        peak_enemies: 0,
        nav_rebuilds: 0,
        nav_us_max: 0.0,
        nav_us_total: 0.0,
        tick_us: Vec::new(),
    };
    for tick in 0..ticks {
        workload::maintain(&mut w, wl);
        workload::player_commands(&pack, wl, tick, p, &mut cmds);
        for c in cmds.drain(..) {
            w.submit(c);
        }
        if tick % EVERY == 0 {
            // Around the player at a turning bearing, so walls cross and overlap.
            let k = (tick / EVERY) as f32;
            let at = w.entity(p).unwrap().pos + Vec2::from_angle(k * 2.4) * 160.0;
            if w.spawn_field_oriented(wall, at, k * 0.9, Origin::ENVIRONMENT)
                .is_some()
            {
                t.walls += 1;
            }
        }
        let start = Instant::now();
        w.step();
        t.tick_us.push(start.elapsed().as_secs_f32() * 1e6);
        let solids = w.fields().iter().filter(|(_, f)| f.def == wall).count();
        t.peak_solids = t.peak_solids.max(solids);
        t.peak_enemies = t.peak_enemies.max(w.entities().len().saturating_sub(1));
    }
    t.hash = w.state_hash();
    t.nav_rebuilds = w.diagnostics.nav_rebuilds;
    t.nav_us_max = w.diagnostics.nav_rebuild_us_max;
    t.nav_us_total = w.diagnostics.nav_rebuild_us_total;
    t
}

#[test]
fn stone_bastion_churn_under_a_500_horde_replays() {
    // Short in debug (check.sh); 3600 ticks (one minute) with --release.
    let ticks = if cfg!(debug_assertions) { 300 } else { 3600 };
    let mut t = run(ticks);
    let again = run(ticks);
    t.tick_us.sort_by(f32::total_cmp);
    let q = |p: f32| t.tick_us[((t.tick_us.len() - 1) as f32 * p) as usize];
    println!(
        "wall_stress ticks={ticks} walls={} peak_solids={} peak_enemies={} tick_us p50={:.0} p99={:.0} max={:.0} nav_rebuilds={} nav_us max={:.0} mean={:.0} hash={:016x} replay={}",
        t.walls,
        t.peak_solids,
        t.peak_enemies,
        q(0.5),
        q(0.99),
        q(1.0),
        t.nav_rebuilds,
        t.nav_us_max,
        t.nav_us_total / t.nav_rebuilds.max(1) as f64,
        t.hash,
        t.hash == again.hash
    );
    assert_eq!(t.hash, again.hash, "replay");
    assert!(
        t.walls as u64 >= ticks / EVERY - 1,
        "walls raised: {}",
        t.walls
    );
    assert!(
        t.peak_solids >= 7,
        "walls overlapped in time: {}",
        t.peak_solids
    );
    assert!(t.peak_enemies >= 400, "horde pressure: {}", t.peak_enemies);
}
