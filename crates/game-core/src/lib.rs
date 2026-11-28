//! Authoritative gameplay simulation. No Godot or asset dependencies.
//!
//! M1 scope: a minimal fixed-step world of bouncing movers plus one
//! input-driven player, enough to measure core + bridge cost on device.
//! shortcut: struct-of-arrays without an entity store, replace in M2.

pub const TICK_HZ: u32 = 60;
pub const DT: f32 = 1.0 / TICK_HZ as f32;

/// Deterministic xorshift32; avoids an rng dependency for the PoC.
#[derive(Clone)]
pub struct Rng(u32);

impl Rng {
    pub fn new(seed: u32) -> Self {
        Self(seed.max(1))
    }
    pub fn next_u32(&mut self) -> u32 {
        let mut x = self.0;
        x ^= x << 13;
        x ^= x >> 17;
        x ^= x << 5;
        self.0 = x;
        x
    }
    /// Uniform in [0, 1).
    pub fn next_f32(&mut self) -> f32 {
        (self.next_u32() >> 8) as f32 / (1u32 << 24) as f32
    }
}

pub struct World {
    pub width: f32,
    pub height: f32,
    pub tick: u64,
    /// Index 0 is the player; the rest are movers.
    pub pos: Vec<[f32; 2]>,
    pub vel: Vec<[f32; 2]>,
    player_input: [f32; 2],
    pub player_speed: f32,
    rng: Rng,
}

impl World {
    pub fn new(width: f32, height: f32, seed: u32) -> Self {
        Self {
            width,
            height,
            tick: 0,
            pos: vec![[width / 2.0, height / 2.0]],
            vel: vec![[0.0, 0.0]],
            player_input: [0.0, 0.0],
            player_speed: 300.0,
            rng: Rng::new(seed),
        }
    }

    pub fn len(&self) -> usize {
        self.pos.len()
    }

    pub fn is_empty(&self) -> bool {
        self.pos.is_empty()
    }

    /// Set the mover count (excluding the player) to `n`.
    pub fn set_mover_count(&mut self, n: usize) {
        let target = n + 1;
        self.pos.truncate(target);
        self.vel.truncate(target);
        while self.pos.len() < target {
            let p = [
                self.rng.next_f32() * self.width,
                self.rng.next_f32() * self.height,
            ];
            let a = self.rng.next_f32() * std::f32::consts::TAU;
            let s = 50.0 + self.rng.next_f32() * 150.0;
            self.pos.push(p);
            self.vel.push([a.cos() * s, a.sin() * s]);
        }
    }

    /// Player move intent; clamped to unit length.
    pub fn set_player_input(&mut self, x: f32, y: f32) {
        let l = (x * x + y * y).sqrt();
        self.player_input = if l > 1.0 { [x / l, y / l] } else { [x, y] };
    }

    pub fn step(&mut self) {
        self.vel[0] = [
            self.player_input[0] * self.player_speed,
            self.player_input[1] * self.player_speed,
        ];
        let (w, h) = (self.width, self.height);
        for (p, v) in self.pos.iter_mut().zip(self.vel.iter_mut()) {
            p[0] += v[0] * DT;
            p[1] += v[1] * DT;
            if p[0] < 0.0 || p[0] > w {
                v[0] = -v[0];
                p[0] = p[0].clamp(0.0, w);
            }
            if p[1] < 0.0 || p[1] > h {
                v[1] = -v[1];
                p[1] = p[1].clamp(0.0, h);
            }
        }
        self.tick += 1;
    }

    /// Write a Godot MultiMesh 2D transform buffer (8 floats per instance)
    /// into `out`. Kept Godot-free: it is just a float layout.
    pub fn write_transform2d_buffer(&self, out: &mut Vec<f32>) {
        out.clear();
        out.reserve(self.len() * 8);
        for p in &self.pos {
            out.extend_from_slice(&[1.0, 0.0, 0.0, p[0], 0.0, 1.0, 0.0, p[1]]);
        }
    }

    /// Cheap order-sensitive hash for determinism checks.
    pub fn state_hash(&self) -> u64 {
        let mut h: u64 = 0xcbf2_9ce4_8422_2325;
        for p in &self.pos {
            for f in p {
                h = (h ^ f.to_bits() as u64).wrapping_mul(0x100_0000_01b3);
            }
        }
        h
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn same_seed_same_state() {
        let run = || {
            let mut w = World::new(1000.0, 800.0, 42);
            w.set_mover_count(300);
            w.set_player_input(1.0, 0.5);
            for _ in 0..600 {
                w.step();
            }
            w.state_hash()
        };
        assert_eq!(run(), run());
    }

    #[test]
    fn movers_stay_in_bounds() {
        let mut w = World::new(200.0, 100.0, 7);
        w.set_mover_count(100);
        for _ in 0..1000 {
            w.step();
        }
        assert!(w
            .pos
            .iter()
            .all(|p| (0.0..=200.0).contains(&p[0]) && (0.0..=100.0).contains(&p[1])));
    }

    #[test]
    fn player_moves_with_clamped_input() {
        let mut w = World::new(1000.0, 1000.0, 1);
        w.set_player_input(10.0, 0.0); // clamped to unit length
        w.step();
        assert!((w.pos[0][0] - (500.0 + 300.0 * DT)).abs() < 1e-3);
    }

    #[test]
    fn resize_and_buffer_layout() {
        let mut w = World::new(100.0, 100.0, 3);
        w.set_mover_count(10);
        assert_eq!(w.len(), 11);
        w.set_mover_count(4);
        assert_eq!(w.len(), 5);
        let mut buf = Vec::new();
        w.write_transform2d_buffer(&mut buf);
        assert_eq!(buf.len(), 5 * 8);
        assert_eq!(buf[3], w.pos[0][0]);
        assert_eq!(buf[7], w.pos[0][1]);
    }
}
