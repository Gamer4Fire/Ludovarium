# 07A · The Brindle road

Base `f2c42fa`. Private Windows x64 prototype. [Play.cmd](Play.cmd) opens the new world. The current executable is Current/Ludovarium.exe and the private ZIP is Releases/Ludovarium-07A.zip. Extract the entire ZIP. The executable without arguments retains the historical Alderwick start. [Controls](PLAY07A.txt) · [Architecture](ARCHITECTURE.md) · [Reproduction](RELEASE.md)

![Brindle departure plaza](results/m07a/road-market.png)

## Play the journey

You start behind Iven in Brindle. Press Tab for the clock, recent history and balances. At 60 simulation ticks per second Iven sets out at tick 1,025 and passes the gate at 1,200. Follow the road to see the trip, or hold Shift and run ahead. At tick 2,100 the courier is 36 m along the 120 m gate-to-gate route. Iven reaches the far gate at 4,200, meets Perrin at 4,375, sells the Sunstone at 4,435 and moves to rest at 4,560.

- E near Iven inspects without changing time or plans. T while traveling requests a 150-tick stop.
- Reach the centre barrier ahead of Iven, stand clear of the threshold and press E. Approach from the far side to open it again. The courier waits a metre short and the gate also blocks the player. The ETA is recalculated when passage resumes.
- Use a spare slot. F5 during travel, let the courier continue, then F9. Check the restored tick, current position and later receipt. F8 writes a local trace for inspection. Restart to begin a fresh trip. This itinerary runs once.
- F6 switches worlds. Westhaven and Millwater keep their autonomous resident behavior and inventory workflows. These are separate saves. Both new towns share one save and a common timeline.

## Make another pair in Road studio

![Construction Kit road map and schedule](results/m07a/studio.png)

Open game/project.godot in Godot 4.8 with the native extension built. Select **Construction Kit → Road studio**. No source or JSON editing is required.

1. Choose **New**. Enter a fresh lowercase world ID, for example `estuary`. Give the towns different names. Use letters, digits and underscores, beginning with a letter.
2. Click five positions on the map, moving west to east. The active marker advances automatically. The eight divisions are 24 m streamed cells. Select a marker again to move it. Use **-1 m** and **+1 m** for precision. The review layout uses 29, 36, 96, 156 and 163 m for the west plaza, west gate, road barrier, east gate and east plaza. Leave at least six metres between each plaza and entrance and five metres between gates and the central barrier.
3. Choose **Connect road**. Assign a roof colour, named merchant and shift start independently for each town. Choose a courier, origin, departure tick, unique consignment, service duration, price and merchant funds. The opposite post is the buyer. The preview reports gate distance, expected admission and sale time. Choose East to reverse the journey.
4. **Validate** checks IDs, assignments, ability to pay, shift timing, references and swept paths. Try a price higher than the purse. Undo the error, redo to reproduce it, then undo again. Road studio history covers the active draft. It is cleared by New or reopening.
5. **Save world** publishes the world, eight cells, entry scene, pack and item catalog. **Save & play** opens the generated scene. To revise it, select that world in the Kit, reopen Road studio and choose **Open selected world**. If another tool changed the generated files, publish a new world ID to preserve those changes. Changes to pack content may require a fresh save slot.

The [rendered Kit test](results/m07a/studio.txt) drove actual field, button and map input signals. It verified rejection, undo/redo, reverse delivery, reopening, precise marker correction and the editor's running-playtest flag. The fixture was generated through those controls. The test is automated. It does not replace usability feedback from another author. Publication checks and stages the generated files before replacing each file. It is not an atomic multi-file filesystem transaction. Runtime saves use the separate transactional bank service.

## What the audit verified

The [independent Python audit](tools/audit07a.py) reads the authored pack and raw samples, without importing Godot or the native library. It derives boundary ticks from distances and speed, checks sequence and positions, compares expected ownership and cash at each observation, and matches bound node handles against visible cells. It also compares entire final logical dictionaries and common intermediate hashes.

| Run | Gate departure | Admission | Sale | Evidence |
| --- | ---: | ---: | ---: | --- |
| Destination always observed | 1,200 | 4,200 | 4,435 | [26 samples](results/m07a/destination.json) |
| Interception, save/load and churn | 1,200 | 4,200 | 4,435 | [226 samples](results/m07a/intercept.json) |
| First visit after delivery | 1,200 | 4,200 | 4,435 | [No cells before first visit](results/m07a/late.json) |
| Road closed at 2,100, reopened at 2,825 | 1,200 | 4,350 | 4,585 | [Wait begins at 2,675](results/m07a/blocked.json) |
| Explicit request at 2,100 | 1,200 | 4,350 | 4,585 | [150-tick pause](results/m07a/pause.json) |

The first three runs agree at 26 logical sample ticks, including the contact at 2,100 and the fractional road position at 2,107. Each has one departure, arrival, sale and 15 total events through tick 4,800. Iven's coins rise from 3 to 12, Perrin's fall from 24 to 15, and Orla keeps 24. The same unique consignment changes hands once. No named resident or item is created by streaming. The intercept trial recorded 100 unload and return cycles, 405 cell evictions and 103 sequential courier view handles. At most one was bound at any observation. [Audit report](results/m07a/audit.json)

The [fresh-process test](results/m07a/restart.txt) saved at 2,107 and interrupted the next write. A new process recovered the original position, participant records and queue, then reached the same final hash. [Scene-free checks](tools/region07a.gd) also test blocked entrances, waiting save/restore, occupied gate denial, snapshots on either side of sale and rejection of inconsistent money, identity, position, ETA, commands and history. The [corrupt-bank test](results/m07a/recovery.txt) injected eight checksummed invalid latest generations. Load and overwrite were refused without changing either bank or the active simulation. A replayed command is ordered after already-due events at that tick. The prototype caps accepted commands at 512 per journey world.

Actual mouse and WASD input crossed five cell seams with no unavailable player cells and arrived before Iven at all three [30](results/m07a/walk-30.txt), [60](results/m07a/walk-60.txt) and [120](results/m07a/walk-120.txt) fixed FPS settings. These runs use headless Godot. [Rendered movement and clock tests](results/m07a/rates.json) cover the exported Millwater controller at both clock multipliers. [Hardware routes](results/m07a/hardware.txt), [frame pacing](results/m07a/pacing.json), [previous save migrations](results/m07a/migration.txt), [inventory](results/m07a/items.txt), [identity](results/m07a/identity.txt), [physics](results/m07a/physics.txt), [navigation](results/m07a/oracle.json) and the [legacy soak](results/m07a/soak.csv) are retained separately.

## Small-fixture measurements and limits

[Raw timing and memory](results/m07a/regional.txt) cover one authored eight-cell world with three people and one delivery. In a scene-free run, advancing 4,800 ticks in one call took 110 μs median and 164 μs p95 across 100 initialized replicas. Advancing one tick per call took 14,051 μs total in the separate batch test. Timing includes native dispatch and the GDScript call boundary, excluding world setup and rendering. The end-state JSON occupied 4,579 bytes before wrapping it in a save envelope. Holding 100 simulations increased Godot's static memory counter by 165,959,664 bytes, about 1.58 MiB per replica including each full navigation grid. This is neither total process memory nor an estimate per NPC.

The scope is one straight road, three gates, two merchants, one courier, a scheduled transaction and a final rest. Each town has separate settings within a common blockout template. There is no general road network, independent merchant AI in this new itinerary, route detour, dynamic crowd negotiation on the road, multi-caravan market or daily repetition. The log and inventory record the exchange without a bespoke sale animation. An unmet gate condition waits for reopening. An ineligible sale records a refusal. Older worlds create no regional scheduler. No optional demographic, household, trade-policy, production, migration or long-history module runs. There is no aggregate benchmark result.

The approved boundary for future anonymous activation requires an identity **before** any interaction or collision can be enabled. Allocate through a deterministic logical event with a conserved census and property transfer. Bind the view only after commit. Never reroll an encountered person. Aggregate first visits and century-scale testing remain deferred for independent review.

[Build hashes](results/m07a/build.json) · [Archive receipt](results/m07a/archive.json) · [Installed checks](results/m07a/after-smoke.txt) · [Before](results/m07a/before.json) · [After](results/m07a/after.json)

The [native build receipt](results/m07a/native.json) records the compiler completion and DLL digest. Installed checks after cleanup matched the late and blocked final dictionaries. Both legacy long walks crossed eight seams each without missing cells, stalls or lost ground. The separate 60 FPS timed teleport test recorded 11 missing samples of 1,201 and 182.735 ms unavailable. The four rendered input trials averaged 60 FPS with p99 frame times from 17.026 to 17.626 ms.

The verified 07 review ZIP moved to Archive. The release process preserved loose evidence, backed up the root SCons cache and retired verified temporary and old extracted builds. Logical workspace size under the same read permissions before commit rose from 1,293,834,895 to 1,338,293,086 bytes (+44,458,191). The stable launcher is Play.cmd and the only current distribution ZIP is Releases/Ludovarium-07A.zip. Private source assets and generated build files are excluded from the source checkpoint.
