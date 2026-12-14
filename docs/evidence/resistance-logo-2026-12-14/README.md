# Candidates for a sign the resistance sprays, and its chalk mark drawn safer

Evidence for the player's idea that the resistance may need a logo (inbox #2273): four signs to choose from, B to E, sprayed as
graffiti. Beside them, as a question of its own, the chalk mark that gives her a task, drawn safer. Nothing here is in the game, in
`art/` or on an atlas page.

**Claim.** Each of the four can be drawn by anybody in a few strokes, and at the size the game would show it is told from the
regime's emblem, from the chalk mark and from the others. D, the closed eye, is the builder's pick. The safer chalk mark no longer
holds a cross in a ring.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. Daylight only.
Whether a sign reads was judged on these pictures by the builder and one reviewer, and by nobody at play. The likenesses are what
the two know, with a few short web searches, and no search of registered marks.

## What is in the folder

- `sheet_3.png`: the four sprayed in every place, in the game's own pixels at twice the size on screen.
- `choose_3.png`: the four signs alone, for the choice.
- `b_broken_ring.png`, `c_sprout.png`, `d_closed_eye_2.png`, `e_two_birds.png`: one page for each: large and clean beside the regime's
  emblem, at 60, 30 and 12 pixels, and in every place at the size on screen and enlarged. They show the sign in chalk too, which
  tells how it comes out of a quick hand; it is not proposed for the alleys, whose sign is the mark of a task.
- `chalk_mark_today_and_safer.png`: the chalk mark as it is and drawn safer, in chalk on the alley's wall and floor.
- `d_first_and_second.png`: the closed eye as it was first drawn and as it is proposed.
- The `.svg` files: the strokes of each, and the drips the paint adds to a sprayed one. `d_closed_eye.svg` is the eye's first drawing.
- `sheets.py`: makes the chalk and the paint from those strokes, and the sheets.

Footprint: 17 files, 1.0 MB.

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

## What the player has decided

On the ring and the X, which was the first candidate, A: "the ring and the x might be confusing as graffiti since we already use it
for the task marker. unless that graffiti is only used to guide the player to objectives I would say let's leave it out" (inbox
#2273). So it is not sprayed, and there is no A among the candidates; B to E keep their letters.

**By the same reason the sprayed sign and the mark of a task stay two signs**, and the chalk mark does not become the new sign. That
is the orchestrator's reading of those words, open to the player's correction: graffiti shows that the resistance exists and does not
lead to a task, so one sign for both would confuse in the same way.

## The four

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
  it is to say. On a wall or a truck it is seen one way up.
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

## The chalk mark, drawn safer

A question of its own, whichever sign is picked and if none is: does the mark of a task keep today's drawing?

**As it is drawn today it comes near a hate symbol**, the cross in a ring that white supremacists use. Its two strokes meet at nearly
a right angle and are turned about 35 degrees from upright, where a true X is turned 45. **The long stroke ends less than half a pixel
short of the ring at its upper right, and is drawn joined to it; its other end stops a pixel short.** Clear ends would not be
enough by themselves, since that symbol is also drawn as a cross only surrounded by a ring. What is left to tell the two apart is the
turn, the unequal strokes and the crossing beside the middle, and a hand that draws it a little straighter loses the first. It also
comes near Extinction Rebellion's sign, a ring with an X closed at top and bottom, the traffic sign for no stopping, and a close
button.

**The safer drawing** has two equal strokes that lean 45 degrees, cross in the middle of the ring and end well short of it, in the
same chalk and at the same size. Nothing stands upright in it, so there is no cross in the ring. It comes nearer to no stopping and to
the close button than today's, as near to Extinction Rebellion, and looks less drawn by hand. The builder would take it. The mark's two
pictures, `chalk_mark.svg` and `chalk_mark_touched.svg`, would both need it; where she has touched it, and in the thought bubble that
shows it, it is not drawn here.

## How it is drawn

- **The chalk** of the mark has the color, strength and line of today's mark and is as large. The game draws its mark on the alley's floor, though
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
