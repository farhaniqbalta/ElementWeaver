//! Stat/modifier resolver. Every system reads stats through `Stats::get`, so upgrades,
//! buffs and companion bonuses are modifiers, never edits to base values.

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
#[repr(u8)]
pub enum StatId {
    MaxHealth = 0,
    MaxSpeed = 1,
    Accel = 2,
    Radius = 3,
}

impl StatId {
    pub const COUNT: usize = 4;
    pub const ALL: [StatId; Self::COUNT] = [
        StatId::MaxHealth,
        StatId::MaxSpeed,
        StatId::Accel,
        StatId::Radius,
    ];

    /// Pack-facing name.
    pub fn name(self) -> &'static str {
        match self {
            StatId::MaxHealth => "max_health",
            StatId::MaxSpeed => "max_speed",
            StatId::Accel => "accel",
            StatId::Radius => "radius",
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
            StatId::MaxSpeed | StatId::Accel => 0.0,
        }
    }
}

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

#[derive(Clone, Debug)]
pub struct Stats {
    base: [f32; StatId::COUNT],
    mods: Vec<Modifier>,
    resolved: [f32; StatId::COUNT],
}

impl Stats {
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

    /// Non-finite values are ignored (they would poison determinism checks).
    pub fn add(&mut self, m: Modifier) {
        if m.value.is_finite() {
            self.mods.push(m);
            self.resolve();
        }
    }

    pub fn remove_source(&mut self, source: u32) -> usize {
        let before = self.mods.len();
        self.mods.retain(|m| m.source != source);
        self.resolve();
        before - self.mods.len()
    }

    /// value = max(min, (base + Σadd) × Πmul). Adds always before muls, each in
    /// insertion order, so the result doesn't depend on add/mul interleaving.
    fn resolve(&mut self) {
        for s in StatId::ALL {
            let i = s as usize;
            let mut v = self.base[i];
            for m in self
                .mods
                .iter()
                .filter(|m| m.stat == s && m.op == ModOp::Add)
            {
                v += m.value;
            }
            for m in self
                .mods
                .iter()
                .filter(|m| m.stat == s && m.op == ModOp::Mul)
            {
                v *= m.value;
            }
            self.resolved[i] = v.max(s.min_value());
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

    #[test]
    fn adds_before_muls_regardless_of_insertion_order() {
        let mut a = Stats::new([100.0, 300.0, 3000.0, 10.0]);
        a.add(m(StatId::MaxSpeed, ModOp::Mul, 1.5, 1));
        a.add(m(StatId::MaxSpeed, ModOp::Add, 100.0, 2));
        let mut b = Stats::new([100.0, 300.0, 3000.0, 10.0]);
        b.add(m(StatId::MaxSpeed, ModOp::Add, 100.0, 2));
        b.add(m(StatId::MaxSpeed, ModOp::Mul, 1.5, 1));
        assert_eq!(a.get(StatId::MaxSpeed), 600.0);
        assert_eq!(a.get(StatId::MaxSpeed), b.get(StatId::MaxSpeed));
        assert_eq!(a.get(StatId::Accel), 3000.0); // other stats untouched
    }

    #[test]
    fn remove_by_source_and_clamp_floor() {
        let mut s = Stats::new([100.0, 300.0, 3000.0, 10.0]);
        s.add(m(StatId::Radius, ModOp::Add, -50.0, 7));
        assert_eq!(s.get(StatId::Radius), 0.5);
        s.add(m(StatId::Radius, ModOp::Mul, f32::NAN, 7));
        assert_eq!(s.modifiers().len(), 1);
        assert_eq!(s.remove_source(7), 1);
        assert_eq!(s.get(StatId::Radius), 10.0);
    }
}
