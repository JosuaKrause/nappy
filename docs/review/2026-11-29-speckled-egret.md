# speckled-egret — See each bubble's sign beside its picture in play · 2026-11-29

**What to do.** Play the bubbles that carry a sign and the ones that carry none, and look at the
bubble over her head against the thing it is about. Each is one command on seed 4242 (`tools/shot.sh`
takes a screenshot burst out of the same run; `tools/run.sh` plays it with the same dev flags and no
walk script, `--invincible` to wait as long as you like). The walks are the ones the evidence under
`docs/evidence/speckled-egret-signs-2026-11-29/` was taken with (its README names each frame):

- The chalk mark with its "?" (day 6, the mark in the alley south of her): `tools/shot.sh out.png 13 --seed 4242 --day 6 --invincible --walk 0.4@180@8p --press snapshot_burst 0.2 --quit-when-still 2`
- Walking wide of a noise, the sound lines beside the thing under the amber caret (day 3, west; the pigeons first): `tools/shot.sh out.png 14 --seed 4242 --day 3 --invincible --force construction 1 --walk 12@270@ --press snapshot_burst 0.3 --quit-when-still 2`
- The turn-back bubble against a road closure, pressed from the junction box after a walk out of a side street the day has sealed, the U-turn arrow back along the street she walked before the side street (seed 16, day 1, west along the doorstep street, north into the side street to the skip, back out and south into the roadworks' fence): `tools/shot.sh out.png 16 --seed 16 --invincible --walk 1.2@160@8.25@270@3.0@0@3.6@180@ --press snapshot_burst 13.4 --quit-when-still 2`
- The turn-back bubble against seed 4242's day-1 roadworks, pressed from the junction box with no street walked that the day has not shut, the barrier's picture and no arrow: `tools/shot.sh out.png 22 --seed 4242 --invincible --walk 1.2@160@14@90@5@270@ --press snapshot_burst 14.4 --quit-when-still 2`
- The turn-back bubble pressed into a seal, the U-turn arrow back along the street where one is true, and gone once she turns and walks back (day 1, seed 4242; each walk found by a headless sweep): up the street at the first crossing east of the doorstep, into the burst water main that shuts it, the arrow pointing down, then south: `tools/shot.sh out.png 10 --seed 4242 --invincible --walk 3@90@2.3@0@3@180@ --press snapshot_burst 4.6 --quit-when-still 2`; and west along the doorstep street's south sidewalk into the skip that seals it, the barrier's picture and no arrow (a stop within 28 px of the skip's middle), then east: `tools/shot.sh out.png 16 --seed 4242 --invincible --walk 9.3@270@1.2@270@3@90@ --press snapshot_burst 10.0 --quit-when-still 2`. and, pressed from the junction box into the roadworks' fence (the arrow pointing back down the street she came by), then east across the box, toward the park and at a right angle to the arrow: `tools/shot.sh out.png 13 --seed 4242 --invincible --walk 2.4@270@3.9@0@2.2@270@3@90@ --press snapshot_burst 7.9 --quit-when-still 2`. The bubble stands while she is held at the barrier, turned round or not, and is down once she is no longer pressed and has walked a quarter tile in any direction (the evidence is under `docs/evidence/speckled-ibis-turn-back-walks-2026-11-30/`)
- The wrong-way bubble (day 1, the park tree beside the U-turn arrow): east from the doorstep, away from the park: `tools/shot.sh out.png 5 --seed 4242 --invincible --walk 4.87@90@ --press snapshot_burst 1.6 --quit-when-still 2`; into the road across the doorstep street, where the crosswalk's bubble gives way to it: `tools/shot.sh out.png 9 --seed 4242 --invincible --walk 2.61@270@2.78@0@ --press snapshot_burst 2.8 --quit-when-still 2`
- Using the crosswalk, stepped into a road that runs across the screen (day 1, south from the doorstep into the carriageway away from the stripes): `tools/shot.sh out.png 9 --seed 4242 --invincible --walk 1@180@4@270@ --press snapshot_burst 0.5 --quit-when-still 2`
- Using the crosswalk, stepped into a road that runs up the screen (day 1, east to the first side street, north up its sidewalk and east into the road; the bubble goes up on the last step, once she is standing still in the road): `tools/shot.sh out.png 22 --seed 4242 --invincible --walk 1.5@160@6.15@90@1.6@0@1.2@90@ --press snapshot_burst 11 --quit-when-still 3`
- Crossing the street, along a sidewalk with a body closing it ahead and the far sidewalk open (the bubble needs a solid body that closes her sidewalk within four tiles ahead and a crosswalk within ten; each walk here was found by a headless sweep, `--invincible --frame-trace --after 14 --walk ...`, and the arrow points at the far sidewalk on each; a bare headless `--walk` waits behind the title):
  - the doorstep street's north sidewalk, cafe tables ahead, the arrow down on the stacked picture: `tools/shot.sh out.png 12 --seed 4242 --day 1 --invincible --walk 11@270@ --press snapshot_burst 9 --quit-when-still 2`
  - the first side street's west sidewalk, a construction ahead, the arrow right on the upright picture (a main road, so the stripes are zebra: see the queue entry about a signalled crossing): `tools/shot.sh out.png 12 --seed 99 --day 2 --invincible --walk 1.7@90@9@0@ --press snapshot_burst 6 --quit-when-still 2`
  - the doorstep street's south sidewalk, a market stall ahead, the arrow up: `tools/shot.sh out.png 12 --seed 4242 --day 4 --invincible --walk 1.7@90@1.6@180@9@270@ --press snapshot_burst 8 --quit-when-still 2`
  - the first side street's east sidewalk, a construction ahead, the arrow left: `tools/shot.sh out.png 12 --seed 123 --day 5 --invincible --walk 3.0@90@9@0@ --press snapshot_burst 8 --quit-when-still 2`

  The first two were captured; the last two are the walks a headless sweep found, and their burst's start is a guess to be moved by a few seconds until the bubble is in the frames. The bubble stays up on the junction box's corner square and the stripes, and comes down on the far sidewalk.
- A bubble with no sign in the wider frame (day 1, the park tree as play starts): `tools/shot.sh out.png 8 --seed 4242 --invincible --walk 4@90@ --press snapshot_burst 1 --quit-when-still 2`

**Where to look.** The "?" beside the crossed circle in the ink of the cloud's outline: does it read as
an invitation to go and see the mark on the alley's floor, and does the crossed circle in ink match the
chalk one on the ground? The three amber arcs beside the pigeon: do they read as a noise, in the
amber of the caret over the thing in the street? And the other bubbles, whose pictures keep their
size in a cloud ten pixels wider: do they sit well in it, or does the wider cloud cover too much of the
street?

The two arrows: does the U-turn one beside the barrier (its head large, its hook small; the bubble comes down as soon as she walks away from the barrier) read as *go back that way* the first time it is seen,
and does it point a way she can walk, whichever way she faces and however she turns? Does the U-turn
beside the tree, when she goes the wrong way on day 1, point a way she can walk back? Day 2's dead end (west along the
doorstep street) shows the turn-back bubble once she has pressed against the stall, since it waits for the press on
every day, so its arrow is judged for its direction. The arrow goes only where one is true: pressed into a seal's body
head-on, along its street, it points back along the street; pressed into a seal's body from across the street, level
with it (11 of the 514 seal bodies of the probe's 23 cities are only ever reached that way), the bubble goes up with the
barrier's picture and no arrow, since a wrong arrow would be worse than none. A road closure's barrier stands against the
junction box, so she presses it from the box, where the arrow points back along the street she last walked that the day
has not shut: does it read as the way out? Where she has walked no such street (she came to the box through a street the
day has soft-sealed on both sidewalks, as seed 4242's roadworks on day 1 are reached, or out of a shut street through an
alley, or every other street off the box is shut) the bubble goes up with the closure's picture and no arrow, as it
did before there were arrows: is the bubble alone enough there? The same holds at the fenced park's ground (it is on no
street, so there is no way back along one). And a bubble with an arrow that goes up as she stands against a seal a step
from the junction goes down as she steps into the box, within a moment: is that too short to read?

**The crosswalk bubbles.** Using the crosswalk and crossing the street show the street's own tiles as a crosswalk between its two curbs (a half curb tile on each side, a quarter of plain road past each end of the stripes), laid the way the street runs on the screen, so it matches the street in front of her. Crossing the street lays a slim blue arrow on the stripes, pointing from her sidewalk to the far one up, down, left or right as it lies on the screen; using the crosswalk has no arrow. Does the picture read as the crosswalk and the road it lies on, and not as a barcode or a gate, most of all where the street runs across the screen and the stripes are thin? Does the arrow say *cross to that side* the first time it is seen, and does it come down as she steps into the road or onto the far sidewalk? It answers a solid body that closes her sidewalk, a roadblock included (crossing to the open side is its true move; seed 4242 day 10 east shows it after the hut's bubble), and no checkpoint hut, post or boom: the hut has its bubble.

**The pictures of the other bubbles** (each as the street draws it, no arrow beside any but the three that point): the way to the park (the tree goes up as play starts, `tools/shot.sh out.png 8 --seed 4242 --invincible --walk 4@90@ --press snapshot_burst 1 --quit-when-still 2`), turning back on day 2 at the market stall that shuts the street (`tools/shot.sh out.png 10 --seed 4242 --day 2 --invincible --walk 14@270@ --press snapshot_burst 3 --quit-when-still 2`, the bubble after the press against the stall and showing the stall, so a longer first number lets the run last until she is stopped), and the checkpoint hut she may walk through (`tools/shot.sh out.png 14 --seed 4242 --day 9 --invincible --walk 10@90@ --press snapshot_burst 3 --quit-when-still 2`). Does each picture read as that thing? A thing drawn large in the street (the fallen tree, the burst main, the crash) shows its middle only.

**The question a run answers.** Does each bubble say what to do without words: *go and look* for the
mark, *keep off* for the noise, *go back that way* for the barrier, *the route is that way* for the tree with
its arrow, *cross to that side* for the crosswalk with its arrow, and nothing beside the picture for the park
tree on its own or the crosswalk with none?

**Proposed, not asked for, each open to the player's overturn:** the crosswalk between its curbs with a rim of road, and the arrow laid on it (the alternative the player named is a symbol for switching sides, not built as a fallback since the look sheet read), the picture's direction from the street and not from her heading; one cloud for every bubble, a sign
beside the picture instead of a frame or a tint per purpose; the "?" and the sound lines as the only
signs and the three blue arrows (the U-turn and the straight one beside a picture, the slim one on the crosswalk; the way to the park carries none); no "!" and no caret inside a bubble; the bubble's overall size (the frame is 66 by 46, ten pixels wider than before so a wide
barrier is not cut to 18 pixels beside a sign; the alternative is a frame half as large again, which reads every picture clearer and covers about 2.6 by 2.1 tiles of the street ahead of her instead of 1.75 by 1.4); a picture too wide for a scale of 0.4 is cut to its middle (the alternative is shrinking it to a smudge); leaving the route shows the park tree, which names where she is headed and cannot say "back" (the alternative is a picture of its own); turning back shows the barrier she is against, whatever it is, and the closure's barrier with its sign at a road closure (the alternative is that one picture for every dead end); the chalk mark in the ink of the outline, laid twice,
where the alternative is chalk white with an ink edge; the sound lines in the amber of the caret.
