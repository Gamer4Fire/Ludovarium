# 11E · Deliberate world-object interaction

Private Windows review. Launch Play.cmd or Current/Ludovarium.exe for The Last Two Beds. Play.cmd lifepod opens Signal in the Coolant. See [author instructions](AUTHORING.md) and [controls](PLAY11E.txt). Human acceptance is open. Check whether the object is noticeable, the key prompt is clear and the journal change makes sense.

## Simulation contracts

* Yard previously allowed a second Overload at tick 31. A detached recovery is keyed by surviving actor and stores the original strike ID and start tick. Native fight validation checks the original wind-up, active and recovery interval independent of selection. A lost target before impact interrupts wind-up without refund. From the first active tick onward, clearing the target cannot shorten the paid interval. Own defeat clears recovery. At each fixed tick expired intervals are removed before ordinary player and sorted resident actions. The optional rest map holds at most nine entries. Older saves without the map keep their recorded state. There is no way to reconstruct already discarded recovery from legacy snapshots.
* Readable placements use the existing issued and retired ID registry. A bound Visit compiles to native Read. A regular five-field request cannot execute it. Only a deliberate command sends the extra validated marker. Godot resolves the placement ID, completed access event, supported player position, eye ray and world-space distance. Native validation checks the 220 cm cap, quest stage and ordinary predicates before posting through the existing transaction. Each eligible read appends one timestamped journal action. A repeated read opens the same text without another effect. The ordinary journal remains the only completion record.
* X picks the nearest eligible physical stand in authored order for ties. A locked stand explains the access condition. Opening an accessible page pauses local physics until closed, including hazards. Reading neither collects nor consumes an item. One event per object and one object per event. The site remains a graph reference, but physical range uses the stand. The existing graph limit of 128 nodes bounds the linear search and history. Only nearby candidates need obstruction queries. No extra scheduler or autonomous events.
* The stored location signature includes the stand, transform, binding and access rule. Page text and stand label are cosmetic. A pre-ledger quest counted proximity and has different gameplay rules. Use the archived release for that slot or choose a free one. No attempt is made to reinterpret prior proximity as a deliberate read. Save rejection preserves both banks.
* Scope limits include fixed stand shapes, level floors and quarter turns. The Visit editor retains the normal site selector. Binding does not prove arbitrary quest solvability. This pass leaves camera, overlap and streaming feedback in the existing unranked backlog.

## Reproduction

Use the private project and release environment described in RELEASE.md. Run these tools from the repository root with Python -B after the native build. Run the historic sweep before the later Kit suites. Do not rotate an installed release again.

```
tools/accept08d.py
tools/accept11d.py profiles migration local baseline
tools/accept11e.py recovery
tools/import08e.py
tools/accept11c.py studio
tools/accept11e.py cases
tools/recreate11c.py
tools/accept11d.py studio
tools/accept11c.py aim
tools/accept11b.py studio banks migration groups
tools/accept08e.py migration studio
tools/accept09a.py migration studio adversary
tools/accept09b.py migration studio adversary
tools/accept10a.py studio migration adversary
tools/accept10b.py studio migration cases
tools/accept10c.py studio migration cases
tools/accept11a.py studio migration spatial cases
tools/accept09a.py package
tools/accept11d.py exported audit
tools/accept11c.py exported audit
tools/accept11b.py exported audit
tools/accept11a.py exported audit
tools/accept10c.py exported audit
tools/accept10b.py exported audit
tools/accept10a.py exported audit
tools/accept09b.py exported audit
tools/accept09a.py exported audit
tools/pacing11e.py
tools/accept11e.py exported
```

The clean editor recreation omits both new publications, creates them through the Kit and compares the resulting files byte for byte. The historical 11C migration test uses the actual archived quest layout so its cosmetic and rule checks remain independent of the intentional gameplay revision. The separate 11D writer uses the verified archive and attempts an incompatible restore and save against the revised book.

[Raw receipts](results/m11e) include rest.txt, deliberate.txt, migration11d.txt, creation11c.txt, revision.txt, trip-audit.txt, terminal.txt and per-process trip JSON. Native sanitizer results cover the standalone targets only. Revisions of the shared asset library advance during its historical rollback and reapplication test.

## Repeatability note

The first Ashen Vault 120 FPS export differed from the draft in full state hash from exposure through restore. Compare initial-ashvault-120.json with ashvault-draft-zone.json. All independently recorded action fields matched. At tick 349 the Z coordinates were 5.5714617 and 5.5716381 m. They round to 5571 and 5572 mm in the authoritative exposure trail. This explains a possible source of digest differences but does not establish the source of the physics variance. The full 30/60/120 suite passed on rerun with the original exact checks. No timing, tolerance or spatial policy was changed. See LEGACY.md.

accept.txt is a chronological development run log including failures before fixes. The first local routine failure led to explicit pre-impact interruption. Kit retries corrected an inspector type check and moved the ledger off a reserved service anchor. See before-recovery.txt for the original Yard failure and the named receipts for completed tests.
