# 0008 — Combat feedback: what the core owns vs presentation

**Decision:**
- **Core-owned, deterministic and hashed:** anything that changes gameplay timing or position.
  - **Hitstop:** on a landed hit, attacker and target freeze for `on_hit.hitstop` ticks. There's no movement and no action progress; buffered input is kept and not consumed, so responsiveness isn't lost.
  - **Knockback:** `on_hit.knockback` velocity away from the attacker. Static targets ignore it.
- **Presentation-only** (`godot/feedback.gd`), which never writes to gameplay state:
  - hit flash, placeholder impact sound, camera impulse (only for hits the player deals or takes);
  - windup telegraph that ramps up, active-phase highlight and arc sweep (attack trail);
  - dodge and lunge trails;
  - targeting reticle (`player_preview_aim`, the same resolver as real starts);
  - drag aim line.
- **Intensity** scales with damage (sound volume and pitch, camera trauma) and with the action's `on_hit` data. Heavier attacks in the pack get more hitstop and knockback.

**Why:** the design review requires feedback without a second authoritative simulation. Hitstop and knockback affect combo timing and spacing, so they must replay identically. Everything else is decoration, replaceable by the future 2D or 3D presentation through the same events.

**Settings:** `feedback.gd` exposes `shake_scale` (0 = off), flash duration and sound volume, ready for the M11 accessibility settings.

**Not done:** enemy hit-reaction animations and stagger. They need enemy behaviour (M4). Placeholder assets only: the sound is procedurally generated, and there are no art dependencies.

**Proposed amendment (M4, pending owner/designer review; [ADR 0010](0010-horde-ai-navigation.md#adr-0008-amendment-attacker-hitstop-once-per-action-instance)):** the attacker freezes only on its action instance's first landed hit (same-tick hits share it). Without this, a stream of new targets entering a long active hitbox could keep the attacker frozen indefinitely. Targets still freeze on every landed hit. Presentation in M4 adds bounded decorative defeat rings, enemy windup and lunge-lane telegraphs, and per-frame audio caps in `feedback.gd`.
