# Milestone 03 · Data-driven world authoring

## 08B coordinated adventures

Open the Construction Kit story editor and open toll (Fairwater) or flux (Vale). Use a new adventure ID for your own work. The first quest uses the adventure namespace. Type another unique namespace beside **+ Quest**, add it and select the desired quest before adding nodes. Keep IDs stable when changing titles. Each quest needs its own Start and reachable Ending. Connect a gold stage output to a Reply or Visit, then connect its teal output to the next stage. Add a Required objective returning to its source to gate departure. The first transition discovers the quest in J. An independent quest needs no links to its neighbours.

For example, inspect ferry:finish. Choose Completed and search for toll:finish. This adds a violet dependency across quests. Changing the response label leaves the reference intact. Chat is independent of stages and cannot pay or advance. Choose the same named speaker on multiple replies. Filter by name or ID and use the numeric fields for thresholds. Validate before publishing. Resolve a red blocked path by tracing both required objectives and Completed edges. Undo and Redo apply to graph edits. Dynamic failures such as a broke speaker need playtesting.

**Play draft** runs an unsaved logical copy. Seed stages first, since seeding rebuilds the character and clears test history. A stage alone does not grant past objectives. Play earlier responses to test earned prerequisites. Pick an actor or place as spawn, adjust stats and move available stacks between pack and storage or buy a meal near a stocked seller. Inspect live conditions. Select **Walk draft in Godot** to open the same snapshot in a separate game window. Use mouse and WASD, Q and number keys, and J. P toggles time, period steps a paused tick, F4 resets to the launch snapshot and F6 exits. Player save slots are disabled. Close and relaunch after changing the draft. The compressed command argument is limited to 27,000 characters.

In a disposable project run python -B tools/accept08b.py studio to reproduce both layouts. This republishes the example files through the Kit. It then changes an unpublished response, launches both drafts and checks that the published bytes stay unchanged.

Extract the entire local Ludovarium-03.zip and start Ludovarium.exe on Windows x64. Hardware rendering is the default. F6 switches between Alderwick and Glass Reach and discards unsaved session state. Start directly in Glass Reach with `./Ludovarium.exe -- glass`. Move with WASD, orbit with Q/R, interact with E and exit with Esc. Select slots 1–3, save with F5 and restore with F9. Alderwick retains its existing save prefix. Use an unused slot when reviewing. Glass Reach has its own slots.

The optional [CPU trial](CPU.md) stays pinned to its original build and measurements. Its Mesa launcher is separate. The new headless CPU-profile check exercises game logic and does not measure software rendering throughput.

## Try the integrated kit

1. Open game/project.godot in Godot 4.8 with the native extension built and owned assets imported. Expand **Construction Kit** in the bottom panel. Enable the plugin under Project Settings if needed.
2. Pick **glass** and its **glass** pack. Search for `core:crate`, select it, set cell X and Z to 0 and 1, local X and Z to 18 and 14, then **Place selected**. The new instance is at (18, 38). Use **Open cell** for static scenery and collision. Dynamic records appear in the playtest.
3. Select the placement and change cell or local coordinates with **Move here**. Try **Undo** and **Redo** in the panel. **Apply record** commits edited JSON after validating the affected world set. Each valid change writes through to disk. **Reload** refreshes from disk. Keep IDs stable after distributing a world.
4. Search for `battery.tscn`. Pick its asset row, edit the proposed definition, set a fresh ID such as `glass:spare` and use **Save as new ID**. Search for the new definition to place it. Remove instances before removing their definition. Shared core edits affect both worlds.
5. Select **nightshift** and inspect `core:cache`. Change its label, apply, **Validate**, then **Play world**. The emergency power cell is two metres left of spawn. Press E beside it, speak to the technician and walk toward the seal at (12, 29). Toggle the seal and save. Walk east to the far end of the deck, return and check the beacon, then restore. Compare Alderwick's guild coffer with F6. Undo review edits in reverse order.

The panel edits trusted project content. It uses numeric placement and a JSON inspector. Static scenery editing uses Godot's scene editor. World launch entries are town.tscn and glass.tscn. Adding records requires no native rebuild. Re-export for standalone playback.

## Record contract

* **game/worlds** selects the grid, spawn, lighting, labels, save prefix and pack set. Each cell is a 24 m square at `cells/X_Z.tscn` under the configured directory. World positions use positive X and Z. Definitions are loaded once per world. Cell scenes stream asynchronously.
* **game/packs** uses schema 1 with id, requires, definitions and instances. Use lowercase IDs like `glass:relay`. A placement references a definition and supplies global x and z, optional yaw and schedule phase. Cells are derived by flooring each coordinate divided by 24.
* **engine/records.hpp** validates the dependency graph and builds a candidate database before publication. Dependencies precede dependents, with lexical ordering among ready packs. Overrides are complete replacements using the original ID and `"override": true`. Require the owner directly or transitively. Later valid overrides win. Glass Reach loads core, glass, nightshift. Remove nightshift from the world manifest to inspect the base models.
* **game/town/records.gd** checks resources, scene roots, sizes and animation clips. Props, doors and containers use box dimensions. Containers persist a revealed marker. Doors change collision. NPC schedules loop at 60 ticks/s and interpolate between local X offsets. The clock continues while an actor is unloaded. Paths stay within a home cell. Authors must check clearance in play. Slots store flags, clock and player position. Legacy Alderwick coffer flags are translated on restore.

## Repeatable review

Run from the repository root on the configured Windows workstation. For a fresh native build run `./build.ps1` with the pinned prerequisites in [README](README.md). Keep the locally licensed source caches and review notices available. Set GODOT03 to override the Godot 4.8 console executable. After first admission run Godot's project import before the editor tests.

| Command | Evidence under results/m03 |
| --- | --- |
| `python tools/admit.py` | Stages Blender conversions in deps/admission. Checks source hashes from fixtures/admission.json, output identity, geometry, normals, UVs, skin, clips and materials as applicable. Only fills absent approved GLBs. Mismatches require manual review. |
| `python tools/accept03.py --assets` | Two identical admission reports plus editor scratch edits, legacy regression, town and CPU logic, both world suites. Omit --assets for the quick suite. |
| `python tools/accept03.py --export --hardware` | Repeats regression, exports m03-build, runs two real-time routes at 1280×720 with a 60 FPS cap, captures both worlds and writes a separate 2,400-sample teleport CSV. |
| `./tools/unity-motion.ps1` and `./tools/unreal03.ps1` | Run after admission using the installed Unity and Unreal editors. Check unity-motion.txt and ue-motion.json. |

The graph test reverses input order, rejects eleven malformed cases, checks rollback and exercises competing overrides. The runtime suite probes a closed and opened door, toggles an object without replacing it, evicts its cell, advances the NPC clock, reloads, restores a dedicated test save and evicts again. Each route uses four 982-step legs on clear lanes. The checks require forward progress of at least 3 cm per step, floor collision, resident current cell, eight crossings and at most nine live cells. The teleport test intentionally outruns streaming.

Unity's source material uses Unlit/Texture. The lit Godot approximation retains the palette and uses legacy scalar values. Unreal checks the normalized FBX, animation duration and material texture binding. These checks do not establish pixel parity or identical bone poses in all three editors. Keep the build private for licensed review. Source caches and executable bundles stay outside Git.

## 07B Network studio

Open the Godot project with the native extension built. Choose **ConstructionKit → Network**. [Example window](results/m07b/network.png).

1. Select **New** and give the world an unused lowercase ID. With **Town** selected click three empty cells. Put two on one row and the third below the first. Use **Junction** at the fourth corner. Each dot is a cell centre. Select a placed point to change the label, keeper, start time, purse, service duration, meals and needs. **Move** relocates the selected point.
2. Select **Road** and click endpoint pairs around the rectangle. All links are bidirectional. Use a junction to turn. Select **Closure** and click the endpoints of the direct road. Red indicates a closed barrier. Repeat to reopen. **Remove road** also takes two endpoints.
3. Choose **+ Delivery** twice. Pick endpoints from the town lists and assign courier names, start seconds, unique goods and prices. Give both the same origin and start to exercise contention. Increase one courier's hunger or the buyer's shift time to observe changes. The Delivery selector reopens a contract. The world clock starts at zero, the shift window closes at 1,440 seconds, and the service control applies to all markets.
4. **Validate & simulate** checks the generated pack and forecasts sales, queues and detours. Every initial contract must be feasible. Undo and redo map or inspector edits before publication. **Save network** writes the world, cells, pack, RPG catalog and scene. **Save & play** runs that scene immediately. Tab shows the residents. F8 exports state for the Kit's Residents live trace.
5. Reopen an existing network using the Kit world selector and **Open Kit selection**. Names are presentation data. Permanent slots are append-only. Edit or move existing points in place. Use undo before publishing an unwanted addition. There is no post-publication node or contract deletion in this revision. Road removal is supported.

For a two-town 07A world choose **Road studio → Open selected world**. The original design fields are adopted as frozen identity anchors. Changing the town, merchant or courier text updates the displayed names and map labels while preserving the original pack, catalog and save fingerprint. New two-town designs use stable role keys. The namespace locks after save.

The UI replay in game/addons/construction/network_test.gd drives the same control signals and compiler for both authored maps. Bulk or AI-assisted creation must use the same Kit validation and publication paths. Never patch generated JSON to get around an editor limitation.

## 07C recurring work

[Open the editor capture](results/m07c/network.png). Use **ConstructionKit → Network**. The existing graph, marker and barrier tools described above still apply.

1. Start with a fresh ID. Place at least two towns. Connect them, using junctions for turns. Select a town to name its resident keeper and choose the opening time, purse, meal supply, initial needs and service time. Each town provides a home and a service post.
2. Choose **+ Work**. Select the resident’s home and workplace. The workplace keeper is the supervisor. Choose the same town for a local job, or a different one for a commute. Give the worker a name, departure time, deadline, wage, food and starting needs. The original internal slot label stays fixed across renames. **+ Delivery** remains available for a one-time parcel.
3. Enter start and finish in whole world seconds after midnight. Finish must follow start. It limits the time to complete service. Returning home can take longer. Set **Days, all shifts** between 2 and 30. The calendar also repeats each keeper's attendance. Select a town after adding a job to set the player's starting coins. The player pays one coin for a meal.
4. Select **Road** or **Closure**, then two endpoints. Ensure there is an open path to each workplace. Undo/redo edits before saving. **Validate & simulate** checks all required first-day visits, then reports the count of paid services, homecomings, insufficient funds, missed windows and empty supplies over the chosen term. Counts include deliveries where applicable. For a failed first day, change the shift, deadline, funds or route. Repeated shortfalls later in the term are legitimate outcomes.
5. **Save & play** launches the saved scene. Tab shows current activity and recent history. In play press F8 and inspect the resident's trace in the Kit. Use **Open Kit selection** to edit a published network. Adding a work calendar changes gameplay data, so keep older profiles for existing saves.

Bellford demonstrates one scheduled worker and one reserved delivery to the same keeper. Uplands uses a different road orientation and combines a same-town worker with a commuter. Both were built using the visible controls in the [editor replay](results/m07c/network-kit.txt). The bulk replay uses the interactive undo, validation, publication and playtest paths. No generated pack needs hand editing.

## 07D continuing calendars

Open the Construction Kit network editor. Use **New** for an independent world ID or **Open Kit selection** to work on the selected map. Place two towns on one row and connect their centres with Road. A second path via two junctions lets workers detour. Set market hours and initial coins on each town. Add **+ Work**, choose Home and Workplace and set Start, Finish by, Meals and Wage. Times are seconds within a 1,440 second day. Leave room to walk both ways. The default calendar ends after seven days.

Enable **Continue daily after preview** on a Work entry for a continuing world. The days field now sets a preview horizon of 2 to 30 days. This switch covers every shift including the market posts. Deliveries remain one-time contracts. A personal locker is assigned automatically under the world namespace. Toggle back for an explicit finite term. Changing the mode changes the pack signature, so use a new save slot and retain the original pack for existing saves.

Use **Undo** and **Redo**, then **Validate & simulate**. Check returns, paid visits, shortfalls and meals. A valid work schedule needs a funded first visit and time to get home. Raise initial funds or lower the wage to delay shortfalls. Nothing tops up automatically. **Save network** publishes the pack, catalog, cells, scene and world. **Save & play** launches it. [The editor demonstration](results/m07d/network-kit.txt) uses those same controls for Fairwater and Ridgeway. [Editor capture](results/m07d/network.png).

In play, approach a resident and use G to purchase a spare meal. K and L store one meal and one coin respectively in the personal locker. Hold Shift with either key to retrieve one. The locker is accessible anywhere in these calendars. Beds and other residents are not deposit targets.

## 08A dialogue and quest graphs

Open **Construction Kit → Stories**. Select an adventure and **Open**, or choose a living world, enter a new lowercase identifier and click **New**. New graph IDs use that namespace. Choose the world before creating the document. Changing the dropdown alone never retargets an open graph. An adventure has one quest with its own save slots.

1. Add one **Start**, then **Stage**, **Setback** or **Ending** cards. Drag cards by their headers. Pan and zoom the canvas, or jump with the record dropdown. Select a card to edit it on the right. Stage title and guidance appear in the player's journal.
2. Add **Reply** between stages. Connect the stage's gold port to the reply's gold input and the reply's teal output to the next stage's teal input. Choose a speaker from the resolved residents. The reply title is the player's topic and the body is the response. Multiple replies from the same stage create branches. Disconnect a wire by dragging it off its socket. **Undo** and **Redo** also cover movement and edits.
3. Add **Visit** instead of a reply to trigger on entering a site's interaction radius. Choose a site, not an actor. Use one visit per site per stage. Link a failed choice to a Setback and create a new response from that setback back to the previous stage. A resolved action is spent, even after returning. Leave at least one other way forward.
4. For parallel work, connect an action back to the same stage and choose **Required** or **Optional**. The action ID is its stable objective ID. Every required action must complete before an Advance transition. Optional actions remain available until leaving the stage. Use **Completed** to require a particular earlier action.
5. Pick a typed condition and matching reference. Skill and Attribute use the player's current sheet. Knows and Trust use the speaker's real contacts and relationship scores. Carrying checks a specific instance in the player's pack. The minimum is inclusive. Use Select All to replace a numeric field. Invalid pasted values revert to the last accepted integer. A red diagnostic may persist while connecting an incomplete graph.
6. **Progress** changes quest state only. **Pay coins** takes funds from a local speaker through the inventory service. **Open road** changes a regional gate using its road command. These options are filtered by world and action. Validate, simulate alternative routes and check that the speaker can still pay or the road can open.

### Isolated Play draft

**Play draft** creates a fresh simulation from the selected world and compiles the unsaved graph. It starts paused. Spawn at a named person or interaction point, choose a starting stage, set skills and attributes, move items between a personal locker and pack, or buy a regional meal near a seller. Seeding a stage resets the disposable world and history first. Choose the stage before changing the character. Use **Run**, **Pause**, **+10 s**, **Inspect live conditions** and **Reset**. The right panel displays the actual condition result and journal. Click a response to execute it. A visit may fire on spawn or advance. The highlighted stage shows current progress. **Edit** returns to the graph. This is a logical playtest without scene rendering or player save access.

**Publish** validates again and stages one adventure file. If the existing file has changed externally, reopen it before publishing. Play with `Current\Ludovarium.exe -- story=reedlight` or `-- story=deadband` after exporting the new content. For direct editor testing launch the town scene with the same user arguments. Q talks, 1–5 select choices, Left/Right page through replies and J shows the journal. Walk away to interrupt. Reconnect to resume from the last accepted response.

The [Kit demonstration](game/addons/construction/story_test.gd) creates both graphs through the same record creation, typed connection, validation, preview and publication methods as the window. [Editor capture](results/m08a/stories.png). Rerun in a disposable review copy so the fixture builder never replaces individual design work.
