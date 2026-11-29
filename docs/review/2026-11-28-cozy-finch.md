# cozy-finch — See each bubble's picture beside the thing in the street · 2026-11-29

**What to do.** Play the eight thought bubbles once each and look at the bubble over her head against
the thing it is about, standing in the street beside her. Each bubble is one command on seed 4242
(`tools/shot.sh` takes a screenshot out of the same run; `tools/run.sh` plays it with the same dev
flags and no walk script, `--invincible` to wait as long as you like). The walks are the ones the
evidence under `docs/evidence/cozy-finch-game-pictures-2026-11-29/` was taken with (its README names
each frame):

- The way to the park (the tree goes up as play starts): `tools/shot.sh out.png 8 --seed 4242 --invincible --walk 4@90@ --press snapshot_burst 1 --quit-when-still 2`
- Back to the route (east then north, off the route): `tools/shot.sh out.png 13 --seed 4242 --invincible --walk 3@90@6@0@ --press snapshot_burst 4 --quit-when-still 2`
- The crosswalk (south into the carriageway, away from the stripes): `tools/shot.sh out.png 9 --seed 4242 --invincible --walk 1@180@4@270@ --press snapshot_burst 0.5 --quit-when-still 2`
- Turning back on day 1, stopped against the scaffolding: `tools/shot.sh out.png 18 --seed 4242 --invincible --walk 1.5@160@12@90@ --press snapshot_burst 8 --quit-when-still 2`
- Turning back on day 2, at the market stall that shuts the street: `tools/shot.sh out.png 10 --seed 4242 --day 2 --invincible --walk 14@270@ --press snapshot_burst 3 --quit-when-still 2`
- Crossing the street (day 3, west past the delivery van): `tools/shot.sh out.png 16 --seed 4242 --day 3 --invincible --force construction 1 --walk 12@270@ --press snapshot_burst 3 --quit-when-still 2`
- Walking wide of a noise (day 3, west; the pigeons first): `tools/shot.sh out.png 16 --seed 4242 --day 3 --invincible --force construction 1 --walk 12@270@ --press snapshot_burst 0.3 --quit-when-still 2`
- The chalk mark: `tools/shot.sh out.png 13 --seed 4242 --day 6 --invincible --walk 0.4@180@8p --press snapshot_burst 0.2 --quit-when-still 2`
- The checkpoint hut you may walk through: `tools/shot.sh out.png 14 --seed 4242 --day 9 --invincible --walk 10@90@ --press snapshot_burst 3 --quit-when-still 2`

**Where to look.** The picture in the bubble against the thing in the street: the painted tree, the
crosswalk's own stripes, the scaffolding, skip or stall she is against, the pigeons or the car or
walker the amber caret is over (a crowd body is in the colour the street draws it in), the chalk mark
alone in ink beside its "?" (the item speckled-egret has the signs), the hut. No arrow stands beside
any of them but the signs of that item. The pictures are the ones the
street draws, scaled into the cloud, so a thing drawn large in the street (the fallen tree, the burst
main, the crash) shows its middle only.

**The question a run answers.** Does each picture read as that thing with no arrow? And **on day 1 only**:
does the turn-back bubble come only when she is against the barrier, never on the way along the route?
Day 1 has the tutorial route, so the bubble waits for her to be pressed against the barrier for a
moment. Later days keep the four-tile look-ahead (`TurnBackWatcher.ON_EVERY_DAY` is false until the
board question turn-back-later-days is answered), so on day 2 the bubble comes four tiles before the
barrier and shows the body that closes the street; day 2 is checked for the picture only.

**Proposed, not asked for, each open to the player's overturn:** that leaving the route shows the park
tree (it names where she is headed and cannot say "back"); that the crosswalk is the picture for both
using the crosswalk and crossing the street; that turning back shows the barrier she is against,
whatever it is, where the alternative is one picture for every dead end, the closure's barrier with
its sign; that the frame is 66 pixels wide and 46 high, where a frame half as large again would show every
picture clearer and cover more of the street ahead of her; and that a picture too wide to fit is cut
to its middle rather than shrunk to a smudge. The player's later note on the crosswalk and arrows
supersedes the crosswalk picture, in a later pull request; the chalk mark's picture is the item speckled-egret's.
