# Ludovarium capability roadmap

## After 11B

Use playtest feedback on switching targets, defeat and recovery before expanding combat. Ranged play, advanced custom spells, large battles, tactical turns, parties, crafting, destruction, terrain generation and the Mod Manager remain separate. Preserve the existing World Builder and optional simulation tracks.


## After 11A

Review the two small encounters for feel before extending combat. Ranged play, advanced spell creation, tactical turns, parties, crafting, destruction, terrain generation and the Mod Manager remain separate. Retain the existing material, World Builder, simulation and social-history tracks.


## After 10C

Keep encounters separate from attack resolution. Future work includes swept continuous triggers for fast movers, richer geometry and distinct emitter attribution. Preserve independent tracks for material responses, fitted apparel, combat, crafting, World Builder terrain, optional simulation and the Mod Manager.

## Historical 09A review and next milestone

Locations now include optional factions, authored access and witness rules, directed relations, separate standings and story effects. See [09A review](REVIEW09A.md). Character progression is next after review, with reusable advancement rules, gated choices, transactional costs and migration across both RPG rulesets. Combat, crafting, terrain generation and the full Mod Manager stay separate.

## Permanent track — Ludovarium World Builder

World Builder will be a separate offline application. An author chooses a seed, world extent, resolution, enabled history modules and a historical date. No generator or prehistory workload is required for a hand-built RPG.

1. Generate geography first. Establish a coordinate system, terrain elevations, watersheds, rivers, standing water, climate, biomes and finite natural resource deposits. Reserve valid surface and traversal data for settlements, roads, ports and interiors.
2. Seed populations according to carrying capacity and access. Advance region-scale settlements, migration, trade, cultures, borders and political transitions at coarse intervals. Resolve significant people, journeys, property, affiliations and witnessed events individually. Conserve population and possessions on promotion. Allocate a permanent identity before interaction. Derive stable seeds from world, module version, identity and logical event order.
3. Let authors inspect history and choose a date. Materialize a playable snapshot with active schedules, routes, ownership, knowledge, faction relationships, quest references and provenance as of that date. Exclude future knowledge. Test replay from the nearest earlier checkpoint against generation to the same date. Pin module versions and content dependencies.
4. Design the shared format and validators before generation. Builder, Kit and runtime consume one versioned world manifest, pack order, units, namespaced records, placement ledger and typed C++ rule interfaces. Producers write identical definitions, instances, spatial layers and event data. The Kit must be able to open, edit and play a generated district directly. A handcrafted district can replace a generated one while preserving external references.
5. Store generated base data, stable allocation keys, retired identities and author overrides separately. Regeneration performs a three-way merge against the previous base. Preserve author additions, deletes and edits. Expose conflicting changes and dangling references for explicit resolution before atomic publication. Keep the previous snapshot recoverable. Never silently regenerate an encountered character or reassign property.
6. Apply identical schema, resource, navigation, reference, quest, save and export checks to all producers. Retain every rejection as a replayable regression fixture with seed, versions, date, input packs, smallest failing world and diagnostics. Reproduce through the hand-authoring path, classify generator failure versus a Kit/runtime defect, fix the responsible side and require both paths to pass. Include mixed-origin reload, regeneration, ownership and date-selection cases. Keep deep simulation opt-in after export.

This track is planned. Population-scale work and the century benchmark remain deferred.

## Historical status after 08B

Coordinated quests, reusable conversation and walkable draft testing are at prototype review. Reserve full 3D location editing for a dedicated milestone. Factions, combat, crafting, aggregate populations and the full Mod Manager remain deferred.

The product is a lightweight toolkit for original single-player RPGs. The reference range spans the systemic character building of Morrowind, autonomous town life of Oblivion, accessible exploration of Skyrim, choices and consequences in Fallout 3 and New Vegas, and modular equipment and settlements in Fallout 4. The games are design references. Content, names, maps, dialogue, artwork and assets must be original or appropriately licensed. Planet generation, space travel and shipbuilding are outside this roadmap.

## 07A status

The historical tables below retain the 05 baseline. Subsequent prototypes added rule-driven character sheets and transfers (06), typed inventory and elapsed-time tests (07 review), and named journeys between two settlements (07A). [Road studio and its audit](REVIEW07A.md) demonstrate creation, interception, persistent ownership, one scheduled sale, gated travel and named first visits. The shared record is authoritative even when no views exist.

Next gate is independent review of the two-town prototype. Future work could include road networks, multiple simultaneous trips and conflicts, more varied local schedules, independent author trials and scalable persistence. Treat demographic activation, households, production, trade policy, migration and long history as separate optional proposals. No aggregate feasibility claim follows from three named residents.

## How to count a capability

A demonstration earns prototype status. A reusable feature needs a documented schema, kit controls, validation, undo/redo, an exported build, migration tests and at least two independently authored examples using the same runtime. A commercial candidate additionally needs supported-version policy, legal clearance, performance budgets, diagnostics, accessibility and a successful handoff to an author outside the implementation team. One successful game is insufficient evidence.

The tables describe target work and tests. Only the **05 baseline** column describes shipped prototype behavior. Stages are a proposed sequence, not dates or implementation commitments.

| Stage | Focus | Exit gate before expanding |
| --- | --- | --- |
| A | Authoring, traversal and simulation reliability | A second author builds an exterior and connected interiors, diagnoses an unreachable service and releases an upgrade without a native rebuild. |
| B | Rules, identities and story state | One dialogue, reputation and progression framework supports two unrelated campaigns and a save upgrade. |
| C | Items, equipment and encounter simulation | One actor and effect model supports a fantasy encounter and a technology-based encounter without game-name branches. |
| D | Long-lived parties, economies and player construction | Companion and building changes survive travel, offscreen time, edits, conflicting ownership and save restoration. |
| E | Public creation and commercial delivery | An independent studio assembles, profiles, localizes, patches, packages and redistributes a rights-cleared game with the supported toolchain. |

Mod compatibility, performance and release hygiene are continuous requirements from A. Authors should be able to omit entire feature families from a game.

## World and actors

| Capability | 05 baseline | Reusable tool and next work | Proof required |
| --- | --- | --- | --- |
| A · Exterior world authoring | Streamed 24 m cells, namespaced definitions, instances, placements, asset admission and kit validation | Layered terrain, water, roads, biomes, region lighting, weather, foliage scattering, snapping, previews, multi-selection, prefabs and deterministic generation seeds. Bake visibility, collision and distant representations. | Two landscapes share buildings and props. Editing one tile rebuilds only the affected neighborhood. Traverse seams under a fixed memory ceiling. |
| A · Interiors | Kit-authored stacked interiors with quest gates, compound inclines, services and persistent floor position | Room and portal editor with linked interior spaces, keys, access permissions, schedules, floors, stairs, lifts, acoustics, detection volumes and lighting zones. | A multi-storey inn and a separate underground site support player and NPC round trips, blocked exits, schedule locks and saves on both sides. |
| A · Navigation | One-metre navigation, layered AStar3D, narrow-link occupancy, alternate paths and gate invalidation | Diagnose clearance by agent size, edit links and costs, support slopes and layered floors, bake hierarchical routes, invalidate dirty regions on moving obstacles. | Two maps route different body sizes and a following companion around a changed bridge. Show inaccessible targets with a cause. |
| A · Autonomous life | Needs, personality, finite supplies, shifts, social requests, staffed service, interrupts and decision snapshots | Author reusable occupations, obligations, witness knowledge, risk, social memory, resource production, daily exceptions and recovery policies. Inspect why candidates failed. | Swap traits, employers and known resources across settlements. Replay loaded and unloaded days with identical transactions and protected state. |
| A–B · Player and presentation | First/third person mouse controller, configurable locomotion, interaction and collision-aware camera | Input remapping, controller support, accessibility presets, body/face creation, animation states, swimming, climbing, stealth, audio cues and camera profiles. | Complete a route with two input devices and two rigs. Verify readable UI and safe camera behavior in tight spaces. |

## Narrative and role-playing rules

| Capability | 05 baseline | Reusable tool and next work | Proof required |
| --- | --- | --- | --- |
| B · Dialogue | Context labels and authored lines | Conversation graph with conditional topics, response history, speaker aliases, checks, disposition, interruption, subtitles, voice keys, localization and fallback. | The same graph changes responses by relationship and knowledge. Resume after interruption and identify unreachable lines before export. |
| B · Quests and world consequences | Protected actors and objects only | Objective graph, stage predicates, optional branches, failure and recovery, timers, journal, encounter triggers, reusable job templates and versioned events. Route all effects through atomic world transactions. | Finish an original investigation through negotiation, discovery or a failed lead. Loading mid-branch never doubles rewards. Reassign or protect an essential role. |
| B · Factions, reputation and law | Individual trust, ownership and access checks | Faction/rank editor, territory, asymmetric relations, disguise, witnessed crimes, evidence, bounty, forgiveness and separate local/global reputation. | One witnessed act changes services and dialogue in one region. Uninformed actors stay unaware until a report arrives. |
| B · Character progression | Basic needs and personality only | Stat, skill and trait definitions, derived formulas, training and use-based progression, awarded experience, perks, attributes, leveling, respec and difficulty curves. | Author both a classless practice-based game and a level-and-perk game. Detect cyclic modifiers and preserve characters across tuning changes. |
| B–C · Inventory and economy | Meal counts, cash, leases and limited transfers | Item archetypes, unique stacks, containers, weight, value, condition, theft, vendors, barter, restocking, trade UI and conserved transfers. | Move a uniquely modified item through a corpse, companion, vendor and stash. Interrupt a trade and verify exactly one owner. |
| C · Equipment | No equipment system | Body slots, layered armor, two-handed rules, sockets, visible gear, equip restrictions, material variants, stat effects and first-person models. | One item library fits two compatible rigs. Equip, break, repair, unequip and reload without duplicated effects. |

## Gameplay and construction

| Capability | 05 baseline | Reusable tool and next work | Proof required |
| --- | --- | --- | --- |
| C · Shared encounters | Movement and actor state only | Data-driven effect definitions, teams, perception, stealth, detection, alerts, damage types, defenses, status durations, resistances and encounter reset policy. | Two unrelated rulesets reuse the same event, targeting and consequence system. Offscreen resolution obeys quest constraints. |
| C · Melee | None | Attack windows, reach, swept hits, blocking, stagger, stamina, interrupts and animation events. | Switch weapon and body scale via data. Verify a single hit per target, consistent timing and wall obstruction across frame rates. |
| C · Ranged | None | Projectile and hitscan definitions, bows and firearms, ammunition, reload, spread, aiming, cover, body zones and optional tactical time control. | A bow and a modular rifle share targeting and effect tools. Test obstruction, ammo accounting and save/load during reload. |
| C · Magic and abilities | None | Cast styles, resource costs, concentration, area/target effects, summons, enchantments, custom combinations and effect stacking limits. | Build healing, an area hazard and a temporary summon from shared effect records. Verify cancellation and expiry offscreen. |
| C–D · Crafting and modification | None | Recipes, workbench permissions, ingredients, salvage, repair, alchemy, enchantment, attachment conflicts, previews and reversible modifications. | Author an herbal recipe and a component upgrade. Failed operations consume nothing. Reload preserves the exact modified item. |
| D · Companions | Ordinary independent residents only | Party slots, recruitment, affinity, commands, loadouts, follow/wait, formations, catch-up, dismissal and role protection. | Recruit a civilian and a specialist. Cross doors, wait offscreen and dismiss to valid homes with inventories intact. |
| D · Settlement building | Static kit-authored settlement records | Player placement, snapping, support checks, build permissions, storage, jobs, resource/network links, budgets, undo, demolition and route updates. | Build two different layouts, assign workers, obstruct an entrance and resolve access. Save, unload, restore and remove a structure safely. |

## Shipping and extensibility

| Capability | 05 baseline | Reusable tool and next work | Proof required |
| --- | --- | --- | --- |
| A–E · Mod support | Ordered packs, namespaces, dependencies, overrides and conservative signature checks | Package manifests, explicit compatibility ranges, conflict inspector, field-level patches, migrations, load profiles, opt-in script permissions and isolation for untrusted content. | Independently install two extensions, resolve conflicts, update one, remove the other and recover the original save. Current trusted project packs are not a public mod sandbox. |
| A–E · Performance | Hardware default, low settings, historical software experiment, streaming and simulation receipts | Record per-subsystem CPU, GPU, memory, I/O and frame pacing. Scale shadows, resolution, visibility, animation update rates and crowd work independently of game logic. | Run identical content on integrated and discrete hardware. Proposed low-tier target is 30 FPS with p95 frame time at most 33.3 ms and p99 at most 50 ms on a named minimum device. Demonstrate stable memory, cold loads and long sessions. Keep software rendering separately labeled. |
| A–E · Production and rights | Local private builds and provenance examples | Reproducible imports, revision history, collaborative merges, automation, localization, crash reporting with consent, dependency notices, licensing inventory, export presets, signed releases, patch rollback and supported migrations. | Produce a clean-machine build from documented inputs. Audit commercial and source redistribution rights separately. Remove review-only assets before any public release. |

Every gate includes [release hygiene](RELEASE.md). Record failures and outstanding limits with the benchmark evidence. An independent review can reopen a gate when new content exposes a hidden assumption.

## 07B and the path to a native Mod Manager

07B proves authorable road graphs, two concurrent contracts, observation-independent named people and label-only renaming. The following mod design is a forward contract. Current JSON packs, whole-record overrides and existing signature checks remain supported. The full manager is deferred.

| Stage | Shared service and author experience | Required proof |
| --- | --- | --- |
| Pack identity | Versioned manifests identify publisher namespace, permanent pack ID, schema and content versions, engine compatibility, required and optional dependencies with version bounds. Record, placement and unique item IDs survive renames. Tombstones reserve retired IDs. | Missing packs, cycles, bad version ranges, ID reuse and unresolved typed references fail before activation. |
| Resolution | A native library used by the Kit, runtime, command-line checks and future manager resolves a DAG. Dependencies precede dependants. Persist user priority for independent packs and break equal priorities by permanent pack ID. Reject duplicate versions of the same active identity. | Shuffled directory enumeration produces byte-identical resolutions and provenance. Disabled packs perform no runtime work. |
| Typed modifications | Address a permanent record and a versioned field path. Operations include checked scalar replacement, keyed insertion, keyed removal and explicit deletion. Require units, old-value or base-version preconditions and schema types. Lists use stable element IDs. | Independent changes to a merchant name and shift merge. Identical assignments coalesce. A bad unit, stale precondition or missing target is rejected. |
| Conflict policy | Merge non-overlapping operations deterministically. Incompatible writes, delete versus edit, broken references and mutually exclusive requirements are blocking conflicts. Show both sources, fields, old and proposed values and the dependency path. Order alone cannot suppress unresolved conflicts. | Two mods changing one price require an explicit decision. A compatibility pack declares both inputs, expected versions and the chosen typed field operation. Upgrading either invalidates stale patches. |
| Profiles and saves | Resolve into an immutable profile with ordered pack IDs, versions, hashes, active options, patches, schema versions and a fingerprint of effective gameplay records. Separate presentation metadata. Stage and validate a complete profile before atomic activation. | Exact matches resume. Compatible cosmetic edits keep history. Changed logic requires an explicit tested migration using a disposable copy. Missing content offers restore profile, locate dependency or cancel without bank mutation. |
| Native manager | Provide profile creation, local installation and removal, dependency inspection, conflict explanations, patch authoring, preview, rollback and launch. Share validation and resolution with the Kit through one native API. Keep mod code execution and distribution rights separate from data resolution. | The same inputs in the Kit, offline validator, manager and game yield identical results, errors and save compatibility. Failed installs leave the previous profile playable. |

Next regional work requires review. Extend shared schedules and local movement before adding deeper economic modules. Anonymous populations, households, production, demographic change, migration and the century benchmark remain deferred. No new quest, combat or crafting surface ships in 07B.

## 07C consolidation checkpoint

Shared native planning, motion, action claims and finite postings now support a bounded calendar with local work, cross-town services, homecoming and a nearby player exchange. The Kit edits those obligations. Existing games can omit the calendar. Further integration of the legacy offer and navigation adapters requires replay equivalence. Growing beyond finite terms will require persistent checkpoints and bounded history compaction. The mod architecture above remains the design baseline. Aggregate populations, households, long histories, century-scale benchmarking, the Mod Manager and unrelated gameplay remain deferred until separately authorized.

## 07D independent review boundary

Continuing calendars, transaction authority and daily native checkpoints provide the baseline for further RPG work. After independent acceptance, return to reusable dialogue and quest tools, factions and reputation, character progression and the subsequent gameplay capabilities above. Use the same persistent IDs and protected save state. Keep regional simulation optional for simple RPGs. Aggregate demographics, households, production chains and long-history experiments remain a separate optional track. The full Mod Manager remains deferred.

## 08A dialogue and quest foundation

The next decisions follow independent review. Expand from one adventure graph per launch toward coordinated quests, reusable dialogue fragments, localization, authored faction/reputation consequences and progression. Maintain the existing scope boundaries on combat, crafting, population simulation and the Mod Manager.

**Core world-authoring milestone.** Integrate Godot's 3D viewport, asset dock, transform gizmos and editor undo stack with Kit identities and publication. Drag resources into a scene, snap to surfaces or a grid, move, rotate and scale instances, inspect overrides, build rooms and exteriors, then visualize collision, navigation and streaming boundaries. Prove edits survive reimport, cross-cell movement, undo and immediate playtest on two independently built environments.

**Configurable fictional calendars.** Add per-game named eras, months, weeks, leap rules, date formatting and conversion to authored day lengths. Keep the monotonic tick clock and physics cadence independent of fictional dates. Test an irregular calendar and a setting without Earth months or weeks across save/restore and scheduled events. Existing 86,400-tick simulation days carry no requirement for Earth chronology.

## Optional tracks after the 08C review

These are future design and evaluation targets. Ordinary authored games must be able to omit each system and its processing costs.

* **Abilities and time.** Store typed conditions, costs, effects, cancellation and ownership in reusable records. Give a common scheduler deterministic tie ordering and execution policies for real time, real time with pause, turns and hybrids. Test the same ability under every policy, including refunds and interrupted saves.
* **Party and perspective.** Optional direct control of persistent companions, formation slots, path reservations and first-person, chase, tactical and isometric cameras. Switching control must preserve identity, inventory and pending actions.
* **Bodies and devices.** Configurable anatomy, equipment and augmentation slots with compatibility checks. Model connected world objects as typed device links. Fictional hacking puzzles can change game device states through validated transactions.
* **Knowledge and surfaces.** Conditional discoveries should expose different descriptions, prompts and actions. Build a reusable material library joining rendering, friction, mass, sound and gameplay properties. Give the Kit typed editors, provenance, override inspection and previews for surface reactions such as wetness, heat or footprints.
* **Optional fracture.** Before adoption, evaluate [GAMS](https://store.godotengine.org/asset/demideitydevelopment/gams-godot-advanced-mesh-shatterer/) in a separate C++ prototype. Verify the reported MIT terms and dependencies, reproducibility, geometry budgets and 780M performance first. Compare glass shards, wood splinters and structural chunks against pre-fractured pieces and a low-cost intact/broken swap. No shatter dependency ships in 08C.
* **Bounded debris.** Budget active rigid bodies, contacts, lifetime, draw calls, memory and save bytes per cell and globally. Batch small settled fragments as cosmetic clutter. Persist fracture state and cosmetic seeds on the permanent parent ID. Give collectible or independently interactive fragments stable IDs and conserved ownership. Larger settled pieces may keep simple static collision. Destruction and repair must invalidate routes, update access and world consequences, and prevent duplicated salvage after reload.
* **Editor presentations.** Feed a conventional menu/toolbar, tabbed workspace and optional ribbon from the same command registry. Extend shortcut coverage across older specialist editors and verify navigation and selection conventions per application before shipping branded presets. Keep workspace layout choices separate from game data.

## Further bounded location work after 08E

08E covers fixed-storey decks, ceilings, stairs and ramps. Review this foundation before returning to factions and progression. Further location work remains optional and independently scoped.

* **Layered floors.** Extend height-based storeys with named floor records, variable heights, per-floor cell ownership and selection filters. Demonstrate stacked rooms sharing X/Z without routing, interactions or picking through floors. Migrate old placements to a single explicit floor.
* **Stairs and transitions.** Extend the current fixed links with variable width, explicit traversal costs and access requirements. Verify player and NPC ascent, obstruction, mid-transition saves and unloading before adding lifts or moving platforms.
* **Terrain authoring.** Support bounded height tiles, seam-safe brushes, undoable changes, material painting, slope constraints, and collision rebuilds restricted to changed tiles. Measure 780M memory and streaming budgets independently.
* **General navigation.** Compare tiled navigation meshes and deterministic sparse portal graphs against the existing grid. Require clearance for varied agent radii, dynamic obstacle invalidation, unloaded continuity, inspection and profiling. Keep the simpler grid available.
* **Asset extensions.** Evaluate convex assemblies, multiple collision profiles, explicit attachment sockets, per-surface material overrides, animation retargeting, dependency-aware asset storage and revision branching. Treat richer materials and destruction as later optional tracks.

## 09B review • character growth

The prototype now covers training, repeated skill use, XP thresholds, point purchases, additive perks, resource costs and quest checks in authored Locations. The next implementation scope requires independent review. Keep equipment, combat, crafting, large terrain and the full Mod Manager as separate capabilities.

**Social history follow-up.** Introduce a versioned native checkpoint per jurisdiction before the current 256-event limit. Store the covered sequence number, clock and content signature, directed standings, memberships and ranks, once-only grants, suppressed duplicates and a digest binding the associated quest and inventory checkpoints. Preserve each unresolved incident by permanent ID with source, actor, original observer, eligible recipients, disclosure state and knowledge. Preserve the facts required by live dialogue and protected objectives even when human-readable transcripts are archived. Use a monotonically increasing ID across checkpoints. Migrate existing offsets once and never reuse them.

Compact on a private candidate, verify the reconstructed state against full replay, publish to the inactive bank and then reclaim covered entries. Pin unresolved facts in indexed pages with explicit storage budgets and backpressure. A page must remain recoverable as long as either bank references it. Test repeated checkpoints beyond 256 events, restart mid-write, interrupted page publication, late reports, duplicate suppression and content upgrades. This is future work. Progression already uses bounded counters independent of that log.

**World coordinates.** Keep the offline World Builder's permanent world-space address (region, cell, layer, local offset) distinct from a translated Godot physics position. Resolve local collision and save clearance in the active frame. Rebase as the player moves between regions. A local scene's height envelope places no universal altitude ceiling on authored or generated worlds. Test equal physical offsets in different vertical regions and rebasing across both signs when the large-world format is implemented.

### Following the 10A equipment foundation

Later progression work includes authored nonlinear advancement curves, catch-up and migration rules, and NPC advancement through the same earned sheet. NPC equipment currently persists without an autonomous training policy. Rig retargeting, fitted garments, physical world drops, damage, crafting and comprehensive modification need separate acceptance gates. Preserve the World Builder world-space/local-physics distinction, bounded social-history compaction and Mod Manager plans. These remain separate from optional deep simulation.

### Shared effects after 10B

Use the same effect requests for future encounter damage, spell actions, item consumption and NPC policies. Each needs an independently reviewed trigger and authorization boundary. Passive hazard volumes, irreversible item consumption and crafting remain separate. Preserve the material response plan, world-space World Builder, optional simulation modules, social history compaction and Mod Manager roadmap. Tactical turns, party combat, fitted clothes and physical debris remain outside this checkpoint.

## 12C design agreement and future gates

**Guided creation.** Add optional task builders for quests, NPCs, items and equipment, asset replacements, houses, settlements and gameplay adjustments. Graphics and HUD builders follow the corresponding engine capabilities. A short fill-in template creates ordinary records, links and editable graphs through the Kit commands. Show defaults, prerequisites, generated changes and validation before committing one undoable operation. Expert users can bypass the template entirely. Later support versioned user templates with stable input types and dependency declarations. The same authoring and review rules apply to the Mod Manager and World Builder.

**Construction.** Keep designs, immutable parent identities, semantic child keys and independently placed contents distinct from derived geometry. Next add arbitrary footprints, editable openings and roof forms, roads and fences. Terrain work adds cut and fill estimates, grading, raised supports and stepped foundations, with separate world coordinates and local physics origins. Optional material simulation can model wear, weathering, fracture and settled debris owned by the parent. Schedule no updates for disabled features. Offline passes can bake age or destruction into ordinary static records. Preserve provenance and support deterministic regeneration without overwriting authored overrides.

**Separate World Builder.** Model geography and resources, then settlements, named people and populations, economics, institutions, politics and history. Use explicit versioned causal rules, seed-derived independent random streams, stable ordering, dated checkpoints and restartable headless jobs. First validate one small village across centuries. Audit population, property and resource conservation, identities, routes and dated events against replay before adding regional politics or continent generation. Accuracy and reproducible restart take priority over interactive frame rate. Hand edits, generation and export use the same schemas, APIs and validators. Save inputs, seed, rule versions, output hashes and minimal failing examples. Separate generation defects from publication failures by replaying the exact generated record through the Kit and headless compiler. Compare runtime collision, presentation and simulation to the accepted outputs independently.

**Scale and continuity.** Preserve full scale or adjust geographic extent, content density and population independently. Keep explicit mapping tables for compression, significant people, travel and dated snapshots. A compressed game may use offline history with no unseen population updates. Deep live simulation remains opt-in. Preserve stable world and regional identities across dated branches so a sequel can revisit selected regions after authored changes and further offline history.

**Native visual studio.** Plan ENB-like preset editing for lighting, weather, grading and post-processing. Creators choose artistic defaults. Players can individually control effects including bloom and depth of field. Benchmark each effect in isolation and in representative combinations, keep the measured low-end preset and preserve the frozen software profile. None of these roadmap items requires a new renderer for 12C.
