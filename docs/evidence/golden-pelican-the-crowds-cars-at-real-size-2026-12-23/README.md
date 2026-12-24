# The crowd's cars and taxis at real size, on the streets of the game

**The claim.** The crowd's cars and taxis stand on the game's streets at their real size beside her: they keep to
their lanes, pass each other over the yellow line on a street running across the screen and on one running up it, and
turn at a junction inside its road.

**The revisions.** Before is 4bc9348babc236cf2141e051a1af1986edb89212, the streets and the traffic this change is built on, with the old cars. Now is
6f5fa3404a11d1119eeae8f4988c20852b2499a3. Both on the branch of the pull request that adds this folder.

**The pictures.** Seed 4242, day 2, at 1280 by 720, cropped and at the size of the game's own pixels; the same cars are put on the same
places at the same moments on both, by

    SCENE=<across|up|far|near|curb|round|traffic> AT=9 SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
            res://tests/tests.tscn -- probes/golden_pelican_real_cars_shots.gd

- `real-cars-street-across.webp` (frame 12) and `real-cars-street-up.webp` (frame 15): two cars pass over the yellow line beside her.
- `real-cars-junction-far-turn.webp` (frame 138) and `real-cars-junction-near-turn.webp` (frame 114): one car turns, across the road it
  meets and at its own curb. The old car sets off later, so the two are not at the same place of the turn.
- `real-cars-at-the-curb.webp`: she stands a px behind the curb of a crosswalk before a junction, on a street running up the screen, and two
  cars come down it, before on the left and now on the right, a picture every 50 ms (`SCENE=curb`). These two are of later revisions: now
  is 3f1f0978db910dfd68bcbde193b6f206bdac8e73, before is main at ee1e30fdec98da51ee2841a958ed92b04b59ae33 merged into 08ef9d06e1cad1714c7014b876a9a9af90dfe4b5 (the same city, with the old cars).
- `real-cars-traffic-before.webp` and `real-cars-traffic-now.webp`: ten seconds of the day's own traffic at a corner of the main road, a picture
  every 50 ms.

- `real-cars-turns-round-on-three-arcs.webp`: a car turns round in mid-block before a road shut just below the picture (`SCENE=round`, `AT` left out),
  seven moments of it: above main at 9f534b2ae3b9333c58581fb78441c1e1628b650f, below the branch at 318f0bbf089724efe589cc8b0b662e2d84fe8048 with main's
  7cac8c393 merged.

**What they do not show.** The traffic's figures (speed, standing, gaps), and the parked cars and the events' vehicles,
which are still at their old size: the crash in the clips' street is one.
