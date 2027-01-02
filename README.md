## 12C private checkpoint

Open Kit.cmd and choose Try a cottage or New Mod. See [construction instructions](AUTHORING.md#build-a-house) and [review notes](REVIEW12C.md). The game launcher is Play.cmd. The current private archive is Releases/Ludovarium-12C.zip. Earlier milestone instructions below describe their respective builds.

# Ludovarium / Milestone 12B

[Kit.cmd](Kit.cmd) opens game selection, the Workshop and Mod Manager. [Play.cmd](Play.cmd) opens the selected game and enabled content. The private release is in Current and Releases/Ludovarium-12B.zip. [Using content packs](AUTHORING.md) and [Independent review](REVIEW12B.md).

## Previous release notes

# Ludovarium / Milestone 12A

Launch [Kit.cmd](Kit.cmd) for the first-time modder workspace or [Play.cmd](Play.cmd) for the active game. The complete private Windows installation is in Current. Extract the full Releases/Ludovarium-12A.zip to use it elsewhere. [First mod](AUTHORING.md) and [Review and evidence](REVIEW12A.md)

## Historical notes

# Ludovarium / Milestone 11E

[Play.cmd](Play.cmd) and the direct Windows executable open The Last Two Beds. Use X to read nearby objects. Try `Play.cmd lifepod` for Signal in the Coolant, `Play.cmd copse` for An Orchard Dispute and `Play.cmd yard` for The Freight Line. Private release in Current and Releases/Ludovarium-11E.zip. [Controls](PLAY11E.txt) · [Construction Kit](AUTHORING.md) · [Technical review](REVIEW11E.md).

## Historical 11C review

[Play The Last Two Beds](Play.cmd) · [Controls](PLAY11C.txt) · [Kit](AUTHORING.md) · [Technical review with spoilers](REVIEW11C.md)

Private build in Current. Extract Releases/Ludovarium-11C.zip completely before launching. The GitHub snapshot excludes licensed assets, builds and evidence.

## Earlier 11B encounters

Use **Play.cmd glade** for The Glade and **Play.cmd depot** for Depot Watch. [Controls](PLAY11B.txt) · [Review](REVIEW11B.md).

## Historical Milestone 07C

For Bellford, extract the complete historical private archive, `Archive/Ludovarium-07C.zip`. The installed executable is `Current/Ludovarium.exe`. Try `Current\Ludovarium.exe -- world=uplands` for the second calendar. Use Tab for schedules and G beside a resident to buy a spare meal.

In Godot choose **ConstructionKit → Network → + Work**. The [authoring guide](AUTHORING.md#07c-recurring-work) covers residential and workplace assignments, finite purses, shift windows and preview.

[Review](REVIEW07C.md) | [Controls and recovery](PLAY07C.txt) | [Roadmap](ROADMAP.md) | [Engineering](ENGINEERING.md) | [Unranked observations](BACKLOG.md) | [Release gates](RELEASE.md) | [Previous review](REVIEW07B.md)

## Historical Milestone 04

[Play and inspect Millwater](REVIEW04.md) | [Controls](PLAY04.txt) | [Acceptance and performance](EVIDENCE04.md) | [Capability matrix](ARCHITECTURE.md)

Use `./Current/Ludovarium.exe -- world=vale` for Millwater. Historical packages are in Archive. Earlier checkpoints follow.

# Ludovarium · Milestone 03.1

[Review and run the foundation](FOUNDATION031.md) · [Capability matrix](ARCHITECTURE.md) · [Milestone 04 design](MILESTONE04.md) · [Proposed acceptance](ACCEPTANCE04.md)

Launch m031-build/Ludovarium.exe or extract Ludovarium-031.zip. Use F6 to cycle worlds or pass `-- world=salt` to start Salt Garden. Prior checkpoints follow.

# Ludovarium · Milestone 03

[Construction Kit, build and acceptance guide](AUTHORING.md) · [Capability matrix](ARCHITECTURE.md) · [Frozen software renderer](CPU.md)

Start m03-build/Ludovarium.exe for Alderwick and press F6 for Glass Reach. Earlier checkpoints below retain their original instructions.

# Ludovarium • Foundation 01

Run dist/Ember.exe on Windows x64. Keep Ember.pck, world.dll and both license files beside it. The zip in the workspace contains that set. No external editor or service is needed.

Walk with WASD. Move left and slightly up to the coffer, press E to reveal its gold marker and F5 to save. Hold D through Amber Hill until Cedar gate has been evicted. Return with A and confirm the marker remains. Hide it, then F9 to restore. Restart and press F9 to check disk persistence. E near a keeper talks. E at the inn door enters, W then E at the inner door returns. Esc quits. Saves cover coffer flags only. Godot stores road.json under user:// for this project.

## Build from the repository root

Use PowerShell 7, Git 2.39.2, Python 3.14 with pip, Visual Studio 2026 Build Tools MSVC 14.50.35717 x64 and a Windows SDK. Close the game and editor before relinking. Paths assume the audited installation. Run

    ./build.ps1
    ./verify.ps1
    ./bench.ps1 -Size 1280x720
    ./bench.ps1 -Size 1600x900

The first build needs network access. The pinned Git commit, SCons wheel version and hash-checked Windows archive range are in build.ps1. If a proxy does not support ranges, extract templates/windows_release_x86_64.exe from the official 4.8-stable TPZ under deps. compile.cmd configures vcvars64 and static CRT. profile.json limits generated bindings. verify imports, extracts notices, runs tests and exports. To regenerate original GLBs too, run ./verify.ps1 -Art with Blender 5.1.2. Only generated files in game/art and fixtures/grain.png are replaced. Review the diff before accepting an import.

For the 780M use AC power, record power mode and driver, close background loads and run the two benchmarks in a writable copy. PowerShell and the dist folder suffice for benchmarking. Inspect runs/*.log to confirm actual devices. Run at 1920x1080 on the 4060 Ti separately. For manual play use ./dist/Ember.exe --resolution 1600x900. For captures run ./dist/Ember.exe -- capture. Output goes beside the executable.

## Authoring

Import game/project.godot in Godot 4.8. Open road.tscn, select a Marker3D such as cedar, duplicate and move it on X/Z with Y zero. Give it a unique permanent Key and choose Coffer or Keeper in the Inspector. Inside toggles the inn. Exterior centers are 0,20,40,60,80 metres on X with walkable Z roughly ±5. Interior is X ±7 and Z -3 to 5. Retain original named markers for the fixtures. F6 plays the scene. Duplicate or empty keys stop startup. Renaming a node is safe if its Key stays unchanged. Geometry is generated at runtime, so the editor shows placement markers only.

See [architecture and checkpoint](ARCHITECTURE.md) and [measurements](results/README.md).


See [Alderwick milestone 02](TOWN.md) for the streamed town and CPU-only tests.

[CPU-only renderer and local launcher](CPU.md) · [Release measurements](results/cpu/README.md)
