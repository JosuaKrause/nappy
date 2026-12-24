# The parents' and the stroller's long shadow

**What the player gets:** the parent they walk and the stroller cast a long shadow of their own shape, falling to the south-west as everybody's in the crowd does and stepping with the walk, in place of the two ovals.

**The player was told of it.** In the message shown with their note on heights (inbox #2254 in freckled-pelican) the session wrote: "**Everyone else** still has the old ovals until their new model goes in. The policeman and the police car are getting long shadows right now. The mother, the father, the guard and the robber get theirs when they go in." Both parents are in the game with their models and without these shadows, so this is what is left of that sentence for them. (The assistant's words, not the player's.)

**What there is to build on.** A shadow is rendered from the model itself, pressed flat along the light (`shadows.py` in `docs/evidence/coral-hedgehog-long-shadows-2026-12-14/`; `render.py` in `docs/evidence/quiet-puffin-policeman-in-game-2026-12-14/` does it for the policeman in every pose). `GroundShadow` takes several pictures in one cast: what `cast_picture_more()` adds between `begin_cast()` and `end_cast()` is one shadow, so the parent's and the stroller's can be one node's, put down where `PushingFigure.stroller_place()` has the two.

**What has to be rendered:** a shadow for each way and each picture of the parent, standing, walking and running, for the mother and for the father, and one a way for the stroller, whose wheels may stand still in it. They go onto the page of shadows, which every run loads whole, unless each parent's go onto that parent's own page; what it weighs is measured before it is chosen.

**What to decide while building.** Going south and north the parent's shadow lies partly under the stroller's, and two shadows over each other are darker than one (the review item coral-hedgehog asks the player whether that is fine); one picture of the two together has no darker patch and needs a shadow for every step. A parent who carries the baby has no model yet and keeps the oval until then (the item on carrying).

**What it is judged on:** a walk in every direction beside the crowd's people, a turn and a stop, recorded before and after.

## What the player said of it

- 2026-12-14, of the long shadow everybody else has, and told that the parents get theirs too: nothing against it (inbox #2254 in freckled-pelican). Open for the parents.

**Rules of theirs that hold for it:**

- Of every model: "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten); "but yeah don't skimp on models we don't need to worry about complexity of the model since it's rendered anyway" (inbox #2277 in sandy-heron). It goes in once it is built, reviewed and green, with no yes waited for (inbox #2785 in velvet-sparrow), and is shown beside new models alone: "why do you keep adding small things?" (inbox #2752 in calm-gecko).
