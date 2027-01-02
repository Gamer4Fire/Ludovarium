# 12A · First-time modder workflow

Run Kit.cmd from the extracted release. No editor installation or build step is required. Play.cmd and Current/Ludovarium.exe launch the enabled game. NightShelf.ludomod and ReliefCrew.ludomod are private data-only examples, accessible via Try the inn and Try sci-fi. The original game remains the default until explicitly enabled.

## Human test still required

Invite a first-time player to add someone and a page, customize them, try the draft, install the mod, read the page, then restore the original game. Allow 30 minutes. Give no developer instructions. Record the first unprompted action, pauses, requests for help, accidental changes, recovery steps and time at each milestone. Ask which values they expected to change when switching profiles and whether the difference between Package and Install was clear. No human completion or usability result is claimed.

## Actual automated authoring session

[Launch screen](results/m12a/kit-home.png) · [Inn](results/m12a/workspace-0.png) · [Facility](results/m12a/workspace-1.png) · [Raw steps, timings and process logs](results/m12a/workshop.txt)

The exported Radeon 780M replay used control signals, text edits, projected mouse clicks in the real viewport, the package-open handler and dialog confirmation signals. It automated file selection. Each playtest and normal launch ran in another process. Timings start after the Kit opens and include the child processes. They measure automation only.

| Operation | First mod, elapsed |
| --- | ---: |
| Choose The Last Two Beds, name mod and use New Mod | 0.387 s |
| Search NPC, place neighbour, edit name and hunger, switch to Tailor, copy profile, undo and redo | 1.043 s |
| Place a book, switch to Letter, transfer the read event, add access, undo back to lore, edit the page and move | 1.683 s |
| Undo and redo the move, validate and start isolated play | 2.151 s |
| Package and reopen | 6.029 s to Home |
| Enable and launch | 6.381 s |
| Disable and launch original | 10.115 s |
| First workflow complete | 13.492 s |
| Second workflow complete, cumulative | 26.352 s |

Relief Crew repeats the sequence in Signal in the Coolant with a Porter and a terminal notice. The replay checked both customized names, hunger overrides, permanent placement IDs, standalone reading with X and unchanged journals. Each example launched with eight residents and two pages. The original game returned to seven and one. Both base location files were hashed before and after.

### Friction and workarounds

* Clearing the search initially left cards hidden. Empty search now restores all cards. The replay covers clearing the filter.
* The validator initially showed a pre-existing service warning immediately after any valid edit. The novice view reports new warnings relative to the base. The full Location tool retains the complete diagnostic list.
* A source playtest during the historical asset revision exercise encountered a different base fingerprint. The incompatible launch was refused. Replaying after that exercise completed passed. A failed launch now also stops processing before exiting. No compatibility fallback was added.
* Placement shows a ground-level overview with approximate base footprints and static model previews. Use Playtest for final geometry and living behaviour. Some controls require an explicit Apply. Unapplied edits block switching, history, packaging and playtest until applied or cancelled.
* Individual revisions are named with generated keys in the package folder. The active game and packaged examples have friendly names in the Kit. Profile editing uses copy-on-write. A named profile is copied to a new name, leaving its other users unchanged. Shared in-place propagation and merging multiple active mods remain deferred.

## Contracts and limits

* The local overlay is a version 1 dependency on one selected game. Its compatibility pin covers the original location document, resolved signature and game profile definitions. Even some cosmetic base revisions can require a fresh package. The resolver accepts only typed additions and the explicitly selected Visit transfer. A transfer leaves the previous stand as lore. It never accepts arbitrary scripts, asset paths, or general file replacement. Installation retains the original game. The original progression, NPC, exposure, navigation, transaction and quest services remain authoritative.
* Game profile definitions come from the Kit template builder in tools/templates12a.gd. It selects existing routines and validates the starter records with the same profile service. The three resident presets share the admitted worker appearance. They differ by routine, starting needs and name. Actor placement inherits the existing no-free-food and no-free-currency policy. A plain readable has no Visit. The game opens the page without posting a quest action.
* IDs are allocated with the existing location high-water mark. Retired IDs, undo and redo stay in the draft and its package. Mod identity scopes the save prefix. Copies of the same package lineage use the existing save compatibility gate. Keep the previous package if changing gameplay. The resolver recompiles the full private candidate before enabling, draft launch and normal launch. It uses the ordinary location and pack override compiler. No additional work is scheduled per simulation tick.
* Limits are 32 additions, 16 copied profiles, 64 undo entries, 1,024 additional issued ordinals and 256 KiB per local file. Each edit resolves the bounded placement list, then runs the existing location and quest validators. Files use exact numeric token validation, checksummed envelopes and staged readback. Active selection alternates between two generations. A malformed active envelope blocks changes. Preserve both files for recovery. Only one Kit writer is supported. Playtest stages a private preview, never a normal save. F6 exits it.
* Access prerequisites now join the same per-history dependency audit as ranks and advancement. Static contradictions report both responsible events. This does not prove dynamic solvability. The detached recovery validator checks the turns container before indexing. [Original failures](results/m12a/repro.txt) and [fixed tests](results/m12a/guards.txt) include mutual locks, an alternate route and checksummed invalid generations with both bank hashes preserved. [Package rejection and save checks](results/m12a/check12a.txt) include an obstructed staging write.
* The intermittent 11E Ashen Vault precision failure is **open**. The original [120 FPS trace](results/m11e/initial-ashvault-120.json) and exact digest gate remain. Two independent reruns matched. No root cause or correction is claimed. The unranked backlog and the frozen CPU baseline are unchanged.

## Reproduction for maintainers

Use the pinned private environment in RELEASE.md with the inherited flags and a fresh receipt directory. Keep the active test selection isolated with a random kit-proof token. The packaged UI proof is tools/accept12a.py workshop. Repeated authoring intentionally generates fresh mod IDs. Run tools/check11d.cmd and compile.cmd, then these Python tools with -B. Run the historical asset revision suite sequentially before launching new draft proofs.

```
tools/accept08d.py
tools/accept11d.py profiles migration local baseline
tools/accept11e.py recovery
tools/accept12a.py guards
tools/import08e.py
tools/accept11c.py studio
tools/accept11e.py cases
tools/recreate11c.py
tools/accept11d.py studio
tools/accept11c.py aim
tools/accept11b.py studio banks migration groups
tools/accept08e.py migration studio
tools/accept09a.py migration studio adversary
tools/accept09b.py migration studio adversary
tools/accept10a.py studio migration adversary
tools/accept10b.py studio migration cases
tools/accept10c.py studio migration cases
tools/accept11a.py studio migration spatial cases
tools/accept09a.py package
tools/accept12a.py workshop
tools/accept11d.py exported audit
tools/accept11c.py exported audit
tools/accept11b.py exported audit
tools/accept11a.py exported audit
tools/accept10c.py exported audit
tools/accept10b.py exported audit
tools/accept10a.py exported audit
tools/accept09b.py exported audit
tools/accept09a.py exported audit
tools/pacing12a.py
tools/accept11e.py exported
```

Keep native diagnostics separate from Godot integration tests. The standalone sanitizer pass covers the native test targets. The release gate verifies the installed Kit, both packaged examples, game launcher, archive and prior installation. Do not run the rotation on a published release.

### Historical precision exception

The first exported 12A comparison also caught the open Ashen Vault issue, this time at 60 FPS. [Initial run](results/m12a/first-spatial/ashvault-60-zone.json) and [draft](results/m12a/first-spatial/ashvault-draft-zone.json) ended at Z 5.5714617 m and 5.5716381 m at tick 349. The hashes at exposure, use, tool and restore differed. The separately recorded effect, contact, cost and health fields matched. The initial 30 and 120 FPS runs matched the draft exactly. The suite retained its original equality assertion. Treat this as unresolved spatial replay variance until the controller and streaming owners isolate the source and demonstrate repeatable identical outcomes under controlled physics and loading conditions.

The full spatial suite passed its unchanged exact audit on the next run. This does not resolve the initial discrepancy. The first terminal audit also revealed a receipt collection failure. The existing installation skips creating an already published location. The clean recreation now preserves its actual lifepod draft receipts before removing the temporary project. The clean run and terminal export both passed again. The chronological accept.txt retains the earlier reports.
