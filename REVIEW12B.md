# 12B independent review

Start with Kit.cmd and AUTHORING.md. Play.cmd and Current/Ludovarium.exe use the selected game. Use disposable user data for review. The three .ludomod examples ship alongside the executable.

## Profile and identity rules

The manager retains a library and enabled set per game. Two checksummed generations hold the whole selection. A legacy active package supplies its game. An empty legacy profile had no game identity and defaults to the first game. Selecting a game with nothing enabled loads its base. Saves retain the solo slot and use a deterministic combination of resolved identities for multiple packs. Disabling content does not migrate progress into a different combination.

New additions use the mod UID and a persistent allocation counter. Copies are updates to that lineage. A schema-one package keeps its old IDs and editing model. Only one legacy namespace per game is supported. To migrate a custom legacy save, first load and resave with the matching original package. The two shipped 12A examples also support direct cosmetic migration by reconstructing the original labels from archived packages and comparing the entire resulting signature. New overlays exclude presentation names. Rule changes remain guarded.

Bounded to eight installed packs per game, seven direct dependencies, 32 additions and 32 edits per pack and 256 KiB for the staged profile. Ready dependencies resolve in UID order. Equal writes agree, disjoint writes compose and divergent writes require editing or disabling the conflicting source. Existing resident and readable edits cover names and ground positions. This is a local manager without a distribution service or general uninstall workflow.

## Evidence under results/m12b

* tools/accept12b.py migration uses the archived 12A executable content and native library. Compare before-shelf.txt and shelf.txt for the rename, fresh-process recovery and rejected hunger change. Check both bank hashes.
* tools/accept12a.py workshop exercises the exported controls. NightShelf and MarketDay rename and move the same resident independently in The Last Two Beds. ReliefCrew runs separately in Signal in the Coolant. Check workshop.txt and manager.png for enabling, returning to base and switching back. The first replay missed a draft X input. See first-workshop.txt. The instrumented replay passed all six inputs with focus. The original miss remains unexplained. Human usability is ungraded.
* tools/accept12b.py conflicts and composition.txt cover reverse selection order, conflicting fields, identity and dependency failures, invalid overlap, cosmetic restart and protected save banks.
* Native checks and historical acceptance follow REVIEW12A with the 12B receipt directory and inherited milestone flags. See native.txt, legacy.log, accept.txt, exported receipts and tools/release12b.py for required markers. Earlier attempts remain alongside passing runs. The asset revision exercise advances library counters. No base location edits are required.

## Precision investigation

tools/accept12b.py precision runs two trials per cell insertion order at 30, 60 and 120 FPS. Contact recording is diagnostic only. The ordinary exact spatial suite passed. The controlled study reproduced a mismatch. Keep the earlier 11E and 12A failures.

All six ascending final Z values were 5.571535 m. Five descending values were 5.571638 m and descending-60-0 reached 5.571462 m. The latter rounds to 5571 instead of 5572 mm and changes the exposure digest. Compare precision.json and seam.txt. The two descending 60 runs agree through 60 steps and have matching cell lists through step 61. Pre-slide origin, velocity, direction, floor and delta match. During move_and_slide the ramp contact is followed by two floor contacts in opposite order, then different ramp corrections. This localizes the first observed difference to physics at the seam. Neither missing cells nor differing input integration explains that pair. Cell insertion order alone is insufficient to explain it. The underlying ordering cause remains open. No tolerance change or speculative physics fix.
