# 11B independent review guide

Run [Play.cmd](Play.cmd) for The Glade or use `Play.cmd depot` for Depot Watch. Use a new slot. The executable alone starts Alderwick. See [the player card](PLAY11B.txt), [Kit instructions](AUTHORING.md) and [state contracts](ARCHITECTURE.md).

## What to check by hand

* Try F from too far away, behind an obstacle, without the required equipment and during recovery. Compare the feedback. B selects the intentionally powerful alternate action. Check that C cancels a paid wind-up without giving the cost back.
* In the Glade, let both residents close, select one with N and save during the wind-up. Restore and finish the encounter. In Depot Watch, try targeting Sol and verify neutrality. Report the sentry to Lin with Q. The story condition concerns the named sentry, so finishing that report does not require subduing everyone.
* Judge readability, pressure from the second resident and responsiveness separately. The automated run injects game input, uses disposable banks and checks the report through the story service at the speaker position. It does not evaluate whether a human can easily find Lin or enjoys the fight.

## Evidence map

All receipts below live in [results/m11b](results/m11b). Keep this directory private.

* Compare repro.txt and fixed.txt for neutral, ordinary two-strike Briar and automatic healing after defeat. The old code rejected both valid publications and allowed 5 Life while down. The corrected permanent policy holds at zero.
* banks11b.txt covers 195 writer checks and 65 separate reader checks. It includes idle, neutral, wind-up, contact, recovery, both defeats, direct changes, field and timed healing, interrupted publication and malformed turn data. groups11b.txt adds 63 writer and 21 reader checks with stable targets, path obstruction, cancellation, neutral refusal, interactions and objective gates. migrate11a.txt compares an archived pre-impact bank with the new reader.
* native.txt includes native boundary, effect ordering and sanitizer runs. creation11b.txt and roster-kit.txt record authoring and reopening. Inspect the two Kit captures and the draft and capped fight traces. roster-audit.txt compares all 361 logical samples for each run, including the paid heavy action at tick 155, contact at 176, second selection at 245, Glade contact at 266 and report at 315.
* Reproduce with tools/check11b.cmd and the normal native build, then tools/accept11b.py phases banks, migration, groups and studio. Run exported and audit against a fresh matching candidate. Use the receipt environment from tools/accept11b.py. Release rotation is a one-time operation and must not be rerun on a published build.

## Boundaries

The native scheduler operates per actor. Godot coordinates bounded participants through the existing movement and effect services. Relationships are player-relative. This is not a general faction battle planner. There are at most eight resident roles and two player choices. A recoverable actor still needs an actual positive resource change. Permanent incapacitation has no natural revival. The supplied trials have no general respawn loop. A completed objective stays completed after a later recovery. No new animation, squad tactics or ranged actions are included.

## Radeon 780M measurements

At 1280 × 720 with VSync disabled, the Glade averaged 30.06, 59.50 and 117.89 FPS at caps of 30, 60 and 120. Depot Watch averaged 30.08, 59.65 and 117.98. Peak process working sets ranged from 289.9 to 302.8 MiB across six exports (roster-process.json). These rates count draws over elapsed test time. They do not measure individual frame latency.

Separate traversal controls in windows-us.json measured steady p95 of 16.94–17.08 ms across eight runs after excluding the first 30 samples. The worst remaining interval was 80.13 ms in Relay. Transition maxima ranged from 111.73 to 201.93 ms. First and repeat launches are not controlled cold-cache trials. These controls include other gameplay and test operations. They cannot attribute stalls to melee.
