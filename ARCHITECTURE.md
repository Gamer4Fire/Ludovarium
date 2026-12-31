# Milestone 07A implementation

## 08D | Placement and model contracts

Location schema 2 adds allocation.high and allocation.retired to the same staged file as the live rows and graph. IDs combine the owning pack, location ID and increasing ordinal. Existing local service and actor identities remain external. The editor maps issued IDs to their original asset and live editor object. Native duplication creates a new instance and therefore a new ID. An undo that reinserts the same node keeps its issuance. Gaps below the highest known schema 1 ordinal become reserved at migration. Removed suffixes beyond the highest surviving legacy record cannot be inferred without older history. The bound is 65535 issued ordinals and 256 live placements. An exhausted allocator refuses new placements. The high-water mark and retirement table do not affect the gameplay save signature. The location resolver retains the old signature for unchanged schema 1 gameplay content.

Imported geometry records reference immutable library keys. Measurements are integer millimetres, placement coordinates centimetres, scale percentage and yaw hundredths of a degree. Legacy module turn numbers retain their original quarter-turn units. Imported solids and scenery stream by origin cell. Mesh and collision share the same pivot, rotation and scaled bounds. Navigation tests the one-metre edge in inverse-rotated obstacle space expanded by the existing 0.33 m clearance. Expansion is conservative near corners. Walkability checks and connectivity diagnostics use the existing district grid and doors. The Kit runs one bounded reachability traversal per validation. No navigation mesh generation, surface simulation or debris processing is introduced.

Admitted container and resident definitions compile to the existing native pack index with namespaced instance keys. The same quest machine, actor inventory, settlement planner, persistent flags and save banks remain authoritative. Material IDs are descriptive catalogue links from ordered imported slots. They do not replace the source shader, combine different materials or prescribe gameplay reactions. Revisions are private candidates checked against affected layouts before atomic publication. The previous revision is retained for rollback. A changed asset digest contributes to the content signature. Incompatible gameplay saves are protected, without automatic progress migration between arbitrary asset revisions.

## 08C history safety and location records

Structural validation enumerates reachable pairs of active stages and consumed action bits. Required and optional actions are transitions too. Chat cannot change progress. Every progress edge consumes a new bit, so the finite graph has no infinite progress path. Every trapped history extends to a terminal witness with a non-ending stage. Check these witnesses even if all nodes are reachable individually. Explicit failure endings count as endings. Dynamic tests are treated optimistically. The checker proves structural failures only. Return -6 carries trapped stage, consumed actions and blocked exits, with the Kit adding prerequisite IDs. Return -5 is inconclusive. At most 4096 histories expand, with 8192 pending, 128 records per scan and a two-million action scan ceiling. This supersedes the 08B self-loop saturation algorithm.

Location schema 1 stores an inline adventure and up to 256 stable placements. At the boundary, exact integral centimetres, percent scales and quarter turns are validated before conversion to physical coordinates. Document and instance IDs, actor/service bindings, collision and graph validity are checked on a private candidate. Layout resolution uses existing WorldIndex pack loading, local settlement navigation, story compiler and resource ownership. Geometry compiles into cell boxes. Identity remains on the source placement across reimport. Gates use the existing state and route invalidation service. Display names are presentation fields. A location digest joins the save signature. Reopening a changed location does not silently migrate old progress.

The first adapter targets rectangular local district cells and axis-aligned modular construction. Overlays scan bounded navigation edges and authored envelopes on demand. The editor rebuilds a candidate on changed input, with no background location editor work in exported games. Location saves and ordinary story saves have separate prefixes. The scratch scene is disposable. A staged, checked single file publishes both placement and quest records.

## Coordinated story state (08B)

Schema 2 groups up to eight namespaced quests in one adventure. Each has its own Start, current stage and objectives. The graph owns no second character or wallet. Completed references a specific action ID. A shared, ordered action journal records action, world tick and observed condition value. Same-tick entries retain submission order. Native checks run before posting through existing world services. Chat is read-only. The UI queries available actions and rechecks when selected. Schema 1 retains its single stage representation and graph identity. Changing published graph content still requires compatibility review.

The native validator first checks typed ports, quest ownership, references and paths to endings. A bounded search tracks active stages and consumed actions together. It closes positive same-stage objectives to a fixed point and explores exits separately, preserving mutually exclusive histories. Unmet required marks block exits. Dynamic conditions are assumed possible. This checks reachability of individual nodes, not freedom from player-created soft locks on every playthrough. A limit failure is distinct from an impossible prerequisite. Limits include 128 nodes, 4096 distinct expansions, 8192 pending states and two million objective scan iterations. The Kit uses the rejected indices for highlighting.

A walkable draft starts a local editor game process with compressed disposable data. The child validates the world snapshot and replays progress without paying effects twice. Explicit preview seeds bypass normal discovery only for testing. The launch payload may be visible in local process arguments. Do not put secrets into content. No new save format is used for disposable characters.


The [native scheduler](engine/journey.hpp) mutates the existing simulation dictionary. The region extension adds a versioned queue, gate commands, progress anchors, ETA, ordered history and receipt. Every actor still has one people record, one position and one inventory owner. A loaded Godot node carries only a binding to that ID. Local animation and observation never schedule an event. The two legacy settlements retain their utility and navigation systems. An ordinary world without a journey definition creates no JourneyWorld service.

The [compiler](game/life/region.gd) checks the named assignments, catalog and swept paths. It builds finite cardinal legs from authored plazas and gates. The C++ scheduler advances the next due event in integer ticks with lexical ID tie breaking, interpolates current centimetre positions and accepts ordered commands after that tick's completions. A barred gate suspends the trip at a safe anchor until reopened. Arrival and sale require physical progress. A sale preflights contact, buyer activity, quantity, owner and funds before publishing the bag and cash changes with the receipt. Failed eligibility records a declined sale. The state is committed using the existing two-bank save service. A candidate is checked by replaying its bounded command log against the original pack and comparing logical state before replacing the active world.

This is a deliberately narrow scheduler for a single delivery with two posts. The three-entry scan is bounded. No per-person aggregate work, service registries or demographic events are created. The [future architecture](REGIONAL07.md) remains a design for the larger system. [Acceptance evidence](REVIEW07A.md)

## Historical Milestone 07 design boundary

Current corrections separate fixed balance roles from item definition and instance IDs, bind validated catalogs atomically, and advance player and world logic independently of render callbacks. [Review and evidence](REVIEW07.md)

The [regional proposal](REGIONAL07.md) and [acceptance plan](ACCEPTANCE07.md) describe future work. Inter-town journeys, cohort simulation, module scheduling and a century of generated history are unimplemented.

## Milestone 06 capability matrix

| Area | Tested scope | Boundary |
| --- | --- | --- |
| Navigation | Full cardinal edge clearance, dynamic gates, restored steps, sidesteps | Conservative 33 cm square clearance |
| Character | Actor stats, weighted formulas, current and maximum pools, two rulesets | No leveling, combat or sprint consumption |
| Property | Persistent stack and unique IDs, owner permissions, containers, transfers and settlement | Personal locker is logical storage. No equipment or nested inventories |
| Kit | Actors & items JSON editor, validation, resolved preview and snapshot inspection | Living settlements only |
| Compatibility | Schema 4 extension, legacy balance migration and changed ruleset refusal | No automatic reconciliation across edited catalogs |

[Tests, data format and limitations](REVIEW06.md)

## Milestone 05 capability matrix

| Area | Tested scope | Boundary |
| --- | --- | --- |
| Construction Kit | Settlement recipe import, cells, room shells, collision, service anchors, resident inspection | Trusted local recipes and single-storey rooms |
| Navigation | Persistent metre grid, dynamic gates, alternate routes, step reservations, bounded retries | No freeform mesh routing or multi-level paths |
| Autonomy | Physical staffing, contact transfers, changing needs during work, protected stock | Small crowds and authored affordances |
| Persistence | Active steps, gates and tasks survive transactional reload and streaming | Legacy worlds retain their lane model |
| Distribution | Current launcher, verified package, archived evidence and measured cleanup | Private Windows review |

[Evidence and limits](REVIEW05.md) | [Future capability tests](ROADMAP.md)

## Historical Milestone 04 capability matrix

| Area | Current scope |
| --- | --- |
| Player | Configurable mouse look, walk and run, camera-relative WASD, two views and three imported locomotion clips. [Export checks](results/m04/release.txt) |
| Living world | Eight residents, four cells, two shops, finite currency and food, workplaces, bed reservations and alarm response. [Pack](game/packs/vale.json) |
| Decisions | Native bounded search, data-driven utility and action parameters, deterministic shared state and expiring claims. [Traces](results/m04/life-60-0.json) |
| Editing | Resident editor, preview, undo/redo, snapshot inspection and separate ninth-resident playtest. [Receipts](results/m04/simulation.json) |
| Persistence | Pack-aware schema 4 for simulation worlds. Compatible earlier save paths, isolated recovery checks and unchanged prior receipts. |
| Limits | Clear-lane movement, finite supplies, no crowd avoidance or general quest system. The 64-agent load test is diagnostic. [Review](REVIEW04.md) and [performance details](EVIDENCE04.md) |

Prior matrices follow.

# Milestone 03.1 capability matrix

| Capability | Review result |
| --- | --- |
| World and player | Three discovered worlds, manifest player settings, generated scene entry, sorted F6 cycle and [export proof](results/m031/release.txt). The default is still Alderwick. |
| Content compatibility | Strict schema 3 world and ordered pack signatures. Six negative cases preserve both banks. No automatic reconciliation of incompatible packs. |
| Asset revision | [Original, revised, rolled back and reapplied](results/m031/revision.json). One original static OBJ, six placements, separately authored material. |
| Camera | [Revised Alderwick](results/m031/alder.png) uses a volume sweep and solid lintels. |
| Continuity | [Radeon 780M walks](results/m031/hardware.txt) at 1280×720 capped at 60 FPS. All 16 crossings passed. Peak stream work 1.740 and 1.869 ms. Maximum consecutive physics callback gaps 47.040 and 33.318 ms. Smooth frame pacing is not established by these checks. |
| Teleport | [108 of 2,400 samples](results/m031/teleport.csv) lacked the center cell. This remains a separate overload test. |
| Regression | [Kit, road, both town profiles and both world suites](results/m031/acceptance.txt) passed. Prior receipts and optional software build remain unchanged. |

[Review procedure and limitations](FOUNDATION031.md). Historical results follow.

# Milestone 03 capability matrix

| Capability | Evidence | Boundary |
| --- | --- | --- |
| Hardware streaming | [Radeon 780M release run](results/m03/hardware.txt) at 1280×720, 60 FPS cap. Each world passed 3,928 physics steps and eight crossings at 2.2 m/s. Zero missing current cells, stalls or failed floor probes. Peak measured pump time 1.897 ms in Alderwick and 1.483 ms in Glass Reach. | Four unobstructed legs per world on this PC. These are physics checks, not frame-time guarantees. |
| Teleport stress | [2,400 samples](results/m03/teleport.csv), 130 with center unavailable (5.42%). | A cold jump still requires loading. Initial play and far restores wait for readiness. |
| Records and simulation | [Graph and integration tests](game/town/accept.gd) and [receipts](results/m03/acceptance.txt) cover rollback, dependencies, ordering, placement, schedules, collision and eviction. | Schema 1. In-cell patrols, box collision, persistent toggles. |
| Construction Kit | Editor smoke test creates a definition, searches, places, moves, undoes, redoes, rejects an invalid reference and removes a scratch placement. [Editor workflow](AUTHORING.md) | JSON editing and numeric placement. Play launches the selected scene. The automated editor test does not click Play. |
| Content reuse | [Alderwick](results/m03/alder.png) has 25 cells and 52 placements. [Glass Reach](results/m03/glass.png) has 12 cells and six placements. Both use the same native DLL and game script. | Nightshift replaces two core definitions. Saves are per world. |
| Owned conversions | [Admission](results/m03/admission.json), [Unity](results/m03/unity-motion.txt), [Unreal](results/m03/ue-motion.json). Six GLBs and 67 authored files checked twice. Unity reports 52 bones and 202 animated curves. Both editors report a 0.8 s walk. | Palette binding verified. The Godot lit material approximates the Unity unlit shader. |
| Rendering profiles | [CPU experiment](CPU.md) remains frozen. Hardware stays the release default. Existing road and town regressions pass alongside the CPU logic check. | No new software FPS claim or second-machine benchmark. |

The earlier sections below record historical checkpoints.

# Feasibility checkpoint 01

The initially empty repository uses stock Godot 4.8.stable.official.6b1d9928d. The nearby template.zip was inspected only. It is a 4.7 Mobile project with an MCP autoload, not an export template. No engine, other game or global package changes required. Local build trials showed SCons 4.9.1 selected missing g++. 4.10.1 selected MSVC. No system SCons, CMake, Ninja or game-dev CLI on PATH. Godot's own glTF importer suffices here.

## Boundaries and acceptance

|Capability|Evidence and status|Next gate|
|---|---|---|
|Native extension|Tested in headless Godot and release. C++17 WorldLedger owns resident selection, flag validation and snapshots.|Move general record loading and scheduling into native services before expanding content.|
|World|Tested 25 eviction round trips and separate inn. Five 20 m strips, radius one. Procedural visuals and preloaded GLBs instantiated synchronously.|Measure real disk reads, cancellation, memory plateau and GPU uploads on dense content.|
|Persistence|Tested fresh ledger reload, pending temporary file, corrupted temporary file fallback, v0 opened array to v1 flag map, invalid type rejection.|Process kill and power loss testing, durable flush and multi-slot rollback before production.|
|Gameplay|Implemented third-person planar movement, three waving keepers, single-line interaction, coffer toggles and doors. Rendered in release. Manual keyboard session unverified.|Collision, first person, navigation, authored dialogue and NPC schedules planned.|
|Editor|Implemented Inspector markers, tested loading and unique-key check on valid fixture. No custom dock.|Validate broken references and bounds, then add preview, undo and record editors.|
|Interchange|Tested GLB static albedo texture and playing transform animation. Original Blender fixture only.|Validate skinned rigs, morphs, LODs, collisions, hierarchies, terrain and PBR maps against reference assets.|
|Performance|Measured 720p and 900p release on 8845HS. No primary GPU validation.|Repeat with representative density on both machines. Target p99 under 33.33 ms and 16.67 ms respectively.|

Engine code lives in engine/. GDScript in game/ connects native policy to the scene, inputs, generated scenery and Godot file APIs. game/road.tscn is content. tools/ and fixtures/ are outside export. The player uses bounds rather than physics. Intersections and visible strip edges are possible. Static GLBs remain cached even when instances are freed. Save references use Key strings, independent of paths. A checksum envelope wraps JSON. Commit writes and closes a sibling temporary file, rotates a valid current file to backup then renames. Read priority is valid current, temporary, backup. A checksum detects damage, not tampering. Test saves are isolated in results/.

## Asset policy and licensing

fixtures/art.py is the original procedural source for both GLBs and a generated texture. No marketplace or third-party art. Mesh units are metres, glTF Y-up, character faces +Z. The waving arm is a keyed rigid part, not a skeletal test. The GLBs have no required external buffers. Godot extracts the PNG on import. Keep work on generated content in inherited scenes. Reimport runs the texture and playback checks. No general converter or unsupported-feature scanner exists.

Unity 6000.4.3f1 was launched against fixtures/Unity only. After Hub sign-in, tools/unity.ps1 exported synthetic geometry using RoadProbe.Export for a standalone Godot OBJ check. No Unity materials, animation or prefab conversion tested. No Unreal Editor found locally. Both production paths remain planned. Require source hash, license scope, exporter settings and stable mapping before admitting third-party assets. Stage outputs separately. Prefer GLB, use FBX where needed. Bake graph outputs to supported maps and report loss of scripts, Blueprints, components and shader semantics. Reject unexplained differences before replacement.

Godot and godot-cpp are MIT. The release includes engine and bundled component notices and the binding license. SCons 4.10.1 is MIT, Python PSF, Git GPLv2, Blender GPL, MSVC and optional Unity proprietary. These are development tools only. No license for distribution of the project's own code is selected here.

## Phases after review

1. Replace strip generation with a grid index, threaded Godot resource requests, main-thread attachment budget, MultiMesh batches and LOD. Reject stale completions after rapid reversals. Gate on bounded resident bytes and measured frame tails.
2. Version records with namespaced IDs, dependency graph and deterministic overrides. Separate persistent simulation from views. Gate on missing dependencies, cycles, migration, interrupted saves and off-screen schedule tests.
3. Prototype import reports and editor tools with actual creators. Require repeat reimports preserving edits and a complete placement, validation and playtest loop without rebuilding.
4. Add navigation tiers, time and weather, factions, inventory, quests, skills and combat one vertical slice at a time. Validate a second setting using data alone. No engine fork without a measured limitation.



## Checkpoint 02 • Alderwick

This section supersedes the strip prototype status for the town. See [review instructions](TOWN.md) and [timings](results/town/README.md).

|Area|Status and limitations|
|---|---|
|Native services|Tested in Godot. WorldIndex validates unique IDs and finite positions, indexes origins by 2D cell and evaluates walker patrols from fixed ticks without instantiating unloaded actors. Two kinds of in-memory records, no mod overrides or relational persistence yet.|
|Streaming|Tested 25 separately authored scenes, threaded ResourceLoader requests, discarded stale results and bounded main-thread insertion. Player collides with static scenery and ground. Walkers follow prescribed routes without avoidance. Stress teleports can still show missing cells.|
|Interaction|Tested in both demos. Toggle changes one visible instance without rebuilding the resident set. Save restore updates visible flags in place.|
|Storage|Tested schema 2 checksummed JSON with alternating generations and staged recovery, three selectable slots, position, clock and ledger. Every write selects the bank opposite the highest valid generation including staged candidates. Win32 FlushFileBuffers and MoveFileExW with write-through publish a verified staging file. Good staged data can be recovered even after a failed publish. Legacy schema 0 and 1 supported. Fault injection covers four repeated short writes, failed open, interrupted publish, corruption fallback and two isolated slots. Assumes a single writer on a local Windows volume. No physical power-cut or disk-full validation.|
|Character|Tested the owned Unity FBX through Blender to GLB. Unity measured 10,644 triangles, 8,492 normals and a 0.8 s clip. Godot measured the same triangles and dimensions, 8,550 normals after vertex splitting, 57 imported skeleton nodes including helper transforms and the same clip length. Compared head, hip, hand and foot at three sample times after axis conversion. Maximum error 3.78 mm. No guarantee of identical skin weights or shading.|
|Material fidelity|Unity Standard palette offset 0.8125 baked into UVs, metallic 0 and glossiness 0.136 mapped to roughness 0.864. Validated texture dimensions, roughness, metallic and unit normals and inspected the render. The first conversion lost the orange offset. Source emission keyword inactive. Synty props use an assigned nonmetal atlas material and assumed roughness 0.82. No pixel-equivalence or custom shader conversion claim.|
|Unreal|The local 5.7.4 commandlet imported and exported the skeletal model. Null RHI hit a MeshObject assertion. D3D11 with commandlet rendering succeeded. UE recreated a mismatched bind pose and reported absent smoothing groups. Blender read 10,644 triangles and dimensions 1.823 × 0.361 × 1.818 m in Z-up space. The town uses the source conversion, not UE-rebuilt animation.|
|Owned catalog|Synty Adventure barrel, crate, cart, tree and well checked for source triangle counts, axis-adjusted dimensions and albedo. Source hashes in results/props.json and results/motion.json. Shared atlas copies can still be deduplicated during import. No Fab download was needed.|
|Performance|Measured 780M, headless and software Vulkan. Primary PC pending. No claim of general scalability. Prioritize streaming readiness, broader stress coverage and animation LOD before increasing population.|

## Software rendering follow-up

A separate CPU-only launch path uses a process-local Mesa Vulkan driver, reduced pavement geometry, a short directional shadow range and diffuse textured lighting. See [CPU measurements](results/cpu/README.md). The 8845HS exceeded 30 FPS on the continuous walk at 900p. The older SwiftShader experiment remains a separate baseline. No minimum CPU specification is established.

## 07B network and identity boundary

See [regional specification](REGIONAL07.md#07b-road-graphs) and the [engineering standard](ENGINEERING.md). A network pack selects one native RoadNetwork service for every local and distant post and courier. The Kit and gameplay use the same configuration adapter. The actor dictionary is a presentation and save projection. Only the native service changes scheduled balances and cargo. Legacy settlement postings and the graph both use settlement_rules.hpp for need utility and checked fixed-slot debits and credits. Highroad retains its old journal protocol. The new schema adds no graph work to worlds without networks.

## 07C authority and exact import

See [shared execution](REGIONAL07.md#07c-shared-actions-and-calendars) and [review evidence](REVIEW07C.md). The existing GDExtension owns the bounded planner, calendar, action windows, reservation checks, movement interpolation and transactions. Local and regional route providers remain distinct. A game without a network or legacy journey declaration has no regional service, projection or regional update call.

The native scanner in engine/exact_json.hpp checks decimal source tokens and decoded member names before Godot materializes a dictionary. Discrete numbers must have an exact integral decimal value within ±9,007,199,254,740,991, with stricter domain limits applied later. A trailing .0 or integral exponent is acceptable. Fractions cannot hide in the parser's rounding. Bound the document to 8 Mi source characters, nesting to 48, keys to 256 codepoints and significands to 128 digits. Continuous coordinates, shape dimensions, paint, player dimensions and control parameters are explicitly routed by schema path. Only the top-level player position array permits real values in saves. Position magnitudes above 1,000,000 are rejected using source digits. The scanner rejects duplicate keys even if one spelling uses a Unicode escape. Normal pack ingestion, Kit edit paths and RPG sidecars check original input. In-memory editor structures are already typed and still pass the normal record validators.

The current envelope and core world, pack, placement, mind, site, action, network and RPG root fields are allowlisted. Unknown envelope fields block automatic access. Replay-owned region fields must match a freshly reconstructed snapshot. Dynamic IDs remain map keys, with domain reference validation. Legacy optional metadata, editor design payloads and some nested legacy structures retain extension fields as data without runtime effects. Unknown data cannot add an executable action. A new behavioral field requires a versioned reader and compatibility tests.

A missing file, incomplete outer write or checksum mismatch permits fallback. A sound checksum with invalid payload, unknown envelope, impossible time, invalid position or ambiguous generation blocks automatic read and write. Unreadable or oversized files are protected. A selected but incompatible or semantically invalid save also blocks use. F10 explicitly tries structurally readable candidates in descending generation order, validating content and state before binding. It does not publish anything or unlock the original slot. Preserve progress using a different slot. A rejected operation cannot commit ledger flags, a player position or a replacement simulation. Generation increments stop before exceeding the exact serialization limit.

## 07D write authority

Sheets is the front door for inventory transfers. An attached regional world denies generic settlement and direct writes into its projection, including merges into reserved identities. Only the continuing personal locker issues a native fixed-slot transfer command. LifeSim purchases, scheduled postings and locker commands all resolve against the same C++ balances. The sheet's read model is refreshed from native state after each accepted command. See [persistent calendars](REGIONAL07.md#07d-persistent-calendars) for the versioned checkpoint, economic proof and replay bounds. Legacy nonregional actors retain their inventory API. No background regional worker runs for those games.

## 08A narrative contracts

A story is optional. Without a story argument there is no graph, condition polling, new bank field or quest simulation. A namespaced quest resolves one living world and up to 128 stage/action records. Person, place, skill, attribute, item-instance and gate references are resolved to typed indices in a table capped at 4,096. Pack data is parsed by the exact integer scanner before conversion. The Kit and game reject unknown fields, mismatched types, duplicate IDs and invalid references. The native [machine](engine/story.hpp) validates typed transitions, effects, condition operands, required and optional loops, duplicate topics and conflicting visits, forward reachability from the single Start and reachability of an Ending. This is structural validation. It cannot prove whether a speaker will have enough coins or a player can meet every combination of checks.

A decision reads live facts from the world and inventory projection. No extra NPC, balance, route or item is created. The native request includes the current tick, observation, distance in centimetres rounded up, and available funds. Only speakers within 270 cm can respond. Only visits within 220 cm can fire. The simulation advances before movement and visit evaluation. One visit can succeed per step, with authored row order as tie breaker. Explicit input uses current state. Simulation ticks and authored row order govern history, with no random rolls or scene callbacks. Individual actions can commit once. A setback may loop back through a different recovery action. A required objective blocks exits until resolved.

The machine creates a private successor before invoking the fixed host posting callback. Authored data never contains code. Native Posting checks local debits and credits through Sheets. A regional effect uses the road command and respects lane reservations, with an already open road satisfying the requested state. If posting fails the successor is discarded. The bridge rejects reentrant writes. Preview evaluation without a posting callback is read-only. A graph check or transition takes at most quadratic work over the bounded graph and transcript. No long-running planner is created.

An opt-in schema 4 bank includes a version 1 quest transcript and a binding digest over the transcript, simulated state, tick and generation. Namespaced IDs, timestamps and observed values are replayed into a fresh native candidate. Effects are never posted on restore. The simulation restores the associated balances and gates once. Candidate success, ledger validation and a matching stage are required. Narrative banks use the same verified two-generation commit and explicit recovery path as existing saves. The graph signature excludes canvas coordinates. Other edits, including text or node reordering, conservatively require the original adventure document or a new save. Historical measurements are checked for bounds and thresholds, not reconstructed from old scenes. Integrity hashes are not authentication against deliberate fabrication. Existing games use their own unchanged save prefixes and readers.

## 08E | Storeys and asset identity

**Admission.** The original source digest stays stable for self-contained GLBs. The reader follows explicit external GLB/glTF buffers and images and packed scene dependencies within the project, bounded to 128 files and 16 MiB per glTF JSON section. The second digest covers importer name, version and ordered params for the dependency closure plus a freshly loaded scene's transformed geometry arrays, material slots, common PBR values, texture bindings, skeleton rests and animation tracks and keys. Generated import UIDs, cache destinations and dependency output lists are excluded. Validate both digests and remeasure dimensions, offset, slots, triangle count and clips before publication. Staging requires a separate immutable filename for changed imports and prior compatibility checks. Keep one validated rollback row. Catalog sealing uses the pinned Godot build and trusted projects. It is not a secure sandbox for executable assets.

The export plugin audits the current and prior revisions and compiles all Locations. Only success adds validated.catalog to the export. The release runner additionally requires a clean preflight, export marker, and the same PCK digest during audit. The runtime requires the receipt for Locations and verifies its catalog checksum. An editor command may still emit an incomplete package and exit zero on errors. Never install it. This receipt protects against accidental omission and drift, not deliberate tampering.

**Navigation.** The ordinary local planner, identity, steps, scheduled time, leases, transactions and gate revision remain authoritative. The Kit compiles integer centimetre placements into a temporary chart. Ground retains the original metre coordinates. Upper nodes encode a 128 m stride per storey on the second chart axis so the two-coordinate save schema stays intact. This encoding never feeds world-space targeting. Fixed bounds are five levels, 4096 square metres, depth under 128 m, 256 placements and 32 inclines. A floor has 3 m rise. A deck's Y denotes its walking surface, with 20 cm of thickness below it. A ceiling provides only physical collision. The grid blocks vertices and the full intervening edge against vertical bands of obstacles and doors. Upper paths require deck support. Inclines supply six bidirectional steps and two closed sides. The centre path has half-metre height increments. Static compound collision uses an inclined box and two side boxes. Godot handles continuous capsule physics, snapping and sweeps.

Godot's native AStar3D searches the compiled graph in deterministic insertion order. Search storage is proportional to vertices and edges. Graph construction scans at most five planes, deck samples at 50 cm spacing and thirteen cross sections per link. Each movement boundary uses the existing 25-tick dispatch, rotating priority and native claim check. Occupancy of a narrow link includes both approaches. Wait counts are bounded. Interpolation is for presentation only. A saved step must be a legal edge with compatible gate state. At restoration the same compiled support graph and persistent actor state recover the physical point. No second actor or permanent reservation record is created. The local navigation adapter continues to orchestrate Godot searches in GDScript. Native planning, time, posting and the regional scheduler are unchanged.

**Limits.** Single-storey districts keep the earlier grid. Layered locations use cardinal links, fixed rise and run, one lane per incline, ground spawn and static topology. Floor placement and headroom checks sample declared collision and support, not arbitrary triangles. A route preview starts at spawn with initial locks. It cannot prove that future NPC traffic or quest state will permit passage.

## 09A Location and social contracts

A resolved Location builds a position policy from player dimensions, cell extents, oriented collision boxes, ramps and gates. Validate the capsule in metres with 0.04 m skin, horizontal edge clearance and a vertical envelope from −0.04 m to one metre above the highest collider (at least 1 m). Use candidate gate state, including on recovery. Exclude actor motion from static validation. An empty position retains legacy absent-position semantics. This bounded volume permits airborne saves without inferring reachability or trajectory. Shift+F10 substitutes spawn on a detached candidate and runs the same remaining validators. No automatic correction occurs on save or activation.

A Location may omit society entirely. When present, v1 consists of ordered tuples of rule kind, left key, right key and integer amount. Faction definitions use the right column for the display label. Resolve keys against the existing player, residents, owned properties or services, dialogue nodes and factions. Only labels are ignored in the social part of the location signature. Record order, identifiers, rules, story graph and asset pins remain protected. A layout change requires explicit migration. Never reinterpret indices under a changed signature.

CivicRules converts checked slots into native Type, Rule, Record and Event values. IDs and amounts use signed 32-bit integers, ticks use signed 64-bit integers limited to 9,007,199,254,740,000 at 60 ticks per world second. The optional event array belongs to the existing simulation state. At one tick, accepted inputs in insertion order determine incident numbers (one-based journal offsets). Action 0 records a permitted withdrawal, 1 an unauthorized withdrawal with witness ID or zero, 2 a report referencing an earlier incident and its recipient, 3 a committed progress choice. The player is the acting party. Orders with future or decreasing ticks, duplicate reports, duplicate choices or contradictory access fail closed.

The Location adapter samples authoritative positions and gate geometry at command time. Native replay checks authored access, observation identity, report destination, conflict and score rules. It constructs a candidate before the inventory exchange or story callback commits. Rejected transfers publish no event. Restore validates the story binding, event replay and the ordered choice/tick subsequence before replacing state. Incident knowledge is a projection of those events queried by Sim.knows alongside existing contact knowledge. Actor trust stays on the existing person. There is no writable second wallet, relationship cache or per-frame social scheduler.

Limits are 1,024 keys, 32 groups, 12 ranks per group, 256 rules and 256 events. Scores clamp to ±100 after each change. At capacity further social writes fail. With K keys, R rules and H events, replay checks at most H events, scans R rules for predicates and can scan H incidents per evidence predicate. Materialization checks K keys against rules and incidents. Ordered maps add logarithmic lookup cost. Storage is bounded by keys, records and events, with at most two knowledgeable people per incident. No periodic replay when idle. History compaction beyond this prototype needs a versioned checkpoint preserving evidence IDs.

## 09B • Advancement and structural validation

**Single character.** A Location can supply a growth table v1. Without it there is no growth record, update loop or native progression service. With it, resolve up to 128 authored rules against the district sheet and graph. The existing character sheet owns the player's stats and current resources. The only additional persistent data is a version and one fixed vector of counters under the existing RPG state. No XP wallet, second actor, second quest history or per-use log. The social log stays independent. Legacy currencies, bags and the two-sided posting validation still apply.

**Boundary.** A rule holds kind, permanent source key, reference or display text and one discrete value. Built-in fields use sheet-prefixed IDs. An authored stat's suffix must be unique on the sheet. The compiler checks the original JSON tokens, dictionary shape, types, references and ranges before constructing native records. The resolved graph and ordered content protect the indexing of counters. Incompatible growth edits block activation and replacement. Saving validates the typed checkpoint and the XP flags against the existing story journal. The counters record successful exercises, lessons, purchases and awards. Unused slots must stay zero. Stat projections have to match recomputation. Validate on a private candidate before binding.

**Rules.** The C++ plan uses signed 32-bit IDs, costs, XP, counts, levels, points and sheet values. At most 512 keys and 512 compiled rows including the existing sheet. Accumulate XP, prerequisite costs and pool bounds with wide signed totals. At most 512 million XP can be summed. The level range is 1–1,000, XP step 1–1,000,000 and points per level 0–1,000. XP saturates at step × (level cap − 1). Level is 1 plus whole steps, with fractional progress retained as XP. Available points are earned points less the sum of owned costs. Practice gains floor(successful uses / configured uses per gain). A lesson adds one point for its stated price. Add each purchased perk once in record order, with positive bonuses saturating at the effective stat cap of at most 1,000. A signed formula coefficient has magnitude at most 100, so even 512 maximum terms plus a million-unit base fit in int32. Pool bounds must stay within 1–1,000,000. Current values can drop to a reduced maximum and never refill from a raised maximum.

**Ordering.** Commands run in input order at the existing simulation tick. Check speaker, topic, reach, quest state, native candidate, wallet headroom and current pool before spending. The inventory posting validates both sides before applying a training fee. Remaining assignments install the validated counts, effective stats and remaining pool amounts together. A chat may practice or buy training. A purchased perk cannot be acquired twice. XP posts through the story machine's one-time progress callback, using its existing rollback semantics. No combined XP and social grant on the same action. Snapshot size is linear in rules. Candidate evaluation is at most quadratic in rules, independent of character age. Plan validation iterates over bounded positive perk dependencies. The native service has no recurring tick.

**Dependency proof.** The existing native StoryGraph enumeration now accepts an additional per-history exclusion set. Maintain distinct stage and consumed-action masks through alternate branches. The compiler reconstructs rank floors from starting affiliations and actual completed grants, rejects hostile combinations in either direction and checks prerequisites before the granting reply. A grant to an already qualified member preserves the higher rank. Reachability for growth uses earned XP on that history, transitive perk cost with shared ancestors counted once, and optimistic closure over stat gains. A block identifies the affected graph records and the missing rule. A failure ending is still an ending. A reachable independent grant or starting rank can break a cycle. Funds, pool replenishment, NPC availability, evidence and changing reputation are uncertain. No guarantee that every allocation or dynamic world state is winnable. Keep 4,096 expanded histories, 8,192 pending entries and two million transition checks, plus a four-million-unit weighted constraint budget. Budget exhaustion reports a validation limit separately.

**Local frames.** The Location Store validates a local physics vector in the selected map's frame. The old serialization envelope for a local vector is not a geographic altitude policy. The planned World Builder resolves permanent world addresses into local frames as described in the roadmap.

## 10A • One sheet and optional equipment

Location compilation registers stat identity and type before story graph resolution. Base IDs use sheet, authored extensions keep their own namespace. The unique local key is the existing sheet address. A qualified reference must resolve to the matching definition. Skill and Attribute are distinct. Ordinary predicates read the effective view. Advancement activity gates can observe that view. Permanent perk prerequisites and wear minima require earned stats to prevent self-support. Dependency analysis allows optimistic gear availability and rejects proven upper-bound contradictions. It cannot predict every inventory or route outcome.

The gameplay signature substitutes permanent IDs for stat labels. For 09B the loader also reconstructs the historical digest using the original Kit labels extracted by tools/labels10.py. Retain that immutable lookup. This compatibility path still hashes the current numerical rules. An unknown prior label from an unarchived custom release requires its original manifest for the first migration. Cosmetic equipment tint and rigid style do not change slot occupancy.

Inventory remains the sole persistent owner. A wearable is a singleton stack with condition 0–10000 and a worn flag. A stackable commodity can split into a serialised ID and merge only with equal condition. Retirement preserves the original singleton in an inaccessible bag. Sale checks the recipient and payment before publishing either side. A candidate transaction clears departing flags, resolves all occupied slots and validates owners, conserved quantities by condition, capacity and remaining resources before commit. Restoring a bank rejects invalid currents. An intentional maximum reduction clamps them. Increasing a maximum grants no points.

Native modifiers sum whole points in signed 64-bit arithmetic. Base plus training and perk points produces the capped earned value. Sum compatible worn bonuses then clamp to the same stat cap (at most 1000). A single native projection per actor per equipment commit evaluates derived terms from effective values. Pools must be 1–1000000. With 1024 stacks, per-unit grams and price up to 1000000 and counts up to 1000000, each total is at most 1024000000000000. No fractional rounding occurs. The adapter publishes disposable read models and rebuilds bone children on invalidation or stream-in. No equipment document means no OutfitRules object, equipment projections or attachment updates.

## 10B • Effects at the sheet boundary

**Linking and compatibility.** The location compiler declares unique instance symbols before preliminary graph resolution. This allows growth to resolve story activity IDs. It then validates the loadout and resolves the graph against the actual seeded inventory before accepting the location. Carrying tests count only the requested permanent instance in the player bag. Text uses definition titles. A location copied in the Kit can have an ID different from its story namespace, including during draft launch.

The Kit remembers original progression labels when opening a location. A rename can include this presentation profile in the design. The compatibility candidate is reconstructed from current gameplay data with only definition labels substituted. The complete historical signature must equal the bank signature, with the usual pack, graph, binding, position, character and simulation checks. The new normalized digest omits the profile and replaces label fields with IDs. Unknown old labels cannot be inferred from a digest. The shipped 09B label table remains a fallback for the original locations.

**Native effect contract.** engine/effects.hpp defines typed rule, actor, instance, request, candidate and result records. The bridge admits integer fields only. The adapter interns IDs in a sorted actor table and an ordered rule table. Snapshots persist both tables and reject changed mappings. Signed 32-bit fields cover point amounts, indices, stack caps and durations. World ticks and application serials use signed 64-bit integers bounded at 9007199254740000 by the exact JSON boundary. Base play advances 60 ticks per second before the optional world-time multiplier. Source, target, category and origin remain distinct. An origin is a carried instance or the physical interaction point of an authored site. The site interaction is voluntary.

Applications require the next sequence number. A successful immediate change consumes it even when no active record remains. An active record contains its serial, rule, source, target and start tick. Expiry is start plus duration. A timed resource pulses at positive multiples of its period up to and including expiry. A stat starts immediately. Duration zero on a stat means cancel-only. Cancellation checks the initiating actor, target, rule and specific serial. Stack limits apply per rule and target, refresh replaces the same source's instance, and exclusive rejects all overlaps of that rule on that target.

At a deadline, process due resource pulses in ascending serial order, expire records, rebuild modifiers, then continue the pre-existing arrival, lease and decision phases. A synchronous command at the resulting tick observes the completed phases. The scheduler splits advances at the earliest native deadline. No per-frame countdown or scene callback mutates effects. Restore validates against the bank's tick, including when the current session is earlier or later. Offline NPC activity uses the same actor record. An absent effects document constructs no service and queues no deadlines.

**Arithmetic and atomicity.** Category resistance is 0–10000 basis points. Multiply signed harm by the unresisted fraction in 64 bits and divide by 10000 toward zero. Fully resisted applications fail before charging. Cost is a nonnegative whole number paid once by the source. Current resource changes saturate within zero and the effective maximum. Earned and gear values are capped first. Then add up to 128 signed temporary contributions of at most 1000 each and clamp to the same stat cap. Recompute derived pools with the existing native projection, clamping current downward only. Removing one contribution recomputes from the surviving set even when previously saturated. Resource pulses already committed are not reversed on cancellation. The adapter stages a private sheet, validates all currents and ownership, then binds the result. A save publishes independently and never triggers an effect.

**Limits.** At most 160 authored rows, 64 effects, 32 categories, 128 actors, 128 active applications, 512 stats and 128 pools. Durations and resource quantities are bounded at one million, stacks at 16. The reference implementation checks overlap in O(active²) and projects actors against the bounded inventory and formula tables. Work is proportional to deadlines crossed plus existing simulation work. No unbounded event log. Formula validation conservatively excludes unsafe pool ranges for modified stats. This is a small-settlement contract. No population-scale throughput claim.
