priority: next
after: 2026-12-13-fluffy-elk

# striped-raven — What stands on a roof casts a shadow on it, and over its edge · filed 2026-12-13

**The player's words** (inbox #2215 in woolly-lemur), said of the roofs that now cover people and shadows (fluffy-elk), direct quote: "also shadows *on* the roof need to be drawn and if they go over the side of the roof that part of the image needs to be moved vertically by the height of the building".

**Read as:** what stands on a roof casts a shadow on the roof, falling south and west like every shadow in the game. Where the shadow runs past the roof's edge it lands on the street below, and a point on the street is drawn lower on the screen than the roof above it by the height of the building's wall, so that part of the shadow is drawn that much lower.

**What exists today.** Nothing on a roof casts a shadow: the equipment (water tanks, vents, skylights, the access room, the ducts; `Building.RoofObject`) and the power station's chimneys (`Building.StationStack`) are drawn on the bare roof. A building casts a one-tile shadow to its south and west on the ground alone (`BuildingShadows`; `docs/CITY.md`, "Every building casts a one-tile shadow to its south and west"), so a tall building beside a lower one leaves that one's roof light.

**What the player has said about shadows before:** "For shadows use a consistent angle" and "Let's try the long ones first" (inbox #2205 in sandy-gecko), of the modelled people and cars (coral-hedgehog). The roofs' shadows fall the same way.

**What it follows.** fluffy-elk makes the roof a thing of its own in the drawing order; a shadow on it lies over the roof and under the equipment, and its fallen part lies with the shadows on the ground, under people and under the roofs that cover them.

**Item.** [shadows-on-the-roof-and-over-its-edge.md](shadows-on-the-roof-and-over-its-edge.md).

**Proposed, not asked for:** the band `next`, as the words came with the roofs' repair.
