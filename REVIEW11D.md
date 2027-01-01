# 11D · Local encounter review

[Player card](PLAY11D.txt) · [Authoring](AUTHORING.md) · [Contracts](ARCHITECTURE.md) · [Private receipts](results/m11d)

## Review scenarios

Play.cmd and the unqualified executable start The Last Two Beds. The same arguments as before select other games. The book remains a proximity discovery. In the current Kit an imported prop is scenery, a door or container can require a prior quest action, and Visit advances by proximity to a place. There is no authorable read event that shows text and posts to a quest. No stand-in prop, fabricated interaction or change to the quest was shipped. See [the unranked backlog](BACKLOG.md) for the separate readable-object gap and the other observations. The Alderwick camera, overlapping characters and visible loading remain open.

* Run `Play.cmd copse` for An Orchard Dispute. Fen acts on a directed negative faction tie. Sol can defend himself. Gia shares Sol's group and sees the attack. Bea is a protected bystander. The closest target matters. During authoring, placing Gia and Sol equally far from Fen led Fen to pick Gia by permanent ID. Moving Gia in the Kit made Sol closer so the replay now demonstrates allied assistance.
* Run `Play.cmd yard` for The Freight Line. Rob has personal hostility toward Sol. Watch or intervene. N changes the selected actor, B switches the strike, F attacks and C cancels before contact. Selection begins on the neutral bystander. The deliberately strong secondary attack is legal. The action can still be interrupted and does not get a refund.

These locations reuse the Glade and Depot Watch templates, including their assets and existing dialogue. The Kit driver uses Copy layout, visual relocation, story text controls, the faction panel and validated melee selectors, undo, redo, draft play and publication. It reopens published locations on subsequent runs. The probe scripts inject input and record state only on the explicit test path. No simulation code branches on either location name.

## Evidence guide

In results/m11d, use profiles.txt for 25 prior published graph IDs and migration11c.txt for the genuine 11C two-bank writer, the old reader reproducing the failure and the new reader. The migration test adds one sentence, relabels the quest and a reply, then separately changes the payment, removes a condition and merges a dialogue topic. Verify the original bank hashes on both acceptance and refusal. A successful read never rewrites the banks. Gameplay revisions still require their own migration.

See native.txt for compiler checks and the standalone AddressSanitizer tests, including all 64 witness input combinations. Host Godot is not sanitizer-instrumented. local.txt compares separate writer and reader processes at the same logical ticks through tick 1200, from a tick-five bank. One runs without a player position, the other with the player at spawn. They also differ in observation flag and time partitions. The wall and invalid-data probes operate on disposable instances. The wall tests check hidden aggression, no retroactive discovery, obstruction during the active window and disengagement after memory expiry. Losing contact does not permanently prevent a later encounter.

The rendered draft, capped exports and withdrawal path are separate from these service checks. See local-kit.txt, local-audit.txt, local-process.json and the *-local.json traces. Use the trace IDs to interpret each actor's turn and resource row. The export test checks a real mid-action save and reload, while the separate bank test exercises process restart. The independent Python audit recomputes costs and hits rather than relying on the engine's completion marker. direct.txt records the launch without a world override. See RELEASE.md for the full sequence.

## Limits

The local rule set is bounded to eight residents plus the player. Personal and faction eligibility is directed. The player chooses an active participant explicitly. Defensive responses are opt-in and based on a perceived charge. There is no new assault reporting network, omniscient faction alert, party behavior or strategic coordination. Knowledge of an attempted attack expires. It does not extend the civic incident history. AI does not evaluate likely damage or fairness. A designer can make an overwhelming action. The native selector, phase machine and effect calculations are shared. Godot still supplies spatial observations and coordinates the existing action, navigation, inventory and save adapters. The human feel of the two encounters remains for independent playtesting.

## Measurements and regressions

The local suite recorded 89 writer checks and 56 reader checks. Both processes produced the same 17 state receipts. Fen's work task was interrupted at tick 4 and restarted at tick 17 after the opponents were incapacitated in a separate intervention trial. A hidden observer received no aggression record. With sight blocked, the original target locks cleared by tick 106. Later movement may create a fresh sighting.

Across 301 observations per run, each Kit draft matched its three rendered window runs. The withdrawal branch matched independently across all three caps. The player deliberately cancelled a paid strike against Sol at tick 11 and moved away. The NPC exchange continued. The completed intervention used an 80-point strike against an opponent with at most 62 Shield. This is legal. Only one charge and impact were observed.

| 1280 × 720 Radeon 780M | 30 cap | 60 cap | 120 cap |
| --- | ---: | ---: | ---: |
| Copse, observed FPS | 30.09 | 59.55 | 118.36 |
| Yard, observed FPS | 30.09 | 60.03 | 119.61 |

These are short-run draw averages. Peak process working sets across all nine exports were 289.90–297.86 MiB. The separate legacy traversal controls in windows-us.json recorded steady p95 from 16.86 to 17.09 ms with a worst steady interval of 56.52 ms. The controls do not establish combat frame latency or a maximum supported crowd size.

The original 11A malformed-role test caught an overly broad extension of the relationship enum. Value 2 now requires the longer resident record with an explicit recovery policy. The original test was rerun unchanged. The Kit's ordinary role editor supplies that field. Regression tests advanced two admitted asset revision counters without replacing the source assets. Previous backlog entries retain their wording and order.
