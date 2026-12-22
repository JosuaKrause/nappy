priority: now
after: 2026-12-21-fluffy-otter

# tawny-rabbit — A roof runs up the wall behind it only as far as its own house is high · filed 2026-12-22

**The player's words** (the playtest file is `docs/playtests/2026-12-22-frosty-elk.md`, inbox #2570 in frosty-elk), of the picture "Four blocks, 10 by 12" (pull request #2231), where a shop of one floor with a green front stands right before a house of two. Direct quote: "in the bottom left the green store roof should connect to the building behind" and "otherwise it looks like there is an alley between the buildings". Told that in the game the front house's roof runs on up to the roof of the one behind, whatever their heights, direct quote: "well that wouldn't be correct here. here it would need one floor to get to the same level as the other roof".

**Read as** (the assistant's reading, not the player's words):
- Where a house stands right against the one behind it, its roof runs up that house's wall as far as its own house is high, a floor for each floor. Before a house of the same height the two roofs meet. Before a higher one the roof ends where the wall goes on, and the upper floors behind show with their windows.
- There is no raised edge where a roof meets a wall, since that is what looks like an alley. A roof has its raised edge only where open ground lies behind it.
- Before a lower house the roof covers all of its front, as today.

**What it replaces:** a part of the record M203 (a front nobody can stand at is covered by the roof in front of it): "`City._assign_roof_extensions()` gives the building in front `Building.roof_extension_rows` for that column, exactly the covered building's `wall_tiles()`, so its roof reaches the covered building's roof line in its own colour, with a `ROOF_EDGE_N` cap on top". It rests on the player's "it would be easier to just extend the roof from the bottom building above to the roof of the top building" (PLAYTEST-138), which this narrows to a house in front that is as high as the one behind or higher. The rest of the record stays.

**Items.**
1. [the-roof-ends-at-its-own-height.md](the-roof-ends-at-its-own-height.md)

**The order:** after fluffy-otter (a roof reaches a little over the sidewalk behind it), which draws the same north edge of a roof.

**The band `now` is the filer's proposal**; the player named no band.
