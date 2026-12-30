# Milestone 05 · Westhaven

Base commit `f4ae8f4`. Run [Play.cmd](Play.cmd) from C:/Games/Ludovarium or extract Releases/Ludovarium-05.zip and run its Play.cmd. Current/Ludovarium.exe alone starts Alderwick. [Controls](PLAY05.txt) · [Roadmap](ROADMAP.md) · [Release policy](RELEASE.md)

## Review in play

Choose an unused slot. Watch the six residents with Tab. Walk inside the market, leave the threshold and bar one entrance with E. Watch approaching residents use the second entrance. Bar both to deny the route, save with F5, reopen a door and restore with F9. Check the door and resident state. Reopen access, leave the cell and return. Check the clerk at the post before shopping. F8 captures decisions for inspection. [Westhaven capture](results/m05/westhaven.png)

## Reuse in the Kit

Open game/project.godot in Godot 4.8 with the Construction Kit enabled. Start from [Westhaven](recipes/westhaven.json). Copy the recipe, replace the harbor namespace throughout with a fresh lowercase ID and change the title. Edit the pack, world, rooms and navigation data together. Use **Import settlement**, open the generated cells, validate, inspect Residents and playtest. The importer checks existing output and refuses to silently replace edits. Keep a separate recipe for each new settlement. The automated test used the same importer through the editor command line. The dialog itself was not click-tested.

* Use 24 m cells, integral X/Z placement and quarter-turn rotations. Keep cell-owned geometry within its tile. The navigation budget is 28 cells and 16,384 grid points.
* Rooms use left/back coordinates, width and depth. Supply front door positions in ascending X along the positive Z side. Leave three metres for each opening. Westhaven uses three cells, three rooms and four doors.
* Geometry rows use centre X/Z, width, depth, height, base and HTML colour. Paint rows use X/Z, width, depth and colour and are cosmetic. Provide local collider data for solid objects. Set walkable service points with `use` and clerk positions with `post`. Keep the queue and staff positions distinct.

## How movement works

[Navigation](game/life/navigation.gd) uses a four-neighbour metre grid and 33 cm clearance. [Rooms](game/life/room.gd) derive visible geometry and collision from authored data. [Simulation](game/life/sim.gd) advances in integer centimetres. Each 25-tick step reserves both ends. Rotating priority, detours, yielding and a retry limit address congestion. Door changes invalidate routes. Occupied thresholds resist closure. An absent clerk cannot staff a shop. Need updates can replace a committed plan when a feasible higher priority outweighs commitment. The simulation owns movement even while presentation cells are absent.

These are single-storey blockouts. Doors are manually barred or reopened. Arbitrary scene meshes need authored obstacles. Reservations cover residents, with no general dynamic avoidance of the player or guarantee of progress in every bottleneck. Service actions have no dedicated performance animations. Older packs without navigation continue using lanes.

## Reproduce and inspect

Follow [release prerequisites](RELEASE.md) and run `python tools/accept05.py` from the workspace with private dependencies installed. Use a separate checkout to preserve the recorded evidence. For a readback of the trajectory data alone run `python tools/accept05.py geometry` there.

| Check | Observed result |
| --- | --- |
| [Kit import](results/m05/author.txt) and [regressions](results/m05/acceptance.txt) | Westhaven generated through the Kit. Road, town, CPU profile and prior walking tests passed. |
| [Simulation](results/m05/simulation.json) and [test source](tools/verify05.gd) | Three 12,000-tick runs agreed under different batching. Tests include door denial and detour, clerk absence and return, contact, protected items, recovery of a moving save and malformed gate state. Fen's hunger rose during work and triggered buying without a manual interrupt. |
| [Independent geometry check](results/m05/oracle.json) of [raw positions](results/m05/routes.csv) | Python checked 2,880 segments against 42 static boxes and door state. 1,141 moving segments, 27 cell crossings, minimum separation 1 m, zero penetrations. |
| [Installed physics](results/m05/installed.txt) and [export](results/m05/physics.txt) | 18,600 capsule samples, zero hits, seven crossings, buying, eating, work and sleep. Entry, closure, restore and eviction passed. Repeated after cleanup. |
| [Replay](results/m05/life-replay.json), [soak](results/m05/soak.csv) and [release](results/m05/release.txt) | Legacy fresh-process parity, seven simulated days, isolated saves and switching across five worlds. |
| [Input pacing](results/m05/pacing.json) and [long walks](results/m05/hardware.txt) | 780M only. Four first/third-person walk/run runs averaged 60 FPS, p99 16.992–17.340 ms, peak 32.774 ms. Longer Alderwick and Glass walks each crossed eight seams without missing cells, stalls or lost ground. Glass reached a 54.808 ms physics gap. Teleport stress still missed 106 of 2,400 samples. |

Geometry readback and engine physics are separate automated checks. They do not establish external human sign-off, a second hardware result or general city-scale throughput.

## Release inventory

[Before](results/m05/before.json) and [after](results/m05/after.json) measure logical bytes including hidden folders before commit. At cleanup the workspace fell from 1,585,154,114 to 1,225,572,406 bytes, saving 359,581,708 bytes. [Archive inventory](results/m05/archive.json) covers five old ZIPs and 70 backed-up loose files. The frozen CPU build, dependencies, source assets, saves and previous receipts remain in place. [Package and installed hashes](results/m05/build.json) identify the tested files. Generated private binaries are local and excluded from Git.
