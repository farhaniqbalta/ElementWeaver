# R6 — Progression without grinding

## 1. Executive summary

Give a new player a capable kit and access to the free sandbox. Let knowledge carry between sessions, let ordinary combat improve through player decisions, and test run-only changes that alter spatial behaviour. Keep permanent statistical power outside the candidate default. Element drops should change an immediate choice and show up predictably enough to test experimentation without replaying easy fights for a rare roll.

## 2. Research questions

Which progress belongs to player knowledge, equipped capability, a run build or a profile? How can special-enemy drops, shops, implants and companions offer new playstyles without friction or farming? What remains meaningful when currency and unlocks are absent?

## 3. Applicable owner preferences and approved decisions

**OWNER-APPROVED** R1-A02/A03/A04/A08 and R2-D02/D06/D07/D08 govern starting strength, creative skill, no ordinary depletion, reward-free testing, spatial magic, provisional capacity and discovery. The owner prefers occasional acquisitions, behaviour changes and optional companions. [Baseline](00-approved-decisions.md)

## 4. Methodology and evidence limitations

Compared primary source documentation for three progression models, a peer-reviewed meta-analysis, and a community account of unlock completion. R3 and R5 shape candidate design. Evidence establishes the existence of mechanics and possible motivational effects under study conditions. This report has no Element Weaver player or economy data.

## 5. Relevant research findings

- **EVIDENCE** Deci, Koestner and Ryan reported lower free-choice engagement in several expected reward conditions and increased engagement with positive feedback. The study aggregates varied experimental tasks, often measuring free choice after the reward contingency ended. It supports measuring voluntary engagement separately from incentivized participation. It cannot predict an effect of ordinary run rewards here. S06-01.
- **DOCUMENTED** Supergiant describes permanent progression, an opt-in mode that raises resilience on death, and separate challenge options. Persistent power can serve a forgiveness function when intended. S06-02.
- **DOCUMENTED** Digital Extremes designed Helminth for experienced players, offers one ability replacement per frame, and makes a specific subsumed ability permanently available. Its progression costs and prerequisites are a trade-off even where the reward changes behaviour. S06-03.

## 6. Comparative game analysis

| Reference | Mechanic evidenced | Borrow or avoid |
| --- | --- | --- |
| Hades | Permanent progression alongside player-selected difficulty. S06-02. | Learn from the separation between accessibility and challenge. For Element Weaver, test immediate resilience settings independently of profile strength. |
| Warframe | One meaningful ability replacement with permanent acquisition. S06-03. | Use exclusivity to preserve build expression and constrain combinations. Give ordinary combat access to core verbs from the start. |
| Vampire Survivors 1.0 | Endless Mode attached to obtaining the Seventh Trumpet. S08-03. | First-class modes in Element Weaver should be directly accessible. Allow contextual discoveries inside them. |

## 7. Successful design patterns

**INFERENCE** Frame progress around combat questions the player can answer. Learn where to place a field, when to swap, and how to handle a crowd. Give voluntary build changes clearly legible effects. Offer a predictable chance to make a first acquisition during a normal intended session, if length and encounter pacing permit. Attach new elements to recognizable enemies that demonstrate them and drop a player-controlled choice.

## 8. Failure modes and player complaints

**COMMUNITY** A Dead Cells player explicitly framed completing unlocks as the point when they could simply enjoy play. It is one account and does not tell us how common the experience is. S06-04.

**HYPOTHESIS** Broad randomized drop tables invite repetition before experimentation. Tiny stat gains can obscure meaningful changes. Permanent boosts creep into encounter tuning and split early and returning-player baselines. Ever-growing mandatory perk pools can lower the chance of finding a desired playstyle. Mark the stage or source of a new reward clearly and keep it independent of secret recipes.

## 9. Candidate design alternatives

| Progression layer | Options | Candidate |
| --- | --- | --- |
| Knowledge | Memory only or optional discovered-only journal | Journal under R2-D08. Capture significant observed results and context after discovery. |
| Capability | Everything equipped, deliberate pickups, or rare randomized unlocks | In survival, occasional special-enemy drop. In sandbox, direct access to supported disciplines with provisional two slots. |
| Permanent profile | Knowledge and presets, lateral collection, or persistent combat statistics | Start with journal, settings and presets. Consider lateral collection later if ordinary mode access and fresh-player strength stay intact. |
| Between bouts | Direct one-of-few Implants, short deterministic shop, or multilayer currency | Direct offered implant prototype. Compare a one-currency shop once choices are worth making. |

## 10. Trade-off analysis

Permanent numerical gains can buffer failure and reward small sessions, but change base tuning and make retries feel compulsory. Run-only numeric boosts preserve fresh starts, but can still become a survival tax. Horizontal effects make choices visible, while adding test combinations and balancing burden. A deterministic offered choice is quick on touch and testable. A currency shop gives planning and saving decisions but adds interruption, navigation, prices, and optimal farming routes to police. Preserve the requirements' shop/implant scope for later review.

## 11. Recommended direction for Element Weaver

Use three progression timescales. Within combat, learn new arrangements and acquire a temporary option. Between bouts, test one behaviour choice while enemies are absent. Between sessions, remember discoveries and favorite setups. Put major verbs in initial kits and make test content fully accessible in sandbox. If a returning player chooses an unlocked lateral variant, check that a fresh profile can still enter the same modes and succeed with the basic kit.

Use a compact taxonomy. **Action variant** changes geometry, such as a Water wave that splits into two shallower lanes. **Synergy** changes one supported interaction, such as a shorter-lived trail that steers farther. **Companion upgrade** changes a bounded contribution, such as a broader side lane prime with the same player-protection rule. **Numeric tuning** adjusts a known limit inside a run, with a cap. Prefer replacements or exclusive choices over stacking independent multipliers.

Anti-grinding rules: no login or timed scarcity incentives, no rare-roll critical access, no farming ordinary kills for deterministic acquisition, no paid-in-time progression tax before ordinary combat, no access requirement based solely on choosing higher challenge. Protect the option to skip or decline an upgrade.

## 12. Concrete gameplay scenarios

- A shift in pressure reveals an Air carrier. It shows how a gust bends a projectile. Defeat produces a clearly marked offer. The player can keep Water and Fire, or replace one when safe. The existing steam remains bound to its prior participants. Practicing the pickup twice uses a sandbox preset.
- After a survival checkpoint, choose a split Water surge, a longer Earth displacement at a tighter angle, or continue with the base kit. Compare which choice meaningfully changes casts and route selection.
- A player rediscovers a transformation without an unlock pop-up. The optional journal excerpt becomes available after the effect is observed. Sandbox resets the arena immediately while preserving settings and existing notes.

## 13. Architectural implications

M6 needs validated pickup eligibility, deterministic contention, explicit full-loadout replacement policy, expiry and feedback. Simulation captures credit and never overwrites committed effects on acquisition. M10b can reuse stat modifier validation for bounded numeric effects and add one closed behaviour modifier when content justifies it. Record run RNG, offers and committed effects in versioned save/restore deterministically. Profile journal and presets remain separate from combat authority unless capability gating is later approved.

## 14. Milestone implications

M6 tests occasional demonstration drops and equipment friction before pricing. M6.5 follows R03-E05 in [R3 experiments](R03-relaxing-power-fantasy.md#15-experiments). Preserve kit and discovery with all advancement incentives disabled. Explore an equal-kit reward condition separately if appropriate. Let the journal record discoveries without rewarding completion or showing progression prompts in the control. M8 tests synergy without needing an upgrade tree. M10a validates baseline survival. M10b compares direct offers with a simple shop and adds only proven behaviour hooks. Permanent numerics are deferred pending an explicit decision.

## 15. Proposed gameplay experiments

| Experiment | Method | Evidence for a choice |
| --- | --- | --- |
| Acquisition cadence | Same special-enemy mix and expected number of offers, authored placement/timing vs bounded chance. Use independent seeds, matching expiry, ordinary drops and replace-or-decline controls. Keep repeated ordinary kills from increasing acquisition odds. | Players notice the offer, can decline intentionally, and reach a new experiment without replay. Control for exposure time and carrier threat. |
| Upgrade meaning | Same seed and comparable measured power, geometry-changing variant vs numeric boost. Counterbalance. | Route/cast changes can be explained by players and persist past novelty. Control baseline element familiarity. |
| Economy friction | Same offers and combat effect, direct selection vs one-currency purchase between bouts. | Players see meaningful opportunity cost or prefer immediate continuation. Log menu dwell and confusion. |
| Progress pressure | Fresh profile vs optional persistent combat power simulated by balancing preset. Keep starting encounters and presentation fixed. | Confirm whether forgiveness can be provided through direct settings without requiring profile advancement. Values are exploratory. |

## 16. Dependencies and cross-session considerations

R3 supplies capable start, voluntary engagement and explicit difficulty. R5 supplies tactical roles, no depletion and optional two-element switching. R8 applies mode availability and pacing. R10 supplies protected setup ownership for companion upgrades. Unlock and source exposure cannot override R2's hidden recipes.

## 17. Recommended decisions

| ID | Status | Decision and alternatives | Rationale, evidence and confidence | Dependency / impact / approval |
| --- | --- | --- | --- | --- |
| R06-D01 | ADOPT RECOMMENDED | Run-only power plus knowledge and presets. Alternatives are lateral persistent unlocks or profile stats. | Fresh baseline protects the reward-free gate. S06-01/S06-02 are indirect. High alignment, medium outcome confidence. | R3/R5. Affects access and saves. Owner approval required for production boundary. |
| R06-D02 | PROTOTYPE AND COMPARE | Clearly shown occasional special-carrier offer with explicit replacement. Compare sparse scripted and bounded chance opportunities. | Integrates acquisition with encounter learning and reduces farming risk. R5, P04, S06-03 as contrasting case. Medium. | M6/R4/R5. Pickup and UI rules. Approve after comparison. |
| R06-D03 | PROTOTYPE AND COMPARE | Direct run-only implant choice first, then compare a compact shop. Alternative stat-only or layered shop. | Buy-in depends on meaningful effects. S06-03 shows bounded replacement, P03 calls for bounded behaviours. Medium. | M10b/R8/R10. Add one demonstrated hook and later validate save. Approve mode economy after baseline. |

## 18. Remaining uncertainties

When an acquisition cadence feels special, how much explanation a post-discovery journal should contain, and whether build choice stays engaging during repeated survival runs are unknown. No evidence here establishes final reward frequency, tier count or prices.

## 19. Questions requiring owner approval

Should the first release persist only discoveries/settings/presets, or also lateral ability availability? Keep profile statistical power a separate approval. Before M10b, should the first economy compare direct implants against a one-currency shop, or should a shop be required from the first public survival version? Neither is an M4 blocker.

## 20. References and verified source links

[P01–P04 and S06-01–04, S08-03 in the source index](sources/source-index.md).
