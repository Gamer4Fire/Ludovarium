# Engineering debt after 07C

This register is separate from the unranked playtest observations.

* Settlement offer grounding, local dispatch, lease storage and grid search still use Godot adapters around shared native planning and action contracts. Migrate by contract with existing replay, collision and conservation fixtures before unifying more actions.
* Highroad keeps the 07A native dictionary itinerary codec for save compatibility. Its regional save boundary is now checked before integer conversion. Replace the legacy itinerary implementation only with archived journal equivalence and migration tests.
* WorldLedger, WorldIndex and legacy importers still use engine-specific variants, plain int or double in some discrete paths. Expand type and overflow coverage when those systems change. The normal import and save boundaries now check numeric source tokens. Continue checking legacy auxiliary importers when modifying them.
* The general Kit multi-file writer stages and checks each file, then publishes individually. Add whole-project crash rollback before treating a multi-file content edit as a durable database transaction.
* Extend the isolated static-analysis and sanitizer gates to old native services behind Godot headers. Host integration currently uses the pinned release toolchain and functional checks.
* Spatial replay precision (11E). Track the occasional submillimetre variance in the pre-existing Ashen Vault stair traversal. Compare fixed input, physics contacts and streaming order before changing controller or exposure quantization. Preserve the exact digest gate and 10 cm strip tests.

* 12A update to the open Ashen Vault issue. The same small position divergence appeared on the first exported 60 FPS run while 30 and 120 matched the draft. See results/m12a/first-spatial. The exact gate remains unchanged. Two independent earlier 120 FPS passes do not establish a cause or fix.

12B Ashen Vault remains open. Same input and resident cells, different contact ordering at the stair seam on physics step 61. See REVIEW12B.md and results/m12b/precision. Preserve exact comparison.

12C stair follow-up. Single ground collider removes the observed variation in 12 controlled trials. Ordinary streamed collision remains unchanged. Keep exact checks and traces, see REVIEW12C.md.
