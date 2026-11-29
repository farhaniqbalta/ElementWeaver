# 0004 — Render interpolation and its latency

**Decision:** The presentation renders entities interpolated between the previous and the current tick (`prev_pos.lerp(pos, alpha)`). The core computes this inside `transform_buffer()`, so GDScript never loops over entities.

**Cost:** rendered positions lag the authoritative state by up to 1 tick (16.7 ms at 60 Hz). Input → first visible motion is about 1–2 ticks, plus display latency.

**Why:** at 120 Hz on ProMotion, half the frames have no new tick. Without interpolation, motion judders. Extrapolation would hide the lag but mispredicts on stops and collisions.

**Revisit if** the M3 touch playtest finds combat feels laggy. Options:
- extrapolate only the player;
- raise the tick rate (sim cost at 300 entities is ~36 µs/frame on the iPad, so there's headroom).

Facing is not interpolated; it snaps to the current tick.
