# The blocks grow with the houses on them

**What the player gets:** a city of blocks 10 tiles wide and 12 deep, whose houses are deep enough for a room and a hallway, her home among them.

**The player's words it rests on:** "the actual house wouldn't fit a room and a hallway" and "so the block sizes need to be bigger to fit some reasonable house size" (inbox #2506 in olive-hawk); "we would apply the 12 tiles uniformly for vertical block size across the city, right?" (inbox #2523 in golden-lemur).

**What is there already:** every city can be laid on this size, and a run is played on it with `tools/run.sh --block 10x12 --house-rows 4` (`tools/decisions.sh mossy-dolphin`; `docs/CITY.md`, "The sizes are settings"). A block's depth is a number apart from its width and every reader asks the one it means, no house is under four rows deep, and a low building with a body stands on each of the two pieces beside her doorstep, so she walks through neither.

**What is left, once the player has walked it** (they judge the size by playing; the question is the review item mossy-dolphin):
- **The size becomes the game's own**: `Tuning.BLOCK_TILES_DEEP` 12 and `Tuning.MIN_BUILDING_ROWS` 4, or what the player takes instead. The scene recipes and the recorded walks, written for the game's sizes, are made again on them, and so are the suites that count on a block of 10.
- **A roof keeps at least 3 rows**, or 2 on a house of 4 rows, which keeps its one floor (the orchestrator's picks, in this entry's README). No setting does this yet.
- **The day's length and the noise are measured on it**, and a day is shown to be winnable and fair there: nothing of the balance was changed or measured for other sizes.

Minty-bunny (a courtyard has two entrances) needs the room such a block gives.

**Proposed, not asked for** (the assistant's, open to the player's overturn): that the block's size and a house's least depth change together in one pull request, since either alone gives thin houses or no room for them. The plainer alternative is the block alone.

**What is judged:** by the player, by playing: that her home and the houses round it look like houses somebody lives in.
