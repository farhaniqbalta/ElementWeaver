//! Fixed-timestep clock: converts real frame time into whole simulation ticks.

pub const TICK_HZ: u32 = 60;
pub const DT: f32 = 1.0 / TICK_HZ as f32;

pub struct Clock {
    acc: f64,
    paused: bool,
    max_catchup: u32,
    /// Ticks owed by real time but dropped by the catch-up cap (diagnostic only).
    dropped: u64,
}

impl Default for Clock {
    fn default() -> Self {
        Self {
            acc: 0.0,
            paused: false,
            max_catchup: 5,
            dropped: 0,
        }
    }
}

impl Clock {
    /// Returns how many ticks to run for this frame.
    /// A backlog beyond `max_catchup` is dropped (no fast-forward / spiral of death).
    pub fn advance(&mut self, real_dt: f64) -> u32 {
        if self.paused {
            return 0;
        }
        self.acc += real_dt.max(0.0);
        let n = (self.acc / DT as f64) as u32;
        if n > self.max_catchup {
            self.acc = 0.0;
            self.dropped += (n - self.max_catchup) as u64;
            self.max_catchup
        } else {
            self.acc -= n as f64 * DT as f64;
            n
        }
    }

    /// Fraction of the next tick already elapsed, in [0, 1): render interpolation factor.
    pub fn alpha(&self) -> f32 {
        ((self.acc / DT as f64) as f32).clamp(0.0, 1.0)
    }

    /// Pausing also clears the accumulator so resume never fast-forwards.
    pub fn set_paused(&mut self, paused: bool) {
        self.paused = paused;
        self.acc = 0.0;
    }

    pub fn is_paused(&self) -> bool {
        self.paused
    }

    /// Total ticks dropped by the catch-up cap since creation.
    pub fn dropped_ticks(&self) -> u64 {
        self.dropped
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn whole_ticks_and_remainder() {
        let mut c = Clock::default();
        assert_eq!(c.advance(DT as f64 * 2.5), 2);
        assert!((c.alpha() - 0.5).abs() < 1e-3);
        assert_eq!(c.advance(DT as f64 * 0.5), 1);
    }

    #[test]
    fn backlog_is_capped_and_dropped() {
        let mut c = Clock::default();
        assert_eq!(c.advance(10.0), 5);
        assert_eq!(c.alpha(), 0.0);
        // ~600 ticks owed (f32 DT rounding can make it 599), 5 run, the rest dropped.
        assert!(
            (594..=595).contains(&c.dropped_ticks()),
            "{}",
            c.dropped_ticks()
        );
    }

    #[test]
    fn pause_runs_nothing_and_resume_does_not_fast_forward() {
        let mut c = Clock::default();
        c.advance(DT as f64 * 0.9);
        c.set_paused(true);
        assert_eq!(c.advance(1.0), 0);
        c.set_paused(false);
        assert_eq!(c.advance(DT as f64 * 0.5), 0);
    }
}
