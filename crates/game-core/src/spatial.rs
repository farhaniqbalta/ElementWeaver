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
}
