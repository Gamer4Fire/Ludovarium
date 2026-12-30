# Milestone 04 · A living settlement

**Design for independent review.** No planner, NPC editor or autonomous gameplay is shipped in 03.1. Hold implementation until the foundation passes review. The first proof is one settlement with eight residents across four cells. It tests ordinary life, not a general economy or quest engine. Space travel, planet generation and shipbuilding remain out of scope.

## What decides, what acts

Use utility to choose a goal, a bounded search over shared actions to find a feasible way to satisfy it, and a small interruptible executor. No inference service, GPU or language model. Author facts and preferences. Never select behavior by checking a named NPC or a test scenario.

| Approach investigated | Useful property | Decision for the first settlement |
| --- | --- | --- |
| [Graham, An Introduction to Utility Theory](https://www.gameaipro.com/GameAIPro/GameAIPro_Chapter09_An_Introduction_to_Utility_Theory.pdf) | Curves put unlike needs and circumstances on a common scale. | Score goals and preference costs with inspectable integer curves. Add inertia so tiny score changes do not cancel useful work. A single action score cannot explain how to acquire missing food. |
| [Orkin, Three States and a Plan](https://www.gamedevs.org/uploads/three-states-plan-ai-of-fear.pdf) | Preconditions and effects allow interchangeable actions to form paths to a goal. | Search a small local projection of known facts for at most four actions. Use positive costs, repeated-state pruning and stable ties. Skip search when an immediate action has minimum possible cost. |
| [Champandard and Dunstan, The Behavior Tree Starter Kit](https://www.gameaipro.com/GameAIPro/GameAIPro_Chapter06_The_Behavior_Tree_Starter_Kit.pdf) | Sequences and selectors compose actions with running, success and failure outcomes. | Use these outcome semantics for a fixed executor. A separate editable tree and a second priority system would duplicate authoring. Revisit only if execution patterns outgrow the executor. |

## Ownership and records

Extend the native record service with an authoritative simulation independent of scene residency. GDScript binds world views, movement feedback, the inspector and authoring controls. Never store Node references in the simulation or advance a second copy of a character on attachment.

| Layer | Authored data or persisted state |
| --- | --- |
| Agent definition | Occupation, access rules, personality weights including thrift, sociability and risk aversion, hunger and fatigue rates, known actions, goals, schedule bonuses and default relationships. |
| Persistent agent instance | Stable placed ID, home, employer, directed trust and obligations by ID, actual possessions and currency, current needs, knowledge with source and observation tick, current location or route progress, intent, action progress, commitments, cooldowns, last update and next wake time. |
| World | Shop hours and operator availability, food stacks, containers, beds, workstations, ownership and permissions, route graph, hazards and occupancy. One authoritative owner per item or stack. Each mutable target has a revision counter. |
| Goal and action definitions | Desired predicate, scoring inputs, eligible roles, typed target query, guards, integer cost terms, duration, resource claims, commit effects, failure reason and retry policy. Only allow validated operations such as transfer, consume, rest, observe and adjust trust. |
| Constraints | Protected actors, critical inventory, reserved locations, role obligations and emergency safe points. Quest authority owns these locks. NPCs can read them but cannot revoke them. |

Publish these as versioned pack records, validating IDs, value ranges, reachable targets and references before play. Reject negative durations, zero-cost loops, impossible effect types and duplicate ownership. Warn about unreachable goals. Reuse 03.1 pack checks. Add a versioned simulation block to the next save schema. Save clock, events, leases, pending commits and their unique IDs alongside agent and world state at a completed tick boundary. Migrate older saves by seeding new instances from authored defaults once. Reject incompatible content before applying state.

## Shared rules

1. Advance needs by elapsed simulation ticks with clamped integer arithmetic. Update knowledge from perception, a trusted report or a failed interaction. An unobserved closure can produce a wasted trip. It must never transfer goods through a closed shop.
2. Apply safety and protected-state rules first. A hazard can interrupt an obligation to seek safety while preserving the protected person or object. If no safe action exists, release claims, raise a diagnostic and wait for a relevant event. An emergency gives no permission to consume protected items.
3. Score each feasible goal on a 0–1000 scale using a piecewise need curve, occupation and schedule bonuses, relationship context and current commitment. Example test tuning gives food 850 at hunger 85/100 and work 350 plus a 150 shift bonus. Work can win after eating. Keep an active feasible goal unless a challenger exceeds it by 75 or an emergency or invalidation intervenes.
4. Try the best two goals in order. Ground target choices from known nearby offers or possessions. Search cheapest projected outcome first, breaking ties by action ID, target ID and path. Use only predicted effects on scratch state. An action may include travel to its target with travel cost and duration. A failed goal can yield to rest or work while blocked. A bounded wait is the final fallback.
5. Execute one step at a time. Approach, acquire all required short leases together, recheck guards and versions, perform for a bounded time and commit once. Failure releases claims, updates knowledge and temporarily excludes that action-target pair. Recheck the remaining plan on arrival, interruption, displacement and wake. Reuse the valid suffix only if it is still reachable. Never replay a completed payment.

| Action | Preconditions | Atomic effect and fallback |
| --- | --- | --- |
| Eat | Accessible personally owned edible unit, unprotected | Consume one, reduce hunger. Missing unit invalidates the plan. |
| Buy | Staffed open vendor, stock, funds, permission | Exchange money and food together. Closure or stock conflict updates knowledge and prompts another search. |
| Retrieve | Known accessible personal pantry with stock | Move one unit. Locked access triggers a different acquisition method. |
| Request share | Reachable donor with surplus, trust and willingness, no conflicting obligation | Donor consents against current needs and reserves. Transfer one unit and record social cost. Refusal starts a cooldown. No nested planner invocation. |
| Work | On shift or available, authorized station and finite wage pool | Complete one task and pay once. A blocked station releases its lease. |
| Sleep | Available permitted bed and safe location | Reduce fatigue by completed intervals only. Alarm interrupts rest. |
| Seek safety | Active hazard and reachable safe point | Route to safety, then reassess suspended goals when clear. |

### Why two people choose differently

Fixture costs include route time. Both residents know the same offers, have enough coins, own a distant pantry unit and have a willing friend. Hunger and shift are identical. Eating costs one unit after acquisition. The normal shop costs 1 plus 2 times thrift, pantry retrieval costs 9, and asking costs 12 minus sociability. These are example data for an acceptance fixture.

| Traits | Shop open | Shop closed | Further intervention |
| --- | --- | --- | --- |
| Thrift 3, sociability 1 | Buy at 7 | Retrieve at 9 rather than ask at 11 | Empty pantry leads to asking. |
| Thrift 1, sociability 7 | Buy at 3 | Ask at 5 rather than retrieve at 9 | Donor refusal leads to retrieval. |

Give either resident a carried meal and the cheapest plan becomes Eat. Remove funds and surplus and empty the pantry. Work, Buy, Eat is feasible if a shift pays enough and a shop will be open at arrival. Otherwise defer with a reason. Swap only personality values and the closed-shop choices must swap. No ordered list of fallback shops or character-specific branch is authored.

## Determinism, offscreen continuity and limits

* Use the existing 60 Hz clock. Process events in logical tick order, then explicit phase, stable ID and sequence. Phases are external changes, expiry and completions, observation, decision, then ordered arbitration. Use fixed-point costs and stable iteration. The initial proof needs no randomness.
* Loaded views interpolate motion and poses. Routine near checks can run every 30 ticks and distant maintenance every 300 ticks. Schedule exact wake events for threshold crossings, arrivals, leases, hazards, stock changes and interruptions. Batch inactive time analytically, splitting at due events. Both modes share travel durations, route edges, inventory rules and the same commit path. Feed physical blockage back as a stamped event. For parity replay the same inputs in both modes.
* Save route edge, start tick and arrival tick. Reattach at the interpolated position after reconciling due events. If occupied, choose the nearest permitted unoccupied anchor by distance and ID, log displacement and revalidate. Never silently teleport an item or duplicate an actor. On a long time skip process bounded batches in order and pause the simulation clock until caught up.
* Per agent decision, cap eight goals, two goal searches, 24 total expanded states, four actions per plan, eight action types and three targets per type per state. That is at most 576 successor checks. Bound target lookup to 16 indexed candidates per query and use a precomputed route table for this small settlement. Keep a deterministic frontier limit of 64. On exhaustion log the limit, defer and try another eligible goal on wake.
* Per logical tick, allow four full decisions and 64 event deliveries. Coalesce duplicate wakeups. Age overdue requests before breaking ties by ID. Reserve one decision for emergencies when pending. Carry work across frames without advancing past an unfinished event phase. Saturation pauses simulated time and increments a counter. Wall time measures performance only. Never use elapsed CPU time to choose an action.
* Acquire a sorted set of resource IDs atomically or none. Never wait while holding a partial set. Leases expire after a bounded action deadline, including offscreen. After three failed attempts back off for 300 ticks or until a relevant revision changes. Prevent repeated wake cycles within the same tick. Each transaction checks conservation and protected-state invariants before publication. Rejection leaves every participant unchanged.

## Construction Kit and trace design

Add an **NPC** panel linked to the selected placement. Show inherited fields and overrides separately. Edit traits and curves, needs, occupation, priority windows, relationships, knowledge, possessions, eligible actions and protected roles. Provide ID pickers, validation, undo/redo and a preview against a disposable world snapshot. Authors can toggle shop availability, remove a meal, move an actor or trigger an alarm and inspect the resulting plan without writing a save.

Add **Why this action?** beside playtest selection. Freeze a logical tick, select any loaded or unloaded ID and compare winner, runner-up, failed guards, costs, reservations and next retry. Keep the last 32 structured decisions per agent in bounded memory. Resolve labels on demand. Export a finite replay bundle with pack signature, initial snapshot, ordered inputs and trace. Exclude diagnostics from gameplay hashes.

Example expected trace, illustrative only:

```text
tick 7200  agent settlement:resident_02  wake shop.closed
goal eat 850   work 500   incumbent invalid
buy vendor_1 rejected closed    eat rejected no_owned_food
request donor_1 5 + eat 1 = 6    retrieve pantry_2 9 + eat 1 = 10
choose request donor_1    expected stock revision 18   expanded 4/24
```

Implementation order after review is a headless state and transaction model, replayable decisions, a streamed presentation, then editor authoring and inspection. Require the [acceptance gates](ACCEPTANCE04.md) before expanding beyond the settlement.
