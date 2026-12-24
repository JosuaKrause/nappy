# Both parents carrying the baby

**What the player gets:** in the escape the run's own parent carries the baby, drawn from the same model that pushes the stroller on every other day, so that they are seen as the same person (PLAYTEST-62). Until then the escape shows today's drawn parents: the mother there has the bob of the old drawings and no ponytail.

**What there is to build on.** The models, the walk and the run of both parents, and how a render becomes a picture of the game, are in `docs/evidence/golden-magpie-parents-in-game-2026-12-14/` and the folders it names. Carrying needs a pose of its own: both arms round the bundle where they hold the bar now, the baby's head at the shoulder, and the same standing, walking and running legs. Both are being modelled (branch `art-golden-magpie-both-parents-carrying-the-baby`). They go into the game as soon as they are built, reviewed and green, and are shown to the player beside today's on the page of pictures (#2231) too, with nothing waiting for the answer: "So for now put everything in without waiting for my feedback but keep adding everything to the review PR, too" (inbox #2785 in velvet-sparrow). It replaces, for now, showing them beside today's before they go in.

**What the game has to take.** Today a parent who carries has three pictures a view, played open, together, open on the other leg, together (`Stroller`'s carrying arrays), five views and three of them mirrored. A modelled parent has eight views, none mirrored, and walks by the ground covered (`PushingFigure` picks them for the pushing pictures). The pictures go onto the atlas page of that parent (`docs/VISUALS.md`), so they cost the page of the one parent a run loads.

**What reads these pictures:** the baby's mark over the parent's head, the alert over it, the thought bubble, the shadow under them, and the stopping pose. The collision shape is not the picture.

**What it is judged on:** the escape's stairs and rooftop, recorded before and after.
