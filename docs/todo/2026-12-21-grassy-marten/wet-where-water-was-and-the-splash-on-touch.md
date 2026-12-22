# Wet wherever water was, and the splash on touch

**It is being built** on the branch `fix-calm-osprey-wet-wherever-water-was`, which stands on pull request #2558 (the water's shaders are ready sooner at the start).

**What the player gets:**
- Every spot of the wall that water or splash was drawn on is wet from then on and fades back to dry, the splash's own outline as high as it went. A spot covered again later dries later.
- The splash starts the moment a white line that lies along the wall touches it.
- The wet stone is subtle: its darkest is less dark than the 55 percent of the second clips. The assistant's pick is about half of that, 28 percent, open to the player's overturn.
- The wet stone dries much more slowly than a splash lasts: "drying of the wall should also take longer so it doesn't look like just a replay of the splash itself" (inbox #2569 in fluffy-koala). The assistant's pick is about 8 s until dry in place of the 2.5 s of the second clips, open to the player's overturn.

**The player's words it rests on:** "wherever there was any water/splash drawn it is wet and fades back to dry", "the moment a white line hits the wall I get the splash", and "splash is good -- let's limit how dark it can be though -- should be more subtle" (inbox #2560 in fluffy-koala).

**To look at:** that every wet spot follows the water at every moment, since the player saw it not always update.

**What stays:** the splash's look, its height by the height of the edge and its 1.6 seconds, and that its shapes come from the water's own pattern.

**What is judged:** by the player, at the wall either side of the bridge (`tools/run.sh --spawn edge:s`): the review item calm-osprey, which the pull request that builds this brings up to date.
