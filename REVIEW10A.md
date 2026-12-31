# 10A independent review guide

Run [Play.cmd](Play.cmd) and then `Play.cmd beacon`. See [controls](PLAY10A.txt), [Kit instructions](AUTHORING.md), [contracts](ARCHITECTURE.md) and [reproduction](RELEASE.md). Keep the private package and receipts local.

## What to try

Open Lin's conversation before wearing anything. Equip the base and outer pieces through I. Check that the effective Reading of 3 unlocks the response while the earned value remains 1. Move the outer item to storage, then take it back. Lin's option should stay closed until the item is worn again. Try the second copy over the first. Save while dressed, remove a piece and reload. Finish the response with Lin nearby.

| Observation | The Herald's Office | Signal Watch |
| --- | --- | --- |
| Layer and upper piece | Wool coat and multi-slot cuirass | Sealed undersuit and visor |
| Carried equipment grams | 7600 → 4200 → 7600 | 3300 → 2050 → 3300 |
| Current / maximum Vitality | 70/70 → 70/80 | 70/70 → 70/80 |
| Upper piece condition | 80.50% | 80.50% |
| Offscreen Z in metres after displacement | 13 → 9.6 | 13 → 9.6 |

## Evidence in [results/m10a](results/m10a)

* **migrate09b.txt**, **label-only.json** and **ordinary-skill.json**. The released PCK and matching DLL reproduce the rejected Calligraphy label and missing Script reference. Fresh readers preserve the original bank state and graph, resume practice or perk purchases, and reject changed practice or XP rules. Both worlds run without an equipment model. The original 09B examples remain unchanged.
* **gear-cases.txt** records 481 checks including the ordinary skill transition, impossible threshold four, incorrect stat type, quantities, malformed records, rig masks, repeated cycles, swaps, ownership, split, drop, sale, retirement and interrupted write recovery. **native.txt** covers the MSVC analysis and sanitizer suite including overlapping layers, exclusive zones and large totals. **growth-kit.txt** and **growth-cases.txt** retain the faction and advancement prerequisite checks.
* **creation10a.txt** records first publication. **equipment-kit.txt** records reopening and editing. Compare **vellum** and **beacon** draft/play gear JSON and sheet/rig captures. **equipment-audit.txt** compares independent process outcomes except process ID. The probes use player input for selection, wearing, removal, locker transfer, quest response and save/load. The service tests call drop, sale, retirement and swaps directly. Streaming, displacement and clock advance are controlled test operations.
* **equipment-process.json** measures short rendered runs at 1280×720 on the Radeon 780M. **startup.json** and **windows-us.json** separate startup and subsequent frames on the inherited traversal routes. These figures do not measure a population-scale equipment workload.
* **accept.txt** retains early failed test attempts and subsequent reruns. An essential merchant rejected forced displacement, so the Kit examples use a movable weaver. The migration negative control originally paired two different simulations and missed a numeric tag. It now compiles the changed rules and tests both read and overwrite protection. The coordinated Kit regression was rerun serially following an editor DLL lock. Use the individual final receipts and release checks for results.

## Limits and ownership

The native resolver validates typed loadouts and computes effective values. The existing Sheets adapter still stages dictionary-based ownership and commits writes around the native projections and payment checks. It remains a single-threaded transaction boundary. Keep failure and conservation tests when moving more of that adapter into native records. No second equipment save or character is maintained.

Runner and Walker are separate compatible imports with a common bone convention. Attachments are rigid procedural pieces with possible clipping. No skinned clothing fitting, damage or physics drops. Dropped items share a recoverable location bag. Weight covers equipment archetypes, excluding older weightless inventory. Wearable items cannot split. A merged commodity no longer needs a separate stack ID. The visual test covers a local resident moving while unloaded, without a cross-region wardrobe scenario. Existing regional journeys have their own regressions. The editor currently supports two rig bindings and five anchors. New skeleton conventions require adapter work.

## Radeon 780M measurements

Eight first-process and repeat traversal windows at 1280×720 with a 60 FPS limit recorded 16.872–17.068 ms steady p95 after the first 30 samples. The largest subsequent frame was 53.408 ms. Second measured frames ranged from 31.142 to 67.430 ms. These include startup variability, without a forced OS cache flush. See windows-us.json for the per-route breakdown. The separate short Vellum and Beacon processes peaked at 291385344 and 296706048 working bytes respectively. Those runs include scene loading, input, captures and save checks.
