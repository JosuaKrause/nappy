# sunny-trout — The car crash is drawn from its models, and its drivers argue · 2026-12-24

The player: "broken cars look good. people in those scenes should do things, though. the manhole man should go up and down and the people from
the car crash should look like they're arguing" (inbox #2333 in pebbly-otter); their yes to the drivers (inbox #2343 in amber-lemur); "the car
crash single pedestrian lane on each side is fine" (amber-lemur); and, asked for it to go in at once, "So for now put everything in without
waiting for my feedback" (inbox #2785 in velvet-sparrow). It is the crash of step 4 of curly-walrus too, and step K of golden-pelican. The burnt-out cars, the
entry's other half, stood in the game before this. The evidence is
[the clips and the models' scripts](../evidence/sunny-trout-the-crash-in-the-game-2026-12-24/README.md).

**What is built.**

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
  the two is open to the player's overturn: at 3.6 px a second, one and a half times the clip, a picture would stand for 0.35 s, slower to the eye than the change of picture they called slow.
- **The cars and each person are drawn at their own feet**, so she passes before or behind each of them. What lies on the road is on the ground's layer.
- **The bodies are the cars' own ground**, 102 px across the street by 82 along it on a street running up and 66 by 126 on one running across. They
  leave 13 and 15 px of the road at each curb, where she needs 28 and the drawn crash left 8 and 11. A piece of a body has a ground for
  each kind of street now (`BodyPiece`), and is a thing of its own size: it is no longer stretched to the road it stands on.
- **Whoever stands there is solid**, a circle of 8 px at the feet (`BodySpec.with_people_beside()`): the player asked that somebody who stands
  blocks her (inbox #2669 in fluffy-panda). The hints that ask how wide the crash is know nothing of them.
- **The crowd goes round them and past the crash.** Each takes the tile under his feet, and the one who looks on the lane along the houses, so that
  the lane along the curb is the crowd's: "they should still walk through a car accident since the sidewalk is free there" (PLAYTEST-78). Four crashes of
  one day, on each kind of street the one nearest the main road and the one furthest from it, two minutes each
  (`tests/probes/sunny_trout_crowd_round_the_crash.gd`): 444 walkers got past and 7 turned back, 429 and 7 on main; nobody stood still there. The crowd may
  walk through somebody who stands (inbox #905 in freckled-moose: "it's fine"); it does so only where the day's first moment puts it on him.
- **The caret stands over the blue car**, clear of the drivers' heads, and **the halo traces the cars alone**, from behind them (dappled-egret).
- **The old drawings are out**, in the archive of rejected graphics (`car-crash-2026-12-24`), with their code.

**The noise, the warning and which streets have a crash are as they were.** Over 30 cities and days 1 to 14 every seal stands where it does on main (420 days, 5024 crashes), and none of a crash's cars or people is on the foot of a lamp or a tree (`tests/probes/sunny_trout_crash_places.gd`). `docs/COSTS.md` does not move.

**In memory** the page is 671 by 408 px, 1.1 MB, held for the whole run as the other things that shut a street are.

**Picks, open to the player's overturn.** The marks of the wheels, the hubcap and the bumper on the road, which are new since their yes; that the
two who look on are two different people, one filming and one with a hand to the mouth; that they stand on the side of the houses. In #2765 they
stood in the middle of the sidewalk, where a street tree's pit, a lamp or a mailbox may be, and the way past them was 31 px where it is 40 now.

**Rejected.**

- *The cars across the street*, as #2765 had turned them: two cars that spun, each a quarter round. It overturns the player's words above, and
  nobody had told them.
- *People without a body*, as the drawn ones were: she would walk through them on the one lane that is open.
- *People as pieces of the crash's own body*: the ground it is taken to close would reach over the sidewalks, and her thoughts would call the far
  sidewalk shut.
- *The halo round the people as well*: two of them only look on, and make no noise.
- *Drawing the whole scene again in every step of the steam*: the people change about four times a second, the steam twenty.

**Left.** The two cars behind the barriers of a shut street (`closures/crashed_car`) are a drawing of their own and stay as they are; the works
fence and the crane are pull request #2765's.
