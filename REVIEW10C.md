# 10C review · Item use and spatial exposure

Start with [Play.cmd](Play.cmd) and [controls](PLAY10C.txt). The second example uses `Play.cmd coolant`. Use [Kit instructions](AUTHORING.md) for edits and [release steps](RELEASE.md) for reproduction. All paths below are relative to results/m10c in the private checkout.

## Review checks

- Run tools/repro10c.gd against 477d198 and the candidate. Compare repro.txt with fixed.txt. The Kettle market resolves [2400,13400] to (24,3,6). Access at (25,3,6) now succeeds. The encoded-space point and the lower storey fail. The same probe drops two herbs, merges four into them and recovers six. The old ID is absent.
- migrate10b.txt records the archive digest and the same state hash from the genuine archived writer and current reader. The writer first confirms that the retired herb stack breaks healing. The new reader checks zero for that ID and six for the archetype. Healing spends the old pool cost without consuming legacy stock.
- native.txt covers the native debit and contact boundaries with warnings as errors, static analysis and AddressSanitizer on the standalone cores. It does not instrument the Godot host. zones-cases.txt contains 97 writer and 34 fresh-reader checks. These cover sloped and stacked points, door sight lines, invalid locations, NPCs, immunity, ownership, unique and split stock, debit across condition grades, malformed records, short resource and stock, duplicate commands, interrupted writes, corrupted contacts and conservation, restored cooldowns and complete depletion. Compare RESTORE and FINAL for both worlds across observation and step partitions.
- creation10c.txt and zones-kit.txt cover creation and reopening. The Kit clones the Kettle and Relay structures, changes furnishings, access dialogue and items, configures effects and places three volumes per location. Both layouts retain their original resident cast and access quest. The Kit changes cadence, undoes, redoes and restores the authored setting before launching a disposable draft. The library regression also advances the apple revision numbers through the existing rollback and reapply workflow.
- Inspect *-volumes.png, *-draft-zone.json and *-30/60/120-zone.json. The input probe positions the character for dialogue, uses Q and 1, strafes across X=24, resets to the approach, runs upstairs and opens the door, then uses the sheet and F5/F9 in the export. The final exit and expiration use repositioning and direct clock advancement. The tests do not claim a continuous manual playthrough. tools/accept10c.py checks independently expected HP, costs and depletion, exact state hashes at each checkpoint, and the observed frame rate. zones-process.json contains process measurements. windows-us.json separates startup and repeat windows for prior asset and layered fixtures.
- Verify build.json against Releases/Ludovarium-10C.zip and Current, archive.json against Archive/Ludovarium-10B.zip, and before.json against after.json for the logical workspace delta. Historical releases and the optional CPU path stay separate.

## Radeon 780M measurements

At 1280 × 720 with VSync disabled the six exported processes matched their respective draft's complete checkpoint sequence. The table gives actual average draw rates during the scripted physics path. See zones-audit.txt and the individual process CSVs. These are capped averages, not percentile frame times or throughput limits.

| Location | 30 cap | 60 cap | 120 cap | Vitality before / exposed / healed | Supplies left |
| --- | ---: | ---: | ---: | --- | ---: |
| The Ashen Vault | 30.10 | 60.01 | 119.90 | 70 / 55 / 64 | 4 |
| Containment Nine | 30.09 | 59.73 | 118.97 | 70 / 60 / 70 | 5 |

Process peak working sets ranged from 325,537,792 to 331,853,824 bytes. Total user plus kernel CPU across one process ranged from 2.47 to 5.52 seconds, including startup. Neither number isolates the trigger service.

## Bounds and limitations

See [architecture](ARCHITECTURE.md). At 60 simulation ticks per second the sampler evaluates up to 512 pairs twelve times per simulated second. Rejected bounds tests are constant work. Spatial tests scan the local authored solids and supports. Each triggered transaction validates a candidate against bounded stock, actor and active-effect tables. Debit planning sorts at most 1,024 stack IDs. This is a small location demonstration, with no claim of a worst-case performance guarantee.

Volumes are axis aligned. A very brief crossing between samples can be missed. They check the feet and authored obstruction proxies. No swept trigger test, continuous body intersection, regional hazard model or distinct physical damage emitter is included. Timed effects use the existing actor-source ledger. Contact persistence covers the saved logical location, including NPCs without loaded scene nodes. The Kit and integration layer still manage Godot records, ownership filters, spatial queries and publishing the staged result. The native cores decide debits, cadence and effect arithmetic.
