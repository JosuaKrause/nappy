# fluffy-elk — A building stands among the people on the street, walls and roof, at the south edge of its lot · 2026-12-14

The whole entry "Roofs are drawn over the people and the shadows behind them", built in pull request #2212. The player asked for the roofs (inbox #2205 in sandy-gecko; before that PLAYTEST-57, direct quote: "roofs also should be drawn over objects"), and then, shown the roofs alone, for the walls, direct quote: "regarding the roof fix. walls still have the same problem but it's not as an easy fix" (inbox #2215 in woolly-lemur).

**Built.** A building, walls and roof, stands among the people and the things on the street (`DrawLayer.Layer.ENTITIES`) and is sorted by the south edge of its lot. No walkable ground lies inside a lot, so everybody's feet are on one side of that edge: who is beside or behind the building goes behind its corner, the shadow included, and who is in front of the wall is over all of it. What stands on a roof belongs to its building. What is set in a wall with its feet on the edge, her street door and the man at the power station's door, is added after the buildings and so is over them. Her own marks, the baby's and the thought over her are on `WARNING`, over every building.

**The power station's fenced yard is the one exception.** It is open ground inside the lot; as part of the building it hid a stroller pushed over its edge. It is drawn under everybody, on `BUILDINGS`.

**What a wall takes, measured.** The most of each picture's width that a building hides: 14 of a lorry's 60px (on each side in an alley), 15 of 62 of a reversing lorry and of a fire truck, 12 of 56 of a market stall, 9 of 36 of a guard chasing her, 8 of 34 of a robber or a policeman chasing her, 7 and 8 of 40 of a charging dog and a cyclist, 14 of 60 of a firefight. At least three quarters of every danger stays in sight. A harmless flock of pigeons loses up to 55 of 142px. Her stroller goes behind a wall by its front half when she pushes it at one. A count over fifteen days of four cities found nobody's feet inside a lot. Median draw calls on a crowded avenue were 323 before and 320 after, and the frame took the same time within the noise.

**Choices open to overturn**, the builder's and the orchestrator's, not the player's:
- The small arrow over a walker or an event stays with its figure, so about 6 of its 30px go behind the corner when the figure is pressed against a side wall. At a tile's middle it is whole.
- Birds in the air are drawn at the spot on the ground they rise from, so a flock beside a building passes behind it.

**Tried or weighed, and not kept.**
- The roof alone sorted at the south edge, built first: beside a wall the roof cut the stroller's hood off while its wheels lay over a lit window.
- Roofs on a layer over everybody: by geometry it covers 6 to 14 rows of every head in front of the lowest building. Not built.
- The roof sorted at the top of its wall: by geometry it leaves a lorry or a barrier beside a wall lying on the roof. Not built.

**What it overturns.** "Buildings are a layer of their own beneath the entities" (gotchas-learned-in-M37) and the rejection of roofs over the entities in the record M100, small, real, and nobody's: a region wall fits the alley mouth, and a roof's edge. Both rested on her warnings being hidden with her ("the warning indicators render below ceilings", PLAYTEST-07), and those are over the buildings now. Kept: shadows on a layer of their own (plaid-chipmunk, gray-badger) and the chimneys in front of her (PLAYTEST-143).

The pictures, the counts and the commands are in `docs/evidence/fluffy-elk-roofs-over-2026-12-13/`.
