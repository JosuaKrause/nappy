# The outline cut from the model, drawn beside today's shape, and a few simple shapes in its place

**What the player gets:** for each thing modelled in Blender that is not compared yet (the pedestrian, the mother with her stroller, the fire truck, and the vehicles and things as they come), a picture of what it blocks, measured from the model: the model cut just above the mother's height, so that what is above her does not block her, and what is left projected on the ground, as an outline. That outline is drawn beside the shape the game has today for the same thing (the point, band or rectangle of its `GroundShape`), on the thing's own picture, so the two can be compared. Then a few simple shapes are proposed in the outline's place, of the kinds the game knows (a point, a band, a rectangle), and drawn the same way; where the outline asks for something the game has no shape for (an L, a thing with a gap under it that she can walk through), that is said, with what a new shape would cost.

**How:** `footprint.py` in `docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14/` takes the script of any model with a `build()`, cuts the model just above the mother's height and writes its outline; `compose.py` beside it draws the outline with today's shape and a box, and measures how far each is off. The delivery vans, the police car and the crowd's car are done with it; the entry's README says what they showed.

**What is judged:** where the outline and today's shape differ, and by how much, thing by thing; and whether the simple shapes keep what the outline shows. The player says which shapes they want.

**No shape in the game changes before the comparison is shown.** A changed shape opens or closes a path (a gap between two things, a lane along a wall), so every shape that would change is checked against the guarantees of the **city** and **balance** skills before it is accepted, never repaired afterwards, and each is a change of its own after the player's yes.

**Proposed, not asked for.** That the cut is made at her height as the mother is modelled (the player said "just above the players height"); that the comparison is a picture and not a change.
