# Identity, timing and regional design review

Base `11b15ee`. [Launch Westhaven](Play.cmd) · [Controls](PLAY07.txt) · [Reproduction](RELEASE.md) · [Raw evidence](results/m07)

The local executable is Current/Ludovarium.exe. The private package is Releases/Ludovarium-07-review.zip. [Regional design](REGIONAL07.md) and [seven travel scenarios plus the scale protocol](ACCEPTANCE07.md) await review. No regional implementation or century result is claimed.

## Inventory

The original transfer function interpreted any matching fixed definition as a slot before checking the instance map. The [reproduction](results/m07/identity-before.txt) temporarily renames each ruleset's unique token to its food definition. Both tests consumed a meal while the token stayed with the player. Shipping records retain their accepted IDs and catalog digests.

- A definition belongs to the catalog. Only an instance UID addresses a stack in `transfer`. Only the fixed role food or cash addresses `transfer_balance`. The Kit shows distinct definitions, instances and balance maps. Balance rows reference definitions. They cannot shadow stacks.
- Reject colliding identifiers during authoring and restore. Reserve the split namespace for canonical generated serials. Bind a fresh candidate only after all records validate. The loader validates before changing live data or publishing over a bank. No parallel food or currency inventory was introduced.
- [46 identity checks](results/m07/identity.txt) include the exact name collision, non-slot definitions, rejected cross-type calls, reserved names, live reload and both bytes and state of rejected checksummed banks. [88 item checks](results/m07/items.txt) retain the prior ownership, transaction and persistence cases.
- [Historical migration](results/m07/migration.txt) used the archived pack code and native library to write four disposable saves, one per living world per version. The corrected reader compared the logical state with the writer's digest, excluding only the new RPG section for 05. It checked inventory, advanced offscreen and published the next generation while retaining the original bank. The 06 writer moved the token into the locker first.

## Clocks and actual movement

Player motion uses the Godot physics step and controller speeds. Gameplay advances the native world clock and settlement on that same fixed step independently of render callbacks. Rendering updates the temporary views. A world may specify integer `world_rate` from 1 to 16, default 1. The session argument `-- world=vale world-rate=2` overrides this without changing player speeds, controls, animation rates or the engine time scale. The setting is configuration. Existing saves retain their tick and inventory format. The dedicated frozen CPU walk workload remains separate.

The [exported input probe](game/town/input_test.gd) used synthetic mouse and W/Shift events from Millwater's actual spawn, with no position resets on the measured path. Each leg lasted 180 physics steps. The [12 raw legs](results/m07/rates.json) include observed wall duration and rendered frames. Caps were 30, 60 and 120 FPS. Across both multipliers, all runs moved 6.60003 m walking and 15.89996 m running, with zero missing player cells. Measured rates ranged from 29.99 to 30.03, 60.00 to 60.03 and 120.00 to 120.07 FPS. Clock deltas were 180 at 1× and 360 at 2×. NPC digests agreed across all three caps at the same phase and multiplier. Wall intervals varied by up to one rendered frame. These are bounded tests on one machine.

## Replacing the frame-indexed teleport comparison

The old stress route consumed one position per draw. The 05 and 06 historical receipts remain intact but their missing counts do not establish relative performance. No streaming optimization was applied.

[One driver](tools/compare07.gd) loaded the verified 05 and 06 PCKs with their shared DLL using the same Godot 4.8 Windows console runtime. These measurements use original game resources and scripts with external instrumentation, not the standalone EXEs. The external script disables the embedded frame-indexed loop and asserts exactly one scene update per draw. An early trial with both drivers active was discarded. The installed correction uses the same [timed route](game/town/timed_route.gd) directly.

All six trials used [Radeon 780M OpenGL Compatibility](results/m07/renderers.txt), 1280 × 720, VSync disabled, two seconds of warm-up and 20 seconds of measured monotonic time. Each 10-second circuit interpolates the original waypoints and ends in six 100 ms teleport holds so 30 Hz can observe them. An independent [Python calculation](tools/paired07.py) checks every position, all twelve holds and exact interval coverage. Raw CSVs are named paired-VERSION-CAP.csv in results/m07.

A missing sample means the requested centre cell was unavailable **after** that frame's streaming pump. Unavailable time sums the following observed frame intervals for missing samples, clipping the final interval to the route duration. This estimates time presented without the centre cell. It is not a measurement of background load latency. Frame percentiles use full draw intervals.

| Release | Cap | Missing / samples | Unavailable ms | p50 ms | p95 ms | p99 ms | Peak ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 05 | 30 | 11 / 601 | 365.842 | 33.335 | 33.611 | 33.869 | 34.138 |
| 06 | 30 | 11 / 601 | 365.950 | 33.334 | 33.586 | 34.110 | 34.384 |
| 05 | 60 | 11 / 1,201 | 182.268 | 16.668 | 16.923 | 17.408 | 22.977 |
| 06 | 60 | 11 / 1,201 | 181.816 | 16.668 | 16.812 | 17.011 | 17.298 |
| 05 | 120 | 11 / 2,401 | 92.864 | 8.334 | 8.616 | 8.926 | 13.349 |
| 06 | 120 | 11 / 2,400 | 89.936 | 8.333 | 8.632 | 8.976 | 23.744 |

[Matched receipts](results/m07/paired.json) show no consistent 06 penalty. The 120 FPS peak was higher on 06. One trial per condition cannot establish statistical equivalence or resolve rare stalls. Treat the [current standalone hardware route](results/m07/hardware.txt) as a separate check. At 60 FPS it missed 11 of 1,201 samples for 182.704 ms with p99 17.105 ms. Both ordinary long walks crossed eight seams apiece with zero missing cells, stalls or lost ground.

## Additional gates

[Player regression](results/m07/release.txt) and [pacing](results/m07/pacing.json) covered first and third person walking and running. All eight crossings passed. [Physics](results/m07/physics.txt) reported no hits in 18,600 samples. [Edge regression](results/m07/edge.txt), [route audit](results/m07/oracle.json), [seven-day soak](results/m07/soak.csv), [replay](results/m07/life-replay.json) and [prior regressions](results/m07/acceptance.txt) are retained. The [unranked backlog](BACKLOG.md) and frozen software renderer remain unchanged.

[Package manifest](results/m07/build.json) · [Archive inventory](results/m07/archive.json) · [Installed retest](results/m07/after-smoke.txt) · [Before](results/m07/before.json) · [After](results/m07/after.json)

The post-cleanup installation passed physics, both sheet probes and the doubled clock probe. The logical workspace size measured under the same read permissions rose from 1,248,662,883 to 1,292,043,813 bytes (+43,380,930) before commit. The verified 06 archive and new test evidence account for most of the increase. Neither temporary comparison packs nor a staging build remain.
