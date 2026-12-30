# Alderwick • software rendering trial

Double-click **cpu-build/Start-CPU.cmd** on this workstation. It sets VK_DRIVER_FILES for this game process to the adjacent Mesa Vulkan driver and requests the Mobile renderer at 1280×720. On this PC the first launch can spend 15–25 seconds compiling. No system driver installation, firewall exception, or reboot is required. Check play.log for llvmpipe after exiting. Starting Alderwick.exe directly still uses normal hardware settings.

From PowerShell in cpu-build use `./Start-CPU.cmd 540`, `./Start-CPU.cmd 900` or `./Start-CPU.cmd 1080` to change native resolution. WASD moves. Q/R orbit. E interacts, 1–3 select a slot, F5 saves, F9 restores, Esc exits. The CPU launcher uses the same save location as the town build.

## Why this works

The primary improvement was replacing the old software Vulkan backend with Mesa's Lavapipe (device name llvmpipe). It uses CPU cores for Vulkan rendering. Windows may still use a graphics adapter for the desktop and presentation. No GPU was physically removed.

The CPU profile uses a 512×512 directional shadow atlas out to 15 metres, harder edges, a 34 m far plane, fog and a 3-pixel mesh detail threshold. Animated characters, UVs, textures and nearby moving shadows stay active. A shared pavement mesh keeps the paved surface and raised curbs, removes sub-centimetre side faces and stops the flat roadway casting shadows. It still receives shadows. The optional diffuse shader keeps the albedo texture, tint and vertex colours, computes direct diffuse light with shadow attenuation, and approximates warm ambient light. It drops specular and material roughness response for opaque standard materials on the CPU path. Emissive and transparent materials retain their original shading. The shader targets this town's material set.

The ordinary road and town executables are untouched. This is a local private test build with the same owned content restrictions as TOWN.md. Do not distribute the bundled content or driver without reviewing licensing and notices.

## Reproduction

On a fresh checkout first follow TOWN.md to build native bindings, convert private assets and generate notices. Run ./tools/cpu-build.ps1 at the repository root. It fetches the pinned [Mesa 26.3.3 Windows release](https://github.com/pal1000/mesa-dist-win/releases/tag/26.3.3), verifies the archive and Vulkan DLL SHA-256 values and uses the existing 7-Zip installation for local extraction. Only the local driver manifest is selected. It does not register a system Vulkan ICD. This machine's first portable OpenGL experiment failed to initialize. Use the Vulkan path here.

Run from cpu-build in PowerShell.

    ./cpu-bench.ps1 -Cases diffuse,repeat720,900,1080
    ./cpu-bench.ps1 -Cases reference,shadows,optimized,road,540,native,diffuse540
    ./cpu-bench.ps1 -Cases diffuse-capture,fast-stress

Each case writes CSV samples, a renderer log and a summary under measurements. The capture case writes PNGs. To validate records and summarize, run `python ../tools/cpu-report.py measurements`. Use distinct output folders when repeating. Keep the PC plugged in, avoid other heavy workloads and compare matched scenes and window sizes.

## Measurement design

The continuous walk is a fixed 36 m traverse past the town market across two grid boundaries, with a small camera orbit. The first 45 frames warm up. Each of 360 measured intervals advances the scripted walk by 10 cm and simulation by 1/30 s. The test moves the player directly and performs a collision query. It does not exercise manual input. The benchmark requests a hidden window, uses real software drawing, and excludes startup. FPS equals total frames divided by total wall time between process callbacks, including long intervals. Godot reported VSync fallback. These are engine intervals rather than monitored display refreshes. Real-time gameplay, very old CPUs, sustained thermal load and denser worlds need separate tests.

The report checks for llvmpipe, moving animation time, nonzero geometry in both colour and shadow passes, resident current cells, NPCs and new cell insertions. The separate quick stress route deliberately teleports to missing cells. It is excluded from playable frame-rate claims. See results/cpu/README.md for measured values.
