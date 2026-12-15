# The people who chase her run

**What the player gets:** a person who comes after her runs like one, in all eight directions, in today's uniforms, clothes and style, his legs keeping time with the ground he covers.

**Who is left.** The guard. The policeman and the robber, the thief with the red handbag included, are in the game (the records quiet-puffin-plaid-ferret and quiet-puffin-azure-ibis), and with him they stand behind everybody who pursues her on foot; `docs/evidence/quiet-puffin-blender-policeman-2026-12-14/README.md` lists each pursuer. The dogs and the vehicles are not people and stay.

**Which run.** The sprint, which the player picked for the policeman (the playtest velvet-ferret, inbox #2239 in velvet-ferret), and all three take it. The guard is modelled with it (the record quiet-puffin-leafy-lynx) and has the player's yes (the playtest velvet-ferret). A guard who leaves his roadblock once a chase is over leaves at the jog and not at the walk; that is a reading of "Chase should not be walking the other one looks good" (inbox #2239 in velvet-ferret). Whether he is threat enough running with no arm out is judged in a run of the game, since the arm is stretched out only as he lunges where today's stays out through the whole chase; the review items quiet-puffin ask it of the policeman and of the robber.

**What is there for him.** `ModelledFigure` (`src/world/modelled_figure.gd`) takes a man's name, his poses, which of them are drawn in the east and mirrored for the west, where the ground is on his pictures and his shadows, and the ground a cycle of each gait covers, and answers the picture, the long shadow and the boxes he is placed by, with nothing in it about who he is; `EventPictures.modelled()` names the looks that are him; `PursuerLook` picks the pose of whoever comes after her, and draws both men by one path.

**What has to be added:**

- *His own set of data,* with the west mirrored: he was modelled in five views, and drawn in eight he is 81 more pictures and 511 KiB of the events' page (his evidence, `docs/evidence/quiet-puffin-blender-guard-2026-12-14/README.md`). A shadow is never mirrored: a mirrored one falls toward the light.
- *The jog,* which he leaves his roadblock at and which is no pose of the class; `PursuerLook` walks everybody off.
- *The places he is drawn where `PursuerLook` is not:* standing and warning at a roadblock (`RoadblockLook`, where each posted guard is a node at his own feet), where he sets off and his partner follows, and at a checkpoint (`CheckpointLook`).

The pictures and the long shadows come from a script like `docs/evidence/quiet-puffin-robber-in-game-2026-12-15/render.py`.

**What must not change.** How fast he is, when his chase starts and ends, the standing notice before it, and the lunge and the alert pose that tell her what he is about to do (**cues**, **events**). Those poses are the same man, so they are redrawn with his run.

**Before it lands:** what the added pictures cost in graphics memory, and a run of the game.

*Proposed, not asked for:* that he is a pull request of his own. This entry and teal-osprey's item on the walk (soldiers and police walk the library's walk) need the same guard: his model has the walk too.
