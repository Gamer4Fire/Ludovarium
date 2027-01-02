# Ludovarium engineering standard

Applies to new work and the boundaries of affected systems. Review against the following rules before merging. Record exceptions with owner subsystem, reason, risk, test and exit condition in the review document. A passing demo cannot waive an invariant.

## Selected source rules and project interpretation

* [Ellemtel, general recommendations](https://www.doc.ic.ac.uk/lab/cplus/c%2B%2B.rules/chap3.html), recommendations 1 and 2. Optimize demonstrated problems. Adapt the Cfront warning recommendation to the active toolchain. Enable strong compiler diagnostics, investigate warnings and require warning-clean owned changes. Keep external headers separate.
* [Ellemtel, classes](https://www.doc.ic.ac.uk/lab/cplus/c%2B%2B.rules/chap7.html), rules 22–24. Encapsulate mutable state and keep queries const, including externally held state. Permit public fields on plain value records exchanged by value or const reference. Invariant-bearing services control their mutation. This is a deliberate adaptation of rule 22 in line with [Core Guidelines C.2 and C.8](https://isocpp.github.io/CppCoreGuidelines/CppCoreGuidelines#S-class).
* [Core Guidelines I.4, I.5 and I.7](https://isocpp.github.io/CppCoreGuidelines/CppCoreGuidelines#S-interfaces). Specify typed interfaces, units, bounds, ordering, preconditions and results. Validate untrusted values in release builds. Assert proven internal conditions in checked builds.
* [ES.46, ES.100, ES.103, ES.104 and ES.106](https://isocpp.github.io/CppCoreGuidelines/CppCoreGuidelines#S-expr). Check before converting, avoid signed/unsigned mixing and prove arithmetic bounds before evaluating expressions. Unsigned wraparound is never an overflow strategy for economic or calendar operations.
* [R.1 and R.3](https://isocpp.github.io/CppCoreGuidelines/CppCoreGuidelines#S-resource). Use deterministic lifetime management and explicit resource ownership. Raw pointers borrow. Prefer values and scoped handles. One persistent owner per instance, one writer per balance.
* [Per.1, Per.6 and Per.7](https://isocpp.github.io/CppCoreGuidelines/CppCoreGuidelines#S-performance). Choose simple, predictable storage and bounded work. Measure representative builds before optimizing. Preserve the baseline, units, machine profile and raw measurements.

## Mandatory contracts

Authoritative runtime logic belongs in typed C++. Godot owns presentation, editor interaction and validated interchange. Python is for offline tools and tests. Reject invalid schema versions, field types, ranges, units, references, duplicate identities and unsupported combinations before publication. JSON and Godot dictionaries are boundary formats. Convert to typed domain records before simulation. Snapshots are read models, never parallel writable characters.

Use explicit fixed-width types for discrete counts, IDs, stats, currency and ticks. Use signed 64-bit world ticks and at least 64 bits for large totals with checked bounds. External namespaced keys are immutable, interned to checked fixed-width IDs for runtime use. Display text is independent. Use fixed point and declare scale and rounding at the boundary. Reject fractional discrete values even when a conversion would round to an integer. Use floats for continuous physics, graphics and animation only. Encode integers losslessly. If the reader uses binary64, enforce a safe integer range and check original number tokens for lost precision. Use a versioned exact codec before increasing that range.

Validate changes on private candidates. Check all legs and ownership before commit. A rejected operation must preserve the live state and recoverable generation. Use independent save banks, stage and verify the written representation, then atomically publish. Replay against resolved content before binding. Never overwrite a newer incompatible journal with recovered older state.

Declare event phases, stable tie keys, clock units and bounds in the subsystem specification. Render FPS, residency and observers cannot control logical outcomes. Explicit external commands are timestamped. Random choices require reproducible streams identified by seed, actor, event and version. Disabled subsystems enqueue no work. Bound graph size, queue growth, history and replay. Document worst cases and measure real fixtures.

## Delivery gates

1. Document contracts, complexity, persistence and failure behavior. Keep new dependencies justified. Use a focused change and track unrelated legacy debt separately.
2. Provide usable Kit placement or editing, stable reference selection, validation with actionable diagnostics, undo/redo and immediate playtest for each authorable runtime feature. Create and modify content through the Kit wherever feasible. AI bulk operations use the very same interfaces. Prove reuse on independent content. Fix missing everyday controls within scope.
3. Build the extension with the pinned toolchain. Run owned native cores under high warnings as errors, static analysis and sanitizers where supported. The 07B example is `tools\check07b.cmd` with MSVC /W4 /WX /analyze and a separate AddressSanitizer build. Keep assertions enabled in tests. Add comparable gates for new native targets. Do not claim sanitization of the host from a standalone test.
4. Exercise malformed, fractional, oversized, incompatible and stale inputs, failed operations, restart, original archived saves, conservation, frame-rate independence, replay and observer invariance. Independently recompute outcomes from raw exported evidence. Verify actual UI controls and exported input alongside direct service tests.
5. Follow [RELEASE.md](RELEASE.md) for size, archive, smoke checks and cleanup. Preserve historical reports, frozen profiles and source provenance. Publish a single reviewed checkpoint with limitations, raw evidence and runnable paths.

## Permanent Kit usability gate · general to specific

Design for a gamer starting with an installed build. The usual sequence is **place → select profile → customize → playtest**. Every ordinary element must work when placed with its defaults. Selecting a profile and customizing it are optional. Generate immutable identities and fill unrelated low-level records automatically. Show the result in context with understandable names, units and a short next step. Keep common actions visible in the current workspace. Put specialized controls behind a labelled, discoverable entry point.

A profile is a game-defined set of defaults. Distinguish inherited and explicit values. Before switching, copying, resetting or editing a shared definition, show the scope of the change. Never discard customized values implicitly or update unrelated instances. Simple controls, advanced editors, bulk tools and AI must use the same validators, resolution, identity and publication paths. This applies to every Kit feature including future World Builder and Mod Manager work.

Acceptance for each new ordinary element:

1. Start from the shipped launcher with no programming environment. Find it via search, place it and playtest without typing IDs, editing files or filling unrelated fields.
2. Switch to two applicable defaults where available. Override one value, switch again, inspect what was retained and undo/redo. Check another instance and its references for unintended changes. Copy the profile, reopen the package and reproduce the effective values.
3. Compare simple and advanced results, including invalid inputs. Show an actionable recovery step. Prove failed validation or installation preserves prior content, selection and saves. Check isolation of drafts from normal play.
4. Record the steps, time, assistance, confusion and workarounds. Separate automated functional evidence from a first-time human's experience. Aim for a gamer to make, test, install and disable a simple mod in 30 minutes using contextual guidance alone. Report untested human criteria explicitly.
