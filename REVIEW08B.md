# 08B independent review guide

Base 1e68fce. Private Windows build. Start Play.cmd for The Ash Toll or Play.cmd flux for Flux Salvage. Current/Ludovarium.exe without arguments retains the original default. See [play notes](PLAY08B.txt), [Kit steps](AUTHORING.md), [contracts](ARCHITECTURE.md) and [release procedure](RELEASE.md).

## Reproduce and challenge

Use a disposable review copy. See [raw receipts](results/m08b/).

* Compare reproduced.txt with conflicts.txt, native.txt, blocked.png and coordinated.txt. In Deadband make bell require Completed bargain with threshold 1. Validation should identify both directions. Check an impossible split branch, legitimate setback recovery and budget exhaustion. A rejection for excessive complexity is inconclusive. Structural validation cannot establish that an NPC will arrive, trust the player or have funds.
* Compare quests.png, both draft captures and both walk JSON files. The Kit test uses the graph authoring API plus control signals to add, link, undo, redo and test. Both child games received unpublished lines, seeded second quests, changed stats and isolated worlds. They exercised normal movement, pause, tick step, dialogue, journal and reset. This is automated UI coverage. Assess readability and comfort manually. The window is separate. Inventory setup uses transactions available in that world. It cannot conjure arbitrary items.
* Check toll.json and flux.json against joint-audit.json. Each log contains five actions. Repeat chat twice, finish an optional third quest before accepting either commission, then activate both. Finish the first before the second at the same tick. Fairwater uses a physically bound moving courier at tick 312. Vale shares one meter and one payer. Six scrip leave the payer once. conflicts.txt additionally covers insufficient funds, rollback and retry. The exported interaction probe positions the player near actors and uses dialogue keys. It is not a continuous pedestrian journey.
* migrate08a.txt records archived 08A PCK and DLL writer tests in both settings plus partial writes and separate process reads for both new adventures. The legacy run includes the earlier non-story worlds, journeys, inventory, clock and player tests. Native sanitizer coverage applies to standalone checks only.

## Short rendered samples

Radeon 780M, compatibility renderer, 60 FPS target, 374 intervals per setting. See joint-pacing.json and individual frame series. No sampled interval exceeded 33 ms. These brief runs do not establish sustained performance.

| Adventure | FPS | p95 ms | p99 ms | Peak working bytes |
| --- | ---: | ---: | ---: | ---: |
| Toll | 60.004 | 16.960 | 17.770 | 270094336 |
| Flux | 60.003 | 16.886 | 17.124 | 293183488 |

The first fixed-time interception sampled a stationary actor. The probe now waits up to 600 half-second advances for motion. Candidate verification also caught a missing time advance in the legacy Reedlight probe. Its original timing was restored before installation. No historical receipts were replaced.
