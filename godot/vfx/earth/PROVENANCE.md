# Provenance

Copied from `../ElementWeaver-Visual-Experiment/lab/spikes/` (branch `spike/fire-05-effekseer`; the Earth spike folders were **uncommitted** there, so each source is pinned by SHA-256). Licence: [LICENSE.txt](LICENSE.txt).

Change: `unchanged`, `path` (only `res://` paths), or `rewritten`.

| File | Source | Source SHA-256 | Change | Note |
| --- | --- | --- | --- | --- |
| `fx.gd` | `earth-01-ground-strike/assets/fx.gd` | `dfe19791761f032876a56918af49f433b848854979a895267ad0ef182fb9c185` | unchanged |  |
| `earth_spike.gdshader` | `earth-01-ground-strike/assets/earth_spike.gdshader` | `512606c321ef042c37cfb41055159cec8295bb78cafbf01fea869bcc350d57a4` | rewritten | cuts off geometry below ground (the lab floor hid it) |
| `earth_cracks.gdshader` | `earth-01-ground-strike/assets/earth_cracks.gdshader` | `e1a5c6868a21211c75fa41461a5b9b1517dfb9bde2740a4f32c05d507aef00ab` | path | include path |
| `flash.gdshader` | `earth-01-ground-strike/assets/flash.gdshader` | `ec335c618e999a19e29f27ba179ae5fdbdfef37f1262dd6d5eed3dc9b5635943` | path | include path |
| `common.gdshaderinc` | `earth-05-seismic-combo/assets/common.gdshaderinc` | `a4f24a9d9e1edcc2a53ae3d771d0f7b2f96254161aea3bc6dc33d8e49e68d100` | unchanged | byte-identical to the Earth 01 copy |
| `earth_rock.gdshader` | `earth-05-seismic-combo/assets/earth_rock.gdshader` | `e697a4d9466a094fedf6104be88a417819bd855b59b1094eb7b269023e2721b0` | rewritten | cuts off geometry below ground; byte-identical to the Earth 01 copy before the edit |
| `puff.gdshader` | `earth-05-seismic-combo/assets/puff.gdshader` | `a38b680e563ec51d1465d142d3059ff7e7ae3a1c3bd5dc4258083ed6069832f1` | path | include path |
| `boulder_parts.tscn` | `earth-05-seismic-combo/assets/boulder_parts.tscn` | `c21a2cda0fd680577e886a50c662335b574b20d35763b8b682a62b80ae59d26f` | path | shader paths |
| `stone_spikes.tscn` | `earth-06-cataclysm/stone_spikes.tscn` | `ac359886d49e61f51fbab433a38e6853d1ed3c731bf7f363927956bfd0843403` | path | script and shader paths |
| `LICENSE.txt` | `earth-05-seismic-combo/assets/LICENSE.txt` | `8e122d49e93f8b7fe5b4e7119524b37da681ecb38869c82a1a318ec37db544b6` | unchanged | CC0 1.0, SquigglyFish; identical to the Earth 01 copy |
| `seismic_beat.gd` | `earth-05-seismic-combo/sequence.gd` | `da33033ea02edb958efac7f5ee100ac0eb862a878da1539a739302bbdc4ab97e` | rewritten | one beat per instance, ticks supplied by the game, caster pose proxy and target signal dropped; motion, cues and meshes kept |
| `cataclysm_strike.gd` | `earth-06-cataclysm/cataclysm.gd` | `778bcf2422d84e0ae52c5c8da4851be381dffb26d0e4f0ced1b154fe1a5ac2dc` | rewritten | one eruption per instance, placed by the game; hard-coded points and tween timeline dropped; fault seam kept |

Written for the game (no spike source): `earth_layer.gd`, `composite.gdshader`.
