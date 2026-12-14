priority: next

# velvet-magpie — What a thing blocks is taken from its model · filed 2026-12-14

**The player's words** (the playtest file is `docs/playtests/2026-12-14-freckled-pelican.md`). On what a modelled thing blocks on the ground, direct quote: "bounding boxes we can also derive from the models by cutting the model just above the players height (to not block on things that would be above her) and then projecting on the floor. this gives a detailed bounding box but we can approximate that through simpler shapes to keep computation efficient" (inbox #2254 in freckled-pelican). The sentences before it in the same note are about what is drawn in front (the entry plaid-puffin).

**Read as:** the shape a thing blocks on the ground is taken from its model: the model cut just above her height, what is left projected on the floor, and that outline replaced by a few simple shapes so that it stays cheap. The player says "we can also derive": it is their proposal, and what is built first is the comparison that shows what it would change. (The assistant's reading, not the player's words.)

**Context.** Today a thing's ground shape is written by hand in its row: `GroundShape` (`src/ground_shape.gd`) is a point, a band (a spine with a rounding, which a car or a fence is) or a rectangle (a building's lot), and the body of a row (`BodySpec`, `docs/EVENTS.md`, "Solid things are solid") is that shape, both for its shadow and for the ground it closes. A shape that changes opens or closes a path, so the guarantees of the **balance** and **city** skills (every day winnable, the routes redundant) hold for any change; that is why nothing changes before the comparison is shown.

**Compared already** (the record brisk-toad-calm-puffin, the pictures in `docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14/`, `blocks.png`): the two modelled delivery vans, the police car and the crowd's car. Each is lower than the mother's model, so the cut takes nothing off them, and a plain box as long and as wide stands for each outline to within 13%. **The outline in place of the delivery van's circle would open the sidewalk the van shuts on day 1:** on a street from west to east today's circle leaves her 26 pixels where she needs 28, so she has to cross; the outline would leave her 34, and she would walk past. So taking the outline there is a change to what the van does, and the player chooses a shape knowing it.

**Items.**
1. [the-outline-beside-todays-shape.md](the-outline-beside-todays-shape.md).

**Proposed, not asked for:** the band `next`; that this entry is filed apart from the entry plaid-puffin, since either can be done without the other; and that no shape in the game changes before the comparison is shown and the player has said which shapes they want.
