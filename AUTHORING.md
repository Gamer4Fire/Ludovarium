# Choosing games and combining mods

Start **Kit.cmd**. The game selector on the left determines what **Launch game**, **Play.cmd** and the direct executable will open. Changing it restores the enabled list for that game. **Disable mod** clears this game's selection only. **Manage mods** lets you turn individual packages on and off.

## Try two packages together

1. Select The Last Two Beds. Open **Try the inn**. Choose **Install & enable** and confirm.
2. Open **Try Market Day** and enable that package too. The inn package gives Bea a new name. Market Day moves her. You should see both changes and the additional residents or pages in the active game.
3. Open **Manage mods**. Inspect either package. Untick one or both and choose **Apply selection**. If two packages give different names or positions to the same object the Kit identifies both. Choose which version to use, or edit one to clear the conflicting field. Applying an invalid selection keeps the previous game intact.
4. Select Signal in the Coolant. **Try sci-fi** opens Relief Crew. Enable it, then disable it and launch. You stay in the facility. Return to the inn to use its remembered selection.

## Make a change

Use **New Mod**, then **Edit existing**. Select an existing resident or readable by its original name. **Apply name** affects just the label. **Move on ground** puts the selected object on a ground-level square, even if it started upstairs. Check gameplay access in Playtest. Clearing one field leaves the other change in place. The two edits support undo and redo. Use Duplicate on your own placements to copy defaults and custom values. The copy gets a fresh identity and no quest credit.

**Requirements** lists installed packages for this game. Select any that your creation needs. Draft play tests your mod with those prerequisites. To test the full combination, install and apply it in the manager. **Install package** adds a saved file without turning it on. Use **Edit** to revise it. Save the older package before updating. A mod copied as a file is the same lineage. Start a new mod to make an independent package.

Each game supports eight installed mods. The selection is local to this PC. Single mods retain their own slots. Different combinations have separate saves. Keep original 12A packages for older saves. One legacy package can participate alongside new packages, but two old packages can claim the same numbers and must run separately. No migration silently renumbers objects.

# Your first mod

Double-click **Kit.cmd** in the extracted game folder. Choose a game, name your mod and click **New Mod**. You can also open **Try the inn** or **Try sci-fi**.

1. Click **Resident**, then a clear square near Start. Your neighbour already has a model, a routine and needs. Playtest now or choose Tailor or Porter. Grey markers show existing residents. The map shows ground-level footprints.
2. Change a name or starting hunger and choose **Apply**. Switching profiles keeps overrides. **Restore profile defaults** resets this placement. **Advanced** lets you change the routine or save the current values under a new profile name for this mod. Copying leaves other placements alone.
3. Place a Book or Terminal. Type its page and apply. Leave the advanced selectors alone for lore. An optional transfer moves an existing quest's read event to the new object. Its former stand retains the text as lore. Unlock After restricts access. Check the quest directions if moving credit away from the original site.
4. Click **Playtest**. Approach a page and press X. Press X again to close it. F6 leaves the test. The temporary game cannot access your saves.
5. Click **Package** to save a version. **Install & enable** packages it and asks before switching the active game. **Launch game** uses that selection. **Disable mod** restores the original game. **Show packages** opens local versions. **Open package** lets you edit a saved version.

Use the mouse wheel to zoom, drag with the right button to pan and click a placed square to edit it. Each square measures one metre. Choose Move and click a new square to relocate. Undo and Redo retain the same identity. A blocked square leaves your last valid design intact.

## Authoring standard for every workspace

Start general and make specifics optional. Place -> select profile -> customize -> playtest. Provide ready-to-use defaults, visible common controls and contextual help. Keep advanced options accessible in the same workspace. Mark overrides and explain which placements would change before applying edits. Retain identities, overrides, other instances and saves. Verify default play, search, switching, customization, undo, failed edits, package reopen and isolated tests through the shared validated controls. Record actual novice timing separately from automation. These rules also apply to the planned World Builder and Mod Manager. See ENGINEERING.md for the permanent acceptance gate.

## 11E � A readable object in a location

1. Open the location and its adventure. Add a Visit node between two quest stages. Give it a unique title, choose a site for its quest context and connect both ports. Set the usual condition and effect if needed.
2. In the Location palette select Ledger or Terminal. Choose a floor and place the stand on clear ground or deck. Keep unit scale, turn in quarter turns and leave space beside it. The object replaces the site's automatic trigger for that Visit.
3. Select the stand in the viewport. In the Inspector set Display Name, Read Text (1�2048 characters) and Visit Event. Choose Unlock After to hide the contents until an earlier Reply or Visit has completed. An empty access selector permits opening the page even when progress is unavailable. Quest rules still apply. A duplicate needs its own event.
4. Undo and redo edits in the scene. Validate and run the walkable draft. Resume with P if paused. Approach within 2.2 metres with a clear view. Check that the journal waits for X. Scroll with Up and Down and close with X or Esc. Check J, then read again. Only the first eligible command posts the event.
5. Publish, reopen and check the placement ID. Editing only the page or display label preserves compatibility. Moving or rebinding the stand changes the location rules. Removing a stand returns an unbound Visit to ordinary proximity behavior.

The reproducible editor workflow is in game/addons/construction/quest_test.gd. It uses the same scene placements, inspector properties, undo history, graph controls, draft and publisher as interactive editing. The proof locations are nightbook and lifepod.

# Milestone 03 · Data-driven world authoring

## 11D · Local actor relationships

Reopen copse or yard under Locations. Copy a layout to a new slug before experimenting. Use the existing effect and strike controls. Add one Resident role per participant in Melee encounters. The roles share the same strike list, action phases, held equipment checks, cost pools and defeat policies. Use Neutral for protected bystanders, Enemy of player for the traditional player opponent or Participant to let the rules below decide. The player can deliberately select and attack an active participant. An essential resident, staff member or dialogue speaker must remain protected.

* In Factions define ranks first, then Membership for each resident, then directed Relation scores. A negative score lets one side initiate against another. Positive relations and shared membership establish allies. Add a Reaction policy per observer and enable Use factions. A resident without that switch does not evaluate group relations.
* In Melee encounters add a Personal stance from a specific resident to another participant or the player. This takes precedence over ordinary faction hostility. Set the reverse direction separately when needed.
* Enable Defend self for a resident who should respond to an attack. Enable Aid allies to intervene when the resident sees an ally attacked. Each observer uses its own sight and memory settings. Without an initiating relation or intervention an otherwise peaceful settlement remains peaceful. The legacy role targeting the player takes precedence over faction settings unless overridden by a personal stance.
* Use Undo and Redo, validate the location, then walk the draft. Check who can see the first action, which tasks are interrupted and what happens after losing sight. Tab shows current activity. F8 exports decision traces. Publish from Locations to keep the graph and placements together.

A quest text edit preserves compatibility when its topic groups remain identical. Titles are compared after trimming and lowercasing. Merging or separating dialogue topics changes the rules. Keep permanent keys and the rest of the gameplay records unchanged for a cosmetic revision. Verify a disposable restored slot before distributing any update.

The Kit has no readable-prop event yet. A Visit uses proximity. A container's link requires a previously completed action. Neither lets an author attach readable text to a visible model and commit a quest event on deliberate reading.


## 11C · One-location quest workflow

Use **Locations** to reopen a published location. **Copy layout** with a new slug creates an independent placement namespace. Keep the inherited named people and choose a clear meeting point in the 3D canvas. In **Stories**, follow the graph from Start. Add a Stage and redirect the existing Reply's output to it before extending a short template. An Ending cannot have an outgoing link. Retain an existing door-linked Reply ID to preserve the lock. The text fields on the right change what the player reads.

For a discovery, add a Visit and choose a service or place from the location list. Connect the Stage to the Visit and the Visit to a new Stage. Use a Reply with Completed and the Visit as reference for a conditional report. Connect it to an Ending. For payment choose Pay coins, a solvent speaker and a whole amount. The speaker actually spends those coins. Test a slow player too. A scheduled resident can move or spend money between conversations.

Validate, then use the location's walkable preview and publish from Locations to keep the design and graph together. Reopen the same slug for edits. The integrated example is nightbook. Its record names retain the original template namespace within this isolated game. See REVIEW11C.md for automation and limitations.


## 11B · Resident groups, defeat and reporting

Open Locations and reopen **glade** or **depot**. Duplicate a layout before experimenting. The older strike editor still defines the underlying effects, gear and timings.

1. In Melee encounters define the strikes. All damage must use one defeat pool. Each strike uses a separate cost pool. Zero cost and a lethal single strike are legal.
2. Create a Resident role for each distinct NPC, up to eight. Select a relationship with the player, sight, contact memory, the player's primary strike against this resident, and their counter. Neutral roles cannot attack or be attacked. Staff, essential actors and quest speakers cannot be made hostile. Place the residents and Spawn using the 3D move controls.
3. Select Permanent or Heal to recover. Permanent means zero remains zero even inside a healing field. Recoverable actors return when healing raises their pool above zero. This setting supplies no free healing. Neutral and protected actors retain at least one point in the encounter pool. Add one Player policy for the player's recovery rule and optional second strike. Without it, permanent defeat is the default.
4. In Stories, choose a quest reply, select Incapacitated and select a hostile resident. Use a different, protected speaker for the report. This checks current status. Recovery before reporting closes the response, while a completed report stays in the journal. The Glade and Depot Watch use Lin. Existing conversation is still available.
5. Apply validates the location. To remove a linked resident or strike, change dependent conditions and roles first. Undo and redo use editor history. Launch an unpublished walk, press P to resume and use N, B, F and C. Use F4 to reset before publishing. The roster_test.gd session exercises the same controls for creation and reopening.


## 11A · Resident encounters

Open Locations and reopen **briar** or **lockdown**. Duplicate a layout for experimentation. Keep the encounter in a local location with navigation and an existing actor sheet.

1. Use Gameplay effects to define instant negative resource effects against a common defeat pool. For this version use **Automatic volume** to keep the effect out of the manual action list. Leave duration, cost, pulse and origin empty or zero. No trigger volume is required. Resistance and immunity come from the existing category records.
2. In **Melee encounters**, choose Strike and New. Set a permanent namespaced ID, caption, effect, reach in cm, and wind-up, active and recovery times in ticks. Sixty ticks equal one game second. Select a separate payment pool and a nonnegative cost. Must wear takes one unique instance. Leave it blank for an unarmed action. Use Items and equipment to assign the instance and set Equipped as needed. Apply each action. The list shows total ticks and reach.
3. Select Resident role and New. Pick a resident, relationship, sight radius, memory and two actions. Hostility permits a two-way fight. Neutral disables targeting. Essential residents, fixed staff and dialogue speakers cannot be hostile here. Use the existing 3D move tool to position the resident and Spawn. Give the two a clear path. The objective is to incapacitate the hostile actor.
4. Apply validates the draft. Select a row to edit it. Use Undo and Redo. Remove the role before removing referenced actions. Walk the unpublished draft with P to resume, period to step while paused and F4 to reset. Publish only after testing. See game/addons/construction/duel_test.gd for the same control sequence used in both examples.

Volume guides use a floor anchor at the centre of the bottom face, full positive height and the existing small floor-contact skin. Volumes may follow slopes without the interaction eye-height cutoff. A floor or solid between the anchor and feet still blocks exposure. Use separate boxes around bends.


## 10C · Consumables, tools and exposure volumes

Open the Location canvas and reopen ashvault or coolant. Use the equipment editor to define a stackable item with a maximum above one and give the actor stock. For a unique tool choose a maximum of one and place an instance. In the dialogue graph, Carrying takes a quantity archetype or a specific unique instance. Its threshold counts only the player's bag.

Under **Gameplay effects** choose Resource or Stat, a field and signed points. Choose **Consume quantity**, the quantity origin and 1–1,000,000 units. For **Reusable item**, select a unique instance or a quantity archetype and leave units at zero. Set optional pool and cost together. Older stack references displayed as legacy stacks bind to the original item type when compiled. For new content choose the quantity entry directly.

For a hazard, define a damage category and optional resistance per actor in basis points. Set the resource loss, choose **Automatic volume**, leave Origin empty and set cost and units to zero. This removes it from the manual menu. Choose **Exposure volumes**, New volume, a namespaced ID and the automatic effect. Enter fires on arrival, Stay includes arrival and repeats, Exit fires on departure. Set a minimum interval in five-tick multiples and full dimensions in cm. Choose **Place at next click** and click a supported floor. Red, cyan and violet show enter, stay and exit respectively. The base sits on the floor. The vertical extent goes up. Translation and axis scaling work, rotation is rejected. Select an existing volume to update or remove it. Undo and redo use editor history. Reopen the panel after changing effect definitions.

Validate, start a walkable draft, test both sides of the door, then publish. Drafts use disposable state. Use separate effects if overlapping sources must keep distinct timed contributions under per-source refresh. See game/addons/construction/encounter_test.gd for the repeatable Kit session.

## 08E | Floors and passages

1. In **Locations**, open **3D canvas** and choose **kettle** or **relay**. For an independent build use **New from story** with a local navigation district. Keep its named services and residents. Spawn starts on ground.
2. Pick the working floor. Each level is 3 m above the previous one. **Cutaway** hides higher placements. The selected plane works with the ordinary palette, **Place**, grid snap, selection, focus, Godot transforms, duplicate and undo/redo. Turn off cutaway to review the roof.
3. Place **Deck** on Level 1. Its upper face sits on the selected plane. Scale X/Z with the gizmo and leave thickness unchanged. Use **Ceiling** for a non-walkable lid. Build a hollow room from separate wall runs with openings. For imported shells admit the visual as Scenery and arrange **Collider** boxes along solid sections. These cyan guides compile into physical and navigation obstacles invisible in play. Ordinary imported solids retain their own oriented box.
4. On the lower level place **Stairs** or **Ramp**. The two-metre-wide link runs six metres toward local -Z, rising three metres. Turn in quarter turns to reverse or redirect travel. Its centre must snap to a whole metre. Meet the high end with the edge of the upper deck. Leave space before and after the link. Keep doors, slabs and beams clear of its headroom. Configure separate links for more floors.
5. Place a **Door** a couple of metres beyond the landing. Choose **unlock_after** in the Inspector. Move a named service upstairs with the same placement tool. Its service point and staff post move with it. Set a floor before placing actors. For modules use **Snap to visible horizontal tops** and click the visible deck or the top of a box. This uses the brush bounds, so use the floor plane for irregular art. Turn surface snapping off to insert floating beams.
6. Validate, toggle the navigation overlay and select a resident or service for **Route to selected resident or service**. Yellow shows a route from Spawn with initial locks. Cyan shows upper paths and red marks blocked segments. An inaccessible locked shop can be intentional. Walk the draft to try the unlocking conversation and inspect the resulting route. Playtest changes do not publish. Review warnings and publish separately.
7. Keep the admitted file and its dependencies immutable. Restore the original import and reimport it if an edit was made in place. Copy to a new source name for the revision, finish importing, select the existing definition, browse to the new file, inspect, then **Admit / revise**. **Rollback** checks the previous import before switching. A changed scale outside the compatible size tolerance requires a separate definition. Use the release preflight in RELEASE.md before distribution.

## 08D | Imported pieces and permanent placements

### First project

Use the private review workspace. Open the **Locations** dock, **3D canvas**, then select **windfall** or **lastmile** and click **Open**. Drag the dock tab to rearrange your workspace. Use the scroll area for commands. **Library** opens the asset window. The same action is rebindable as **Asset library** (Alt+L). Search by type or ID. Choose a definition to see its preview, triangle count, material IDs, dimensions, units, collision policy and source fingerprint. Choose **Use in canvas**, then click the ground. The dock search also includes admitted definitions.

### Admit a trusted model

1. Copy a licensed GLB, glTF with its dependent files, or compatible imported scene into the private project's FileSystem. Allow Godot to finish importing. Use a separate filename for each revision. The sample uses game/private which is excluded from Git. Keep unreviewed assets out of the release project. Use trusted files only. Resource inspection is not a sandbox.
2. Choose **Browse** and a project resource. Enter a permanent lowercase definition ID such as library:wood_crate. Record the source, owner and use rights. Pick the category. Set millimetres per source unit to 1000 for metre-based imports. Check the preview and dimensions. Some City assets needed 100000 after conversion. Use **Inspect** then **Admit / revise**. An unplaced source can be recalibrated, while an existing placement protects its unit scale.
3. Use **Module** or **Prop** for static solids and **Scenery** for nonblocking decoration. **Container** gives a persistent inspect/close flag and optional action lock. It does not spawn inventory. **Resident** creates a named individual with a unique actor state, a local nonessential resident's starting occupation and home template, and zero starting food and money. The animated rig must supply Idle and Walk clips. Choose Routine Template in the Inspector to copy a nonessential local resident profile. The new actor receives a separate ID, empty trust list and no copied cash or food. Use the local settlement and actor tools for additional rules. Rename the new individual in Display Name. The first adapter still inherits services and residents from a local district.
4. Static imported pieces accept upright yaw in hundredths of a degree and independent percentage scale. The pivot is the bottom centre of the imported bounds. Physical solids use one oriented box. An empty doorway in a single mesh will be solid. Build such openings from separate pieces. Use integer grid coordinates, ground level, unit scale and quarter turns for interactive containers. Residents use native scale, appearance and facing. Do not shear or tilt. For static and interactive models, Tint multiplies imported base colours without replacing textures. Only the RGB channels are recorded.
5. **Check** the location to expose the new cast to Stories. Select the new actor in the reply inspector. Use **Unlock After** on a door or container to select the action. The local graph and placements publish together. Toggle **Grid and collision** to inspect routes. Green edges are open, red edges blocked. Amber outlines include authored proxies. Warnings use the starting door state. They cannot predict whether a player can complete a quest.
6. Use **Walk draft** before publishing. P resumes the disposable character. Q and 1 talk, E interacts, J opens the journal, F3 overlays collision and navigation, F4 resets and F6 closes. **Publish location** writes the location. Saving the scratch Godot scene is not a substitute. Open a different save slot for a changed content signature.

### Revisions and deletion

Select a definition in Library, browse to the revised source, inspect and commit using its existing ID. Category, material slots, clip list and bounds must stay compatible. Dimension changes are limited to ten percent or two millimetres, whichever is greater. The Kit checks affected published locations before replacing the catalogue. **Rollback** swaps the current and preceding revisions. Keep both sources. Use the same workflow to reapply. Reopen a location to reload changed imports. Versioned files protect the original when an import fails.

A delete retires its ID on publication. Undo in the same editing session can restore the original object. After reopening, placing another object always allocates a fresh suffix. A deleted quest target needs its references removed or retargeted before publication. Display names, transforms, material tint and source revisions do not change a placement ID. The Kit reserves legacy gaps and never searches them for new IDs.

## 08C | Build and walk a location

1. Open the Godot project with Construction Kit enabled. Find **Locations** in the right dock. Drag the tab to move it and resize the dock by its divider. Godot manages saved editor layouts. Click **3D canvas**, select **hawthorn** or **nadir** in the published locations list and click **Open**. Select a door and use **Focus selection** or Godot F. The inspector exposes Display Name and Unlock After. Change display text freely. Scene tree names do not determine identity.
2. For a fresh layout, use **Stories** to make a graph for the local navigation settlement harbor. Connect Start to a Reply by Bea and the Reply to an Ending. Close the graph window, enter a new location ID and choose **New from story**. This takes the cast, service sites and asset references from the settlement and starts a new architectural layout. The graph is part of the location document. Edit it in Stories and use **Publish location** for the combined result. Stories' standalone Publish writes a different document.
3. Search the palette, single-click to preview, double-click or use **Place**, then click the ground in the 3D viewport. Esc cancels placement. Replacing a resident, service or spawn moves the existing marker. Use Godot's gizmos, multi-selection, snap, duplication, undo and redo. Transform in the Inspector for precision. **Turn 90** works on groups. **Duplicate offset** copies a module or linked door along X by the selected snap distance. Named people and services have unique identities. Add people through the settlement tools before starting the layout.
4. Use 90-degree yaw increments. Box modules permit independent scale from 5 to 1200 percent, centimetre positions and raised bases. Actors, services, doors and spawn use a one-metre grid, Y zero and unit scale. Avoid obstructing the original world spawn as well as the new marker. The dock shows the origin cell and validation issues. Cell seams occur every 24 metres. **Grid and collision** shows traversable edges in green, blocked edges in red and placement envelopes in amber. Correct invalid placements before testing. The overlay clears on edits. Intersecting decorative pieces are allowed.
5. Change a door's **Unlock After** to a quest action. The link uses a stable action ID. A linked door starts closed. Complete the action, then E opens it. To reproduce the boundary edit, select the door and adjacent trim in the demo and move the opening two metres east. Clear obstructions in front and behind the door. Check the inspector and undo/redo. **Walk draft** starts a disposable child window at Spawn. P resumes, period steps, F3 inspects, F4 resets and F6 closes. The draft uses the current layout and quest graph with a fresh settlement character. Use the separate 08B logical simulator for character what-if tests.
6. **Open** again to discard edits. **Publish location** validates, stages and replaces the combined record after checking for conflicting disk edits. The canvas is a scratch scene. Do not use Godot Save Scene as the publication command. Launch the published location with the game argument -- location=your_id. Existing saves require matching content. Use another slot after incompatible edits.

### Command profiles

Dock buttons and viewport shortcuts share a command registry. Select the command and **Rebind selected command**, then press the chord in the viewport. Esc cancels. Duplicate Kit chords are rejected. Avoid conflicts with Godot shortcuts. Profiles persist locally in user://construction-controls.cfg. The default leaves native navigation and selection to Godot. Two optional Alt-drag mappings swap left and middle orbit/pan, with right drag for zoom. Focus a selection first. Next object cycles selection. Only profile switching, binding persistence, custom orbit and selected editing commands were automated. Blender, Maya, 3ds Max, DAZ, Unreal and Unity are separate configuration slots initially using native navigation. No full application emulation or automatic conversion of Godot shortcuts is included. The other Kit windows retain their existing shortcuts.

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

## 09A • Factions and evidence in Locations

Start with a valid Location and a dialogue graph. Place the residents, an owned pantry and a staffed shop. Build progress replies between stages for one-time benefits. Use ordinary chats for repeatable information. Keep the base effect empty on topics with faction rules. Validate the Location, then open **Factions and reputation** from its toolbar.

* Choose **Faction / ranks**, enter a permanent key such as `guild:weavers`, its display name and the maximum rank. Click **Apply**. Select a row to edit it or **New** to start another. Changing rule type starts another row. **Undo** and **Redo** share the Location history. The display name can change. A committed faction key cannot be edited or removed through this panel.
* Add **Membership** for a person or player. Rank zero represents outsiders and needs no row. Set each direction of **Relation** separately. A score of −100 on either side forbids joint membership. Local and wider scores start at zero unless specified. Scores are integers from −100 to 100.
* Set **Access rank** for the pantry and shop. **Service minimum local** adds an independent shop requirement. Set **Witness radius** between 1 and 30 metres for a named resident. Add **Report penalty** from that witness to one recipient. Unreported incidents stay with the witness. A clear, in-range observation costs ten local points. Only an explicit report applies the authored wider penalty.
* Attach minimum rank, local or wider conditions to a topic. **Reply knows theft** uses the speaker's own evidence. Use 1 for informed, 0 for uninformed. Conditions combine. **Quest grants rank** sets a higher rank and **Quest reputation** adds a signed wider change. Both require a one-time progress reply. Remove dependent rules before replacing their targets.
* Run the Location's walkable preview before publishing. Check J, T, R, Q and G following [Play instructions](PLAY09A.txt). Drafts have no player save slot. Reopen guildhall or outpost for worked examples. The automated example in civic_test.gd uses the same graph, placement, selectors, Apply, history, preview and publish operations. In a populated project it reopens existing examples. Its temporary rename is undone before walking.

### Position recovery

F9 preserves valid saved heights. If a save is stranded, select its slot outside dialogue and press **Shift+F10** to try compatible generations newest first at the Location spawn. F10 alone tries original positions. Neither command writes a bank. Verify inventory and journal, select a different slot with 1, 2 or 3 and press F5. Retain the original files for investigation. Incompatible content, checksums and invalid simulation data still require the original packs or a valid generation.

## 09B • Character progression

Open **Locations** and select **scribe** (Archive of Ash) or **signal** (Echo Station). Click **Open**, then **Character progression**. The list pairs labels with permanent IDs. The footer shows the actual starting character with current and maximum resources. Use **New** or select a row, choose references, set the bounded integer and click **Apply**. The footer updates after validation. **Remove rule** removes a selected non-definition. **Undo** and **Redo** use the same history as the Location. Close the panel before playing the unpublished draft. The player uses I for the character sheet and J for the journal. See [controls](PLAY09B.txt).

### Make a ruleset

1. Start with a valid Location and story. Create repeatable Chat topics for player activities, paid training or perk purchases. Use a one-time Reply or Visit for XP. Link the reply to a real quest stage, and leave its base effect at Progress. Existing Pay coins replies can supply training funds. Each lesson pays the resident who offers it.
2. Reuse sheet values such as **Lore [sheet:Lore]** or add an **Attribute** or **Skill** with a permanent key, display name and initial value. The suffix is the field on the existing sheet and must be unique. The sheet namespace is reserved. Plan the key before publishing. An existing definition cannot be renamed by changing its ID.
3. Define a **Resource pool** or **Derived value** with a base, then add one **Derived term** per input. A term adds the input times a signed integer. For Archive of Ash, Focus starts at 4 plus twice Insight plus Script. Define **Stat cap** before training. **Practice** selects a chat and the number of uses for one skill point. **Training** selects a separate chat and the coins paid per skill point. **Resource cost** adds a pool debit to a chosen activity. A refused purchase spends nothing.
4. For XP, add one **Level curve** with the XP per level, then **Level cap** and **Points per level**. Defaults are level 10 and one point per level. Add **XP reward** to a dedicated one-time progress action. Leave the curve out to disable XP. The absence of practice rows disables practice independently.
5. Add **Perk** definitions with costs, **Perk bonus** entries for stat increases and **Learn perk** chats. Requirements on a perk apply to its purchase. For a perk prerequisite select the perk and set the threshold to 1. Link providers before adding dependent checks. Each click must leave a valid document. When a new gate would make a required step impossible, the previous document stays intact.
6. **Requirement** can also select a quest action or chat. Multiple rows combine. For example, the dispatch requires both Cipher analysis and Lore 5. The base story graph's skill and attribute conditions still work. The progression selector also exposes Location-defined stats. No unrestricted script expressions are accepted.
7. Use the walkable draft to verify both denied and newly available choices. Publish only after checking the journal and I sheet. Changes to the progression table require a separate save slot or an explicit migration. Ordinary games can leave the panel empty.

### Diagnosing blocked quests

In guildhall, adding **Reply requires rank** to **Sign the guild roll** for Weavers 1 would require an affiliation before the only grant. The panel identifies the reply, faction and threshold. Add an independent starting membership or a reachable sponsor first. An intentional failure should terminate at an Ending. Dynamic access, available funds, witnesses and time of day still need playtesting.

The [reproducible authoring session](game/addons/construction/growth_test.gd) uses the same graph, selectors, validation, history, preview and publish paths. [Instant sheet preview](results/m09b/scribe-overview.png) · [Cycle diagnostic](results/m09b/rank-cycle.png).

## 10A • Items and equipment

Open the Godot Construction Kit, **Locations**, reopen `vellum` or `beacon`, then **Items and equipment**. Start on a valid layout. Use **New**, choose a record kind, fill the fields and **Apply**. Select a row to edit it. Keep permanent namespaced IDs distinct from item titles. Undo and redo share the location history. Remove dependent rules before changing their prerequisites. The editor protects definition IDs and instance archetypes.

1. Create an **Anatomy profile** and select the supported rigs. Assign it to each participating actor. The selector shows the actor ID and scene rig. Profiles determine which slots work together.
2. Create **Slot** records. Reuse a body zone with different layers for underclothes and outer protection. Exclusive prevents any other layer in that zone. Pick the bone for the first occupied slot. Vellum uses torso layers 0 and 1 plus a waist slot. Beacon uses a separate exclusive head zone.
3. Add an **Archetype**. Set grams and coins per unit, stack cap, attachment style and tint. Set cap to one for worn pieces. Add an **Occupies slot** rule per required slot. Use the first for the visible anchor. Add optional **Minimum earned stat** and **Stat bonus** rules using the stat selector.
4. Add an **Instance** with its own ID, owner, count and condition in hundredths of a percent. Set Equipped to test the whole combination. The readout shows player grams, effective stats and derived maxima. Try equipping both copies of the top piece at once to see the conflict. Undo to return to the starting configuration.
5. Use Character progression to define a skill before selecting it in the ordinary story Skill condition. Change the displayed name independently. In these examples the permanent Reading skill starts at one. The second equipment piece adds two, enabling Lin's threshold-three response.
6. Close the window and walk the unpublished layout. Use **I**, arrows and **E**. Move the piece to the locker with **R** and check Lin's responses again. Exit the disposable session before publishing.

The automated Kit demonstration in `gear_test.gd` fills those same fields, submits each operation, tests undo and redo, walks the draft and publishes only after success. See [release procedure](RELEASE.md) for a clean reproduction.

## 10B • Shared effects

Open **Locations** and reopen **thorns** or **quarantine**. To work on a separate layout, enter a fresh location ID and choose **Copy layout**. This operation reissues the layout's placement namespace, preserves the adventure and referenced RPG record IDs, and validates the copy. It does not clone an entire game pack. Avoid publishing over existing locations.

**Character progression** defines attributes, skills and resources. Use **Items and equipment** for sources that require a carried instance. **Gameplay effects** uses those definitions and the selected location's actors and sites. Click a row to edit it. Use **New** for another rule and **Apply** to validate. Undo and redo share the location history.

1. Create a **Category**, with a permanent namespaced ID and title. Add a **Resistance** row for a category and actor. Enter 2500 for 25% resistance or 10000 for immunity. Unassigned actors receive no resistance.
2. Pick **Resource** for restoration or harm. Select the pool and signed amount. Use zero ticks and zero pulse interval for an immediate change. For three pulses at one-second intervals use duration 180, pulse 60. The first pulse occurs after 60 ticks. Choose a damage category for resistible harm.
3. Pick **Stat** to modify an attribute or skill immediately. Choose signed whole points, duration and pulse zero. Duration zero means the modifier stays until cancelled. A positive duration expires automatically. Earned points stay intact. The preview shows duration, points, pulses, stack policy and cost.
4. Choose **Stack** and a limit from 1 to 16, **Refresh per source** with limit 1, or **Exclusive** with limit 1. An exclusive rule rejects a second active copy on the target. Refresh replaces only that source's prior application. Costs apply on successful activation, including refresh.
5. For a free action leave the cost pool blank and cost at zero. Otherwise select a pool and positive price. Choose **Action** with a blank origin, **Carried item** with a specific instance, or **Exposure at site** with a service anchor. Exposure requires timed harm with no charge. Clicking Enter at the site is an explicit interaction.
6. Use **Walk** before publishing. Press I and cycle actions with the bracket keys. Enter activates and Backspace cancels the selected self-effect. Use a normal Skill predicate on a reply to check the effective value. The response should disappear after expiration. To test possession, choose **Carrying**, select the named instance and set minimum units to one. R and G test storage and recovery.

For a legacy 09B game, open the verified, unedited original location in the Kit before renaming progression labels. Keep its IDs and numerical rules intact. The Kit retains the original labels for comparison against a bank. A renamed copy alone cannot recover unknown original labels. Reopen the original if that profile was lost. Test migration on a disposable copy before publishing. Profile and gameplay compatibility checks still apply.

## Build a house

1. Open **Kit.cmd**, select The Last Two Beds and choose **New Mod**. Or open **Try a cottage** to edit a prepared example.
2. Find **House** in the Place column. Right-drag to pan and use the wheel to zoom. Look east of Start beyond the two timber posts, on the open ground just north of the road. Click two opposite corners. The outline follows your pointer. Pick sides from 5 to 12 squares long. Each square is one metre.
3. A default house has mortared brick walls, a stone foundation, timber boards and a flat slate roof. Its open doorway faces south, toward the bottom of the map. The roof hides while you edit. Choose **Show roof** for the exterior, then **House** to resume. Keep one clear square on both sides of the entrance.
4. Change the wall, roof or foundation independently. East wall changes width and south wall changes depth from a fixed northwest corner. Door and optional north window positions count from the west. To shrink past an opening, move it inward first. A rejected change keeps the last valid design. Use Undo and Redo to compare.
5. Hover over each swatch to see its material. Colour edits apply to that material throughout this house only. Choose **Density** to adjust the mass estimate in kg per cubic metre. The bill reports solid litres, including mortar and concealed roof framing. It does not charge inventory. Add books and residents normally. They stay on their own squares when walls move. Check clearance and whether they are still inside after resizing.
6. Playtest and approach from the south. F6 returns to the Kit. Package saves an editable copy. Install & enable changes the selected game. Manage mods restores the original by clearing the enabled selection. Keep old packages to return to a prior gameplay revision.

Each new-format mod can hold one building. Combine buildings on separate sites using different mods. Cottage.ludomod and Lodge.ludomod demonstrate alternatives at the same site. Enable only one. A legacy 12A package retains its old editing model. Create a new mod to add a house. Shape changes can make an existing save incompatible. Return to its matching package before loading.

For a dependent addition, first install the package that clears the site. Choose **Requirements** in the new mod and tick that package before placing anything there. Preview includes the required packages. Enable the whole set in Manage mods. Unrelated enabled packages are checked together at activation.
