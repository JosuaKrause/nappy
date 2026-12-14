priority: next

# fluffy-elk — Roofs are drawn over the people and the shadows behind them · filed 2026-12-13

**The player's words** (inbox #2205 in sandy-gecko), choosing the long shadow for the modelled people and cars, direct quote: "We need to make sure that people and shadows are tender below roof textures. Before people would render on to which looks of now with shadows it would make no sense and look bad".

**Read as:** "tender" is rendered and "looks of now" is looked ok. Wherever somebody who walks beside or behind a building overlaps its roof on the screen, the roof covers them and their shadow. The same for what else stands on the street and casts a shadow, a car first.

**What it replaces.** Today every building is drawn under everything that stands on the ground (`DrawLayer.Layer.BUILDINGS`; `docs/CITY.md`, "Rendering"; the record gotchas-learned-in-M37). That was decided when a building sorted by its feet like any figure and so covered what stood beside it: a lorry in the street beside a block, her as she hugged a front, and the warning over her head. The player's words then were "the warning indicators render below ceilings" (PLAYTEST-07 4). The player's word now opens the order again; the warning stays where that repair put it, over the roofs.

**What else the player has said that it meets:**
- She may go "in a little bit for northern edges of roofs" (PLAYTEST-57): her feet stand 6px inside the lot's north edge, which the roof will cover.
- The power station's chimneys are in front of her ("the chimneys of the power plant render behind the player. they should be in front", PLAYTEST-143), and roof equipment hides who stands north of it. The roof itself now does as they do.

**Item.** [roofs-over-people-and-shadows.md](roofs-over-people-and-shadows.md).

**Proposed, not asked for:** the band, since the long shadows need it first (coral-hedgehog, the modelled people and cars cast the long shadow); and that it lands by itself, ahead of them, with today's shadows.
