# The people who chase her run

**What the player gets:** a person who comes after her runs like one, in all eight directions, in today's uniforms, clothes and style, his legs keeping time with the ground he covers.

**Who is left.** The guard and the robber. With the policeman, who is in the game (the record quiet-puffin-plaid-ferret), they stand behind everybody who pursues her on foot; `docs/evidence/quiet-puffin-blender-policeman-2026-12-14/README.md` lists each pursuer with the pictures he has today. The thief the police are after, who runs past her and does not chase her, takes the same run; he has pictures of his own, with the red handbag he stole clamped under one arm. The dogs and the vehicles are not people and stay.

**Which run.** The sprint, which the player picked for the policeman (the playtest velvet-ferret, inbox #2239 in velvet-ferret), and all three take it. The guard and the robber are modelled with it (the records quiet-puffin-leafy-lynx and quiet-puffin-brisk-puffin). A guard who leaves his roadblock once a chase is over leaves at the jog and not at the walk; that is a reading of "Chase should not be walking the other one looks good" (inbox #2239 in velvet-ferret).

**What is left:** the guard in the game, with the player's yes (the playtest velvet-ferret), and after him the robber, corrected as the player asked (the record quiet-puffin-sandy-dolphin), who has the player's yes (the playtest busy-magpie, "robber looks good now", read as a yes to putting him into the game). The robber's run with the bag needs all eight directions, since the bag is under his left arm in each. Whether each is threat enough running with no arm out is judged in a run of the game, since the arm is stretched out only as he lunges where today's stays out through the whole chase; the review item quiet-puffin asks it of the policeman first.

**How he goes in.** As the policeman did: `ModelledFigure` (`src/world/modelled_figure.gd`) takes his name, where the ground is on his pictures and his shadows, and the ground a cycle of each gait covers; `EventPictures.modelled()` names the looks that are him; `PursuerLook` picks the pose. The pictures and the long shadows come from a script like `docs/evidence/quiet-puffin-policeman-in-game-2026-12-14/render.py`.

**What must not change.** How fast he is, when his chase starts and ends, the standing notice before it, and the lunge and the alert pose that tell her what he is about to do (**cues**, **events**). Those poses are the same man, so they are redrawn with his run.

**Before it lands:** what the added pictures cost in graphics memory, and a run of the game.

*Proposed, not asked for:* one figure a pull request, the guard next. This entry and teal-osprey's item on the walk (soldiers and police walk the library's walk) need the same guard: his model has the walk too.
