# 08D | Independent review guide

Base 54af49b. Private Windows release. Open [Play notes](PLAY08D.txt), [Kit workflow](AUTHORING.md), [contracts](ARCHITECTURE.md), [reproduction](RELEASE.md) and [raw evidence](results/m08d/). Keep the working project, private source models, captures and executable on authorized machines.

## Challenge the identity fix

* Compare before-reuse.txt with identity08d.txt. A disposable editor ran the reported deletion, publication, reopen and replacement on both legacy locations. The first run reproduced suffix 2 on unrelated cargo. With the fix the next IDs were harbor:hawthorn_46 and harbor:nadir_40. A separate reader process challenged an explicit resurrection and a stale quest reference before making the new placement. The writer also exercised undo, publication and redo of deletion. The original checked-in 08C locations remain schema 1 so reviewers can try migration.
* migrate08c.txt records the verified original archive writer and new reader. These tests use the archived PCK and DLL to grant the pass and open the gate. The new reader uses an editor-migrated copy, compares logical hashes, then saves and reads again. No user bank is used. See cases.txt for fractional, missing, exhausted and excessive allocation states, duplicate identities, invalid yaw and scale, malformed tint, spawn obstruction, incompatible scenes and rotated edge clearance.
* A legacy file cannot reveal a deleted suffix beyond the maximum ID still present. The editor reserves gaps below the known maximum. Future publication carries the high-water mark, including the highest deleted ordinal. Undo restoration is session-scoped. Content changes can make a save incompatible. There is no speculative remapping of deleted content.

## Inspect the Kit and the runtime

The private source adapter reads the owned Synty Farm and City ZIPs with Blender. The generated GLBs retain the converted mesh and texture slots. See sources.json for source paths within the licensed packages, hashes and triangle counts. The local Walker rig comes from the previous admission workflow. The two settings inherit the local district service and schedule framework. Their newly allocated actors, props, containers, layouts and dialogue links were authored through the Kit. The automation uses the same palette selections, projected clicks, property actions, graph controls, admission and publication services as the visible tools. A rerun on published locations exercises reopen and revision. A clean workspace without the two new documents and catalogue exercises creation.

Compare windfall-draft.json with windfall-export.json. Two stable containers use a shared apple definition. One is tinted. The staged revision changes the texture variant and geometry. The Kit refuses an incompatible tower, applies the revision, rolls back, reapplies it and checks the location file digest. The export audit compares both IDs, tints, links and source hashes. Last Mile uses a separate set of materials, two bins, palm scenery, shops and obliquely rotated taxis. Review library.txt and the corresponding captures.

* [Asset inspector](results/m08d/library.png)
* [Windfall canvas](results/m08d/windfall-editor.png) and [export](results/m08d/windfall-export.png)
* [Last Mile canvas](results/m08d/lastmile-editor.png) and [export](results/m08d/lastmile-export.png)

The probes position the character for controlled interaction, exercise dialogue and container access, sweep a gate, compare collision transforms, restore saved flags, and separately drive forward input. They do not establish that every NPC schedule or player path is solvable. This is automated coverage, not an independent usability review.

## Limits

Use trusted imported project resources. The review exercised binary glTF and compatible Godot scene inspection. Separate text glTF files with external resources use the importer and bounded project dependency checks but were not independently exercised in the two published examples. The static adapter uses one box per solid. It does not infer portals or hollow interiors. The animated character preview uses a standard proxy and existing clip names. Containers persist inspection flags and do not implement a new loot economy. Material records map slots to imported appearance with optional instance tint. They have no reaction or destruction logic. Layered floors, stair links, terrain and general navigation are separate roadmap work.

The first legacy export ran while the new identity script was being introduced and could not load the script. A later editor check caught an unsupported PackedStringArray method. Both failures were fixed and affected phases rerun. Historical tests used their normal private dependencies. The frozen renderer, prior archives and original licensed sources remain protected.

## Rendered traversal

Radeon 780M, 1280 × 720, capped at 60 FPS. Each column covers 240 consecutive frames per location. Timings in ms are p95 / p99 / maximum.

| Location | First | repeat1 | repeat2 |
| --- | --- | --- | --- |
| Windfall | 17.010 / 27.549 / 151.173 | 16.935 / 17.135 / 46.825 | 16.904 / 17.103 / 24.977 |
| Last Mile | 16.929 / 17.142 / 30.631 | 16.898 / 17.009 / 31.674 | 17.010 / 17.200 / 41.376 |

The first Windfall run included 151.173 and 65.900 ms frames. Neither delay recurred at that magnitude. The cause remains undetermined. Peak working sets across these short probes reached 337,043,456 bytes for Windfall and 310,308,864 for Last Mile. These runs do not establish sustained frame pacing for larger worlds.

## Installed release

Both Play.cmd --verify entry points returned LOCATION windfall failures=0. Verified both ZIP manifests and the installed files against build receipts. The only package in Releases is Ludovarium-08D.zip. See before.json and after.json for the measured project footprint, 1,784,692,760 to 1,922,227,376 logical bytes after cleanup, before staging.
