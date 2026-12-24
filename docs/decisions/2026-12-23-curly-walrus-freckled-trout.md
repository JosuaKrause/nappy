# curly-walrus — The restaurant's guests and waiter and the market stall's seller move · 2026-12-24

What was left of step 1 of the entry's order. The player saw the restaurant's motion in a clip of its models, was asked
whether it is the right amount and whether the stall and the restaurant go in like this, and said "restaurant looks good"
(inbox #2752 in calm-gecko). The clips of the running game are in
[the evidence folder](../evidence/curly-walrus-the-guests-the-waiter-and-the-seller-move-2026-12-24/).

**What is built.**

- **Everybody is a run of pictures of their own, laid on the picture of the empty place** (`SidewalkPeople`), as the workers of
  the dug-up sidewalk are: one picture each 100 ms of a round of eight seconds, the poses and times of the approved clip.
- **One class says which picture shows when, for the workers, the guests, the waiter and the seller** (`PlacePerson`), and what
  fills a sidewalk says who is there (`SidewalkFilling.Picture.people()`), so the drawing asks no row by its name.
- **Each place has a clock of its own**, which a paused game stops, and each table begins somewhere else in the round.
- **The place's one long shadow stays**, with everybody at rest in it, as in the approved clip.
- **What the thing stops, its ground, its noise, its warning and its place in the drawing order are untouched.** The badge and
  the thought bubble show a picture with everybody in it, the one they had.
- The people's page is held on every day like the scene's own, so nothing is loaded in play.

**The count, made before a picture was rendered.** 299 different steps on a restaurant's sidewalk across, 194 on one
of a street running up, 41 for a seller.

| Way | Pictures | In memory |
|---|---|---|
| Everybody apart, shared by the two sidewalks of a street (built) | 682 | 2.1 MB |
| Everybody apart, each sidewalk its own | 1150 | about 3.5 MB |
| The whole place a picture a step | 484 | about 28 MB |

The empty places and the two pictures with everybody add under 0.2 MB to the scenes' page.

**What the sharing costs the picture.** Laid on the empty place, the people are the whole render of the same moment but for 16
to 39 pixels where two people touch, and for about 110 half-covered outline pixels on the lower sidewalk, where a fence stands
behind people whose pictures were made before bare ground; at the game's size and three times as large no difference is seen.
The left sidewalk's waiter has pictures of his own: a chair hides his foot on the right one, and with those pictures his leg
ended in the air.

**What it costs a tick.** `tests/probes/curly_walrus_place_people_cost.gd`, twelve of a kind in the world at once, no crowd, no
window, the best of five runs each beside main at d8fa8a9e022f34fd3db055c423fb3a57972cb737: a restaurant 0.20 ms against
0.15, a stall 0.18 against 0.14. The review's run of twelve restaurants, on a heavily loaded machine, gave about 0.48 ms
each against 0.31 on main. These figures are noisy: both say that a place with people costs more a tick than a still one,
for ten redraws a second, and how much more is not settled.

**Choices open to the player's overturn.**

- **The stall's seller moves too**: he takes two pieces of fruit, bags them and looks round. His motion was shown beside the
  restaurant's and not answered. The alternative is that he stands still.
- **The two sidewalks of a street show the same guests**, as their models do.

**Tried and rejected.**

- Steps cut out of the whole place with everybody else at rest, as the models' own script makes them: where an arm or a head
  leaves bare ground, a picture laid on top cannot take the old one away.

**Not built.** The width of an alley is still worked out in two places of the seal planner, which this change does not touch.
