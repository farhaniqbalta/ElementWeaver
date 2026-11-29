//! Uniform grid spatial index, rebuilt per tick with a counting sort (no per-cell Vecs).

use crate::vec2::Vec2;

pub struct Grid {
    cell: f32,
    cols: usize,
    rows: usize,
    /// cell_start[c]..cell_start[c+1] indexes into `items`.
    cell_start: Vec<u32>,
    items: Vec<u32>,
    scratch: Vec<(usize, u32)>,
}

impl Grid {
    pub fn new(width: f32, height: f32, cell: f32) -> Self {
        let cols = (width / cell).ceil().max(1.0) as usize;
        let rows = (height / cell).ceil().max(1.0) as usize;
        Self {
            cell,
            cols,
            rows,
            cell_start: vec![0; cols * rows + 1],
            items: Vec::new(),
            scratch: Vec::new(),
        }
    }

    fn cell_xy(&self, p: Vec2) -> (usize, usize) {
        let cx = ((p.x / self.cell).floor().max(0.0) as usize).min(self.cols - 1);
        let cy = ((p.y / self.cell).floor().max(0.0) as usize).min(self.rows - 1);
        (cx, cy)
    }

    /// Rebuild from (id, position) pairs. Ids are opaque u32s (entity slot indices).
    pub fn rebuild(&mut self, entries: impl Iterator<Item = (u32, Vec2)>) {
        self.scratch.clear();
        for (id, p) in entries {
            let (cx, cy) = self.cell_xy(p);
            self.scratch.push((cy * self.cols + cx, id));
        }
        self.cell_start.iter_mut().for_each(|c| *c = 0);
        for &(c, _) in &self.scratch {
            self.cell_start[c + 1] += 1;
        }
        for c in 1..self.cell_start.len() {
            self.cell_start[c] += self.cell_start[c - 1];
        }
        self.items.clear();
        self.items.resize(self.scratch.len(), 0);
        let mut cursor = self.cell_start.clone();
        for &(c, id) in &self.scratch {
            self.items[cursor[c] as usize] = id;
            cursor[c] += 1;
        }
    }

    /// Calls `f` for every id whose cell overlaps the square around `p` of half-size `r`.
    /// Callers do the exact distance test (they know entity radii).
    pub fn query(&self, p: Vec2, r: f32, mut f: impl FnMut(u32)) {
        let (x0, y0) = self.cell_xy(Vec2::new(p.x - r, p.y - r));
        let (x1, y1) = self.cell_xy(Vec2::new(p.x + r, p.y + r));
        for cy in y0..=y1 {
            for cx in x0..=x1 {
                let c = cy * self.cols + cx;
                for &id in &self.items[self.cell_start[c] as usize..self.cell_start[c + 1] as usize]
                {
                    f(id);
                }
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::rng::Rng;

    #[test]
    fn query_matches_brute_force() {
        let mut rng = Rng::new(9);
        let pts: Vec<Vec2> = (0..500)
            .map(|_| Vec2::new(rng.range(0.0, 1000.0), rng.range(0.0, 600.0)))
            .collect();
        let mut g = Grid::new(1000.0, 600.0, 64.0);
        g.rebuild(pts.iter().enumerate().map(|(i, p)| (i as u32, *p)));
        for _ in 0..100 {
            let q = Vec2::new(rng.range(-50.0, 1050.0), rng.range(-50.0, 650.0));
            let r = rng.range(1.0, 150.0);
            let mut got: Vec<u32> = Vec::new();
            g.query(q, r, |id| {
                if (pts[id as usize] - q).length() <= r {
                    got.push(id)
                }
            });
            got.sort();
            let want: Vec<u32> = (0..pts.len() as u32)
                .filter(|&i| (pts[i as usize] - q).length() <= r)
                .collect();
            assert_eq!(got, want);
        }
    }

    fn brute(pts: &[Vec2], q: Vec2, r: f32) -> Vec<u32> {
        (0..pts.len() as u32)
            .filter(|&i| (pts[i as usize] - q).length() <= r)
            .collect()
    }

    fn grid_hits(g: &Grid, pts: &[Vec2], q: Vec2, r: f32) -> Vec<u32> {
        let mut got = Vec::new();
        g.query(q, r, |id| {
            if (pts[id as usize] - q).length() <= r {
                got.push(id)
            }
        });
        got.sort();
        got
    }

    /// Horde-scale population, including points outside the arena (clamped into edge
    /// cells), radii from tiny to larger than the arena.
    #[test]
    fn stress_10k_points_matches_brute_force() {
        let mut rng = Rng::new(21);
        let pts: Vec<Vec2> = (0..10_000)
            .map(|_| Vec2::new(rng.range(-100.0, 1466.0), rng.range(-100.0, 1124.0)))
            .collect();
        let mut g = Grid::new(1366.0, 1024.0, 32.0);
        g.rebuild(pts.iter().enumerate().map(|(i, p)| (i as u32, *p)));
        for k in 0..300 {
            let q = Vec2::new(rng.range(-200.0, 1566.0), rng.range(-200.0, 1224.0));
            let r = if k % 50 == 0 {
                3000.0
            } else {
                rng.range(0.5, 120.0)
            };
            assert_eq!(grid_hits(&g, &pts, q, r), brute(&pts, q, r), "query {k}");
        }
    }

    /// Degenerate crowding: every point in one cell / on one spot.
    #[test]
    fn stress_all_points_coincident() {
        let pts = vec![Vec2::new(500.0, 500.0); 5_000];
        let mut g = Grid::new(1000.0, 1000.0, 32.0);
        g.rebuild(pts.iter().enumerate().map(|(i, p)| (i as u32, *p)));
        assert_eq!(
            grid_hits(&g, &pts, Vec2::new(500.0, 500.0), 0.0).len(),
            5_000
        );
        assert!(grid_hits(&g, &pts, Vec2::new(100.0, 100.0), 50.0).is_empty());
    }

    /// Repeated rebuilds with shrinking/growing populations must not keep stale ids.
    #[test]
    fn stress_rebuild_churn() {
        let mut rng = Rng::new(4);
        let mut g = Grid::new(800.0, 600.0, 40.0);
        for round in 0..50 {
            let n = (rng.next_u32() % 3000) as usize;
            let pts: Vec<Vec2> = (0..n)
                .map(|_| Vec2::new(rng.range(0.0, 800.0), rng.range(0.0, 600.0)))
                .collect();
            g.rebuild(pts.iter().enumerate().map(|(i, p)| (i as u32, *p)));
            let mut all = Vec::new();
            g.query(Vec2::new(400.0, 300.0), 2000.0, |id| all.push(id));
            all.sort();
            assert_eq!(all, (0..n as u32).collect::<Vec<_>>(), "round {round}");
        }
    }

    /// Opt-in timing: `cargo test -p game-core --release -- --ignored --nocapture grid_timing`
    #[test]
    #[ignore]
    fn grid_timing() {
        let mut rng = Rng::new(1);
        for n in [300usize, 1_000, 3_000, 10_000] {
            let pts: Vec<Vec2> = (0..n)
                .map(|_| Vec2::new(rng.range(0.0, 1366.0), rng.range(0.0, 1024.0)))
                .collect();
            let mut g = Grid::new(1366.0, 1024.0, 32.0);
            let iters = 200;
            let t = std::time::Instant::now();
            for _ in 0..iters {
                g.rebuild(pts.iter().enumerate().map(|(i, p)| (i as u32, *p)));
            }
            let rebuild = t.elapsed().as_secs_f64() * 1e6 / iters as f64;
            let t = std::time::Instant::now();
            let mut hits = 0usize;
            for p in &pts {
                g.query(*p, 18.0, |_| hits += 1);
            }
            let query = t.elapsed().as_secs_f64() * 1e6;
            println!("grid n={n}: rebuild {rebuild:.1} us, {n} queries r=18 {query:.1} us ({hits} candidates)");
        }
    }
}
