# Milestone 10B review

Start with [Play.cmd](Play.cmd) or `Play.cmd quarantine`. See [controls](PLAY10B.txt), [Kit workflow](AUTHORING.md), [architecture](ARCHITECTURE.md), [release gates](RELEASE.md) and [local evidence](results/m10b).

## Two playable rulesets

| Observation | Shrine of Thorns | Quarantine Pier |
| --- | --- | --- |
| Earned skill | Devotion 2 | Neural link 4 |
| New resource maximum | Heartwood = 30 + 5 × Devotion | Suit integrity = 50 + 3 × Neural link |
| Starting reserve | Grace 18 | Battery cells 12 |
| Equipped base layer | +1 Devotion | +1 Neural link |
| Timed action | +2 for 300 ticks, up to two stacks, costs 3 | +4 for 240 ticks, refresh per source, costs 4 |
| Site exposure | 8 poison, 25% resisted | 12 radiation, 50% resisted |
| Restoration | 6 for 1 Grace | 8 for 2 cells |
| End of fixture | 28 Heartwood, 14 Grace | 52 integrity, 6 cells |

The hazard pulses three times. Equip the first layer and activate the second action. Current points stay at 40 or 62 while capacity rises. Inspect the hazard at the cupboard. Restore after its first pulse, then take off the layer. The timed bonus alone still meets Lin's skill check. Save, reload, leave the area and return after expiration. The skill should be back to its earned value. The samples extend the same legacy base sheet and use different additional skills, resource formulas and stacking policies.

## Evidence index

* **repro.txt** records the original missing reference despite a held count of one. **fixed.txt** reports the fresh compiler's empty diagnostic on success. **carrying.json** comes from the visible Kit graph. **carrying-ui.json** records availability before and after R, R, G and G in the unsaved draft. **effects-cases.txt** verifies the actual response outcome with the shared service.
* **custom-original.json** and **custom-label.json** are Kit copies with customstudy placement IDs. **profile.txt** identifies both archived releases and records an original 09B bank, the 10A label-only failure and the new reader's identical state digest. The test rejects a changed practice cost or threshold and refuses a subsequent write. The success flag and state hash are authoritative. The existing store reason field can retain its initial text on success.
* **creation10b.txt** and **effects-kit.txt** cover initial authoring and reopening. **native.txt** records MSVC static analysis and standalone AddressSanitizer checks. These do not instrument the Godot host.
* **effects-cases.txt** contains 111 writer checks and 10 fresh-reader checks. They exercise multiple sources, overlapping buffs, cancellation, refresh, cost rejection, site and item access, disabled service, operation without an authored equipment profile, exact tokens, corrupt indices and ID tables, duplicate rejection, partial writes, failure before publication, and offscreen expiry. The restoring process advances one tick at a time and the other uses a single 310-tick advance.
* **effects-audit.txt** compares every logical sample and final hash from two drafts and six rendered exports. Each **-fx.json** includes process identity, measured frame windows and steps. **effects-process.json** reports wall, user, kernel and working memory. The Python audit independently calculates effective points, reserve spending, health, capacity, pulse counts, quest availability and active serial order. **windows-us.json** retains first-process and repeat traversal frame windows.
* **accept.txt** includes development attempts. One save probe originally stood inside the cupboard and correctly failed position validation. The first frame-rate test used different logical partitions under a common display cap. **final.txt** and the final measured receipts supersede those attempts. The revised probe sets its cap after startup and measures each observation window. It supplies fixed 1/FPS deltas through the world-clock path once per rendered frame. This controls logical elapsed time across captures and loading. The separate inherited rate tests exercise ordinary player input.
* **build.json**, **archive.json**, **after-smoke.txt**, **root-launch.txt** and **installed-launch.txt** identify the delivered package and launcher checks. Historical evidence and private assets stay outside the GitHub snapshot.

## Limits

Effects currently use whole points. Categories are authored resistances, without equipment-dependent mitigation or combat resolution. The player activates environmental exposure deliberately near a site. No continuous trigger volumes or automatic collision damage. Herbs and injectors are reusable carried tools gated by finite pool costs. The current test covers activation by multiple actors through the service, without adding autonomous effect-choice policies. The character panel shows up to three active applications at a time. The previous rigid attachment and logical drop limitations remain.

## Measured cadence

The Radeon 780M candidate ran at 1280×720. Each export advanced exactly 300 logical ticks in three measured windows of 60, 120 and 120 ticks, excluding waits for streaming and screen capture between windows.

| Target | Frames | Shrine of Thorns | Quarantine Pier |
| --- | ---: | ---: | ---: |
| 30 FPS | 150 | 29.82 | 30.11 |
| 60 FPS | 300 | 59.63 | 59.65 |
| 120 FPS | 600 | 118.04 | 119.49 |

The final digest for each location matched its unsaved Kit preview and all three exports. The same end state also requires matching intermediate costs, expiration, availability and pool values. These are short controlled measurements. They do not establish sustained 120 FPS in arbitrary locations.

Across the six short equipment and effects runs, peak process working sets ranged from 301985792 to 311676928 bytes. On the eight inherited traversal windows, steady p95 ranged from 16.852 to 17.097 ms. The slowest steady sample was 50.527 ms. Second measured frames reached 72.588 ms. Startup and sporadic hitches remain observable. The effects checks do not attribute those spikes to a subsystem.
