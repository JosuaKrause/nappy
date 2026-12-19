# A second archway onto another street

**Waits on:** nothing of the step B2's; this is the next step (B3) of the entry sandy-penguin. The step G there waits on this one and turns the number of archways from one to two.

**What the player gets:** a courtyard she can enter from one street and leave onto another, so that it is a way through the block and a place to calm the baby on the way.

**It covers:** the number of archways as one number of the generator, one until G, with every seed's city unchanged at one (`tests/probes/no_one_tile_buildings.gd`) and two tested on the fixture of the plan; the second archway, one tile wide like the first, with no piece of building beside it less deep than the generator's rule allows; and every reader of a courtyard's one archway:
- `BlockLayout`, which holds one `_passage` rectangle, and the scene recipes, which write it out (`recipe_city_context.gd`);
- the closures, which never close a courtyard's own access street: with two, whether one of them may be closed (docs/CITY.md);
- the routes she is offered, the guarantee that two calm areas can be reached, the last day's escape;
- the chalk mark that may stand in an archway, and its robber at the court's inner end (`ResistanceDirector._alley_ends()`, `_courtyard_inner_end()`; the record M213);
- docs/CITY.md where it says one door.
How often a court is walked through is measured over the generator's seeds at one archway and at two.

**The player's words it rests on:** "inner court yards should have two entrances" (PLAYTEST-24 1).

**What is judged:** by the player in the game, once the bigger blocks are in: whether a courtyard reads as a way through and is still a quiet place, and whether the robber at a mark there still has to be lured out.
