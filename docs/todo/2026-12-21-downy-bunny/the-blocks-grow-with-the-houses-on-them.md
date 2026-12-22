# The blocks grow with the houses on them

**What the player gets:** a city of blocks 10 tiles wide and 12 deep, whose houses are deep enough for a room and a hallway, her home among them.

**The player's words it rests on:** "the actual house wouldn't fit a room and a hallway" and "so the block sizes need to be bigger to fit some reasonable house size" (inbox #2506 in olive-hawk); "we would apply the 12 tiles uniformly for vertical block size across the city, right?" (inbox #2523 in golden-lemur).

**What it takes:** 10 by 12 becomes the game's own size, a block's depth a number apart from its width; the least depth of a house in the generator goes up with it to 4 rows, and a roof keeps at least 3, or 2 on a house of 4 rows, which keeps its one floor (the orchestrator's picks, in this entry's README), so that the added ground goes to the houses and not only to courtyards and alleys; every lot, park and scene recipe fits the new block; a day is still winnable on it. Sandy-penguin's plan holds the least depth of a house, and minty-bunny (a courtyard has two entrances) needs the room such a block gives.

**The front yards beside her door need bodies with it.** With at least 4 rows a house, the two pieces beside her doorstep become front yards, and nothing in the new streets' code stops her from walking through one. Sandy-penguin's plan asks for a body of the whole lot on each (section 3.3's list), and it comes in the same pull request.

**Where a block's depth is read as its width** (`generator/depth.patch` and the README of the folder named in this entry's README have it file by file): the patch covers the streets' layout, the route's cells, the crane's strip, the street trees and the areas. Not in it: the setting itself; how far two people pace on a street running up, the man who shouts and the mother who chats, 12 tiles and not 10; "a block away" for the cars held back on day 1; and the suites that read a block's size.

**Proposed, not asked for** (the assistant's, open to the player's overturn): that the block's size and a house's least depth change together in one pull request, since either alone gives thin houses or no room for them. The plainer alternative is the block alone.

**What is judged:** by the player, by playing: that her home and the houses round it look like houses somebody lives in.
