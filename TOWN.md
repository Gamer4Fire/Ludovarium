# Alderwick • local review build 02

Extract Town-Review.zip into a writable folder. Keep this build private to the asset owner's testing machines. Start Alderwick.exe. WASD moves, Q and R turn the camera, E toggles the nearest coffer, 1–3 select a slot, F5 saves and F9 restores. Esc exits. The game starts at the guild market. A walk of roughly 50 metres along a street unloads the center. Return to check the relic, or restore the saved position.

## Low hardware settings

* Default runs Compatibility at the requested window resolution. Near shadows use a single 1024 atlas, fading out at 19 metres. NPC position simulation continues independently of pose sampling. Nearby poses target 60 updates per second, falling to 20 beyond 12 m, 10 beyond 24 m and 4 outside the camera. Interactive play caps at 60.
* For full shadows and animation run `Alderwick.exe --resolution 1920x1080 -- full`. Shadows extend to 40 m.
* Low.cmd selects 1280×720, 75% internal scale, no real-time shadows, increased fog and a 30 FPS cap. HUD stays at output resolution. Collision, records and animation clips stay the same.
* These are fixed profiles. Use the default on an integrated GPU before dropping resolution. No graphics hardware was disabled during testing.

## Same-build check on another PC

Run Benchmark.cmd from the extracted folder on AC power. If local script execution is restricted, use your normal approved PowerShell workflow for measure.ps1. The script verifies the EXE, PCK and DLL against hashes.txt before launching. It writes local measurements/*.csv, JSON and renderer logs. Preserve that folder separately per machine. No sign-in, editor, internet or automatic upload is needed. The default set runs headless plus five GPU configurations. Compare only runs with identical hashes, mode and dimensions. Check actual adapter names in the logs.

For CPU software drawing only, on a workstation with Unity Hub's SwiftShader already installed, run `./measure.ps1 -Cases software,software-low` in PowerShell. This is an optional development test. The driver override applies to the child process. Unity Hub and its DLLs are not part of the game. Renderer selection is checked in the log.

## Rebuild and author

From the repository root use ./build.ps1 then ./tools/town.ps1 -Reimport. Blender 5.1.2, the owner's Human Basic Motions FREE Unity cache and Desktop/Synty/POLYGON_Adventure_Pack_SourceFiles_v6.zip are required for conversion. ./tools/town.ps1 without switches reuses generated art. Add -Compare to run the separate Unity 6000.4.3f1 and UE 5.7.4 probes. Content-only source art stays under ignored deps and game/private. The project still opens the original road by default. Open game/town.tscn and press F6 for the town. The Alderwick release preset selects it automatically.

Edit game/cells/X_Z.tscn in Godot to place scenery. Each 24 m square uses local coordinates from 0 to 24. Leave Street0 in place. The 25 checked-in scenes are authoritative. tools/layout.py records the early blockout only and refuses to overwrite. tools/bake.gd rebuilds the original shared vertex-coloured scenery from shape definitions. Save edits to individual lots in the cell scenes. game/town/records.gd defines two persistent records per square. Keep IDs unique and stable across releases.

Local tests and captures are for feasibility and do not grant redistribution rights. The Unity model and motions are from Kevin Iglesias, Human Basic Motions FREE. Five scenery props are from Synty POLYGON Adventure. Verify the owner's terms before publishing. The archive includes Godot and godot-cpp notices.
