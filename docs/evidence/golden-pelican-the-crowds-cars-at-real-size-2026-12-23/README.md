# The crowd's cars and taxis at real size, on the streets of the game

**The claim.** The crowd's cars and taxis stand on the game's streets at their real size beside her: they keep to
their lanes, pass each other over the yellow line on a street running across the screen and on one running up it, and
turn at a junction inside its road.

**The revisions.** Before is 4bc9348babc236cf2141e051a1af1986edb89212, the streets and the traffic this change is built on, with the old cars. Now is
6f5fa3404a11d1119eeae8f4988c20852b2499a3. Both on the branch of the pull request that adds this folder.

**The pictures.** Seed 4242, day 2, at 1280 by 720, cropped and at the size of the game's own pixels; the same cars are put on the same
places at the same moments on both, by

    SCENE=<across|up|far|near|traffic> AT=9 SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 \
            res://tests/tests.tscn -- probes/golden_pelican_real_cars_shots.gd

- `real-cars-street-across.webp` (frame 12) and `real-cars-street-up.webp` (frame 15): two cars pass over the yellow line beside her.
- `real-cars-junction-far-turn.webp` (frame 138) and `real-cars-junction-near-turn.webp` (frame 114): one car turns, across the road it
  meets and at its own curb. The old car sets off later, so the two are not at the same place of the turn.
- `real-cars-traffic-before.webp` and `real-cars-traffic-now.webp`: ten seconds of the day's own traffic at a corner of the main road, a picture
  every 50 ms.

**What they do not show.** The traffic's figures (speed, standing, gaps), and the parked cars and the events' vehicles,
which are still at their old size: the crash in the clips' street is one.
