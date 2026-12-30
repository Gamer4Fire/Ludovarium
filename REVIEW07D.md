# 07D review handoff

Parent `89eb73a`. Launch [Play.cmd](Play.cmd) for Fairwater or run `Current\Ludovarium.exe -- world=ridgeway`. With no arguments the EXE opens Alderwick. The complete private build is `Releases\Ludovarium-07D.zip`. See [controls](PLAY07D.txt), [Kit walkthrough](AUTHORING.md#07d-continuing-calendars), [state contract](REGIONAL07.md#07d-persistent-calendars) and [release procedure](RELEASE.md#milestone-07d-procedure).

## Reproduction and challenge cases

* Start with [the authority probes](results/m07d/authority.txt). Buy a meal from Bellford's courier. The direct transfer from player into the bed now returns false. Check the player's food, bed stock, wallet, parcel, bank hash and replay after one tick. Repeat in Fairwater and move cash and food through the personal locker. Illegal destinations, settlement calls, fractional amounts, overdrafts, reserved cargo and oversized commands must fail without mutation. Test both the shared API and G, K, L, Shift+K and Shift+L.
* [Native checks](results/m07d/native.txt) exercise 90 successive midnight boundaries with analysis and AddressSanitizer on the standalone C++ targets. The Godot host itself is unsanitized. [Adversarial driver](tools/season07d.gd) tests malformed resealed images, invalid tails, command limits, interrupted compaction writes and recovery of a previous generation. Prior [exact codec](results/m07d/codec.txt) and [bank checks](results/m07d/network-banks.txt) remain applicable.
* Use [07A](results/m07d/network-kit.txt), [07B](results/m07d/migrate07b.txt) and [07C](results/m07d/migrate07c.txt) writer receipts. The old PCKs and DLLs are hash-checked before use. Original saves remain on their resolved layouts and calendars. A finite world keeps its old stopping rule. Continuing schedules are an explicit Kit choice.
* Compare the Kit preview, saved layout and runtime. The Kit test drives two new maps, invalid schedules, undo/redo, rename, round trip and immediate play. Fairwater has one commuter and one single-delivery courier. Ridgeway has one commuter and one local worker. The third market is independent. [Editor capture](results/m07d/network.png).
* Compare the 90 end-of-day hashes for daily advances, 137-tick partitions, an exported observer following the traveler and an exported observer absent until the end. Direct runs restart in new processes while blocked on day 31 and moving on day 61. Idle and intercepted runs share interventions. The exported observer saves and restores in transit and verifies physical bindings. [Independent audit](tools/audit07d.py) rebuilds postings and unique ownership from pack seeds and checks every day. The disabled Harbor run in [weekly measurements](results/m07d/weekly.json) executes local work without a region.
* Check [movement and clock](results/m07d/rates.json), [pacing](results/m07d/pacing.json), [legacy route probes](results/m07d/hardware.txt), [07A comparison](results/m07d/audit.json), [07B comparison](results/m07d/network-audit.json) and [07C comparison](results/m07d/daily-audit.json). Teleport stress is separate. It recorded 11 missing samples out of 1,200 and 182.252 ms unavailable. Both ordinary legacy walks recorded eight seams without missing ground or stalls.

## Limits

The holder of a valid personal locker can use it anywhere. Arbitrary regional gifts, general barter, new item crafting and site deposits remain unsupported. External command replay covers at most one day in continuing worlds. The finite transaction receipts survive rollover, while movement details and the individual sequence of locker deposits expire after a day. The save seal detects changes but cannot authenticate a malicious rewrite of all state. The 90-day layouts do not establish maximum graph capacity or economic sustainability. No demographics, production, households, century runs or Mod Manager features were introduced. The user edits in game/project.godot and game/art/coffer_grain.png.import remain outside the checkpoint.

## Results on the Ryzen 7 8845HS / Radeon 780M

[Audit summary](results/m07d/season-audit.json) and raw logs for [Fairwater daily](results/m07d/fairwater-86400.json), [Fairwater 137 ticks](results/m07d/fairwater-137.json), [Ridgeway daily](results/m07d/ridgeway-86400.json) and [Ridgeway 137 ticks](results/m07d/ridgeway-137.json) cover 7,776,000 ticks per run. Timings sum advancement and projection across three processes, excluding bank I/O and startup. Windows peak working set includes Godot. Size figures refer to serialized bytes for these ASCII fixtures. Save/load columns are medians of 90 daily samples in the larger-step run.

| Layout | Returns | Paid | Shortfalls | Daily / 137-tick simulation ms | Max working set bytes | Save / load ms |
|---|---:|---:|---:|---:|---:|---:|
| Fairwater | 90 | 4 | 86 | 97.511 / 881.180 | 116219904 | 20.694 / 8.368 |
| Ridgeway | 180 | 14 | 166 | 100.868 / 863.267 | 116772864 | 20.806 / 8.661 |

All 90 daily hashes matched for each layout across both partitions and both exported observation patterns. Three closures produced blocked decisions per layout. The evidence checks the event before reopening since a waiting worker can sleep after finding no route. Purchase coordinates must match across runs because they are journaled commands. Fairwater kept 108 coins and accounted for 26 meals including 25 eaten, one stored and one unique parcel sold exactly once. Ridgeway kept 108 coins and accounted for 42 meals including 41 eaten and one stored.

| Layout | Checkpoint bytes day 30 / 60 / 90 | Detail bytes at each of those dates | Largest bank bytes | Worst synchronous save ms |
|---|---|---:|---:|---:|
| Fairwater | 812 / 812 / 810 | 8819 | 19084 | 35.090 |
| Ridgeway | 1206 / 1206 / 1204 | 9145 | 17568 | 73.438 |

Synchronous saves can exceed a frame budget. [Rendered traversal](results/m07d/persistent-traversal.json) measured input separately at 1280 by 720, 60 FPS cap with VSync off. Both layouts averaged 60 FPS, 15.03 m walking and 30.03 m running with two boundaries and no unavailable ground. Walk/run p95 was 16.889/16.876 ms in [Fairwater](results/m07d/fairwater-frames.csv) and 16.866/16.851 ms in [Ridgeway](results/m07d/ridgeway-frames.csv). Release engine static-memory counters are unavailable. Use the Windows process CSVs. No throughput claim for populations beyond these five named people per layout.

## Release

[Pre-work](results/m07d/before.json) and [cleanup](results/m07d/after.json) inventories measured 1,494,312,905 and 1,553,147,166 logical bytes under the same permissions, a net increase of 58,834,261 bytes. Archive grew by 46,424,162 bytes including the verified 07C ZIP and temporary native build evidence. Retained additional receipts account for most of the remainder. The frozen CPU profile was 162,708,619 bytes in both inventories. Current is the only extracted live game. [Package digests](results/m07d/build.json), [archive record](results/m07d/archive.json), [root launcher](results/m07d/root-launch.txt), [installed launcher](results/m07d/installed-launch.txt) and [post-cleanup checks](results/m07d/after-smoke.txt) cover the release. Earlier regression workloads ran before the final sheet hint and exported test-driver refinements. The final candidate and installed release both repeated the new and historical journey comparisons. Independent human review is pending.
