# Milestone 04 · Proposed acceptance gates

No gate below has been run. Start only after independent approval of [03.1](FOUNDATION031.md). The [architecture](MILESTONE04.md) defines the decision rules, limits and editor. The pass condition is evidence from shared simulation code used in headless tests, editor previews and the exported game.

## Controlled settlement

Build four connected cells with eight persistent residents including a shopkeeper, two customers, a possible donor and workers. Provide two food vendors with independently controlled opening times, finite stock and staffing, a private pantry, beds, workstations, a safe meeting point and a protected delivery item. Use the proposed sample costs. In the initial fixture keep the second vendor closed. Start both customers at hunger 85, the same distance from offers, with equal funds, empty carried food and equal trust. Give each a separate pantry unit. Freeze the input event stream and reset to a fresh snapshot for every row. Change only specified inputs.

| Test | Intervention | Required observation |
| --- | --- | --- |
| 01 Open | Usual vendor open with at least two units | Both buy then eat. Each loses the exact price, vendor gains it, two units consumed and hunger decreases. |
| 02 Closure | Announce closure before deciding | Thrifty customer retrieves. Sociable customer requests a share. Repeat with just traits swapped, then rename IDs. Choices follow traits. |
| 03 Possessions | Give each a carried meal, then remove all accessible food in a separate run | Immediate Eat in the first run. Explicit blocked goal and bounded retry in the second. No synthetic food. |
| 04 Alternative provider | Close usual vendor, open the other and make it the cheapest known valid offer | Choose the alternate without changing any action definition. A customer lacking knowledge of that offer must first learn it. |
| 05 Refusal | Donor trust below threshold or insufficient surplus | No transfer, cooldown recorded, next viable acquisition selected. Restore trust and surplus to show the opposite outcome. |
| 06 Multi-step | Remove cash, carried food, pantry stock and donor availability. Open a funded shift and a reachable vendor | Work, Buy, Eat. One wage and one purchase. Remove wage funds and verify bounded deferral. |
| 07 Stale knowledge | Close shop during travel without notifying the customer | Arrival recheck fails, knowledge updates and another plan is selected. No lost or duplicated cash. |
| 08 Displacement | Move actor during travel, then interrupt after payment before consumption | Recompute route from actual location. Valid remaining intent resumes. Never pay twice. Removing the meal after payment instead triggers a fresh decision. |
| 09 Occupation and rest | Start shift with low hunger, raise hunger, then induce fatigue with one occupied bed | Work yields to a more urgent need. A permitted free bed wins. The occupied bed remains exclusive. |
| 10 Emergency and quest | Trigger hazard during a reserved handoff. Make protected food the only nearby supply | Seek safety, release ordinary claims, preserve protected actors, inventory and delivery state. Resume or replan after all-clear. With all exits blocked produce a diagnostic. |
| 11 Contention | Two buyers, one unit. Reverse insertion order. Interrupt a lease owner | Same winner on identical input, no negative stock, exactly one debit and matching credit. Loser progresses or backs off. Expired claim is reusable. |
| 12 Hostile data | Cyclic acquisition rules, unreachable target, invalid effect, duplicate item ownership, missing IDs | Invalid definitions rejected before publication. Legal cycles terminate within search limits with a trace. Existing world remains valid. |
| 13 Streaming | Replay 24 simulated hours fully resident, fully unloaded and with alternating eviction during travel, payment and sleep | Compare canonical snapshots at each simulated hour after due events. Exact equality of logical state, ownership, needs, clocks, actions and scheduled events. No duplicate nodes on attachment. |
| 14 Recovery | Save before and after commit, restore into fresh processes and replay with different frame rates | Same hashes as uninterrupted play. No repeated effects, orphan leases or phantom inventory. A changed pack refuses the slot without mutation. |
| 15 Tooling | Author a ninth resident through the kit, edit and undo traits, change shift and starting possessions, playtest and inspect an unloaded resident | No recompilation. Preview equals runtime decisions from the same snapshot. Replay shows scores, rejected alternatives, resource versions and failure reasons. Production saves unchanged. |

## Evidence and budgets

* Use a versioned fixture pack, input events, content signature and build hash. Run each deterministic case three times from clean processes at 30, 60 and 120 presentation FPS. Compare canonical sorted logical state and committed event hashes. Exclude renderer, timings and UI. Fail on divergent logical outcomes. Report the first differing ID, field and tick.
* Assert nonnegative balances, unique ownership, conservation with explicit sources and sinks, no protected writes and no expired leases after every transaction. Check aging and queue latency with all eight agents awakened on the same tick. Require safety response by the next decision delivery and a normal response within three logical ticks in this fixture.
* Instrument expansions, candidate checks, queue backlog, lease age, memory, wake counts, dropped trace entries and timing. Enforce the architecture's work caps on every run. Fail on a non-draining queue after inputs stop or an unbounded memory trend. Repeat at 64 residents as a separate saturation diagnostic. Report any slowdown without changing the ordering rules.
* Proposed performance gate on the 8845HS workstation is p95 below 1 ms and p99 below 2 ms per simulation tick for eight residents over 10,000 measured ticks after 600 warmup ticks. Report maximum and p99 frame time separately. Compare active and idle runs, with tracing on and off. Require fewer unloaded evaluations than resident evaluations with identical logical outcomes. Repeat the same packaged content on the 7600X workstation when available.
* Re-run all 03.1 regressions and the two normal-speed walks. Preserve the earlier teleport and CPU receipts. Ship a review bundle containing the fixture, raw timings, state comparisons, a failed-action trace, an exported playtest and a walkthrough. Stop for review before adding more gameplay domains.
