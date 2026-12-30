# Milestone 06 · Character and item foundations

Base `b7a88bb`. [Play.cmd](Play.cmd) launches Westhaven. The installed binary is Current/Ludovarium.exe and the private distribution is Releases/Ludovarium-06.zip. Extract the complete archive. The standalone EXE starts Alderwick. [Controls](PLAY06.txt) · [Release procedure](RELEASE.md) · [Unranked playtest notes](BACKLOG.md)

## Five-minute review

1. Launch Westhaven and select a spare slot. Press I. Tidelands uses Might, Will, Lore and Sailing. The player starts with 70 Vitality and 43 Mana. Find the Moon seal and six Saffron in the inventory.
2. Press R to deposit the seal in the personal locker. Save with F5, withdraw with R and restore with F9. The same unique ID should return to the locker. Close the sheet with I.
3. Collect a meal with G at an available shop. Check its count on the sheet, share it with a nearby resident using G and check again. Tab shows the residents. F8 exports the live snapshot.
4. F6 cycles worlds and discards unsaved changes. In Millwater, Afterfall uses Grit, Focus, Repair and Survival. The player starts with 66 Stamina and 35 Filter capacity. Repeat the locker test with the Survey meter. The historical non-simulated worlds have no sheets.

## Author without rebuilding native code

Open game/project.godot in Godot 4.8. Choose harbor or vale in Construction Kit and open **Actors & items**. The left pane edits a complete RPG catalog. **Validate & preview** calculates starting values in an isolated simulation. Select the player, a resident, facility or bag to inspect its resolved records. **Inspect F8 snapshot** loads the last local snapshot for a matching pack. **Publish records** validates again, checks for external edits and atomically replaces the sidecar. Use a scratch copy for experiments. Existing saves with another catalog digest are protected against reading and overwriting.

Try changing the player's Might from 10 to 11 in the harbor preview. Vitality rises from 70 to 75. Change the local parts limit to 5 and validation rejects the six-unit starting stack. Reopen to discard uncommitted changes. The editor import command uses this same publish path. It refuses to overwrite divergent local edits. The checked-in recipes are reproducible authoring inputs, while the files under game/packs are the runtime source.

| Record | Contract |
| --- | --- |
| [Fantasy](game/packs/harbor.rpg.json) and [post-apocalyptic](game/packs/vale.rpg.json) | One schema-1 sidecar per simulation pack. A new living pack without a sidecar gets a basic settlement template. |
| attributes, skills, actors | Integer defaults and per-actor adjustments keyed by permanent actor ID. The player ID is player. |
| derived, pools | Base plus weighted stat terms. Pool maxima must be positive. Current values persist. Stat changes recompute maxima and clamp current amounts. No script evaluation. |
| layers | Ordered versioned definition groups. A new item belongs to its layer namespace. Replacement requires an explicit override of an existing ID, retaining its fixed slot and unique/stackable category. Both examples override the parts limit from 6 to 8. |
| containers, instances | Each actor and facility has a bag. Extra bags name their owner and general stack capacity. Instances identify a definition, bag and count. Limit 1 means individually tracked. Splits allocate persistent IDs and consolidation retires exhausted stacks. |
| food, cash | Reserved stack slots use the original actor, facility and player fields directly. These slots do not consume general stack capacity. Shop purchases preflight both goods and payment, wages use the employer balance, and gifts and consumption use the same slots. |

[Service](game/life/sheets.gd) exposes inspect, change and owner-authorized transfer. The settlement path is internal to [simulation](game/life/sim.gd), which checks access, contact, staffing and reservations. Ownership follows the destination bag. Generic transfer requires authority over the source. A recipient can accept a gift. Transfer is atomic within the single-threaded simulation. Save durability begins at explicit save. The schema-4 extension contains a catalog digest, stats, resource values, stack map and split counter. A legacy save without the extension seeds new records once on migration while retaining its original balances. Mismatched catalogs require the original data or a fresh slot.

## Evidence

- [Before](results/m06/edge-before.txt) and [after](results/m06/edge.txt) show the exact thin wall, two offset obstacles and a clear near miss. The doubled grid represents each full cardinal edge by an intermediate node, with perpendicular turns disabled between vertices. The obstacle test intersects the whole segment with the expanded rectangle. [Regression](tools/edge06.gd) also checks the return direction, swept distances, in-flight steps and cached saved routes.
- [88 checks](results/m06/items.txt) cover both catalogs, formulas, permissions, splitting, merging, duplicate ownership, failed payment, capacity, interrupted writes, restore, changed overrides and synthetic legacy envelopes. [Kit receipt](results/m06/kit.txt) and [exported input](results/m06/exported.txt) show both examples.
- [Independent route analysis](results/m06/oracle.json) covers 2,880 segments and 27 crossings. [Physics](results/m06/physics.txt) covers 18,600 sampled capsules with zero hits. [Replay](results/m06/life-replay.json), [seven-day soak](results/m06/soak.csv) and [regression suite](results/m06/acceptance.txt) preserve the autonomy and CPU-profile checks.
- [Input](results/m06/release.txt) and [pacing](results/m06/pacing.json) cover first/third person walking and running on the Radeon 780M. Each averaged 60 FPS capped, with p99 frame times of 16.965–17.130 ms. [Hardware routes and separate teleport stress](results/m06/hardware.txt) retain the longer trials. Both ordinary routes crossed eight seams each with zero missing cells, stalls or lost floor. Teleport missed 325/2,400 samples versus 106/2,400 in the archived 05 run. This is an observed regression in the stress receipt. The cause has not been isolated.
- [Build hashes](results/m06/build.json), [archive receipt](results/m06/archive.json), [installed checks after cleanup](results/m06/after-smoke.txt), [before](results/m06/before.json) and [after](results/m06/after.json) record the local release. Size snapshots use the same workspace read permissions and include visible hidden folders before the checkpoint commit. Logical size rose from 1,204,274,990 to 1,247,077,551 bytes (+42,802,561), including the additional retained archive and new evidence. Only the current release and frozen CPU experiment remain extracted.

## Boundaries

The two examples demonstrate rule differences in existing settings. The character display is a compact review overlay. R tests the first unique item against a logical personal locker accessible anywhere. There is no drag-and-drop interface, equipment, nested storage, combat, stamina drain or quest expansion. Navigation remains single-storey and conservative around corners. Evidence is automated on one machine. The editor import and preview paths were exercised programmatically, with no manual GUI or independent human sign-off claimed.
