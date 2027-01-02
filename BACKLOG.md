# Unranked playtest observations

Recorded during Milestone 06. No priority, timeline or change to the current controls is implied.

- “Eventually when we have stats, run should be the default with sprint taking stamina.”
- “I can walk through NPCs.”
- “The door opening and closing do not have animations yet.”
- “You can't scroll in and out of first/third person yet, first person should retain the body for first person view.”

## Navigation regression history

Milestone 05 review found that the Westhaven route from (10, 4) to (11, 4) passed through a 0.1 m wall at (10.5, 4) with depth 2 m. Reproduced and corrected in Milestone 06. See [before](results/m06/edge-before.txt) and [after](results/m06/edge.txt).

## Jason’s 11C playtest · unranked

- The camera clipped into trees in Alderwick.
- The player and residents overlapped.
- World loading was conspicuous in Alderwick.
- Launching the executable opened Alderwick instead of the advertised quest.
- The Last Two Beds gave a clear objective but no visible, readable night book to find. A subsequent Kit milestone should let an author place a readable prop, preview its text, bind a deliberate read to a quest step and persist the result. Existing Visit events trigger by proximity. Container links test a prerequisite and do not emit a read event.

## Jason · 11E quest playthrough (unranked)

Jason successfully finished The Last Two Beds but was unsure whether the quest had ended. Review how clearly completion is communicated during a future usability pass.
