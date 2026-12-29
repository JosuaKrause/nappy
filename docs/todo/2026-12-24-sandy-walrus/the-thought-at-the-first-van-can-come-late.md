# Her thought at the first van can come late

**A finding**, from the review of the work that stood the moving van there; the player has said nothing of it.

**What a fix may not do** (the orchestrating session's condition, open to the player's overturn): the cars come in where they do and the first crossing stays as it is, with no car about.

On seed 33, day 1, with her walking on along her own sidewalk, "The sidewalk is blocked. I should cross the street." goes up only 61 px from the middle of the moving van, which reaches 110 px from its middle: she is at its ramp about half a second before anything is said. It is the one city of 61 where the thought comes late (seeds 1 to 60 and 4242); on the others it goes up 218 to 312 px ahead. The probe's walker goes on through the van, so how long a player who stops at the ramp waits is not measured. `WALK_SEEDS=33 WALK_MODES=HOLD WALK_ROWTRACK=moving_van tools/test.sh probes/walk_thoughts_by_seed.gd` replays it.

**The likely cause, not traced:** the man who shouts is at that corner on this seed, and the thought is withheld while the far sidewalk is loud (`FarSidewalk.is_a_way_across()`). A shut sidewalk whose body makes no noise has no other thought to fall back on.
