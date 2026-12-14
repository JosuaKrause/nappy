priority: next

# fluffy-elk — Roofs are drawn over the people and the shadows behind them · filed 2026-12-13

**The player's words** (inbox #2205 in sandy-gecko), choosing the long shadow for the modelled people and cars, direct quote: "We need to make sure that people and shadows are tender below roof textures. Before people would render on to which looks of now with shadows it would make no sense and look bad".

**And once before** (PLAYTEST-57), of a barrier across an alley that lay over the roofs beside it, direct quote: "roofs also should be drawn over objects. the barrier looks on top of the roof in those pictures".

**Read as:** "tender" is rendered. Wherever a person, a car, a barrier or any other thing on the street, or a shadow, meets a roof on the screen, the roof covers it.

**"Before people would render on to which looks of now with shadows it would make no sense and look bad"** can be read two ways, and both ask for the same order: that people over the roofs looked ok until now and will not once they cast shadows, or that it looks off already and worse with shadows. On the first, the roofs are a condition of the long shadow (coral-hedgehog) and change little by themselves.

**And of the walls**, after seeing the roofs over people and shadows (inbox #2215 in woolly-lemur), direct quote: "regarding the roof fix. walls still have the same problem but it's not as an easy fix". Read as: a wall hides what stands behind its corner, and its shadow, as the roof does. The filer adds: whoever stands in a doorway or a notch of the building is still seen. Built in the same pull request as the roofs.

**What it replaces.** Today every building is drawn under everything that stands on the ground (`DrawLayer.Layer.BUILDINGS`; `docs/CITY.md`, "Rendering"; the record gotchas-learned-in-M37). That was decided when a building sorted by its feet like any figure and so covered what stood beside it: a lorry in the street beside a block, her as she hugged a front, and the warning over her head. The player's words then were "the warning indicators render below ceilings" (PLAYTEST-07). When PLAYTEST-57 asked for roofs over objects, the barrier was made narrower and the order was kept, since roofs over everything "puts cues and the player under a roof" (the record M100, small, real, and nobody's: a region wall fits the alley mouth, and a roof's edge). The player's word opens the order again; the warning stays where the first repair put it, over the roofs.

**Who overlaps a roof today** is to be measured and not taken from here: `src/city/city.gd`'s opening comment says a lorry beside a building always does and a person never, a person being 18px wide and the lot's edge 16px from the middle of the next tile. A long shadow reaches further than either.

**What else the player has said that it meets:**
- She may go "in a little bit for northern edges of roofs" (PLAYTEST-57): her feet stand 6px inside the lot's north edge, which the roof will cover.
- The power station's chimneys are in front of her ("the chimneys of the power plant render behind the player. they should be in front", PLAYTEST-143), and roof equipment hides who stands north of it. The roof itself now does as they do.

**Item.** [roofs-over-people-and-shadows.md](roofs-over-people-and-shadows.md).

**Proposed, not asked for:** the band, since the long shadows need it first (coral-hedgehog, the modelled people and cars cast the long shadow); and that it lands by itself, ahead of them, with today's shadows; and that whoever stands in front of a building, at its wall, is drawn over it as today, its roof included where the figure is taller than the wall.
