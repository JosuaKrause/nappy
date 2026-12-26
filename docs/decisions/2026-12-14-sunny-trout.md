# sunny-trout — The car crash is drawn from its models, and its drivers argue · 2026-12-24

The player: "broken cars look good. people in those scenes should do things, though. the manhole man should go up and down and the people from
the car crash should look like they're arguing" (inbox #2333 in pebbly-otter); their yes to the drivers (inbox #2343 in amber-lemur); "the car
crash single pedestrian lane on each side is fine" (amber-lemur); and, asked for it to go in at once, "So for now put everything in without
waiting for my feedback" (inbox #2785 in velvet-sparrow). It is the crash of step 4 of curly-walrus too, and step K of golden-pelican. The burnt-out cars, the
entry's other half, stood in the game before this. The evidence is
[the clips and the models' scripts](../evidence/sunny-trout-the-crash-in-the-game-2026-12-24/README.md).

## What is built

- **One table**, `CarCrash`: the scene on a street running up and on one running across, with the ground each car covers, where each person stands
  and which picture of each shows when. The cars are those of #2765, the people those of #2342 with other arms.
- **The cars lie along the street they drove on**, on both kinds of street, as in #2342, whose clip has the player's yes: "a vertical car crash is
  incorrect" (PLAYTEST-50 5). Nose to nose, the red one's hood up, each turned 14 degrees out of its lane with its middle 23 units to its own side,
  where #2342 had 9 degrees and 16: its roads were 96 and 64 wide and the game's are 128 and 96, and at #2342's own numbers the crash would leave
  the middle of the road's outer tiles free. The marks of the wheels run along the street too.
- **The argument goes round in 9.8 seconds** and the steam in 2.4, on a clock of the scene's own that knows nothing of her. Whoever stands in one
  place and moves is a `PlacePerson`, as the restaurant's guests are.
- **The arms of the two who look on are whole.** The player: "the arms of the other guys from the crash on the sidewalk (guy taking photos and the
  other one) have weirdly thin arms" (inbox #2350 in woolly-elk). Their sleeves are as thick as everybody's, but the hand before the belly lay so
  near the middle that half of the sleeve was inside the coat, and the raised arm stood behind the head. The hand is held further out and on its own side now, the
  phone beside the head. What shows of a sleeve, in px, over every pose: the one who films 2.3 on the upper arm and 1.6 on the lower before, 3.5 and
  3.1 now; the one with a hand to the mouth 3.0 and 3.0 before, 3.5 and 3.7 now; the arm before the belly alone 1.1 to 1.9 before and 3.5 now. The
  drivers show 3.1 and 2.7, a walker of the crowd 2.7 and 2.9. The blue driver's hand on his chest had the same cause and the same cure.
- **The steam rises 13 px a second.** The player: "the steam coming out of the car wrecks can be a bit faster" (inbox #2350 in woolly-elk), of a clip
  whose two pictures took turns every 1.2 s, 2.3 px a second. #2765's 24 pictures in 1.2 s made 25; here each shows for 0.1 s. The pick between
  the two has the player's "steam looks better" (inbox #2800 in brisk-alpaca): at 3.6 px a second, one and a half times the clip, a picture would stand for 0.35 s, slower to the eye than the change of picture they called slow.
- **The cars and each person are drawn at their own feet**, so she passes before or behind each of them. What lies on the road is on the ground's layer.
- **The bodies are the cars' own ground**, 102 px across the street by 82 along it on a street running up and 66 by 126 on one running across. They
  leave 13 and 15 px of the road at each curb, where she needs 28 and the drawn crash left 8 and 11. A piece of a body has a ground for
  each kind of street now (`BodyPiece`), and is a thing of its own size: it is no longer stretched to the road it stands on.
- **Whoever stands there is solid**, a circle of 8 px at the feet (`BodySpec.with_people_beside()`): the player asked that somebody who stands
  blocks her (inbox #2669 in fluffy-panda). The hints that ask how wide the crash is know nothing of them.
- **The crowd goes round them and past the crash.** Each takes the tile under his feet, and the one who looks on the lane along the houses, so that
  the lane along the curb is the crowd's: "they should still walk through a car accident since the sidewalk is free there" (PLAYTEST-78). Four crashes of
  one day, on each kind of street the one nearest the main road and the one furthest from it, two minutes each
  (`tests/probes/sunny_trout_crowd_round_the_crash.gd`): 429 walkers got past and 7 turned back, 431 and 7 on main,
  counted with the walkers' plans of #2851 in; nobody stood still there. The crowd may
  walk through somebody who stands (inbox #905 in freckled-moose: "it's fine"); it does so only where the day's first moment puts it on him.
- **The caret stands over the blue car**, clear of the drivers' heads, and **the halo traces the cars alone**, from behind them (dappled-egret).
- **The old drawings are out**, in the archive of rejected graphics (`car-crash-2026-12-24`), with their code.

## What the player asked of it

| The player | How it is met |
|---|---|
| "a vertical car crash is incorrect" (PLAYTEST-50 5) | The cars lie along the street they drove on, on both kinds of street, and so do the marks of their wheels: both clips. |
| "broken cars look good. people in those scenes should do things, though. [...] the people from the car crash should look like they're arguing" (inbox #2333 in pebbly-otter) | The same two cars; the drivers point, throw up their arms, fold them and shake their heads, and both who look on move: the clips. |
| "I think we need to see this with the new sizes." · "oh, I like the arguing" · "looks good refers to the car crash arguing" (inbox #2343 in amber-lemur) | Everything at real size; the argument's gestures and their turns are the approved ones (`scene.py`, `ARGUMENT`). |
| "judging the abduction or full argument (not only the animations) or anything right now needs the sizes to be fixed / correct" (inbox #2336 in amber-lemur) | Cars and people are at one scale, that of the crowd's. |
| "the car crash single pedestrian lane on each side is fine" (inbox #2336 in amber-lemur) | 40 px are free on each sidewalk between the curb and the one who looks on: `test_car_crash`. |
| "the arms of the other guys from the crash on the sidewalk (guy taking photos and the other one) have weirdly thin arms. in general the size makes more sense now." (inbox #2350 in woolly-elk) | Their sleeves show 3.1 to 3.7 px, a walker's 2.7 to 2.9, where one arm showed 1.1 to 1.9: `arms.png`. The size stays. |
| "the steam coming out of the car wrecks can be a bit faster" (inbox #2350 in woolly-elk) | 13 px a second where the clip they saw had 2.3: `steam.clip.webp`. |
| "steam looks better. I can't really make out whether the arms are fixed.", and then, with the close picture of the arms, "Arms look good now" (inbox #2800 in brisk-alpaca) | Of the crash in the running game, on 2026-12-25. Both met: the steam and the arms stay as they are. |
| "No my earlier feedback was that the arms were too thin. [...] The comments you repeated shouldn't change anything since they were just confirmations" (inbox #2788 in olive-lemur) | The arms, above; nothing they approved is asked again. |
| "the people should look like people in the game -- those people do not look like it" (PLAYTEST-50 4) | All four are the crowd's modelled walker in poses of their own. |
| "the bounding box should only be the crashed cars but it should emanate an excitement field that prevents the player from walking past it" (PLAYTEST-63) · "Bodies sit, gap is a fair price" (PLAYTEST-68) | The bodies are the two cars' ground, and the field is as it was: `test_seals`. The four people are solid too, since whoever stands stops her (inbox #2669 in fluffy-panda). |
| "they should still walk through a car accident since the sidewalk is free there" (PLAYTEST-78) | The crowd goes past by the lane along the curb: `test_crowd_bodies`, and at four crashes 429 walkers past where main has 431, 7 turned back on both. |
| "splashing water (from the main break) or puffs of smoke (from the car crash) or steam (from the escape) should have (at least) a two frame animation" (PLAYTEST-128 12) · "separate the animated parts out and only animate the small bits not the entire texture" (sunny-lynx) | 24 pictures of steam, drawn alone; the cars are drawn once. |
| "car accident has halo drawn on top" (inbox #601 in azure-koala) | The halo is behind the cars: `test_halo_behind`. |
| "The shadow of the car accident shouldn't be across everything" (2026-09-09, the record "SVG artwork and upcoming milestone assets") | The cars and each person cast a shadow of their own. |
| "yes, let's keep things light on day 1." · "move it to day 2" (inbox #834 in minty-dolphin) | No crash on day 1, as before. |
| "if overtaking hits an oncoming car a crash should happen which is a very exciting event so the player has to clear the area fast." (PLAYTEST-02 4) | The loud crash she hurries past is this one. **Not met: that two driving cars crash before her eyes**, which the player put off then ("something to discuss at a later time"). The entry coral-hare, a faster car that overtakes a slower one, holds it. |
| "New: the car crash, in the running game -- cool" (inbox #2873 in plush-hedgehog) | An approval of the crash as it is, on clips of the running game on a street going up, one going across and at dusk: the marks of the wheels, the hubcap, the bumper and the water, new since their yes to the pictures, stay with it. |

## What else holds

**The noise, the warning and which streets have a crash are as they were.** Over 30 cities and days 1 to 14, with no door asked about, every seal stood where it does on main (420 days, 5024 crashes) before the crashes below were moved for whoever looks on, and none of a crash's cars or people is on the foot of a lamp or a tree (`tests/probes/sunny_trout_crash_places.gd`). `docs/COSTS.md` does not move.

**A day has the same number of every event as on main, but for what shuts a whole street.** Ten cities, days 1 to 14, with the houses' doors as they stand
(`tests/probes/sunny_trout_what_a_day_has.gd`; 59,976 events, 59,395 on main at 48c477325): 170 of main's 1562 burst water mains, each before a house's door or an
alley's mouth, have given way (below), from day 4 on and nearly all to burnt-out cars (8660 for 7886, several to a street); the crashes are 1684 for 1706, the fallen trees 4 fewer and
the works fences 3 more. Nothing else has another number. What moves too is when four of the day's events are drawn, and the recorded log of
`test_observers`, which counts what stands as day 2 of city 4243 begins, says so in one line: 5 street musicians where it had 6, 7 men who shout
where it had 8, 17 men with a leaf blower where it had 19 (16 and 18 when the four were looked up; the difference has stayed the same through the merges since). They are a street musician on the square at tile (166, 50), a man who shouts on the corner
of the streets 11 and 7 at (192, 130), and two men with leaf blowers on the corners of the streets 10 and 8 and 10 and 9, at (175, 149) and (175, 167): 1170
to 2550 px from the nearest crash, so none of them was refused its ground. As a day begins, the streets along her own are filled as far as the neighbor who
leaves for work could walk straight on (`Happenings._send_the_neighbor_to_work()`). On main he could as far as tile 164; here the one with
a hand to the mouth stands in his line at the crash at tile 131. What lies beyond is filled as she comes near, long before she sees it, and comes out the same: with her
street filled up to tile 164 the two days are equal, and with every street filled as well.

**The route rig's recorded walk of day 10 (run seed 2) is recorded again**, for whoever looks on. Everything on that street stands where it does on
main, two crashes among it, at (1072, 3240) and (1680, 3240). On main she walked its lower sidewalk along the houses, at y 3342; here somebody looks
on there beside the second crash, so for about four seconds she takes the lane along the curb, at y 3306, and is back on the old walk before she
turns. The first thirty samples are the old ones, the last six within 0.3 px.

**What her own walk lays comes as on main.** Ten cities, days 1 to 14, she walks the day's longest route out and home for four minutes
(`tests/probes/sunny_trout_what_her_walk_lays.gd`): day 3's fire in all ten and 358 poster crews, each at the same second and in the same place as
on main. Of what is sent toward her, 1165 on both, a few differ in place, time or order, on 7 of the 140 days: mostly a cat a few tiles further
along, and in all one dog walker more and one patrol less.

**The neighbor who leaves for work goes round whoever looks on.** His way is laid over the ground as it stands at dawn, the four people's tiles included. Thirty
cities, two mornings each (`tests/probes/sunny_trout_the_neighbor_at_a_crash.gd`): 12 of the 60 walks come past a crash, 13 on main. He passes each with 21 px or more
between the middle of his feet and the nearest of them, never stands still or turns back, and is 0 to 3 seconds later at work; all 60 end as on main (57 in at the door).
On day 2 of city 4243, the day of the recorded log, his way leaves her street before that crash and comes no nearer than 326 px to any.

**What takes a burst water main's place is moved along its street, as the main itself is** (`SealPlanner._is_moved_off_the_ways_in()`). A main that finds no place
clear of the doors and the alleys' mouths gives way to another hard picture that leaves them open. Each of those was asked only where it was first sited; the crash
now reaches a house's door by the one who looks on beside it, was refused, and in city 71717 on day 5 a main stayed on a tree's pit. (Since #2840 a main leaves a pit in any case, for what shuts the street before a door if nothing else fits.) Every such picture but the
fallen tree is tried along the street now. In 15 cities over 14 days, with a door in every house, 243 of 2979 mains, each before a door or a mouth, give
way, nearly all to burnt-out cars, which make no noise; the crashes are 2503 where they were 2523.

**Whoever looks on keeps out of the ways she has to go in or out by** (`SealPlanner._has_somebody_in_a_way_in()`), the orchestrating session's pick, open to
the player's overturn. In 253 of those 2503 crashes he stood before a house's door or an alley's mouth so that she could not stand there. Before a house's
door he may: nobody goes in. Asked was where she has to go: in 44 he left less than her width, 28 px, in one piece: 26 px of an alley's mouth in 40, where every chalk
mark is, and 10 or 22 px of a courtyard's archway in 4, the gate of a calm place. He never stood before the power station's door or her own. No seal stands on a
street with a district's door. The burnt building's door (day 8) was not counted: its task itself looks for ground she can stand on. The
question is part of choosing a seal's tile, so the crash is laid on the nearest tile where he is in nobody's way, and nothing is moved afterwards. The same
count now finds none: those 44 stand one tile (32 px) further along, all 2503 are still crashes, and no other body of the 53,491 moved
(`tests/probes/sunny_trout_seals_and_doors.gd`). What is said above of a day's other events, of what her walk lays and of the neighbor was measured before this.

**In memory** the page is 517 by 584 px, 1.2 MB, held for the whole run as the other things that shut a street are.

**What it costs a phone that lags** (inbox #2808 in grassy-pelican). Two crashes in view at once, one on each kind of street, beside main's drawn ones,
measured in turn, twice each, on a desktop at a load of 6 (`tests/probes/sunny_trout_crash_cost.gd`), in µs for both together:

| | Here | Main |
|---|---|---|
| A tick's step | 54, 40 | 39, 54 |
| A frame's look at them, in view | 215, 185 | 164, 211 |
| The same, out of view | 37, 31 | 38, 50 |
| Laying again what has changed, over an empty street's | 48, 19 | 0, 15 |
| Drawing the picture, over an empty street's | 326, 143 | 151, 153 |

Two runs of one side differ by as much as the two sides do, but for laying again, which is 2 to 24 µs a frame more for a crash in view, of a frame's 16,667:
the people, the steam and the shadows are 22 nodes laid a second, where the drawn crash had 4. **Out of view nothing of it is drawn again**, and its look
costs what main's does. Nobody has measured it on the phone itself.

**Picks, open to the player's overturn.** The marks of the wheels, the hubcap, the bumper and the water on the road, which are new since their yes; that a burst water main with no clear place before a door or
an alley's mouth gives way to another hard picture, mostly burnt-out cars; and that the two who look on stand on the side of the houses. In #2765 they stood in the middle of the sidewalk, where a
street tree's pit, a lamp or a mailbox may be, and the way past them was 31 px where it is 40 now.

**What it shares with the burst water main and the crane, and what is its own.** Shared: what takes a main's place is looked for in one search
(`SealPlanner._in_its_place()`), and the question whether a body has room (`_has_no_room_for()`: no tree, no fixture, no body of the region's wall) is one; each
part stands at a foot of its own, laid through `EventInstance.add_slices_beside_it()`; a part is drawn again when its picture changes, and only in view.
Whoever stands and moves is the restaurant's `PlacePerson`. Its own, in `CrashLook`: the rim and the caret, since the crash is loud and `StreetLoopLook` is for
silent rows, which have neither; long shadows, which water has none of; a body of two cars and four people in place of one rectangle from house to house;
and what lies on the road, which is on the ground's layer, under those shadows, where the main's hole casts none and nothing casts on it.

**Counted again with the pipe, the crane, the closed road and the fire truck in** (main at 48c477325, the same 15 cities and 14 days): of 2491 crashes none
stands on a street kept open for the fire's engine (`FireStreets.keeps_open()`), none reaches over a tile the day's walk takes, and at none does whoever looks on leave less than
her width in a way in (`KEPT` and `WAYS` of the probe). Not one of the crashes that are on both counts has moved. 26 are gone, the streets kept for the
engine on day 3, which take a pair on their sidewalks alone; 14 are new, each where a burst water main stood that is longer now and has no room there.

## Rejected

- *The one who looks on left out of the scene where he is in a way in*: a second row and a second picture of the crash, for what one tile along mends.
- *He kept off the houses' doors too*: 210 crashes more would be moved, or give way to another picture, for doors nobody uses.
- *The one who looks on left out of the question about the doors*, so that a crash takes a main's place as before: he is solid, and she could not
  stand there.
- *The cars across the street*, as #2765 had turned them: two cars that spun, each a quarter round. It overturns the player's words above, and
  nobody had told them.
- *People without a body*, as the drawn ones were: she would walk through them on the one lane that is open.
- *People as pieces of the crash's own body*: the ground it is taken to close would reach over the sidewalks, and her thoughts would call the far
  sidewalk shut.
- *The halo round the people as well*: two of them only look on, and make no noise.
- *Drawing the whole scene again in every step of the steam*, or whenever somebody moves: each is drawn again when his own picture changes, the cars never.
- *The crash as a row of what shuts a street and never stands still* (`StreetLoop`, the burst water main): what is its own is said above.

**Left.** The two cars behind the barriers of a shut street (`closures/crashed_car`) are drawings at half size. The modelled cars take their place
next: the item `the-cars-behind-a-closed-streets-barriers` of the entry curly-walrus. The works fence of pull request #2765 has an item there too.
