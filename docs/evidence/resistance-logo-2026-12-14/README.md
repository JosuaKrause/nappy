# Candidates for a sign of the resistance

Evidence for the player's idea that the resistance may need a logo (inbox #2273): five signs to choose from, each in chalk and
sprayed, the first of them drawn two ways. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** Each can be drawn by anybody in a few strokes, and at the size the game would show it is told from the regime's emblem
and from the others. D, the closed eye, is the builder's pick. If the chalk mark stays, A2 is the safer drawing of it.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. Daylight only.
Whether a sign reads was judged on these pictures by the builder and one reviewer, and by nobody at play. The likenesses are what
the two know, with a few short web searches, and no search of registered marks.

## What is in the folder

- `sheet_2.png`: all of them in every place, in the game's own pixels at twice the size on screen.
- `choose_2.png`: the signs alone, for the choice.
- `a_ring_and_x.png`, `a2_true_x.png`, `b_broken_ring.png`, `c_sprout.png`, `d_closed_eye_2.png`, `e_two_birds.png`: one page for
  each: large and clean beside the regime's emblem, at 60, 30 and 12 pixels, and in every place at the size on screen and enlarged.
- `d_first_and_second.png`: the closed eye as it was first drawn and as it is proposed.
- The `.svg` files: the strokes of each, and the drips the paint adds. `d_closed_eye.svg` is the eye's first drawing.
- `sheets.py`: makes the chalk and the paint from those strokes, and the sheets.

Footprint: 18 files, 1.3 MB.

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

**A2, the ring and a true X.** A with its X set right: two equal strokes that lean 45 degrees, cross in the middle of the ring and end
well short of it, in chalk and with the paint's faint edge. Three strokes. It is here because of what A comes near (below). It says no
more than A does, and looks more like a button.

**B, the broken ring.** The regime's emblem with its ring forced apart at the top and its bar broken off short. Four strokes. The most
direct answer, and it needs the emblem beside it to be understood.

**C, the sprout.** The emblem's foot bar broken in two, with two unequal leaves coming up through the break. Three strokes. The one
that is recognized soonest, and the one that says least about this city.

**D, the closed eye.** The lower half of the regime's ring, shut, with lashes. In a city that watches, an eye that is shut did not see
anything; it is also a baby asleep, which is what every day is about, and it says hush. It is wide and low, where the emblem is tall
and upright. Five strokes, four of them dabs, the most of all.

**E, the two birds.** A large one and a small one behind it, off the ground, where the emblem stands on a foot. Two strokes, the
fewest. It is a parent and a child, and the two names in the story are both birds, which nobody in the game says.

| | strokes | 12 pixels of the game | over the emblem | over the leader | on a wall and the truck |
|---|---|---|---|---|---|
| A | 3 | reads | reads, as "forbidden" | reads, as "forbidden" | reads |
| A2 | 3 | reads, its X a small blot | reads, as "forbidden" | reads, as "forbidden" | reads |
| B | 4 | the gaps begin to close | doubles the emblem | muddled | reads |
| C | 3 | reads | hides the emblem | hides the face | reads |
| D | 5 | a thick bar with four stubs; an eye to somebody who knows it | reads, with the emblem's bar between two lashes | reads, and hides his own eyes | reads |
| E | 2 | the small bird is lost | tangled | tangled | reads |

**The closed eye is drawn a second time** (`d_first_and_second.png`). The first had a thin lid and three lashes. At 12 pixels it was a
flat bar with three stubs, its middle lash lay on the emblem's bar so that the two joined, and it was sprayed across the leader's nose
and mouth, where it read as a mustache. The second has a lid that is thick in the middle and four lashes, so none lies on the bar, and
is sprayed three pixels higher, across his eyes. It is better in all three, and at 12 pixels it is still not plain. Fewer lashes were
tried: two, however long, read as a stool.

## What each comes near

- **A, and so the chalk mark in the game today, comes near a hate symbol**: the cross in a ring that white supremacists use. Its two
  strokes meet at nearly a right angle and are turned about 35 degrees from upright, where a true X is turned 45. **The long stroke
  touches the ring at its upper right end, and its other end stops less than a pixel short**; sprayed, that end closes too. Clear ends
  would not be enough by themselves, since that symbol is also drawn as a cross only surrounded by a ring. What is left to tell the two
  apart is the turn, the unequal strokes and the crossing beside the middle, and a hand that draws it a little straighter loses the
  first. It also comes near Extinction Rebellion's sign, a ring with an X closed at top and bottom, the traffic sign for no stopping,
  and a close button.
- **A2 leaves the cross in a ring**: it is an X and nothing stands upright in it. It comes nearer to no stopping and to the close
  button than A does, and as near to Extinction Rebellion. **If the chalk mark stays, this is the safer drawing of it, whichever sign is
  picked for the walls.** `chalk_mark.svg` and `chalk_mark_touched.svg` would both need it.
- **B comes near the power button**, a ring open at the top with a bar in the gap; here the bar is at the foot. The resistance cuts
  the city's power on the last night, so the likeness hints at something the game never says. It also comes near the sign for female,
  a ring on a stem with a bar, which the women's movement uses, often with something inside the ring; here the bar is at the end of the
  stem and not across it, and the ring is open. It has a little of the omega, which draft resisters in the United States used from 1967
  under the name The Resistance, and of the letters phi and psi.
- **C comes near a real party's sign.** Two leaves on a stem are the election symbol of the AIADMK in Tamil Nadu. Theirs has no broken
  bar, but two leaves are what both are known by, and that speaks against it. Sprouts and leaves are also used by green parties and on
  organic food.
- **D comes near no movement, party or religion that the builder or the reviewer knows**, and a search by each found none. It looks like
  the button that hides a password and like the signs of makeup shops. **Turned over it is a rising sun**, an arc with rays standing on it, which is
  the election symbol of the DMK in Tamil Nadu and a sign of parties elsewhere, and it is an open eye's upper lid, the opposite of what
  it is to say. On a wall or a truck it is seen one way up. The chalk mark lies on the alley's floor, and the game never turns it.
- **E comes near two parties' signs**, and that speaks against it as it does against C. The nearest is the Partido Popular's, one of the
  two largest in Spain: a gull in flight with spread wings, in a few sweeps. The Liberal Democrats' in Britain is a bird in flight
  too. Each has one bird, and here there are two, a large and a small, which is what this sign is known by; that is why it is still
  offered. With straight wings it would become two letters V, and a V was chalked on walls against the occupation in the Second World
  War; the wings must stay round.

None has an arrow, and none uses red, amber or blue, which each mean something in the game.

## The pick: D, the closed eye

It answers the emblem, says something of this story, and is the one that comes near no real movement as drawn. On walls, on the
truck and over both posters it reads. **What speaks against it**: it is not plain at 12 pixels, it takes five strokes where two or three were
wanted, turned over it is a rising sun, and somebody who does not see an eye sees a comb. E is the second choice, for its two strokes
and its meaning; it needs a bare wall, and it has the two parties' birds beside it.

**No new sign is an answer too.** The player said "maybe". The graffiti can be made of other things people would tag: the emblem crossed
out, the leader with horns.

## What it would mean for the chalk mark

**If A or A2 is picked, the question falls away**: the mark is the sign. The cost is that the ring and X that gives a task in an alley
is then also on walls, posters and trucks, where it gives nothing, and the entry amber-plover (graffiti that grows with the
resistance's tasks) says that graffiti must not be mistaken for the chalk mark.

**If B, C, D or E is picked**, the player decides between two ways:

- **The chalk mark stays, and the new sign is only sprayed.** The graffiti can then not be taken for a mark that gives a task. The
  resistance has two signs, and what A comes near stays in the game unless the mark is drawn as A2.
- **The chalk mark becomes the new sign.** Somebody who has touched one in an alley then knows who sprayed the wall, and what A comes
  near is gone. `chalk_mark.svg` and `chalk_mark_touched.svg` are drawn anew, and with them the thought bubble that shows the mark. The
  cost is the one above: one sign means "touch me" in an alley and nothing on a wall, so only the chalk, its white and its place tell
  the two apart, and no spraying may go into an alley.

The builder would change the mark, if D is chosen: one sign is what makes it a logo.

**If there is no new sign**, the mark stays, and A2 is the drawing to take.

## How it is drawn

- **The chalk** has the color, strength and line of today's mark and is as large. The game draws its mark on the alley's floor, though
  the story speaks of a wall, so both are shown.
- **The paint** is a pink, brighter than the sprayed truck's, with a faint edge and a few drips. The color is no part of the proposal. It stays clear
  of red, amber and blue.
- **The sizes**: as large as the place takes. On a ground floor that is 25 pixels high, between the window above and the stone
  foot of the wall; on the truck's side it is 18. The eye is sprayed three pixels above the middle of a poster, every other sign in the middle.

## Tried and left

- An arc over a dot, a head under a pram's hood, two strokes: turned over it is the Arabic letter nun, which was sprayed on the houses
  of Christians in Mosul in 2014.
- Two arcs, one inside the other, a parent bent over a child: the game's own sign for noise, and the sign for a wireless network.
- A key, from the emblem's ring and bar: a real movement's sign, and it would give away the station's key.
- An anchor, from the emblem upside down: the sign of the Polish underground in the Second World War.
- For B: the ring opened to one side only, which read as a trident or the letter psi; the ring cut in two halves side by side, which
  read as a coffee bean; the ring with its ends rolled outward, a vase.
- For D: the first drawing (above); a deeper arc with longer lashes, which read as a horned animal's head; two lashes, a stool;
  lashes swept to one side, which read less as an eye and more as a torn comb.
- For E: a drip from the large bird's middle, which joined it to the small one.

## Not tried

- Any of it in a run of the game; the colder light of the later days; dusk.
- The sign on the notices with pale paper, the rules and the curfew.
- Another color of paint. More than one tag on a wall, or a hand that writes it worse.
