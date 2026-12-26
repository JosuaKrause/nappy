# pebbly-raven — A child swings at every playground and another one pushes it · 2026-12-25

**What was asked.** The player, of a screenshot of a small playground: the children there are just staying. Read as standing still: they should play, on the swings to begin with.

**What was built.**

- **At every playground's swings one child swings and one pushes** (`Playground.at_the_swings()`, `ParkSwing`), in the large park too, whose swings stood empty, beside the two or three in the sand. The swinger has the western seat, the other stands behind it. The two who stood beside a small playground's swings are gone.
- **The child, the seat and its two chains are one movement**, rendered from the approved child and the approved swings: a pendulum of the model's own length, 1.7 m from the beam to the seat, 2.6 seconds there and back, 25 degrees to either side, slow at both ends. It leans back and stretches its legs on the way ahead, and sits up and folds them on the way back. Its shadow moves with it.
- **The one behind has both hands at the back at the farthest point**, leans a step after it and lets the arms hang for the rest. Both take their time from one number of their own park, which also gives a pace 0.96 to 1.06 times the model's, so no two parks are in step.
- **Who pushes reads the time of who swings** (`ParkFigure.keep_time_with()`). Far from the view neither is asked anything, and when the residency prepares one some frames before the other they are still together.
- **When day 12 empties the park** the child gets up in its turn as everybody does, once the seat next hangs straight down, less than half a swing later (`ParkFigure.gets_up_in()`), so it steps off and does not drop from where the swing is high. The seat goes on from where it was left, less far each time, and hangs still after about six seconds, its shadow with it (`ParkSwing.swinging_out()`). Then nothing asks it anything. Nobody waits for the empty seat.

**What moved in the parks.** The room of the two at the swings is kept free and the room before the swings, where two children stood, no longer is. `tests/probes/pebbly_raven_what_moved.gd` over thirty cities, on main and on the branch: nothing moved in the 14 large parks. In 58 of the 86 small ones something did: 68 of 260 benches, 9 of 150 lamps, 5 of 81 trash cans, 19 of 53 flower beds and 91 of 448 trees stand elsewhere; there are as many benches, lamps and cans as before, 8 beds more and 4 trees fewer.

- **The park that loses most goes from 8 trees to 3.** With the room of the two kept free, one of its benches stands elsewhere and a flower bed finds room it did not have before, where a group of three trees stood, and a crown hides nothing of a bench or a bed, so the lawn left takes fewer. It is left so: 32 places tried for each tree in place of 8 give that park 5 trees, as do 640 groups with 64, and either moves trees in every park.
- **`test_observers`' recorded day is unchanged.**
- **`test_route_rig`'s walk of day 12 is recorded again from its 25th sample on.** That walk is on its way to the day's mark and cuts through the small park at block (4, 2). There the bench right behind the swings now stands east of the path, and nothing else moved: where she ran into it, turned back and went round by the north, she now walks on through its place, still behind the swings.

**What it costs.** In view of a playground its two are drawn anew about 15 times a second, 25 redraws of scenery a second in place of 11 at a small one and 40 in place of 24 at a large one, each a figure and its shadow. In time that is no more than two runs of one side differ by: the process step, the drawing and the renderer are the same on main and on the branch. With no park in view everything is the same, 4.9 redraws a second on both sides. Nothing of it runs in the physics tick. The start of day 4 took 2.7 to 3.6 s on the branch and 2.8 to 3.6 s on main, by the machine's load, with two figures more for each large park. The page with the crowd goes from 745×1151 to 987×917 pixels (3.27 to 3.45 MB as held), the shadows' from 1830×1807 to 1830×1833 (12.61 to 12.80 MB), the parks' from 2.42 to 2.44 MB, and all pages together from 117.48 to 117.86 MB. Desktop, three runs a side; the table is in the evidence folder's README. No phone was measured.

**Held by** `tests/test_park_swing.gd` (the places, every picture baked and shown, the seat swinging out from wherever it is left), `tests/test_park_person_clock.gd` (the hands at the back whenever the seat is there, no two parks in step, the child getting up only where the seat hangs straight), `tests/test_park_figure.gd` (drawn only where it is seen, the pair together when one is prepared later, the empty seat coming to rest, who pushes going on after it, the wait to get up), `tests/test_city_park_people.gd` (the city draws the swings without the seat somebody has, whole again when they are gone, and hands who pushes who swings), `tests/test_playground.gd` and `tests/test_park_people.gd` (where the two are), `tests/test_park_thing.gd` (the swings without that seat, as solid as before) and `tests/test_park_cordon.gd` (everybody walks out on day 12, and nobody before they may get up).

**Rejected.**

- **Each of the two keeping their own time while the residency has freed them**, which kept them together at the cost of two figures asked in every frame for each playground of the city.
- **The seat stopping at once when its child leaves**, as it was in the first pictures: it stood still in the middle of a swing's way.
- **The child getting up wherever the swing is**: at the farthest back its head is 32 px over the ground and on foot 16, so it dropped 16 px in one picture. With the seat hanging straight it is 5 to 7 px.
- **A swinging rope's equations in the game**: the pictures are a table, and what swings out is chosen from the same pictures.

**Picks, open to the player's overturn:** the six seconds the empty seat swings on, and that the child waits for the seat to hang straight down before it gets off. What the clips show, who swings and who pushes, in both playgrounds, how wide and how fast, has the player's yes, below.

**The player's yes** to both clips on the page of pictures: "New: the children at the playground play -- lgtm" (inbox #2870). Read as: right as they are, and nobody on the seesaw or the slide is needed. The empty seat swinging out on day 12 was not in the clips.

## What the player said of it

- 2026-12-26: "New: the children at the playground play -- lgtm" (inbox #2870): approved as built.
- 2026-12-25: "the kids in the playground are just staying." (inbox #2847 in gentle-sparrow): one swings and one pushes at every playground; the clips in `docs/evidence/pebbly-raven-a-child-swings-2026-12-25/`.
- 2026-12-19: "a note on prop NPCs (eg kids in the park, guy sitting on a bench, etc.) all of them should have some motion or animation. even if it's just a blink or something. it looks weird if there is no motion at all" (inbox #2418 in speckled-marmot): the two at the swings move all the time, and blink and turn their heads as before.
- 2026-12-19: "love the new person concepts" (inbox #2435 in bouncy-llama): the children are the approved ones, changed in nothing but the pose.
- 2026-12-22: "park benches and playgrounds should go next to paths..." (inbox #2672 in round-heron): the playground is where it was, and the benches that moved stand by the same rule.
- 2026-12-22: "another thing some people (eg park people / kids / etc.) don't have a collision. they should the same way pedestrians have if they're walking around or blocking the player if they're stationary -- same with benches" (inbox #2669 in fluffy-panda): not met here. The child on the swing is on the ground the swings stop her on; the one who pushes stops nobody yet, like everybody who stands in a park. Open in the entry minty-ibis (`the-parks-bodies.md`).
- 2026-12-23: "the playground is still a super primitive drawing" · "okay on the playground parts. the sand background needs some update. if we have a proper sandpit now then the playground floor itself should be crashpad flooring mats or whatever is used for playground floors" (inbox #2736 in amber-marten): the swings are the approved model, and the floor is untouched.
- 2026-12-23: "the pads below the swings and slide look odd. maybe it's because of their color" · "no mats looks good. the light mat can go in front of the slide but not under the swing. the rubber tiles look good. for the poured rubber remove the light ellipse. don't use today's sand" · "show me a proper layout not just the individual piees" (inbox #2752 in calm-gecko): no mat lies under the swings, and the clips show whole playgrounds.
- 2026-12-23: "the sandbox is too small to have kids playing in them" (inbox #2752 in calm-gecko): the two or three in the larger sandbox still dig there.
- 2026-12-23: "New: the playground, laid out in its park -- looks good" (inbox #2752 in calm-gecko): the layout is unchanged.
- 2026-12-24: "cool" (inbox #2763 in spry-hedgehog): the approved playground, with its swings now in use.
- 2026-10-03: "Not the drawn swing. Place an ellipse at its base. That's the area to touch" (quiet-yak #492): the ellipse round the swings' foot is as it was, and day 12's task is touched there with the two at the swings.
- *Playtest 68:* "Playground should be free since otherwise small parks really have no way of ever getting to sleep." (PLAYTEST-68): the two have no noise, so it costs nothing still.
- *Playtest 10:* "playground doesn't increase excitement" (PLAYTEST-10 2): replaced by the words of playtest 68.
