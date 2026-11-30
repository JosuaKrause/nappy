priority: next

# pebbly-badger — The crowd treats a street round the home block as crossable before a hard seal or a wall on it · filed 2026-11-29

**The defect**, main's, found by the review of the pull request that makes the turn-back bubble answer a hard seal on such a street (speckled-egret): a street round the home block is held for the home block so that no catalogue row lands on it (`HeldStreets.Why.HOME`), and a hard seal (`SealPlanner.may_seal()` excludes only the street the walk starts in and the walk's own streets) or a region wall can stand on one of the home block's other streets, so that segment is held for the home block and for the seal or the wall. The crowd reads such a segment as open before it reads its other reasons:

- `LaneMover._segment_is_shut()` answers false for any segment held for the home block before it looks at the segment's other reasons, so a car is not turned away a junction short of a hard seal or a wall on a street round the home block, as it is on every other shut street.
- `CrowdPockets._shut_the_held_segments()` skips every segment `HeldStreets.is_crossable()` answers true for, so the crowd's pockets do not count that street as a wall.

`CityMap.is_barred_at()` reads such a segment as barred (`HeldStreets.has_a_body_across()`: held for a closure, a wall or a hard seal, whatever else it is held for), so the turn-back bubble goes up at the body; the crowd still reads it as crossable.

**Read as:** the crowd's reading of a shut street is the one the bubble has, so a street with a body across it shuts the crowd's cars and pockets whether or not the home block also holds it. A street held for the home block alone stays open to the crowd.

**Proposed, not asked for:** the band `next` and the reading are the orchestrator's; nothing in the player's words names this. **Items.** `read-the-body-across-before-the-home-hold.md`.
