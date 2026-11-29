//! Minimal 2D vector; avoids a math dependency for the handful of ops we need.

use std::ops::{Add, AddAssign, Mul, Sub, SubAssign};

#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Vec2 {
    pub x: f32,
    pub y: f32,
}

impl Vec2 {
    pub const ZERO: Vec2 = Vec2 { x: 0.0, y: 0.0 };

    pub const fn new(x: f32, y: f32) -> Self {
        Self { x, y }
    }
    pub fn length(self) -> f32 {
        self.x.hypot(self.y)
    }
    pub fn length_squared(self) -> f32 {
        self.x * self.x + self.y * self.y
    }
    pub fn clamp_length(self, max: f32) -> Self {
        let l = self.length();
        if l > max {
            self * (max / l)
        } else {
            self
        }
    }
    pub fn dot(self, o: Vec2) -> f32 {
        self.x * o.x + self.y * o.y
    }
    /// Unit vector, or `fallback` when (near) zero or non-finite.
    pub fn normalize_or(self, fallback: Vec2) -> Self {
        let l = self.length();
        if l > 1e-6 && l.is_finite() {
            self * (1.0 / l)
        } else {
            fallback
        }
    }
    pub fn from_angle(a: f32) -> Self {
        Vec2::new(a.cos(), a.sin())
    }
    pub fn lerp(self, to: Vec2, t: f32) -> Self {
        self + (to - self) * t
    }
    /// Step toward `to` by at most `max_delta`.
    pub fn move_toward(self, to: Vec2, max_delta: f32) -> Self {
        let d = to - self;
        let l = d.length();
        if l <= max_delta || l == 0.0 {
            to
        } else {
            self + d * (max_delta / l)
        }
    }
}

impl Add for Vec2 {
    type Output = Vec2;
    fn add(self, o: Vec2) -> Vec2 {
        Vec2::new(self.x + o.x, self.y + o.y)
    }
}
impl Sub for Vec2 {
    type Output = Vec2;
    fn sub(self, o: Vec2) -> Vec2 {
        Vec2::new(self.x - o.x, self.y - o.y)
    }
}
impl Mul<f32> for Vec2 {
    type Output = Vec2;
    fn mul(self, s: f32) -> Vec2 {
        Vec2::new(self.x * s, self.y * s)
    }
}
impl AddAssign for Vec2 {
    fn add_assign(&mut self, o: Vec2) {
        *self = *self + o;
    }
}
impl SubAssign for Vec2 {
    fn sub_assign(&mut self, o: Vec2) {
        *self = *self - o;
    }
}
