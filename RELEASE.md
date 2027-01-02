# Release definition of done

Every milestone, including maintenance and tooling releases, closes with the following checks. Historical build instructions in earlier review documents describe their original folders. The active locations are now stable.

| Location relative to C:/Games/Ludovarium | Purpose |
| --- | --- |
| Play.cmd | Direct launcher for the active game |
| Kit.cmd | Standalone Workshop with packaged examples |
| Current/Ludovarium.exe | Only extracted current Windows game, with its PCK, extension and notices |
| Releases/Ludovarium-12C.zip | Current private distribution archive |
| Archive | CRC-checked older ZIPs, hashes and preserved loose evidence |
| results/m12c | Review evidence, including inventory, measurements and receipt hashes |
| cpu-build | Frozen optional software rendering experiment, explicitly retained |

## Gate for every checkpoint

1. Record a pre-work logical byte inventory including hidden folders. Record the base commit, existing edits and identities of protected dependencies, private assets, save locations, receipts and the frozen CPU profile.
2. Build in a separate candidate directory. Run authoring, runtime, persistence, migration, regression, input, performance and independent evidence checks. Keep raw timings and errors. A process exit alone is insufficient. Require the expected completion markers.
3. Preserve notices, provenance and distribution scope. Package a launcher and short play instructions. Verify ZIP CRC, unique names and SHA-256 of every packaged file against the tested candidate. Do not distribute review-only source assets.
4. Before replacing an earlier release, verify its archive against the installed files and its recorded hashes. Move the verified previous ZIP to Archive. Preserve unique measurements and captures separately. Refuse to replace unknown or edited files. Publish the tested package to Current, launch it from that folder and rerun a disposable smoke test. Retain the previous archive for rollback.
5. Retire duplicate staging and extracted builds only after verification. Check each resolved path under the workspace, refuse links, unknown binaries and saves, and recheck hashes before unlinking. Remove root-level transient logs and generated caches only after separating useful evidence. Never clean source directories, asset caches required for rebuilds, toolchains, receipt history, player saves or cpu-build. Keep license inputs in dist for historical build scripts.
6. Report logical workspace size before and after cleanup using the same boundary, plus what was archived or retained. Confirm no active candidate remains. Rerun the installed smoke check, check the staged diff and commit a single review checkpoint. Include both the direct launcher or EXE path and the ZIP in every release handoff.
7. Keep scripts versioned. For the next milestone change the candidate evidence namespace, package version, launcher target and retirement allowlist. Reuse the stable Current path. A previous milestone's cleanup is a one-time migration and must not be run blindly against a later version.

## 12C procedure

Use the verified private 12B checkout and the sequence in REVIEW12C.md. Set LUDO_M12C=1 and the inherited flags. Use results/m12c for this run only. Verify both new house packages, prior package compatibility and exact contact studies. tools/release12c.py rotate is solely for the transition from installed 12B. After publication use measure only. Future releases must update the previous file allowlist and archive identities.

## Historical 12B procedure

Add LUDO_M12B=1 to the inherited flags, set LUDO_RECEIPTS to the absolute results/m12b folder and use the sequence in REVIEW12B.md. The sole 12A to 12B migration is tools/release12b.py rotate. It verifies the packaged examples, both launchers, the candidate and the old installation. Do not repeat rotation on published 12B. Use measure alone for later size checks.

## Historical 12A procedure

Add LUDO_M12A=1 to the inherited 11E flags and point LUDO_RECEIPTS at results/m12a using an absolute path. Follow REVIEW12A.md. Only tools/release12a.py rotate may install this candidate once from the verified 11E installation. It checks both Kit and game launchers plus both example packages. Use measure alone for later size checks. Future rotations must include the additional files in the previous manifest.

## Historical Milestone 11E procedure

Set LUDO_M11E=1 alongside the 11D environment flags. Point LUDO_RECEIPTS at the absolute results/m11e directory. Use check11d.cmd (now includes deliberate reading), compile.cmd and the sequence in [REVIEW11E.md](REVIEW11E.md). Only tools/release11e.py rotate may promote this candidate, once, from the pinned 11D installation. It validates required receipts, the previous install and both archives. Use measure only for subsequent size reports.

## Historical Milestone 11D procedure

In the 11C private environment also set LUDO_M11D=1 and LUDO_RECEIPTS to results/m11d. Use tools/check11d.cmd and compile.cmd. Run tools/accept08d.py and tools/import08e.py followed by tools/accept11d.py profiles migration local studio baseline. The baseline phase copies the original 11C first-publication capture as the reference for the existing recreation check. Run tools/recreate11c.py, 11C aim studio, 11B studio banks migration groups, and the inherited Kit, adversarial and migration suites. Package using accept09a.py package. Run accept11d.py exported audit and the earlier exported audits through 09A, then pacing11d.py. See REVIEW11D.md. The single-use release11d.py rotate expects a verified installed 11C, matching candidate and complete receipts. Never run it on installed 11D.

## Milestone 11C procedure

In a private 11B environment also set LUDO_M11C=1 and LUDO_RECEIPTS to results/m11c. Use tools/check11b.cmd and compile.cmd. Run tools/accept08d.py and tools/import08e.py. Run tools/accept11c.py aim studio, then the 11B and earlier migrations, banks, groups, adversarial and Kit suites. Use tools/accept09a.py package and tools/accept11c.py exported audit before replaying 11B through 09A exports and tools/pacing11c.py. Keep the original first-publication.json in the evidence folder for revision comparison. See REVIEW11C.md for clean creation. The one-time tools/release11c.py rotate requires a verified installed 11B, complete evidence and matching candidate. Never repeat on installed 11C.

## Milestone 11B procedure

Use the 11A private environment, LUDO_M11B set to 1 and LUDO_RECEIPTS pointing to a fresh results/m11b. Use check11b.cmd and pacing11b.py. Keep editor runs serial. Run inherited acceptance through 11A. Use `python -B tools/accept11b.py banks migration studio groups`. Retain the first roster-kit.txt as creation11b.txt when creating glade and depot in a disposable copy. Run studio again to reopen the locations. Package using accept09a.py package, run accept11b.py exported audit and prior exported audits through 09A. Review [the evidence](REVIEW11B.md) before using tools/release11b.py rotate for the one-time transition from 11A.

## Milestone 11A procedure

Follow the private 10C sequence with LUDO_M11A also set to 1, a fresh results/m11a and LUDO_RECEIPTS set to its absolute path. Use check11a.cmd and pacing11a.py. Keep Godot editor runs serial. Run the legacy tests through accept10c.py studio migration cases and run `python -B tools/accept11a.py spatial migration cases studio`. Creation uses a disposable copy without briar and lockdown. Retain duels-kit.txt as creation11a.txt before replaying studio. Package with accept09a.py package and run accept11a.py exported audit and all 10C through 09A export audits. See [the review guide](REVIEW11A.md). The 10C to 11A rotation is tools/release11a.py rotate and is strictly one-time.

## Milestone 10C procedure

Use the private 10B environment below, also setting LUDO_M10C to 1 and LUDO_RECEIPTS to the absolute results/m10c folder. Run check10c.cmd for the cumulative native suite. Run the inherited tests through 10B, then `python -B tools/accept10c.py migration cases studio`. To repeat creation, start in a disposable review copy without ashvault and coolant and retain zones-kit.txt as creation10c.txt. Run studio again to reopen each location. Run accept09a.py package, accept10c.py exported audit, the prior exported audits through 09A and pacing10c.py. Review raw results before the one-time tools/release10c.py rotate step. Never rerun rotation against a released build.

## Milestone 10B procedure

Follow the private 10A process below with LUDO_M10B also set to 1, a new results/m10b and LUDO_RECEIPTS set to its absolute path. Use check10b.cmd and pacing10b.py. Start with the protected inventory, user edits, engine build and native suite. Run the inherited tests, including the 10A Kit session and archived migrations. Do not run Godot editors concurrently on the same project.

Before packaging, run `python -B tools/accept10b.py studio migration cases`. For a fresh demonstration in a disposable copy start without thorns and quarantine. Preserve effects-kit.txt as creation10b.txt and run studio again on the published layouts. Run accept09a.py package, accept10b.py exported audit and the 10A, 09B and 09A exported audits. Recompute timings with pacing10b.py. See [review evidence](REVIEW10B.md).

For the initial upgrade of a verified 10A installation only, run `python -B tools/release10b.py rotate`. Both launchers support --verify. Compare both archives and all installed hashes with the receipts. Recheck protected inputs. Retain a separate source-only branch for GitHub. Do not rerun rotation after installation.

## Historical Milestone 10A procedure

Use the private 09B procedure below with LUDO_M10A also set to 1, an empty results/m10a and LUDO_RECEIPTS pointing there. Substitute check10a.cmd and pacing10a.py. Preserve pre-existing edits, pack inputs and all user saves. Use only one editor on the project at a time.

After step 2 run `python -B tools/accept10a.py studio migration adversary`. A fresh checkout without vellum and beacon demonstrates first creation. Preserve equipment-kit.txt as creation10a.txt, then rerun the studio phase to test reopening. After packaging in step 3 include `python -B tools/accept10a.py exported audit`. See [10A evidence](REVIEW10A.md).

Only for an initial install over verified 09B, run `python -B tools/release10a.py rotate`. Verify both Play.cmd launchers with --verify and compare all installed bytes and both archives with the receipts. Use measure only for size capture. Never repeat an old rotation. Back up filtered source alone on the separate code-backup lineage.

## Historical Milestone 09B procedure

Use a disposable private checkout with the pinned Godot 4.8 host, native dependencies and the original asset files. Record workspace sizes, protected hashes and existing edits before creating the evidence folder. Set LUDO_M09B, LUDO_M09A, LUDO_M08E, LUDO_M08D, LUDO_M08C and LUDO_M08B to 1. Set LUDO_RECEIPTS to the absolute results/m09b path. Redirect output away from all archived evidence. Run compile.cmd and tools/check09b.cmd. Retain native.txt. Run Python entry points from tools with -B. Use sequential editor sessions on a given project.

1. Run accept08d.py for the inherited suite, including the Kit apple revision exercise. Run import08e.py in its disposable fixture with output saved as import.txt. Run accept08e.py migration studio and accept09a.py migration studio adversary.
2. Run accept09b.py migration studio adversary. A copy without scribe and signal exercises fresh generation and publication. Retain that initial growth-kit.txt as creation09b.txt. A second run opens the published examples, tests the rank diagnostic, captures temporary variants and undoes those edits before preview. Always run studio before adversary so the temporary Kit-authored variants are available.
3. Run accept09a.py package once for the guarded candidate, then accept09b.py exported audit, accept09a.py exported audit and pacing09b.py. Inspect the diagnostics and raw timing windows. The progression audit compares the separate draft, exported and restored player outcomes.
4. Only for the verified 09A to 09B transition run release09b.py rotate once. Confirm both Play.cmd --verify entry points outside the harness. Verify the retained 09A ZIP against its original manifest, and the installed files and 09B ZIP against the new manifest. Run release09b.py measure under the original permissions before staging. Keep both editor edits outside the commit. Publish only the filtered code-backup tree to GitHub. See [review](REVIEW09B.md).

## Historical Milestone 09A procedure

In an isolated private project record the pre-work boundary, edits and hashes. Use the pinned 4.8 editor and native build dependencies. Set LUDO_M09A=1, LUDO_M08E=1, LUDO_M08D=1, LUDO_M08C=1 and LUDO_M08B=1. Set LUDO_RECEIPTS to the absolute results/m09a path. Use a new evidence directory. Run compile.cmd and tools/check09a.cmd and retain the native transcript as native.txt. Run these Python entry points with -B, one editor at a time.

1. tools/accept08d.py runs inherited suites and the Kit asset revision cycle. This advances the revision counter. Use a disposable checkout. Run tools/import08e.py with stdout saved as import.txt for isolated reimport challenges.
2. tools/accept08e.py migration studio runs archived 08D bank and multi-level Kit checks. tools/accept09a.py runs archived 08E position tests, both Kit drafts, social and layer adversaries, guarded export, rendered runs and outcome audits. To repeat initial generation start from a copy without guildhall and outpost. Keep that initial Kit transcript as creation.txt. Run tools/pacing09a.py for the startup breakdown.
3. Only on the original verified 08E installation use tools/release09a.py rotate once. Compare both archive manifests and Current, verify Play.cmd --verify at root and in Current independently, then run tools/release09a.py measure under the original permissions. Never rotate an installed 09A with this utility. See [review](REVIEW09A.md).

## Historical Milestone 08E procedure

Use an isolated private working project with the pinned Godot 4.8 editor, original private 08D dependencies, 08D Current, archive receipts and no author changes. Capture sizes using the release05 boundary before creating results/m08e. Capture base commit, protected hashes and original edits. Run compile.cmd and tools/check08a.cmd. Set LUDO_M08E=1 and LUDO_RECEIPTS to the absolute results/m08e directory. All editors must finish sequentially.

For migration of a verified legacy catalog only, run Godot with --headless --path game --script ../tools/pin08e.gd -- upgrade. This checks original sidecars and loaded dimensions through the admission API before one atomic publish. A fresh checkout of the checkpoint already has the new pins. Run python -B tools/import08e.py and save stdout in import.txt. This performs the destructive asset challenge inside a disposable copy. Never accept an export from its stale fixture.

Run python -B tools/accept08d.py for inherited gates with evidence redirected to m08e. The test changes the apple revision through the Kit and restores its effective appearance. Run python -B tools/accept08e.py for the old writer and current reader, dock test, adversaries, guarded export, pacing and audit. Use a copy without the new locations to exercise fresh creation. An existing location is reopened. Preserve the initial creation transcript as first-kit.txt for repetitions. See REVIEW08E.md for the actual run sequence and limitations. Validate that export_guard logged success. Godot can produce a package even when the export plugin reports failure. The reviewed launcher requires a valid location receipt.

For the verified transition only run python -B tools/release08e.py rotate once. Verify both Play.cmd --verify entry points outside the harness, compare both ZIP manifests and Current, and run python -B tools/release08e.py measure with original permissions. Do not rerun rotation on an installed 08E release.

## Milestone 08D procedure

Start from the verified private 08C Current, ZIP, older archives and pinned dependencies. Use an isolated project, inventory the workspace before work and preserve the original hashes. Rebuild with compile.cmd and capture tools/check08a.cmd as results/m08d/native.txt. Run the pinned Blender 5.1 in background with --factory-startup --python-exit-code 1 -P tools/prepare08d.py. This requires the locally licensed Synty Farm and City source archives in Desktop/Synty and the original Walker input. Allow Godot to finish importing. Verify sources.json before proceeding. No private model belongs in the code backup.

Run python -B tools/accept08d.py in a disposable copy. Set LUDO_M08D=1 for separate legacy runs. Run editors sequentially. Keep the old and new admission sources, exact output hashes, editor receipts, denied-operation diagnostics, 08C writer and 08D reader transcripts, exported measurements and screenshots. The replay intentionally exercises rollback and republishes both samples. To recreate them from first placement use the clean pre-authoring copy. The original 08C documents stay as legacy migration fixtures.

Use python -B tools/release08d.py rotate only for verified 08C to 08D installation. It verifies both generations, checks earlier suites and exercises the installed 08D interactions. Check Play.cmd --verify and Current/Play.cmd --verify without runner flags. Use python -B tools/release08d.py measure at the original permission boundary. Never run an old rotation against a newer installation.

## Milestone 08C procedure

Use a private disposable review workspace starting at the verified 08B release. Record the inventory with the same permissions for both measurements. Set LUDO_M08C=1 and LUDO_M08B=1 for individual legacy stages. Compile the extension, capture tools/check08a.cmd in results/m08c/native.txt and run python -B tools/accept08c.py. Run editor phases serially to avoid a shared extension copy conflict. The studio phase republishes both fixtures through the dock. Require studio, adversary, package, exported and audit receipts in addition to the earlier gates. The full run can take several minutes.

Only on a verified 08B installation run python -B tools/release08c.py rotate once. Retain controls.cfg, frame measurements, diagnostic receipts and captures. Verify both copies of Play.cmd --verify and the two installed location probes. Run python -B tools/release08c.py measure with original inventory permissions. Never rotate an already installed 08C build.

## Milestone 08B procedure

Start with verified 08A Current and ZIP, older archives and a fresh disposable review copy. Keep the same preflight as 08A with results/m08b. Compile, capture tools/check08a.cmd as native.txt and run python -B tools/accept08b.py (legacy, studio, adversary, migration, package, exported, audit, pace). Allow the real editor and child games to finish. Require the new markers and historical checks in tools/release08b.py. Set LUDO_M08B=1 for separate legacy runs. Use python -B tools/release08b.py rotate once only on the verified 08A installation. Verify both launchers with --verify and run measure with the original inventory permissions. Never rerun rotation on Current 08B.

## Milestone 08A procedure

Use a fresh private Windows review copy with the pinned toolchain, licensed inputs, archived 05 through 07D builds and empty results/m08a. Capture the base tree, existing edits, protected identities and pre-work inventory before changing files. Compile with compile.cmd and capture tools/check08a.cmd to results/m08a/native.txt. This includes the older native targets. Run python -B tools/accept08a.py on the 780M. The studio and regression phases use real Godot editor controls and republish the fixture layouts. Use only a disposable copy. Migration, adversary, package, exported, audit and pace run the archived 07D writers, native and bank challenges, final export, observation checks and measured play. The renderer writes private review captures to the results directory. Keep the original unmodified archives available.

One-time python -B tools/release08a.py rotate requires verified 07D Current and 07D ZIP in Releases, candidate, compiler scratch and complete receipts. It compares the quest branches and legacy replay evidence before and after installation. Check Play.cmd and Current/Play.cmd with --verify. Keep Play.cmd deadband as the second launch option. Never rotate an installed 08A build with this script. Use python -B tools/release08a.py measure with the initial inventory permissions for the final cleanup inventory.

## Historical Milestone 07D procedure

Use a separate Windows review copy with the pinned compiler, Godot 4.8, private dependencies and intact 05 through 07C archives. Record the pre-work inventory using the sizes function in tools/release05.py, base Git tree and user changes before creating results/m07d. Build with compile.cmd and run tools/check07c.cmd, which now includes the 07D continuation and posting tests. Capture the complete console in results/m07d/native.txt. Run python -B tools/accept07d.py on the idle Radeon 780M host. The inherited phases publish Kit content, run archived writers, exercise historical and current workloads and export the Windows candidate. Additional phases are migration, attacks, season, exported, audit and traversal. Use python -B tools/audit07d.py for a standalone check directly against checked-in receipts without creating staging.

The one-time python -B tools/release07d.py rotate requires 07C still installed and its verified ZIP in Releases. It checks old digests, regression markers, daily and seasonal comparisons, candidate contents and both launchers. It moves only verified 07C into Archive and installs 07D. It verifies installed replays after cleanup. Use python -B tools/release07d.py measure under the initial inventory permissions to capture the final byte inventory. Never run rotate against the released 07D build. Keep archived writers private.

## Historical Milestone 07C procedure

Use a fresh Windows review copy with the pinned private inputs, 05 through 07B archives and an empty results/m07c directory. Record the byte inventory before work. Run `compile.cmd`, then `tools\check07c.cmd` and retain its full output as results/m07c/native.txt. On an idle 780M host run `python -B tools/accept07c.py`. This drives the Kit for both generations of maps, checks 07A and 07B migrations, earlier regressions, corrupt envelopes, seven-day measurements, rendered traversal and independent ledger reconstruction. The calendar harness sets the predecessor environment flags so inherited receipts land in m07c. Standalone audit command in a review copy is `python -B tools/accept07c.py audit`. The historical runner imports create a candidate directory, so use an isolated copy.

The one-time `python -B tools/release07c.py rotate` expects the original 07B Current and ZIP, a fully tested 07C candidate, the temporary checked 05/06 packs and the compiler output allowlist. It verifies hashes and notices, compares launcher output through shutdown and retests the installed game before and after removal of verified redundant files. Retain the ZIP in Releases and the pre-existing verified 07B ZIP in Archive. Do not rotate an installed 07C build again. Use `python -B tools/release07c.py measure` under the original inventory permissions to capture cleanup size. Keep the CPU profile unchanged.

## Historical Milestone 07B procedure

Apply [ENGINEERING.md](ENGINEERING.md) every milestone. Prove normal content changes through the same validated Kit path used by interactive authors and automation. Retain a reusable regression and document authoring limits.

Use an isolated Windows working copy with the verified original private inputs, licenses, MSVC, Godot 4.8, and 05, 06 and 07A archives. Run `compile.cmd`, `tools\check07b.cmd` capturing its complete output to results/m07b/native.txt, then `python -B tools/accept07b.py`. Use an idle GPU and a fresh evidence folder. The automation exercises actual editor controls, publishes a temporary Highroad rename and restores the original through the Kit. Do not run it against custom work. Use `python -B tools/accept07b.py audit` to recompute the trajectory and ledger audit from the receipts in a review copy.

For this one transition only, `python -B tools/release07b.py rotate` expects 07A in Current and Releases, a complete candidate, archived migration packs, original byte inventory and test receipts. Verify both Play.cmd launchers with `--verify`. Run `python -B tools/release07b.py measure` with the same permissions as the initial inventory. Never rerun rotation on 07B. The one-time bootstrap repair also requires the exact superseded 07B digest and is already complete. The corrected release checks both console streams for shutdown leaks in addition to the engine log. Probe saves and logs are isolated in the results namespace or per-process Godot test slots.

## Historical Milestone 07A procedure

Reproduce in a separate working copy with the private assets, pinned dependencies, Godot 4.8, Visual Studio build tools and the verified 05 and 06 ZIPs in Archive. Run `compile.cmd` from the root to build the extension. Then run `python -B tools/accept07a.py`. It drives the Kit controls and playtest, exercises headless journals and movement, reruns the earlier suite, exports Windows, compares observation modes and checks the raw data independently. Keep the structured probe output and timings. To repeat only the read-only audit use `python -B tools/audit07a.py`.

For this transition only, `python -B tools/release07a.py rotate` expects the original 07 review Current, its ZIP in Releases, the tested candidate and the two migration packs. It validates the installed predecessor before archiving, compares the candidate DLL with the local compile, preserves loose captures, checks both installations against their ZIPs and removes verified duplicate copies. It checks the installed late visit and barrier replay after retirement. Keep release-only binaries outside Git. Use `measure` under the inventory's original permissions. Do not repeat rotation on the released 07A installation.

## Historical Milestone 07 review procedure

Reproduce in a separate copy with the pinned private inputs and verified 05 and 06 ZIPs in Archive or Releases. On an idle Windows host run `python -B tools/paired07.py` then `python -B tools/accept07.py`. The first tests the archived game packs under a shared engine. The second covers Kit import, genuine migration, inventory, physics, navigation, replay, soak, export, rendered rate tests and hardware routes. Preserve all CSVs. Never compare raw sample counts between different durations.

The completed one-time rotation `python -B tools/release07.py rotate` requires the 06 installation, 06 ZIP in Releases, 05 ZIP in Archive, staged pair and tested candidate. It verifies the previous installation, publishes the private review ZIP, archives 06, checks the installed build, removes only verified redundant staging files and retests the installation. Do not repeat it on an installed review build. Use the same permissions for the before and after `measure` inventory.

## Historical Milestone 06 procedure

Use a separate working copy with the private inputs to reproduce the run. Keep the original receipts immutable. Run `python -B tools/accept06.py` for the Kit, thin obstacles, item and persistence tests, historical regressions, export, input, physics and timing checks. Run `python -B tools/accept06.py geometry` for the independent route calculation. Test logs and disposable banks stay in results/m06 or the probe-specific Godot user directory.

The one-time rotation `python -B tools/release06.py rotate` requires the verified 05 Current folder and 05 ZIP in Releases. It checks candidate evidence and notices, preserves unique captures, verifies the new package and archives 05. It installs the tested candidate, checks it before retiring the duplicate and retests both rulesets and physics after retirement. Use `measure` alone for a new size snapshot. Do not rerun rotation on a published 06 build.

## Historical Milestone 05 procedure

From the workspace root with the configured private assets, pinned native extension, Godot 4.8 and Windows dependencies, run `python tools/accept05.py`. It sends the project through the kit import, independent route checker, legacy simulation tests, seven-day soak, export, navigation smoke, player input and full hardware routes. Phase arguments can be used separately. Run `python tools/accept05.py geometry` to inspect the recorded trajectories using only Python.

The migration utility is `python tools/release05.py publish retire measure`. Publish expects a tested candidate and refuses to overwrite a different current build. Retire is specifically for the five older builds listed in the script. It uses exclusive creation of the evidence archive. For later measurement alone use the measure phase. Generated game binaries, archives and root logs stay out of Git. [Archive manifest](results/m05/archive.json) and [build hashes](results/m05/build.json) belong to the checkpoint.
