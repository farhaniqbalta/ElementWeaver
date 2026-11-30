//! Stat/modifier resolver. Every system reads stats through `Stats::get`, so upgrades,
//! buffs and companion bonuses are modifiers, never edits to base values.
//! Resolved values are always finite and within each stat's [min, max].

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
#[repr(u8)]
pub enum StatId {
    MaxHealth = 0,
    MaxSpeed = 1,
    Accel = 2,
    Radius = 3,
    /// Inertia for impulses and knockback: velocity change = impulse / mass (M5).
    Mass = 4,
}

impl StatId {
    pub const COUNT: usize = 5;
    pub const ALL: [StatId; Self::COUNT] = [
        StatId::MaxHealth,
        StatId::MaxSpeed,
        StatId::Accel,
        StatId::Radius,
        StatId::Mass,
    ];

    /// Value used when a pack omits the stat (None = the stat is required).
    pub fn default_value(self) -> Option<f32> {
        match self {
            StatId::Mass => Some(1.0),
            _ => None,
        }
    }

    /// Pack-facing name.
    pub fn name(self) -> &'static str {
        match self {
            StatId::MaxHealth => "max_health",
            StatId::MaxSpeed => "max_speed",
            StatId::Accel => "accel",
            StatId::Radius => "radius",
            StatId::Mass => "mass",
        }
    }

    pub fn from_name(name: &str) -> Option<StatId> {
        Self::ALL.into_iter().find(|s| s.name() == name)
    }

    /// Floor for base values (validation) and resolved values (clamp).
    pub fn min_value(self) -> f32 {
        match self {
            StatId::MaxHealth => 1.0,
            StatId::Radius => 0.5,
            StatId::Mass => 0.1,
            StatId::MaxSpeed | StatId::Accel => 0.0,
        }
    }

    /// Ceiling for base values (validation) and resolved values (clamp). Radius is capped
    /// so the collision broad-phase reach stays bounded.
    pub fn max_value(self) -> f32 {
        match self {
            StatId::MaxHealth => 1_000_000.0,
            StatId::MaxSpeed => 10_000.0,
            StatId::Accel => 1_000_000.0,
            StatId::Radius => 256.0,
            StatId::Mass => 1000.0,
        }
    }
}

/// Bounds on a single modifier's value (validated per transaction).
pub const MAX_ADD_MAGNITUDE: f32 = 1_000_000.0;
pub const MAX_MUL: f32 = 100.0;
/// Intermediate saturation: no add/mul chain can reach inf, so NaN (inf*0, inf-inf) can't
/// occur even after removals change which factors remain.
const SATURATE: f32 = 1.0e30;

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum ModOp {
    Add,
    Mul,
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Modifier {
    pub stat: StatId,
    pub op: ModOp,
    pub value: f32,
    /// Who applied it (upgrade id, buff instance...); used for removal.
    pub source: u32,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ModifierError {
    NonFinite,
    OutOfRange,
}

#[derive(Clone, Debug)]
pub struct Stats {
    base: [f32; StatId::COUNT],
    mods: Vec<Modifier>,
    resolved: [f32; StatId::COUNT],
}

impl Stats {
    /// `base` must already be validated (pack loader enforces [min, max]).
    pub fn new(base: [f32; StatId::COUNT]) -> Self {
        let mut s = Self {
            base,
            mods: Vec::new(),
            resolved: base,
        };
        s.resolve();
        s
    }

    pub fn get(&self, stat: StatId) -> f32 {
        self.resolved[stat as usize]
    }

    pub fn modifiers(&self) -> &[Modifier] {
        &self.mods
    }

    /// Validated transaction: an invalid modifier is rejected and state is unchanged.
    /// Add: |value| <= MAX_ADD_MAGNITUDE. Mul: 0 <= value <= MAX_MUL.
    pub fn add(&mut self, m: Modifier) -> Result<(), ModifierError> {
        if !m.value.is_finite() {
            return Err(ModifierError::NonFinite);
        }
        let in_range = match m.op {
            ModOp::Add => m.value.abs() <= MAX_ADD_MAGNITUDE,
            ModOp::Mul => (0.0..=MAX_MUL).contains(&m.value),
        };
        if !in_range {
            return Err(ModifierError::OutOfRange);
        }
        self.mods.push(m);
        self.resolve();
        Ok(())
    }

    pub fn remove_source(&mut self, source: u32) -> usize {
        let before = self.mods.len();
        self.mods.retain(|m| m.source != source);
        self.resolve();
        before - self.mods.len()
    }

    /// value = clamp((base + Σadd) × Πmul, min, max). Adds always before muls, each in
    /// insertion order, so the result doesn't depend on add/mul interleaving. Every step
    /// saturates, so the result is always finite.
    fn resolve(&mut self) {
        for s in StatId::ALL {
            let i = s as usize;
            let mut v = self.base[i];
            let of = |op| self.mods.iter().filter(move |m| m.stat == s && m.op == op);
            for m in of(ModOp::Add) {
                v = (v + m.value).clamp(-SATURATE, SATURATE);
            }
            for m in of(ModOp::Mul) {
                v = (v * m.value).clamp(-SATURATE, SATURATE);
            }
            debug_assert!(v.is_finite());
            self.resolved[i] = v.clamp(s.min_value(), s.max_value());
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn m(stat: StatId, op: ModOp, value: f32, source: u32) -> Modifier {
        Modifier {
            stat,
            op,
            value,
            source,
        }
    }

    fn base() -> Stats {
        Stats::new([100.0, 300.0, 3000.0, 10.0, 1.0])
    }

    fn all_finite_in_bounds(s: &Stats) -> bool {
        StatId::ALL.iter().all(|&st| {
            let v = s.get(st);
            v.is_finite() && v >= st.min_value() && v <= st.max_value()
        })
    }

    #[test]
    fn adds_before_muls_regardless_of_insertion_order() {
        let mut a = base();
        a.add(m(StatId::MaxSpeed, ModOp::Mul, 1.5, 1)).unwrap();
        a.add(m(StatId::MaxSpeed, ModOp::Add, 100.0, 2)).unwrap();
        let mut b = base();
        b.add(m(StatId::MaxSpeed, ModOp::Add, 100.0, 2)).unwrap();
        b.add(m(StatId::MaxSpeed, ModOp::Mul, 1.5, 1)).unwrap();
        assert_eq!(a.get(StatId::MaxSpeed), 600.0);
        assert_eq!(a.get(StatId::MaxSpeed), b.get(StatId::MaxSpeed));
        assert_eq!(a.get(StatId::Accel), 3000.0); // other stats untouched
    }

    #[test]
    fn remove_by_source_and_clamp_floor() {
        let mut s = base();
        s.add(m(StatId::Radius, ModOp::Add, -50.0, 7)).unwrap();
        assert_eq!(s.get(StatId::Radius), 0.5);
        assert_eq!(s.remove_source(7), 1);
        assert_eq!(s.get(StatId::Radius), 10.0);
    }

    #[test]
    fn invalid_modifiers_rejected_without_state_change() {
        let mut s = base();
        for (op, v, want) in [
            (ModOp::Mul, f32::NAN, ModifierError::NonFinite),
            (ModOp::Add, f32::INFINITY, ModifierError::NonFinite),
            (
                ModOp::Add,
                MAX_ADD_MAGNITUDE * 2.0,
                ModifierError::OutOfRange,
            ),
            (ModOp::Mul, -1.0, ModifierError::OutOfRange),
            (ModOp::Mul, MAX_MUL + 1.0, ModifierError::OutOfRange),
        ] {
            assert_eq!(s.add(m(StatId::MaxSpeed, op, v, 1)), Err(want));
        }
        assert!(s.modifiers().is_empty());
        assert_eq!(s.get(StatId::MaxSpeed), 300.0);
    }

    #[test]
    fn extreme_stacks_stay_finite_and_bounded() {
        let mut s = base();
        for _ in 0..200 {
            s.add(m(StatId::MaxSpeed, ModOp::Mul, MAX_MUL, 1)).unwrap();
            s.add(m(StatId::Radius, ModOp::Add, MAX_ADD_MAGNITUDE, 2))
                .unwrap();
        }
        assert!(all_finite_in_bounds(&s));
        assert_eq!(s.get(StatId::MaxSpeed), StatId::MaxSpeed.max_value());
        assert_eq!(s.get(StatId::Radius), StatId::Radius.max_value());
    }

    #[test]
    fn removal_cannot_unmask_overflow() {
        // A zero factor first keeps the product finite; removing it leaves 100^200, which
        // would overflow to inf (and inf*0 = NaN) without per-step saturation.
        let mut s = base();
        s.add(m(StatId::Accel, ModOp::Mul, 0.0, 9)).unwrap();
        for _ in 0..200 {
            s.add(m(StatId::Accel, ModOp::Mul, MAX_MUL, 1)).unwrap();
        }
        assert_eq!(s.get(StatId::Accel), 0.0);
        s.remove_source(9);
        assert!(all_finite_in_bounds(&s));
        assert_eq!(s.get(StatId::Accel), StatId::Accel.max_value());
    }
}
