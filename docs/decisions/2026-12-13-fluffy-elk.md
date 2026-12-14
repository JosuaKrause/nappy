# fluffy-elk — A building stands among the people on the street, walls and roof, at the south edge of its lot · 2026-12-14

The whole entry "Roofs are drawn over the people and the shadows behind them", built in pull request #2212. The player asked for the roofs (inbox #2205 in sandy-gecko; before that PLAYTEST-57, direct quote: "roofs also should be drawn over objects"), and then, shown the roofs alone, for the walls, direct quote: "regarding the roof fix. walls still have the same problem but it's not as an easy fix" (inbox #2215 in woolly-lemur).

**Built.** A building, walls and roof, stands among the people and the things on the street (`DrawLayer.Layer.ENTITIES`) and is sorted by the south edge of its lot. No walkable ground lies inside a lot, so everybody's feet are on one side of that edge: who is beside or behind the building goes behind its corner, the shadow included, and who is in front of the wall is over all of it. What stands on a roof belongs to its building. What is set in a wall with its feet on the edge, her street door and the man at the power station's door, is added after the buildings and so is over them. Her own marks, the baby's and the thought over her are on `WARNING`, over every building.

**The power station's fenced yard is the one exception.** It is open ground inside the lot; as part of the building it hid a stroller pushed over its edge. It is drawn under everybody, on `BUILDINGS`.

**What a wall takes, measured.** The most of each picture's width that a building hides: 14 of a lorry's 60px, 15 of 62 of a reversing lorry and of a fire truck, 12 of 56 of a market stall, 9 of 36 of a guard chasing her, 8 of 34 of a robber or a policeman chasing her, 7 and 8 of 40 of a charging dog and a cyclist, 14 of 60 of a firefight. At least three quarters of every danger stays in sight. A harmless flock of pigeons loses up to 55 of 142px, and a pile of garbage sacks leaning on a side wall 13 of 42, a single sack 6 of 28. A scene that closes a street (a crash, a burst main, a fallen tree, a fenced dig) loses 4 of 200px, and no barrier, checkpoint or roadblock met loses anything. Her stroller goes behind a wall by its front half when she pushes it at one. A count over sixteen days of four cities found nobody's feet inside a lot; `census.txt` names the kinds it never met. Median draw calls on a crowded avenue were 323 before and 320 after, and the frame took the same time within the noise.

**Choices open to overturn**, the builder's and the orchestrator's, not the player's:
- The small arrow over a walker or an event stays with its figure, so about 6 of its 30px go behind the corner when the figure is pressed against a side wall. At a tile's middle it is whole. **This departs from the item**, which wanted the marks over anybody else's head kept over the roofs as hers are; that line was the filer's proposal, not the player's words, and the review item asks about it.
- Birds in the air are drawn at the spot on the ground they rise from, so a flock beside a building passes behind it and not over its roof. The review item asks about it.

**Tried or weighed, and not kept.**
- The roof alone sorted at the south edge, built first: beside a wall the roof cut the stroller's hood off while its wheels lay over a lit window.
- Roofs on a layer over everybody: by geometry it covers 6 to 14 rows of every head in front of the lowest building. Not built.
- The roof sorted at the top of its wall: by geometry it leaves a lorry or a barrier beside a wall lying on the roof. Not built.

**What it overturns**, three records:
- gotchas-learned-in-M37, which settled that buildings and entities "can never legitimately be on opposite sides of each other", "so they do not sort against each other". That holds for feet, and no feet are in a lot; it leaves out the picture or the shadow that reaches over the lot from beside it, which is what the player saw lying on the roofs. They sort against each other now.
- The record M100, small, real, and nobody's: a region wall fits the alley mouth, and a roof's edge, which rejected "sorting roofs above the entities layer", since sorting a building against entities "puts cues and the player under a roof". Her cues are on `WARNING` now, over every building, and that she goes behind a roof is what the player asked for.
- M215, the power station's chimneys stand in front of her, which rejected moving the whole station among the entities: "it brings back a building drawn over the sidewalk beside it, the thing the separate layer exists to prevent". What differs now is that the player asked for exactly that, a wall and a roof over what stands beside them, and that the one part where it was wrong, the fenced yard, stays under everybody. The chimneys no longer sort at their own feet on the roof but with their station, at its lot's south edge. Nobody can stand between the two, so they are in front of her as before (PLAYTEST-143).

Kept: shadows on a layer of their own (plaid-chipmunk, gray-badger).

The pictures, the counts and the commands are in `docs/evidence/fluffy-elk-roofs-over-2026-12-13/`.
