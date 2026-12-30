# Milestone 04 · Acceptance ledger

See [review guide](REVIEW04.md), [player controls](PLAY04.txt) and [original test specification](ACCEPTANCE04.md). This is one Windows workstation run. The second PC was not measured. No benchmark from an earlier build is substituted for the following results.

## Exported player

Godot 4.8 Windows release, Radeon 780M, OpenGL compatibility renderer, 1280×720 and a 60 FPS cap. The [input probe](game/town/input_test.gd) positions the player at the same unobstructed start between trials. It sends mouse motion, physical key and button events through Input.parse_input_event. During each measured leg only the live controller drives the capsule, camera and animation. Positions progress from X 18 to 54 at Z 33.5, crossing X 24 and 48. The measurements are engine process-frame intervals. They do not measure display presentation latency or GPU completion.

| View and speed | Frames | Mean FPS | p95 ms | p99 ms | Worst ms | Frames over 20 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Third person, walk 2.2 m/s | 982 | 60.00 | 16.924 | 17.335 | 22.836 | 1 |
| Third person, run 5.3 m/s | 408 | 60.00 | 16.829 | 17.080 | 17.444 | 0 |
| First person, walk 2.2 m/s | 981 | 59.91 | 16.916 | 17.238 | 47.025 | 2 |
| First person, run 5.3 m/s | 408 | 60.00 | 16.874 | 17.155 | 17.538 | 0 |

[Raw intervals](results/m04/input.csv) · [Percentiles](results/m04/pacing.json) · [Export transcript](results/m04/release.txt)

All eight input-driven crossings passed the progress, ground and current-cell checks. The worst first-person frame followed a 29.029 ms interval near X 28.89. The associated pump sample was 1.281 ms. This observation alone does not identify the cause. The third-person wall sweep shortened the boom at the closed guild gate. The capsule stopped, E opened the gate and the character backed through with no obstructed camera rays. The first-person return cleared the doorway. Closing the gate and backing into it again kept the camera on the player side. These checks cover one entrance and its collision geometry. The original [long walking routes](results/m04/hardware.txt) and [teleport stress](results/m04/teleport.csv) remain separate.

## Settlement scenarios

The [case runner](game/life/check.gd) uses the production simulation with isolated copies of the [settlement pack](game/packs/vale.json). Focused cases alter the starting facts, suppress unrelated jobs and neutralize travel weighting where needed. The sustained run uses all eight residents. No case ID is used by the decision code.

| Gate | Executed check and observed result |
| --- | --- |
| 01 Open | Both bought and ate. Stock fell by two, each wallet lost two coins, vendor received four. |
| 02 Closure | Iris retrieved and Otto requested. Swapping only personality reversed choices. Renaming the two IDs preserved the original choices. |
| 03 Possessions | A carried meal was eaten immediately. An actor with no offers entered bounded wait without creating food. |
| 04 Alternative provider | Unknown second vendor was ignored until news arrived. The actor travelled, bought and ate. |
| 05 Refusal | Low trust excluded asking. Restoring trust enabled it. A donor falling to reserve caused a failed interaction, cooldown and pantry fallback. |
| 06 Multi-step | With no funds the projected chain was Work → Buy → Eat. One wage of three and one payment of two left one coin. Empty wage pool blocked the plan. |
| 07 Stale knowledge | Silent closure caused an arrival failure and knowledge correction, with no debit. |
| 08 Displacement | A forced move changed travel progress. Interruption after payment led to one meal and one debit. Removing the purchased meal before eating invalidated the step. |
| 09 Occupation and rest | Work won initially. An explicit wake with elevated hunger changed priority. High fatigue and a reserved home bed led to another free bed. |
| 10 Safety | An alarm interrupted a reserved handoff, freed leases and routed residents to safety. Protected food and the essential resident rejected interventions. Blocking the safe point produced a diagnostic wait. |
| 11 Contention | Reversed insertion order produced the same sole buyer. The lease expiry test freed an interrupted reservation without payment. |
| 12 Hostile inputs | Invalid effects, duplicate IDs, missing contacts and zero duration were rejected. A synthetic unreachable goal exhausted 24 expansions and 576 checks with frontier capped at 64. |
| 13 Continuity | All 24 hourly hashes and 286 commits matched across near, distant and mixed advancement. The exported intervention also evicted the market, recorded five offscreen commits, reattached Iris and restored the earlier state. |
| 14 Recovery | Separate processes saved and resumed at ticks 180 and 208, bracketing payment. Both reached the uninterrupted tick-600 hash with one meal eaten. Changed content was refused. The isolated 03.1 migration suite also passed. |
| 15 Authoring | The kit wrote a [scratch ninth resident](results/m04/ninth.json), undid and redid creation, applied and undid a trait change and inspected a decision. Preview and a fresh game process agreed at tick 300. The editor test uses an isolated pack overlay and launches a separate playtest via the runner. It does not automate the Play button or F8 snapshot import. |

[Raw traces, interventions and state hashes](results/m04/life-60-0.json) · [Nine-process comparison](results/m04/simulation.json) · [Headless regressions](results/m04/acceptance.txt)

Each of three fresh processes at each of 30, 60 and 120 simulated presentation updates per second produced the same digest of the case outputs, hourly state, event stream and perturbation replay. Those rates change logical time batching, independent of the GPU. A separate seeded sequence applied 140 irregular interventions and compared final state across two modes. The live game accepts interventions outside these tests. The full day committed 100 work actions, 88 sleeps, 51 meals, 35 purchases, six pantry withdrawals, four escapes and two transfers. Those totals are observations, not targets.

## Performance and limits

[Raw timing samples](results/m04/timings.csv) include 600 warm-up ticks then 10,000 measured ticks per mode. The active eight-resident run with tracing off measured p95 11 µs, p99 90 µs and maximum 349 µs. With tracing on the corresponding figures were 11, 96 and 300 µs. Idle measured 5, 9 and 513 µs. These are simulation costs in a headless Godot process, excluding rendering, pose playback and editor UI. The target of 1 ms p95 and 2 ms p99 passed on this machine.

The reference day dispatched 4,637 near evaluations versus 2,832 distant ones, with the same logical outcomes. It never needed more than four expanded search states per decision. The oldest queued decision waited one tick. A synthetic 64-resident surge reached 15 ticks of delay with 321 failed attempts in 1,800 ticks. This is overload evidence. It does not establish production viability for 64 residents.

The additional [seven-day soak](results/m04/soak.csv) ran 604,800 ticks and 769 commits with alternating hourly residency. Accounting was checked after every tick containing a commit. No negative inventory, duplicate lease owner, expired claim or conservation failure was detected. Trace retention reached the expected 256 entries across eight residents. Godot static memory rose from about 46.8 MB at hour 1 to 47.8 MB at hour 168. This is a finite retention check. Production leak behavior and long-run supply viability remain open.

On the longer historical routes the maximum physics callback gaps were 60.315 ms in Alderwick and 38.258 ms in Glass Reach. Both passed all eight crossings per world. Callback gaps differ from the process-frame intervals in the input table. The separate teleport benchmark had 130 unavailable center samples out of 2,400.

## Reproduction

Use the configured Windows workspace, pinned MSVC/Godot dependencies and locally licensed assets. Close the editor before rebuilding the DLL. Run from the repository root.

1. Run `./compile.cmd` or the existing `./build.ps1` bootstrap. Reimport the private baseline GLBs via the existing admission process if absent.
2. Run `& 'C:/Program Files/Blender Foundation/Blender 5.1/blender.exe' -b -t 4 --factory-startup --python-exit-code 1 -P tools/motion.py -- --runner`. The adapter reads the local Unity cache and verifies the approved runner hash. Import the project with Godot 4.8 before the first run.
3. Run `python tools/accept04.py`. Optional phase names in order are sim, soak, export, play, routes, bundle. The analyze phase recomputes the four-mode summary from the saved input CSV. GODOT03 overrides the console executable. The editor uses a disposable pack and the probes use isolated saves. The runner regenerates current receipts and the private ZIP. Prior milestone benchmark directories remain separate.
