# Milestone 03.1 · Independent review

Base commit `3da7330`. The runtime still uses the Milestone 03 native WorldIndex, WorldLedger and SaveCommit. The new authoring, launch, import and persistence work needs no native rebuild on this workstation.

## Play and inspect

Extract Ludovarium-031.zip with the DLL, PCK and notices beside Ludovarium.exe. For the third world, run `./Ludovarium.exe -- world=salt`. F6 advances through the sorted manifests and discards unsaved session state. Move with WASD, orbit with Q/R, interact with E, pick a slot with 1–3, save with F5 and restore with F9. Use an unused slot for review. The [software profile](CPU.md) and earlier builds stay frozen. Avoid using an older executable to save over upgraded slots.

| Check | Review evidence |
| --- | --- |
| General launch | [Exported test](results/m031/release.txt) starts Salt Garden, drives the F6 handler through all three worlds and returns to Salt Garden. Both 24 m tiles load. The actor, speed, placed mesh and material are probed in the export. |
| Saves | Schema 2 migrates to 3. The test changes an override without a version bump, bumps a version, removes an instance, breaks a dependency, reverses order and changes world. Both generation hashes and the destination ledger must remain unchanged on refusal. Restoring the original content recovers the flag and clock. |
| Asset revision | [Revision receipt](results/m031/revision.json) measures the imported mesh after each source change. Inspect the six shared placements in [the pack](game/packs/salt.json) and the separate [material wrapper](game/kit/cairn.tscn). |
| Camera | Compare the [old view](results/m03/alder.png) with [the new one](results/m031/alder.png). The gate headers now have collision. A swept sphere shortens the camera boom before the lintel enters the foreground. Test near both gates by orbiting with Q/R. Collision-free decorations can still enter the view. |
| Regressions | [Headless tests](results/m031/acceptance.txt), [hardware walks](results/m031/hardware.txt), [separate teleport test](results/m031/teleport.csv), [Glass Reach](results/m031/glass.png) and [Salt Garden](results/m031/salt.png). |

## Create another world

1. From the root run `python tools/new_world.py orchard "Orchard"`. A new ID is required. The command creates a launch scene, a world manifest and an empty pack requiring core. It shares the Glass Reach cell palette initially. The optional `--template` selects another world manifest. Work in a scratch copy if the extra world should stay out of release exports.
2. Edit game/worlds/orchard.json. Keep the save prefix unique. Set the grid, spawn, row-major labels, lighting and player. The player scene needs a Node3D root and AnimationPlayer with the configured idle and walk clips. Speed is in metres per second. Height and radius describe the capsule, independent of mesh scale. Use compatible models with feet at the origin and matching forward axis.
3. For unique scenery, duplicate the static cell scenes into a new project directory and update the cells path. Use X_Z.tscn filenames. Open or restart the Godot editor so the Construction Kit discovers the manifest. Select the new world, then edit placements as in the [kit guide](AUTHORING.md). Validate and choose **Play world**. Re-export with the Alderwick preset to a new build folder. The preset name and default Alderwick startup preserve the previous launch workflow.
4. Salt Garden used this scaffolding followed by authored scenes and JSON. It uses the same player rig with a different speed, an original jade marker, a keeper, a coffer and a gate. Its ID appears in test fixtures and content, without a runtime dispatch branch.

## Compatibility policy

Every authored pack has a positive integer version. Bump it for a release. The save payload includes the world ID and an ordered list of pack IDs, versions and SHA-256 digests of sorted-key pack JSON. The order comes from the native dependency resolver. Formatting and key order alone do not count as changes. Array order matters. Scene and mesh bytes are outside that fingerprint, allowing a visual revision at a stable path. Authors must bump a pack version for behavior-changing changes outside its JSON.

Read and write both check the newest valid generation before touching the ledger or staging file. A different signature blocks that slot, including cosmetic pack JSON edits. Restore the original pack set or use another slot. A missing required dependency prevents the world from opening. No automatic deletion, remapping of ambiguous IDs or fallback to an older compatible generation occurs on a mismatch. Legacy schemas lack pack identity. They use the existing slot and legacy flag migration and acquire identity on the next successful save. Their original content set cannot be reconstructed.

## Repeat the revision and tests

With the Godot editor closed and the original local dependencies, approved private assets and notices available, run `python tools/accept031.py --walk`. Set GODOT03 to override the 4.8 console executable. The script deliberately cycles the approved cairn revisions, ends on revision 2, runs editor and regression checks, exports m031-build, exercises disposable saves, captures all three scenes and reruns the hardware routes. Omit --walk for the shorter run. The --hardware option alone rechecks an existing export and captures its views.

For a manual revision, use `python tools/revise.py rollback` or `python tools/revise.py apply` and reimport in Godot. The [manifest](fixtures/revisions/manifest.json) pins normalized source hashes. The adapter stages a closed triangle OBJ, checks indices, area, paired edges and bounds, rejects unknown local geometry, then atomically replaces only the mesh source. A bad index is a negative test. The original and revised source files stay available. Reimport keeps the resource path, .import settings, wrapper and placement IDs. The original 1.6 m and revised 2.4 m forms share a conservative authored box. This adapter covers the demonstrated static mesh format. The separate owned GLB admission pipeline retains its existing review restrictions.

This build is for local review. The proof uses licensed assets. A shipping product still needs a distribution inventory and appropriate rights for its included assets.
