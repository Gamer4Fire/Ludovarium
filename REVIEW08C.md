# 08C review | Visual locations

From f8c9e36. Private Windows only. [Play guide](PLAY08C.txt) · [Kit walkthrough](AUTHORING.md) · [contracts](ARCHITECTURE.md) · [test procedure](RELEASE.md) · [receipts](results/m08c/).

## What to challenge

* In [trapped.txt](results/m08c/trapped.txt), pass and b merge. The exit needs b. Choosing pass consumes the opportunity to choose b. The diagnostic identifies the trapped history, exit and missing prerequisite. An explicit failure ending restores validity. See native.txt for the bounded search, conflicts.txt for the older deadlock, and the four older story branch receipts for setback recovery. The checker assumes dynamic conditions may succeed.
* In Locations open hawthorn or nadir. Select the door, inspect Unlock After and try the instructions in AUTHORING.md. The templates reuse the same local settlement people, services and ownership. Hawthorn Row has 58 placements and Nadir Station has 52. Both are modular blockouts. They demonstrate different layouts on the same local district adapter. They do not add new simulation rules.
* [Kit receipt](results/m08c/location-kit.txt) records two runs through the dock and graph interfaces. The test drives palette selections and projects world points through the viewport input handler. It uses editor property actions and undo history, with no direct scene file or JSON generation. It checks duplicate identity, group selection and turn, undo and redo, a rejected move, custom orbit, binding persistence, a walkable child, and discarding a later label edit. It is an automated control replay. Manual usability and every native gizmo gesture still need independent assessment.
* Compare the gate ID in the draft and export reports for each location. The draft moved the door and surrounding pieces across X=24. The published location keeps the door at X=23. Both require Bea's reply. The test positions the player for the interactions, checks E, Q and 1, sweeps the actual player collider before and after unlocking, checks navigation, and walks using W. F4 resets the disposable child. The exported probe saves, closes and restores the door in a process-specific test slot. No ordinary player slot is used.
* The raw frame samples include startup intervals. Measurements are short smoke checks on the Radeon 780M at 1280 by 720 with a 60 FPS target. See location-pacing.json and both export JSON files. Legacy hardware runs included other editor activity and should not be used to infer a performance change.

| Location | p95 ms | p99 ms | max ms | Peak working bytes |
| --- | ---: | ---: | ---: | ---: |
| Hawthorn | 16.942 | 17.427 | 24.854 | 293150720 |
| Nadir | 16.831 | 16.913 | 16.973 | 293228544 |

[Village canvas](results/m08c/hawthorn-canvas.png) · [Village play](results/m08c/hawthorn-export.png) · [Station canvas](results/m08c/nadir-canvas.png) · [Station play](results/m08c/nadir-export.png) · [Station overlay](results/m08c/nadir-draft-nav.png)

## Limits and test history

The initial moving-door test exposed intruding trim and an adjacent console. The replay relocates those pieces and the compiler now checks the approaches. Overlap checks do not prove full reachability of every object. The grid is single-level and orthogonal. Asset preview and duplication cover a curated modular palette with existing actor and service bindings. There is no general mesh importer in the dock. Stable IDs are independent of node names. A live third-party asset revision across both new layouts was not separately exercised. Use the existing controlled revision workflow. Reopen after a source asset change.

The editor uses a separate walk window, one scratch canvas and Godot docking. Alternative application profiles are configurable slots. See AUTHORING.md for tested controls. The Kit and extension tests ran on the local machine. Native analysis and sanitizers apply to standalone checks. One concurrent editor copy conflict failed an older studio gate. Serial rerun of that phase and all subsequent 08B phases passed. The release gate reran the installed legacy and location probes. The previous ZIP is in Archive. Build and archive identities are in build.json and archive.json. The release remains pending independent review.
