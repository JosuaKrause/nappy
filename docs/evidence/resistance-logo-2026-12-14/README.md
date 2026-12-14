# Candidates for a sign of the resistance

Evidence for the player's idea that the resistance might need a logo (inbox #2273): five signs to choose from, each in chalk and
sprayed. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** Each of the five can be drawn by anybody in two to four strokes, and is told from the regime's emblem at the size the
game would show it. D, the closed eye, is the builder's pick.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. Daylight only.
Whether a sign reads was judged on these pictures by the builder alone. The likenesses are what the builder knows, with four short
web searches, and no search of registered marks.

## What is in the folder

- `sheet.png`: all five in every place, in the game's own pixels at twice the size on screen.
- `choose.png`: the five signs alone, for the choice.
- `a_ring_and_x.png` to `e_two_birds.png`: one page for each: large and clean beside the regime's emblem, at 60, 30 and 12 pixels,
  and in every place at the size on screen and enlarged.
- `a_ring_and_x.svg` to `e_two_birds.svg`: the strokes of each, and the drips the paint adds.
- `sheets.py`: makes the chalk and the paint from those strokes, and the sheets.

Footprint: 14 files, 1.0 MB.

## Making it again

Source revision: the walls, posters, tiles, people and scripts are the ones at `8506d561b8acb5d3989a93652bfe8eedba8bfa91`. The truck
is the first picture of `sides.png` in the evidence of the boxy delivery truck at `83e0b2d18ca0ea98a89dd4b3e202fff7b5f2bb8f`,
reachable through `refs/pull/2269/head`. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/resistance-logo-2026-12-14
git show 83e0b2d18ca0ea98a89dd4b3e202fff7b5f2bb8f:docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14/sides.png \
    > "$SCRATCH/sides.png"
uv run python $HERE/sheets.py --truck "$SCRATCH/sides.png" --scratch "$SCRATCH/renders" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures byte for byte.

## The five

**A, the ring and the X.** The chalk mark as the game has it, stroke for stroke. Three strokes. It reads at every size and says
nothing of this story: it is a mark on a place. Sprayed over a face or the emblem it reads as "forbidden", which is a message, though
not the resistance's own.

**B, the broken ring.** The regime's emblem with its ring forced apart at the top and its bar broken off short. Four strokes. The most
direct answer, and it needs the emblem beside it to be understood. At 12 pixels the gaps begin to close and it is the emblem again.

**C, the sprout.** The emblem's foot bar broken in two, with two unequal leaves coming up through the break. Three strokes. The one
that is recognized soonest at every size, and the one that says least about this city. Its likeness to a real party's sign (below)
speaks against it.

**D, the closed eye.** The lower half of the regime's ring, its bar left only as the middle lash. Four strokes, three of them dabs.
In a city that watches, an eye that is shut did not see anything; it is also a baby asleep, which is what every day is about, and it
says hush. Sprayed on the leader's poster it lies across his face like an eye somebody has closed. Wide and low, where the emblem is
tall and upright.

**E, the two birds.** A large one and a small one behind it, off the ground, where the emblem stands on a foot. Two strokes, the
fewest. It is a parent and a child, and the two names in the story are both birds, which nobody in the game says. In chalk and on a
clear wall it reads well. Over a poster it tangles with the picture, and at 12 pixels the small bird is a smudge.

| | strokes | 12 pixels of the game | over a poster | on the truck |
|---|---|---|---|---|
| A | 3 | reads | reads, as "forbidden" | reads |
| B | 4 | the gaps begin to close | reads beside the emblem, muddled on the face | reads |
| C | 3 | reads | hides the poster | reads |
| D | 4 | reads | reads | reads |
| E | 2 | the small bird is lost | tangled | reads |

At 12 pixels of the screen, drawn smooth, A, C and D are still themselves.

## What each comes near

None of the five is a sign of a hate group, a party or a religion as drawn. How near each comes to one:

- **A comes near three things.** Extinction Rebellion's sign is a ring with an X whose top and bottom are closed into an hourglass;
  this X has open ends and leans, and is still the same ring with the same letter. **Its cross is also less of an X than it seems**:
  the strokes meet at nearly a right angle and are turned about 35 degrees from upright, where a true X is turned 45, so it is a
  cross in a ring, turned. The ring with an upright cross is a hate symbol. In that one the arms reach the ring, here
  they do not, and nobody is likely to take one for the other, but it is the nearest of the five to a sign that must be avoided. And
  a ring with an X is a close button, and the traffic sign for no stopping.
- **B comes near the power button**, a ring open at the top with a bar in the gap; here the bar is at the foot. The resistance cuts
  the city's power on the last night, so the likeness hints at something the game never says. With its foot it has a little of the
  omega, which draft resisters in the United States used from 1967 under the name The Resistance. It is not a letter, though the
  emblem it answers is close to phi.
- **C comes near a real party.** Two leaves on a stem are the election symbol of the AIADMK in Tamil Nadu. Theirs has no broken bar, but two leaves are what both are known by. Sprouts and leaves are also used by green parties and on organic food.
- **D comes near no movement the builder knows, and one search found none.** It looks like the button that hides a password and like
  the signs of makeup shops.
- **E comes near no movement the builder knows, and one search found none with two birds.** One bird in flight is the sign of the
  Liberal Democrats in Britain. Drawn with straight wings it would become two letters V, and a V was chalked on walls against the
  occupation in the Second World War; the wings must stay round.

None has an arrow, and none uses red, amber or blue, which each mean something in the game.

## The pick: D, the closed eye

It is the only one that both answers the emblem and says something of this story, and it holds at 12 pixels, on the truck and over both
posters. What speaks against it: four strokes and not two or three, and somebody who does not see an eye sees a comb. E is the second
choice, for its two strokes and its meaning; it would want a bare wall.

## What it would mean for the chalk mark

The player decides between two ways:

- **The chalk mark stays as it is, and the new sign is only sprayed.** Nothing in the game's alleys changes, and the graffiti can never
  be taken for a mark that gives a task. The resistance then has two signs, and A's likenesses stay in the game.
- **The chalk mark becomes the new sign.** Somebody who has touched one in an alley then knows who sprayed the wall, and A's
  likenesses are gone. `chalk_mark.svg` and `chalk_mark_touched.svg` are drawn anew, and with them the thought bubble that shows the
  mark. The same sign then means "touch me" in an alley and nothing on a wall, so only the chalk, its white and its place tell the two
  apart, and no spraying may go into an alley.

The builder would change the mark, if D is chosen: one sign is what makes it a logo.

## How it is drawn

- **The chalk** has the color, strength and line of today's mark and is as large. The game draws its mark on the alley's floor, though
  the story speaks of a wall, so both are shown.
- **The paint** is the pink of the sprayed truck, with a faint edge and a few drips. The color is no part of the proposal. It stays clear
  of red, amber and blue.
- **The sizes**: as large as the place takes. On a ground floor that is 25 pixels high, between the window above and the stone
  foot of the wall; on the truck's side it is 18.

## Tried and left

- An arc over a dot, a head under a pram's hood, two strokes: turned over it is the Arabic letter nun, which was sprayed on the houses
  of Christians in Mosul in 2014.
- Two arcs, one inside the other, a parent bent over a child: the game's own sign for noise, and the sign for a wireless network.
- A key, from the emblem's ring and bar: a real movement's sign, and it would give away the station's key.
- An anchor, from the emblem upside down: the sign of the Polish underground in the Second World War.
- For B: the ring opened to one side only, which read as a trident or the letter psi; the ring cut in two halves side by side, which
  read as a coffee bean; the ring with its ends rolled outward, a vase.
- For D: a deeper arc with longer lashes, which read as a horned animal's head.
- For E: a drip from the large bird's middle, which joined it to the small one.

## Not tried

- Any of it in a run of the game; the colder light of the later days; dusk.
- The sign on the notices with pale paper, the rules and the curfew.
- Another color of paint. More than one tag on a wall, or a hand that writes it worse.
