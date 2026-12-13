# The wrong-way thought in play, with its new words

**Claim.** On day 1, off the route, the wrong-way thought (the park tree and the blue U-turn arrow) stands over her
and the HUD says "This doesn't look right. I'll try a different way." with no direction word. The arrow in the
still points down, and the line is the same whichever way it points (a suite holds that).

**Limits.** One frame of one invincible walk, seed 4242, windowed 1280x720: it shows that the line is up with the
cloud, not how long either stands. The line said once the arrow has come off ("I should find a park.") is not in
this folder: no frame of this burst has the arrow off, and a suite holds that line. The lettering is the engine's.

**Source.** Commit 17cbe2796f80a65c1055a441108f6076076a5040 (the head of pull request 2154 with its words and doc fixes, a clean tree; the evidence
commit after it changes only this folder and the review item), also reachable as `refs/pull/2154/head`.

**Command.** `tools/shot.sh out.png 17 --seed 4242 --invincible --player-view --walk 3@270@8@0@ --press snapshot_burst 4`,
one run; the still is frame 4 of the 32-frame burst the run wrote, kept whole. The other frames, and the shot
`out.png`, stay in scratch space.

| File | What it shows |
| --- | --- |
| 01-wrong-way-arrow-up.png | the wrong-way cloud with its arrow up, her words on the HUD |
