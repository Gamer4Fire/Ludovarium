# 07C review handoff

Parent `0b4df04`. Start [Play.cmd](Play.cmd) for Bellford. The private Windows executable is `Current/Ludovarium.exe` and the complete archive is `Releases/Ludovarium-07C.zip`. The EXE alone opens Alderwick. Use `Current\Ludovarium.exe -- world=uplands` to compare local and remote service. See [controls](PLAY07C.txt), [Kit workflow](AUTHORING.md#07c-recurring-work), [editor capture](results/m07c/network.png), [action contracts](REGIONAL07.md#07c-shared-actions-and-calendars) and [exact validation policy](ARCHITECTURE.md#07c-authority-and-exact-import).

## Independent review procedure

Use a separate copy with private dependencies. The [release procedure](RELEASE.md#milestone-07c-procedure) lists compiler and acceptance commands. The Python audit is independent of the native planner. Independent human review is still required.

1. Start with [98 codec checks](results/m07c/codec.txt). The harness reads all worlds, inserts a tiny fraction into both the original price field and its compiled assignment, checks duplicate and escaped keys and confirms valid decimal geometry. The disposable save test recomputes checksums, checks live and bank hashes, explicitly recovers generation one, checks both files again and retries a valid read. Challenge it with generation 2.5, schema 4.5 and a position over 1,000,000. Compare incomplete writes and damaged checksums with invalid signed payloads. Also see [legacy fractions](results/m07c/fractions.txt) and [network banks](results/m07c/network-banks.txt).
2. Check [07A rename and migration](results/m07c/network-kit.txt) and [07B migrations](results/m07c/migrate07b.txt). Archived PCKs and DLLs are checked against original digests and used as the writers. The new reader must match exact state mid-journey and after delivery, then write and read a new generation. Existing 05 and 06 [fixtures](results/m07c/migration.txt) remain active. Legacy saves retain their original capabilities. They are not converted to different authored worlds.
3. In the Kit select **Network**, choose a home, workplace and deadline, then preview the term and save and play it. The control replay also tries an invalid deadline, undoes it, toggles road closures with undo/redo, reopens designs and verifies label-only edits. No content was hand-patched for the demonstrations. Synthetic malformed inputs are confined to test directories or in-memory candidates.
4. Compare [Bellford station](results/m07c/bellford-station.json), [intercept](results/m07c/bellford-intercept.json), [late](results/m07c/bellford-late.json) and [intervention](results/m07c/bellford-interrupt.json), then repeat with [Uplands](results/m07c/uplands-late.json). The exported probes use streamed views, actual G, F5 and F9 input and explicit gate commands. At matching ticks observer-only state hashes and final records must agree. The intercept probe waits for an actual moving worker. The late probe starts with no streamed views. Each intervention purchases a meal, closes the remaining exit, then opens the direct route. A paid return is independently interrupted in the [continuity tests](results/m07c/continuity.txt).
5. Recompute [daily accounts](results/m07c/daily-audit.json) from the authored purses and receipt history. Compare every worker's return address, day, payment, food, unique item and balance. Check each scheduled service tick for proximity, attendance and atomic transfer using the continuity probe. Its additional cases exhaust a courier's food, try a remote purchase and forged range, and verify the reserved parcel still changes hands exactly once.

| Baseline | Worker shifts | Paid | Insufficient funds | Worker homecomings | Unique sales | Events |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Bellford | 7 | 4 | 3 | 7 | 1 | 681 |
| Uplands | 14 | 13 | 1 | 14 | 0 | 707 |

Bellford has one additional courier homecoming in the Kit forecast. Rue starts with 27 coins, buys the parcel for 9, pays Wren four wages of 4 and retains 2. The purchase command spends one player coin for one spare meal. It cannot select a reserved item by overloading an identifier. In Uplands Ira commutes to Beacon Hill and Dax works at Mere. Both return to assigned berths. The blocked-return experiment closes the home road one tick before Ira earns a wage. The actor waits after payment, persists across restore and returns by the direct road without a duplicate wage.

## Seven-day feasibility measurements

Ryzen 7 8845HS, Radeon 780M, Godot 4.8, 604,800 world ticks and five named actors per map. [Raw day boundaries and timings](results/m07c/weekly.json) include each digest, duration, validation time, engine heap and snapshot length. Process CSV files sample Windows CPU times, working set and private bytes at roughly 25 ms intervals. Windows process user plus kernel time includes startup and shutdown. The elapsed advance timers exclude startup, serialization and hashing. Engine static memory and working set measure different things. A single run per configuration is indicative only.

| Map and advance size | Calls | Advance time | Process CPU time | Peak working set |
| --- | ---: | ---: | ---: | ---: |
| [Bellford, one day](results/m07c/week-bellford-86400-process.csv) | 7 | 6.980 ms | 250.0 ms | 106.6 MiB |
| [Bellford, 60 ticks](results/m07c/week-bellford-60-process.csv) | 10,080 | 137.0 ms | 406.3 ms | 106.8 MiB |
| [Bellford, one tick](results/m07c/week-bellford-1-process.csv) | 604,800 | 7.821 s | 8.031 s | 106.4 MiB |
| [Uplands, one day](results/m07c/week-uplands-86400-process.csv) | 7 | 7.341 ms | 328.1 ms | 106.5 MiB |
| [Uplands, 60 ticks](results/m07c/week-uplands-60-process.csv) | 10,080 | 134.0 ms | 406.3 ms | 106.9 MiB |
| [Uplands, one tick](results/m07c/week-uplands-1-process.csv) | 604,800 | 7.942 s | 8.125 s | 106.7 MiB |

A day-sized call skips idle time and emits one projection. Per-tick calls include the native bridge and projection 604,800 times. The two modes agree at all seven boundaries. The exported baseline banks are 80,328 and 81,670 bytes. Harbor's disabled check reaches tick 86,400 and 167 local commits with neither a region service nor a regional state field. The setup and advance branches omit the region entirely.

## Additional evidence and limits

* [Compiler checks](results/m07c/native.txt) exercise both native suites with MSVC warnings as errors, static analysis and AddressSanitizer. Sanitization covers the standalone domain code. The Godot bridge and host are verified through integration tests. [Legacy debt](LEGACY.md) remains explicit.
* [Historical replay](results/m07c/life-replay.json), [soak](results/m07c/soak.csv), [inventory](results/m07c/items.txt), [identity](results/m07c/identity.txt), [geometry](results/m07c/oracle.json), [07A audit](results/m07c/audit.json), [07B audit](results/m07c/network-audit.json), [clock](results/m07c/rates.json), [frozen profile regression](results/m07c/acceptance.txt) and [hardware benchmarks](results/m07c/hardware.txt) retain their separate workloads.
* The term is finite. No unlimited journal, background economy, automatic stock replenishment or starvation model is claimed. Calendar actors can trade spare meals with the player. This is not a general barter interface. Old settlement-specific offer discovery, grid pathfinding and the historical 07A itinerary adapter remain. Current graph actors can overlap near a plaza. The two-boundary traversal below tests an open physical route, not every possible town layout.
* No demographic, household, long-history or full Mod Manager work was added. The CPU renderer, licensed source boundaries and unranked backlog remain intact. Existing local edits to game/project.godot and game/art/coffer_grain.png.import are excluded from the commit.

## Exported traversal and release

[Traversal measurements](results/m07c/traversal.json) used Radeon 780M OpenGL Compatibility at 1280 x 720, VSync off, capped at 60 FPS. Each input run covered 15.03 m walking and 30.03 m running through two boundaries. Both averaged 60 FPS with no missing ground or frames over 33 ms.

| Raw frames | Walk p95 ms | Run p95 ms | Worst ms | Windows CPU seconds including startup | Peak working set bytes |
|---|---:|---:|---:|---:|---:|
| [Bellford](results/m07c/bellford-frames.csv) | 16.919 | 16.944 | 17.937 | [5.969](results/m07c/travel-bellford-process.csv) | 267550720 |
| [Uplands](results/m07c/uplands-frames.csv) | 16.897 | 16.971 | 17.693 | [5.578](results/m07c/travel-uplands-process.csv) | 266985472 |

The release engine reports zero for static memory, so use Windows process samples for memory. The separate [teleport stress test](results/m07c/teleport.csv) recorded 11 missing samples of 1201 and 182.584 ms unavailable in 20 seconds, with p95 frame time of 16.843 ms.

[Installed replay results](results/m07c/after-smoke.txt), [package hashes](results/m07c/build.json) and [archive inventory](results/m07c/archive.json) cover the release handoff. Logical project size went from [1,432,525,358 bytes](results/m07c/before.json) to [1,490,722,726 bytes](results/m07c/after.json) at cleanup, including retained archives. The frozen CPU build remains 162,708,619 bytes.
