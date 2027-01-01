# Milestone 11A · Review guide

Checkpoint parent 7e0e797. Use [Play.cmd](Play.cmd) or run `Play.cmd lockdown`. [Controls](PLAY11A.txt) · [Authoring](AUTHORING.md) · [Timing and persistence](ARCHITECTURE.md) · [Release gates](RELEASE.md). Evidence paths below are in results/m11a in the private workspace.

## What to judge by playing

Face the approaching resident and try stepping back during the wind-up. Try interrupting with C before impact. Watch the arc, the two health readings and the Ready indicator. The Briar Trial uses a 2.2 m reach and 16 ticks of preparation. Dockside Lockdown uses 2.45 m and 10 ticks. Both have seven active ticks and thirty recovery ticks. Two connecting strikes win. The prototypes use existing environments, characters, equipment and motion assets, a lean and coloured timing arcs. They have no authored weapon swing clips, impact physics or audio pass. Judge the response, timing, telegraph and readability independently of the correctness checks.

## Evidence to inspect

- before-slope.txt and slope.txt record the Copper Kettle staircase in Ashen Vault before and after the obstruction change. Run tools/slope11a.gd on each revision. Both samples must pass support. The upper sample formerly failed only exposure. spatial11a.txt covers slope points, vertical isolation, an outside-to-outside segment, a 10 cm strip with the 5.3 m/s player and an interpolated NPC step, teleports and two-process contact replay. Compare final hashes for ticks 69, 70, 71, 130, 135 and 140. At tick 70, entry and stay reduce Vitality to 61. At 130 it falls to 58. At 135 the player leaves. Re-entry at 140 yields 52 without an early second Stay.
- migrate10c.txt identifies the previous archive and shows equality of the legacy state at tick 71. The comparison excludes only the new trail cache. The older PCK and extension write their own bank. Existing deadlines survive.
- native.txt contains the cumulative MSVC warnings-as-errors, analysis and standalone AddressSanitizer runs. The engine host is outside sanitizer coverage. cases11a.txt records 90 writer and 12 reader checks. These exercise neutral refusal, protected actors, malformed rules, invalid commands and states, depleted pools, gear removal, interrupted writes, cost retention, occlusion, contact expiry, both defeat outcomes and a legal zero-cost million-point strike. The fresh reader restores during wind-up looking away, then restores a spent action and compares states across one-tick and batched advances.
- creation11a.txt records the initial Kit run. duels-kit.txt and *-kit.png cover reopening and editing with undo/redo, walking the disposable drafts and publishing. The Kit copies the 10B layouts, repositions a resident and Spawn, furnishes the lane, equips the starting item and adds two damage effects, two actions and a relationship. The inherited library test advances its revision counters through actual rollback and reapplication.
- *-fight.json records 361 physics observations in each run. The input probe holds W for 25 steps and sends F at samples 155, 220 and 285. The last attempt follows defeat. The export uses F5/F9 at 160 after deliberately advancing away from the saved state. Compare each hash, pursuit, action phases, damage, costs and final objective with tools/accept11a.py audit. duels-process.json and process CSVs measure whole processes. windows-us.json covers separate initial and repeat traversal for earlier fixtures.
- Verify the installed files and ZIP using build.json. Check archive.json, root-launch.txt, installed-launch.txt and after-smoke.txt. Before and after inventories include hidden folders. CPU experiments, historical evidence and private assets remain local.

## Export results on the Radeon 780M

| Location | 30 cap | 60 cap | 120 cap | Player hits at ticks | NPC hits at ticks |
| --- | ---: | ---: | ---: | --- | --- |
| The Briar Trial | 30.01 | 59.57 | 118.45 | 171 and 236 | 139 and 226 |
| Dockside Lockdown | 30.08 | 59.62 | 119.97 | 165 and 230 | 139 and 226 |

The entries are observed average draws per second at 1280 × 720, with VSync disabled. All 361 samples matched their respective draft hashes at all three caps. Player Life finished at 28 with 14 Grace in Briar. Shield finished at 44 with 8 Cells in Lockdown. Peak working sets ranged from 297,476,096 to 310,464,512 bytes for these six processes.

The inherited zone audit initially flagged a one-centimetre difference in the recorded trail after returning to spawn. The draft used 7 cm of clearance and the game used 6 cm. The draft now uses the same 6 cm height. The initial failed audit and subsequent rerun are retained in accept.txt.

## Deliberate limits

The encounter is one local hostile or neutral resident against the player. Sight is omnidirectional and memory records a last visible navigation target. A resident with no available path waits and retries. Basic pursuit uses the existing grid, with no squad tactics or player-body avoidance. Interruption is explicit or caused by loss of equipment or defeat. The encounter outcome persists until a prior save is restored or a new game starts. The objective is a local defeat condition, independent of the existing dialogue journal. Inactive worlds do not simulate a remote player.

The native core owns action timing, contact decisions and hit latches. The location adapter owns spatial queries, presentation, link checks and transaction dispatch through the existing services. This is a bounded prototype. The volume sweep approximates one linear segment per simulation tick. Movement over 50 cm in one tick is treated as relocation. Obstruction is evaluated against current authored proxies at the sampling boundary. No claim of continuous simulation for moving walls or high-speed projectiles is made.
