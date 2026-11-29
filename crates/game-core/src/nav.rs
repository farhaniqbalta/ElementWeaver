//! Shared multi-source flow fields (requirements §5.1: no per-enemy path searches).
//!
//! One field per (attacking team, movement class). Goals are the live opposing combatants
//! (actors with action slots on another team): the player now, allied companions later.
//! Each cell stores the integer path cost to its nearest goal and which goal that is.
//!
//! Determinism and stable ties (ADR 0010):
//! - integer costs (10 orthogonal, 14 diagonal), no corner cutting;
//! - goals are ranked by entity slot order; an equal-cost cell belongs to the lower rank;
//! - neighbours are visited in a fixed order, and the flow direction picks the lowest-cost
//!   neighbour, first in that order on ties.
//!
//! Rebuilds are full and happen only when the goal cells or the obstacles change.

use crate::entity::EntityId;
use crate::map::Collider;
use crate::vec2::Vec2;
use std::cmp::Reverse;
use std::collections::BinaryHeap;

pub const UNREACHABLE: u32 = u32::MAX;
const ORTHO: u32 = 10;
const DIAG: u32 = 14;
/// (dx, dy) in fixed visiting order: orthogonals first, then diagonals.
const NEIGHBOURS: [(i32, i32); 8] = [
    (0, -1),
    (0, 1),
    (-1, 0),
    (1, 0),
    (-1, -1),
    (1, -1),
    (-1, 1),
    (1, 1),
];
const NO_DIR: u8 = 8;

#[derive(Clone, Debug)]
pub struct FlowField {
    pub cell: f32,
    pub cols: usize,
    pub rows: usize,
    pub clearance: f32,
    walkable: Vec<bool>,
    dist: Vec<u32>,
    /// Goal rank per cell (index into `goals`), u32::MAX when unreachable.
    goal: Vec<u32>,
    dir: Vec<u8>,
    /// Goals in rank (slot) order with their cells, as of the last rebuild.
    goals: Vec<(EntityId, usize)>,
    /// Obstacle epoch the walkability was derived for.
    epoch: u64,
}

impl FlowField {
    pub fn new(width: f32, height: f32, cell: f32, clearance: f32) -> Self {
        let cols = (width / cell).ceil().max(1.0) as usize;
        let rows = (height / cell).ceil().max(1.0) as usize;
        let n = cols * rows;
        Self {
            cell,
            cols,
            rows,
            clearance,
            walkable: vec![true; n],
            dist: vec![UNREACHABLE; n],
            goal: vec![u32::MAX; n],
            dir: vec![NO_DIR; n],
            goals: Vec::new(),
            epoch: u64::MAX,
        }
    }

    pub fn cell_of(&self, p: Vec2) -> usize {
        let cx = ((p.x / self.cell).floor().max(0.0) as usize).min(self.cols - 1);
        let cy = ((p.y / self.cell).floor().max(0.0) as usize).min(self.rows - 1);
        cy * self.cols + cx
    }

    pub fn center(&self, c: usize) -> Vec2 {
        Vec2::new(
            ((c % self.cols) as f32 + 0.5) * self.cell,
            ((c / self.cols) as f32 + 0.5) * self.cell,
        )
    }

    /// Re-derive walkability: a cell is walkable when an actor of this class's clearance
    /// centred there stays inside the arena and clear of every enabled collider.
    pub fn derive_walkable(&mut self, width: f32, height: f32, colliders: &[Collider], epoch: u64) {
        let r = self.clearance;
        for c in 0..self.walkable.len() {
            let p = self.center(c);
            let inside = p.x >= r.min(width / 2.0)
                && p.y >= r.min(height / 2.0)
                && p.x <= width - r.min(width / 2.0)
                && p.y <= height - r.min(height / 2.0);
            self.walkable[c] = inside && !colliders.iter().any(|k| k.overlaps(p, r));
        }
        self.epoch = epoch;
        self.goals.clear(); // force a rebuild
    }

    pub fn epoch(&self) -> u64 {
        self.epoch
    }

    /// True when `goals` (rank order, with cells) differ from the last rebuild.
    pub fn needs_rebuild(&self, goals: &[(EntityId, usize)]) -> bool {
        self.goals != goals
    }

    /// Full multi-source Dijkstra from `goals` (already in rank order).
    pub fn rebuild(&mut self, goals: &[(EntityId, usize)]) {
        self.goals.clear();
        self.goals.extend_from_slice(goals);
        self.dist.fill(UNREACHABLE);
        self.goal.fill(u32::MAX);
        let mut heap: BinaryHeap<Reverse<(u32, u32, usize)>> = BinaryHeap::new();
        for (rank, &(_, c)) in goals.iter().enumerate() {
            // Goals arrive in rank order, so a shared cell keeps the lower rank.
            if self.dist[c] != 0 {
                self.dist[c] = 0;
                self.goal[c] = rank as u32;
                heap.push(Reverse((0, rank as u32, c)));
            }
        }
        while let Some(Reverse((d, rank, c))) = heap.pop() {
            if d != self.dist[c] || rank != self.goal[c] {
                continue;
            }
            for (k, &(dx, dy)) in NEIGHBOURS.iter().enumerate() {
                let Some(n) = self.step(c, dx, dy) else {
                    continue;
                };
                let nd = d + if k < 4 { ORTHO } else { DIAG };
                if nd < self.dist[n] || (nd == self.dist[n] && rank < self.goal[n]) {
                    self.dist[n] = nd;
                    self.goal[n] = rank;
                    heap.push(Reverse((nd, rank, n)));
                }
            }
        }
        for c in 0..self.dir.len() {
            self.dir[c] = NO_DIR;
            if self.dist[c] == 0 || self.dist[c] == UNREACHABLE {
                continue;
            }
            let mut best = self.dist[c];
            for (k, &(dx, dy)) in NEIGHBOURS.iter().enumerate() {
                if let Some(n) = self.step(c, dx, dy) {
                    if self.dist[n] < best {
                        best = self.dist[n];
                        self.dir[c] = k as u8;
                    }
                }
            }
        }
    }

    /// Walkable neighbour of `c` at (dx, dy); diagonals need both orthogonals walkable.
    fn step(&self, c: usize, dx: i32, dy: i32) -> Option<usize> {
        let (x, y) = ((c % self.cols) as i32, (c / self.cols) as i32);
        let (nx, ny) = (x + dx, y + dy);
        if nx < 0 || ny < 0 || nx >= self.cols as i32 || ny >= self.rows as i32 {
            return None;
        }
        let idx = |x: i32, y: i32| y as usize * self.cols + x as usize;
        if !self.walkable[idx(nx, ny)] {
            return None;
        }
        if dx != 0 && dy != 0 && (!self.walkable[idx(nx, y)] || !self.walkable[idx(x, ny)]) {
            return None;
        }
        Some(idx(nx, ny))
    }

    pub fn walkable(&self, c: usize) -> bool {
        self.walkable[c]
    }
    pub fn dist(&self, c: usize) -> u32 {
        self.dist[c]
    }

    /// Nearest goal for a position. An actor standing in an unwalkable cell (pressed
    /// against an obstacle) takes the cheapest walkable neighbour's goal, else the
    /// straight-line nearest goal cell (first in rank order on ties). None without goals.
    pub fn goal_at(&self, p: Vec2) -> Option<EntityId> {
        let c = self.cell_of(p);
        let mut g = self.goal[c];
        if g == u32::MAX {
            let mut best = UNREACHABLE;
            for &(dx, dy) in &NEIGHBOURS {
                if let Some(n) = self.step(c, dx, dy) {
                    if self.dist[n] < best {
                        best = self.dist[n];
                        g = self.goal[n];
                    }
                }
            }
        }
        if g == u32::MAX {
            let mut best = f32::MAX;
            for (rank, &(_, gc)) in self.goals.iter().enumerate() {
                let d = (self.center(gc) - p).length_squared();
                if d < best {
                    best = d;
                    g = rank as u32;
                }
            }
        }
        self.goals.get(g as usize).map(|&(id, _)| id)
    }

    /// Unit flow direction at a position (None at a goal cell or when unreachable).
    /// An actor standing in an unwalkable cell (pushed against an obstacle) heads to the
    /// cheapest walkable neighbour.
    pub fn dir_at(&self, p: Vec2) -> Option<Vec2> {
        let c = self.cell_of(p);
        let k = if self.walkable[c] || self.dist[c] != UNREACHABLE {
            self.dir[c]
        } else {
            let mut best = (UNREACHABLE, NO_DIR);
            for (k, &(dx, dy)) in NEIGHBOURS.iter().enumerate() {
                if let Some(n) = self.step(c, dx, dy) {
                    if self.dist[n] < best.0 {
                        best = (self.dist[n], k as u8);
                    }
                }
            }
            best.1
        };
        (k != NO_DIR).then(|| {
            let (dx, dy) = NEIGHBOURS[k as usize];
            Vec2::new(dx as f32, dy as f32).normalize_or(Vec2::ZERO)
        })
    }

    /// Debug view: per cell (dir 0..7 or 8 = none, dist), row-major.
    pub fn debug_cells(&self) -> impl Iterator<Item = (u8, u32, bool)> + '_ {
        (0..self.dir.len()).map(|c| (self.dir[c], self.dist[c], self.walkable[c]))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn id(i: u32) -> EntityId {
        EntityId {
            index: i,
            generation: 0,
        }
    }

    #[test]
    fn routes_around_a_wall() {
        let wall = Collider::Aabb {
            min: [0.0, 90.0],
            max: [160.0, 110.0],
        };
        let mut f = FlowField::new(200.0, 200.0, 10.0, 5.0);
        f.derive_walkable(200.0, 200.0, &[wall], 0);
        let goal = f.cell_of(Vec2::new(25.0, 175.0));
        f.rebuild(&[(id(0), goal)]);
        // From above the wall, the route leads right, around the wall's open end.
        let d = f.dir_at(Vec2::new(25.0, 25.0)).unwrap();
        assert!(d.x > 0.0, "{d:?}");
        assert_eq!(f.goal_at(Vec2::new(25.0, 25.0)), Some(id(0)));
        assert!(f.dist(f.cell_of(Vec2::new(25.0, 25.0))) > 150);
    }

    #[test]
    fn actor_in_unwalkable_cell_still_gets_goal_and_direction() {
        let wall = Collider::Aabb {
            min: [0.0, 90.0],
            max: [160.0, 110.0],
        };
        let mut f = FlowField::new(200.0, 200.0, 10.0, 8.0);
        f.derive_walkable(200.0, 200.0, &[wall], 0);
        f.rebuild(&[(id(4), f.cell_of(Vec2::new(25.0, 175.0)))]);
        let touching = Vec2::new(50.0, 118.0); // inside the clearance band under the wall
        assert!(!f.walkable(f.cell_of(touching)));
        assert_eq!(f.goal_at(touching), Some(id(4)));
        assert!(f.dir_at(touching).is_some());
        // Fully enclosed position: straight-line fallback still picks the goal.
        assert_eq!(f.goal_at(Vec2::new(80.0, 100.0)), Some(id(4)));
    }

    #[test]
    fn equal_cost_ties_go_to_lower_rank() {
        let mut f = FlowField::new(110.0, 10.0, 10.0, 1.0);
        f.derive_walkable(110.0, 10.0, &[], 0);
        let (a, b) = (
            f.cell_of(Vec2::new(5.0, 5.0)),
            f.cell_of(Vec2::new(105.0, 5.0)),
        );
        f.rebuild(&[(id(3), a), (id(7), b)]);
        let mid = Vec2::new(55.0, 5.0); // equidistant
        assert_eq!(f.goal_at(mid), Some(id(3)));
        f.rebuild(&[(id(7), b), (id(3), a)]);
        assert_eq!(f.goal_at(mid), Some(id(7)), "rank decides, not position");
        assert_eq!(f.goal_at(Vec2::new(85.0, 5.0)), Some(id(7)));
    }

    #[test]
    fn rebuild_is_deterministic_and_follows_obstacle_changes() {
        let wall = Collider::Aabb {
            min: [95.0, 0.0],
            max: [105.0, 180.0],
        };
        let build = |cs: &[Collider]| {
            let mut f = FlowField::new(200.0, 200.0, 10.0, 4.0);
            f.derive_walkable(200.0, 200.0, cs, 0);
            f.rebuild(&[(id(0), f.cell_of(Vec2::new(150.0, 20.0)))]);
            f
        };
        let (open, walled) = (build(&[]), build(&[wall]));
        let p = Vec2::new(50.0, 20.0);
        assert_eq!(open.dist(open.cell_of(p)), 100);
        assert!(
            walled.dist(walled.cell_of(p)) > 300,
            "detour under the wall"
        );
        let again = build(&[wall]);
        assert_eq!(
            walled.debug_cells().collect::<Vec<_>>(),
            again.debug_cells().collect::<Vec<_>>()
        );
    }
}
