priority: now

# lilac-lemur — The siren lights of the police car and the fire truck after the photographs · filed 2026-12-22

**The player's words** (inbox #2661 in silky-bison), direct quote: "btw what happened to the firetruck and policecar siren lights? they now look very simple and not great. I remember them looking better? if not, have a look at the references"

**Read as:** the light bars of the fire truck and of the police car are modelled anew after the reference photographs, so that they read as siren lights.

**Their further words** (the playtest file is `docs/playtests/2026-12-22-fluffy-chipmunk.md`), said of
the first new bars of pull request #2678 and in this order. Of its three pictures, asked "Can you make
them out when they're small, and should the two sides take turns lighting up while the siren is on?",
direct quote: "so the blue then red police lights and the red only bar on the fire truck references are
from toys. the real fire truck has angled red lights that flash alternating (the animation is too
smooth -- since this is not a real flash we can do two frames and alternate between them). the real
police has the caret shape with alternating white and red and the sirens also alternate like this (I
gave you some references with light on -- I should have taken a video -- maybe I'll find some)"
(inbox #2681 in fluffy-chipmunk).

After footage of the real police cars, direct quote: "okay I looked at some footage -- seven lights in
a caret. 1white/blue 2red 3white 4red 5white 6red 7white/blue -- the outermost lights are alternating
between blue and white. lights turn on / off individually 4>3>5>2>6>1>7>4... while previous lights
still have an afterglow. the white/blue is alternating each cycle. then there are also two red lights
on the grill that flip left/right back and forth" (inbox #2681 in fluffy-chipmunk).

Then, told the order and the colors of the seven and that seven lights could blur together
on a car that small, direct quote: "we could simplify and do 5 only? blue/white red/white red
red/white blue/white -- if we keep alternating we will get the same color density" (inbox #2681 in
fluffy-chipmunk).

Then of the fire truck, told that it keeps its two alternating pictures unless they saw
something else in the footage, direct quote: "so firetruck has also two alternating red lights above
the regular forward facing lights. on the top there are four lights on each side diagonally and two in
the middle (we can simplify this, too). the four ones on the side are red white red white with white
in the innermost. the two in the middle are red. the middle ones just alternate while the outer 8 (1 2
3 4 m m 5 6 7 8) follow 5>7>4>2>6>8>3>1>5" (inbox #2681 in fluffy-chipmunk).

And the newest, from the same footage, direct quote: "at the back of a fire truck there are rear light
pairs on each side with red (outer) blue (inner) just alternating on both sides" (inbox #2681 in
fluffy-chipmunk).

**Read as:**
- The lights follow the real vehicles and not the toys.
- The police car's bar has five lamps in a caret, an arrow head pointing forward; the newest words
  hold over the seven, and over the first words' white and red with no blue.
- The fire truck has four red and white lamps a side on the cab's roof in a diagonal row, two red ones
  between them, and two red ones above the headlights, each with its own way of flashing; this holds
  over the two pictures of the first words, and it may be simplified.
- At its back the fire truck has a pair of lamps on each side, red outside and blue inside, which go
  by turns.
- Lamps that go by turns switch hard between two pictures with no fade, as the first of these words
  say; the afterglow of the police car's lamps is steps of brightness and no fade.
- Both vehicles' lamps flash in the game.
(The assistant's reading, not the player's words.)

**Their newest words, on the police car's lamps and on which truck** (the playtest file is
`docs/playtests/2026-12-23-spry-marten.md`), in the order said. Of clips of the five lamps coming on
one after another, direct quote: "re police car let the lights fade out so slow that they just turn off
completely before they get activated again"; of the slow fade, direct quote: "police -- can we try one
more thing? have two runs run in parallel (shifted by a half run) and adjust the fadeout accordingly
(so it just turns off before the next one starts)"; and of one run beside two at once, with a clip of
the fire truck's lights on the small drawn truck, direct quote: "parks look good. police Im towards B
but the video is stuttering. why is the fire truck modeled on the old model?" (all inbox #2698 in
spry-marten).

**Read as** (the assistant's reading, not the player's words):
- Each lamp of the police car's bar fades all the way and is dark just before it is lit again. This
  holds over the fade in steps read above.
- They lean to B: two runs at once at 0.1 s a turn, the second half a round behind the first. The clip
  they answered had A, one run, and C, two runs at 0.14 s a turn, the slower one they did not name. B
  is shown in a clip that runs evenly (pull request #2678), and their last word on it is open.
- The fire truck's lamps go on the large modelled truck, on the branch `art-the-larger-trucks-lamps`;
  no more work goes into the lamps of the old, small one.

**Context.** The police car drawn before the modelled one had a long flat strip of lamps along its roof. The modelled car has one block across the roof, half blue and half red (`docs/evidence/brisk-toad-blender-police-car-2026-12-14/`), and the larger fire truck one plain red block over its cab (`docs/evidence/brisk-toad-a-larger-fire-truck-2026-12-21/`). Neither flashes, and none did before. The photographs are `docs/reference/police-car-lights-flashing-01.jpg`, the other `police-car-*` and `toy-police-car-*`, `toy-fire-truck-front-*` and `fire-trucks-from-above-*`.

**Items.**
1. [light-bars-after-the-photographs.md](light-bars-after-the-photographs.md)
