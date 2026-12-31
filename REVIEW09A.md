# 09A independent review packet

Base 5d6d18c. Use [Play.cmd](Play.cmd) for Hall of Weavers or `Play.cmd outpost` for Cinder Exchange. Direct executable `Current/Ludovarium.exe` defaults to Alderwick. Private archive `Releases/Ludovarium-09A.zip`. Keep the whole package together. [Controls and recovery](PLAY09A.txt) · [Construction Kit](AUTHORING.md) · [Contracts](ARCHITECTURE.md) · [Reproduction](RELEASE.md) · [World Builder plan](ROADMAP.md).

## What to verify

The two games share a district template, permanent character keys and interaction rules. Each has its own world position, artwork, quest, faction structure, scores and save namespace. In the guild a rank-one player can use the market. At the exchange that requires rank two. Both pantries require rank two. The exchange also has a third medical faction and its wardens exclude salvage membership. Relations in the reverse direction are positive. Personal trust stays independent.

| Game | Initial local / wider | Witness only | After report | After joining and advancing |
| --- | --- | --- | --- | --- |
| Hall of Weavers | 0 / 10 | −10 / 10 | −10 / 3 | −10 / 8 |
| Cinder Exchange | 15 / 10 | 5 / 10 | 5 / −10 | 5 / −5 |

1. [Original Kit session](results/m09a/creation.txt) created 20 and 22 rules with an edited service threshold, undo, redo, unpublished previews and publication. [Guild panel](results/m09a/guildhall-rules.png) and [exchange panel](results/m09a/outpost-rules.png). [Reopen](results/m09a/civic-kit.txt) validated both preview processes again. The unpublished display-name editions were made with the panel, captured and undone. [Adversaries](results/m09a/social-cases.txt) restore full saves against those editions and exercise bad references, invalid types, conflicts, failed membership and empty stock. [Native tests](results/m09a/native.txt) include MSVC warning checks, static analysis and standalone AddressSanitizer. Sanitizer coverage is limited to test executables.
2. [Rendered guild run](results/m09a/guildhall-here-social.json) and [unloaded comparison](results/m09a/guildhall-away-social.json), [exchange run](results/m09a/outpost-here-social.json) and [comparison](results/m09a/outpost-away-social.json). Each uses the normal key handler for denied access, T twice, R twice, Q and numbered replies, G, F5 and F9. The fixture positions the player directly, displaces and returns the witness through a simulation command, and calls the shop intervention directly. Checks cover one report, one unidentified incident, no leaked gossip, one promotion, retained owner, three pantry withdrawals, one market meal and a trusted quest stage. The second report has no effect. The actor and property representations are removed and restored in churn runs. Simulation then advances 1,800 ticks with near versus distant evaluation. This tests identical inputs and subsequent observation, without simulating an autonomous crime spree.
3. [Preflight](results/m09a/preflight.json) caught unequal input ticks after variable startup. The social test now pauses physics before streaming completes, then issues the same ordered inputs at tick zero. Gameplay timing is unchanged. [Independent audit](results/m09a/civic-audit.txt) reconstructs the role assignments, per-step scores, directed ties, access, evidence and quest choices from authored data and compares the draft and both exported runs. All corresponding logical results agree. A concurrent editor attempt also encountered a Windows extension copy lock. The accepted Kit run used sequential editors.
4. [08E migration](results/m09a/migrate08e.txt) uses the hash-verified old PCK and DLL under the pinned Godot host, with private inputs mounted temporarily for editor import checks. The genuine old writer accepts both invalid heights and writes valid mid-incline and upper-floor banks. The new reader preserves valid heights and rejects invalid coordinates before writes and activation. Separate checksummed unsafe fixtures test ordinary load refusal, write refusal and explicit rescue without altering bank bytes. [Floor tests](results/m09a/layers.txt), [Kit](results/m09a/floor-kit.txt), [import challenge](results/m09a/import.txt) and [export guard](results/m09a/guard.txt) cover the earlier regressions. Reapplying the archived Kit apple challenge advanced its revision counters by two with unchanged effective asset hashes.
5. Earlier RPG, clock, navigation, migration, story, placement and seasonal receipts remain under [results/m09a](results/m09a). [Release manifest](results/m09a/build.json), [archive](results/m09a/archive.json) and [installed smoke](results/m09a/after-smoke.txt) identify the tested package. Protected hashes include the CPU profile, private sources and prior installation. The two pre-existing editor/import edits remain outside the checkpoint.

## Limits

This version covers player actions in Location games, one local jurisdiction per game and a distinct wider score per faction. There is no propagation across separate games. The journal exposes evidence for review. A pantry can have one configured observer and a witness one explicit report recipient. The sight test uses static solids and door state, without hearing or actor occlusion. Reports are immediate. No autonomous policing, fines or disguise. A full 256-event log refuses further social actions. Gains attach to one-time progress replies with an empty base effect. Numeric ranks only. Compatible faction renames preserve saves. Rule or key changes require explicit migration. The position envelope cannot establish that every in-bounds airborne point can be reached through gameplay. There is no trajectory reconstruction.

Character progression waits for independent review. The offline World Builder is a roadmap commitment. No generator, demographic simulation, combat, crafting or Mod Manager ships here.

## Radeon 780M timing

[Raw runs and audit](results/m09a/accept.txt) · [window breakdown in microseconds](results/m09a/windows-us.json) · [process samples](results/m09a/civic-process.json). Windows, Godot 4.8 Compatibility, 1280 × 720, vsync off, 60 FPS cap. First and repeat refer to independent processes in sequence. No OS or driver cache flush. These samples do not establish true cold-start latency.

| Location | First / repeat settled ms | Second measured frame ms | Steady p95 ms | Steady maximum ms |
| --- | --- | --- | --- | --- |
| Kettle | 686.5 / 690.2 | 5.6 / 34.7 | 17.02 / 16.98 | 50.0 / 54.9 |
| Relay | 679.5 / 653.5 | 1.3 / 58.0 | 16.97 / 16.98 | 53.0 / 54.3 |
| Windfall | 621.8 / 638.4 | 48.3 / 1.8 | 16.95 / 16.97 | 17.4 / 19.6 |
| Last Mile | 607.3 / 593.9 | 39.9 / 24.5 | 16.89 / 16.92 | 17.3 / 17.1 |

The pre-trace transition contained gaps of 81–198 ms. In Relay's 57.99 ms second frame, the instrumented streaming and physics calls starting in that interval accounted for 8 and 282 microseconds. They do not explain the gap. The two earlier 320 and 112 ms second-frame stalls did not recur here. No attribution to a specific driver or optimization is justified. Steady samples exclude the first 30 frames and include probe work. The four short exported social checks peaked at 289–295 MB working set. They test outcomes and do not measure continuous gameplay throughput.
