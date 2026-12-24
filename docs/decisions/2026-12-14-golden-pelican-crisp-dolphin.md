# golden-pelican — The fire truck at its real size, and the crowd makes way for it · 2026-12-24

Step J of golden-pelican's plan, its second part, after the police car (golden-pelican-teal-alpaca). The unmarked van and the army truck are the next part; the firefighters who get out and the hose are the entry crisp-toad, so nobody gets out yet, as before. The player: "the cars are all small. big fire truck and animation is not in yet" (inbox #2666 in fluffy-panda), "why do you keep adding small things?" (inbox #2752 in calm-gecko), "why is the fire truck modeled on the old model?" (inbox #2706 in spry-marten). Of its lamps, one run in their order with four on each side: "A" (inbox #2752 in calm-gecko).

**Built.**
- **The truck is 185 by 56 px on the ground** (`VehicleFootprint`), 58 by 26 before, and everything asks that by the way it heads. The plan had 111 by 53; the larger model is the one the player accepted.
- **It turns as a truck of that length does** (`LongTurn`, chosen by the length alone): on over the junction, out over the far lane, round with its back inside its front, no part of it over a sidewalk. The circles were searched for by `long_turns.py` in the evidence folder; `tests/test_long_turn.gd` holds them. The police car and the crowd's cars turn as they did.
- **It stops before the middle of what one sees burning**, in the lane it comes down, moved along only as far as keeps all of it off the crossings. In 40 cities 3,284 of 4,407 houses have it exactly before the middle, 1,123 beside it, nine in ten of those within 37 px. No house is without a stop. Before, 22,840 of 37,932 places a fire can stand had it over a crosswalk.
- **Its lamps go as the player chose**: eight on the roof in one run, a tenth of a second each, with a long fade; the pairs in the middle of the roof, over the headlights and at the back by turns, 0.3 s each.
- **It drives through no car, and the crowd makes way for it** (`RoadShare`). At the junctions it comes to, the other arms wait while the cars before it in its lane go first; no car is set down or turned into the road before it, and nobody on foot sets out over that road. A red light, she, and whoever is already on the road stand above that, and the lights keep their times, because her crossing rests on them.
- **A car that has stopped for her strikes nobody until it drives again** (`EventCarDriving.check()`). At a pace of nothing it proposed no step that could be refused, which the check read as driving: the truck had stood 17 px short of her for a third of a second and struck her as she ran out of its way. The patrol car had the same fault.

**Beside main**, where the truck is the small one.
- **Way through a junction amid the crowd** (108 ways, three cities): through a car of the crowd in none, on main in 66; the middle one takes 7.3 s, on main 4.3. The longest it stands not at a red light is 10.7 s. Three are not through in 30 s; each stood 18 to 23 s of them at a red light.
- **She steps off before it on the straight street** (640 times, walking and running, from both curbs and from the road): it struck her 89 times, on main 123. 88 times she stepped into the way of a truck that was driving, and the mark came on the tick she was in its way; the one other time is the standing truck above, counted before that was mended. Where she stands in its way the mark is a whole horn before the strike.
- **She at the corner of its turns** (2,784 passes): it never touches or strikes her in a turn, and never strikes anybody who stands.
- **It arrives**: of 378 walks in 40 cities 278 see the fire, and 278 trucks come, on both. In 49 it had not parked after a minute, on main in as many. Looked at one by one, in all 49 she stood on the road in its way for that whole minute, which the measurement makes her do, and it does not pull away into her (**events**). Once she is on a sidewalk each of the 49 parks within 4.3 s.

**The orchestrator's reading, open to the player's overturn.**
- **It waits behind a car stuck before it.** The player's rule is that the crowd yields and events keep their course (inbox #884 in plaid-raven). A car ahead of it in its lane has nowhere to go, so it waits for that one, and everybody else makes way.
- **There is no mark for its turn.** The mark says that a strike comes. A truck that turns stands for her on the street it turns into, so a mark there would promise a strike that never comes.
- **7.3 s for a junction stands**: main's 4.3 s were driven through cars.
- **It stops in the lane it comes down**, on whichever side of the road that is, and not at the curb across from the fire.

**Rejected.** A turn on the police car's circle: the truck's back goes over the corner of the sidewalk by up to its own width. Longer greens for it: her crossing rests on the lights. The mark along its turn, as above.
