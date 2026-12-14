# The posted guard sorts at his own feet

Each guard posted at a roadblock is sorted among the people on the street by where his feet are (`EventFootprints.guard_post_offset()`, the spot beside the barrier he is posted at): who is behind him goes behind him, who is in front of him goes in front. The barrier's own slices stay as they are. A guard at a barrier that runs up the street stands level with its middle already, and there nothing changes.

**This changes a choice of an earlier record.** M196, the roadblock is end-on on a vertical street and has a guard on each side, left "each posted guard sorts at the band's centre rather than his own position (splitting guards into child nodes would need nested y-sort and `EntityHalo` taught about children)", the agent's choice and open to overturn. The first half of that reason is gone: an event now puts nodes of its own into the street beside it (`EventInstance.add_beside_it()`), and the barrier (`RoadblockBand`) and the guard who walks off (`FarGuard`) are such nodes in `src/events/simulation/views/roadblock_look.gd`.

**What to watch.**
- **His shadow.** Drawn on a node that is not the event's own, a shadow is filled in place and not on the shadows' layer (`EventLook._put_down_shadow()`), as it is for the barrier and its guards today. Sorted at his feet it lies over who is behind him and under who is in front; the shadows' layer, under everybody, is the right place if it is cheap.
- **The glow** while the roadblock charges the meter goes round the barrier and the posted guards together (`band_rim_holder()`), and stays behind all of them.
- The guard is one more thing from the events' atlas page in the order of the street; a roadblock has two at most.

**What is judged:** the third row of the picture named in the entry, in the game, with a person behind the guard and one in front of him; and that the guard who sets off from his post shows no jump in what covers him.
