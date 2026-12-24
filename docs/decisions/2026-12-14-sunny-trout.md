# sunny-trout — The car crash is drawn from its models, and its drivers argue · 2026-12-24

The player: "broken cars look good. people in those scenes should do things, though. the manhole man should go up and down and the people from
the car crash should look like they're arguing" (inbox #2333 in pebbly-otter); their yes to the drivers (inbox #2343 in amber-lemur); "the car
crash single pedestrian lane on each side is fine" (amber-lemur); and, asked for it to go in at once, "So for now put everything in without
waiting for my feedback" (inbox #2785 in velvet-sparrow). It is the crash of step 4 of curly-walrus too, and step K of golden-pelican. The burnt-out cars, the
entry's other half, stood in the game before this. The evidence is
[the clips and the models' scripts](../evidence/sunny-trout-the-crash-in-the-game-2026-12-24/README.md).

**What is built.**

- **One table**, `CarCrash`: the scene on a street running up and on one running across, with the ground each car covers, where each person stands
  and which picture of each shows when. The pictures are those shown in #2342 and #2765, taken over unchanged.
- **The argument goes round in 9.8 seconds** and the steam in 1.2, on a clock of the scene's own that knows nothing of her. Whoever stands in one
  place and moves is a `PlacePerson`, the class pull request #2784 makes for the restaurant's guests; the file here is the same to the byte.
- **The cars and each person are drawn at their own feet**, so she passes before or behind each of them. What lies on the road is on the ground's layer.
- **The bodies are the cars' own ground**, 128 by 46 px on a street running up and 72 by 82 on one running across. A piece of a body has a ground for
  each kind of street now (`BodyPiece`), and is a thing of its own size: it is no longer stretched to the road it stands on.
- **Whoever stands there is solid**, a circle of 8 px at the feet (`BodySpec.with_people_beside()`): the player asked that somebody who stands
  blocks her (inbox #2669 in fluffy-panda). They close no ground: the crowd and the hints that ask how wide the crash is know nothing of them.
- **The caret stands over the blue car**, clear of the drivers' heads, and **the halo traces the cars alone**, from behind them (dappled-egret).
- **The old drawings are out**, in the archive of rejected graphics (`car-crash-2026-12-24`), with their code.

**The noise, the warning and which streets have a crash are as they were.** Over 30 cities and days 1 to 14 every seal stands where it does on main (420 days, 5024 crashes), and none of a crash's cars or people is on the foot of a lamp or a tree (`tests/probes/sunny_trout_crash_places.gd`). `docs/COSTS.md` does not move.

**In memory** the page is 671 by 408 px, 1.1 MB, held for the whole run as the other things that shut a street are.

**Picks, open to the player's overturn.** The marks of the wheels, the hubcap and the bumper on the road, which are new since their yes; that the
two who look on are two different people, one filming and one with a hand to the mouth; that they stand on the side of the houses. In #2765 they
stood in the middle of the sidewalk, where a street tree's pit, a lamp or a mailbox may be, and the way past them was 31 px where it is 40 now.

**Rejected.**

- *People without a body*, as the drawn ones were: she would walk through them on the one lane that is open.
- *People as pieces of the crash's own body*: the ground it is taken to close would reach over the sidewalks, and her thoughts would call the far
  sidewalk shut.
- *The halo round the people as well*: two of them only look on, and make no noise.
- *Drawing the whole scene again in every step of the steam*: the people change about four times a second, the steam twenty.

**Left.** The two cars behind the barriers of a shut street (`closures/crashed_car`) are a drawing of their own and stay as they are; the works
fence and the crane are pull request #2765's.
