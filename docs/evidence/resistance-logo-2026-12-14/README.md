# The three signs the resistance sprays

Evidence for the resistance's graffiti (inbox #2273): the sprout, the closed eye and the two birds, which the player chose, sprayed on
a building, over two of the regime's posters and on the delivery truck. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** Each of the three can be drawn by anybody in a few strokes, and at the size the game would show it is told from the
regime's emblem and from the others.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. Daylight only.
How well a sign reads was judged on these pictures by the builder and one reviewer, and by nobody at play. The likenesses are what
the two know, with a few short web searches, and no search of registered marks.

## What the player decided

All of it in inbox #2273. First: "the graffiti on the van doesn't necessarily read as graffiti. let's think about what people would tag
anyway", and "maybe we need a logo for the resistance". Five candidates were drawn. On the ring with the X, which is the chalk mark of a
task today: "the ring and the x might be confusing as graffiti since we already use it for the task marker. unless that graffiti is
only used to guide the player to objectives I would say let's leave it out". Then, told that it comes near a hate symbol, the cross in a
ring: "let's not use that then. okay so we need to come up with a new chalk mark as well? graffitis we can use multiple versions. the
sprout, birds, and eye I like. for the van maybe scale it down a tad".

**Read as** (the orchestrator's reading, open to the player's correction):

- The three signs are the resistance's graffiti, side by side. There is no single logo.
- The regime's emblem with its ring broken open is not among the ones they named, so it is not taken.
- The ring with the X goes as graffiti and as the chalk mark. What marks a task stays a sign of its own, apart from the graffiti, and a
  new one is drawn in a pull request of its own.
- What was turned down is under "Tried and left", with its verdict.
- On the truck the signs are four fifths of the size they were first shown at.

## What is in the folder

- `sheet_4.png`: the three in every place, in the game's own pixels at twice the size on screen.
- `sprout.png`, `closed_eye.png`, `two_birds.png`: one page for each: large and clean beside the regime's emblem, at 60, 30 and 12
  pixels, and in every place at the size on screen and enlarged.
- `closed_eye_first_and_second.png`: the closed eye's first drawing and the one taken. Over the posters both stand at the same height,
  three pixels above where the first one was first sprayed.
- `sheet_2.png`: the candidates as they were put before the player, the ones turned down among them, at the first size on
  the truck. A is the ring with the X, A2 its safer drawing, B the broken ring, C the sprout, D the closed eye, E the two birds.
- The `.svg` files: the strokes of each, and the drips the paint adds. `closed_eye_first.svg` is the eye's first drawing;
  `b_broken_ring.svg` and `a2_true_x.svg` are turned down.
- `sheets.py`: makes the paint from the strokes of the three, and every sheet but `sheet_2.png`.

Footprint: 14 files, 0.8 MB.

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

Two runs into empty folders wrote the same pictures byte for byte. `sheet_2.png` was made by the `sheets.py` of
`36e637e5525ea796b32b61ad036796af0e28bf10`, reachable through `refs/pull/2276/head`.

## The three

**The sprout.** The foot bar of the regime's emblem broken in two, with two unequal leaves coming up through the break. Three strokes.
It is recognized soonest.

**The closed eye.** The lower half of the emblem's ring, shut, with lashes. In a city that watches, an eye that is shut did not see
anything; it is also a baby asleep, which is what every day is about, and it says hush. Five strokes, four of them dabs.

**The two birds.** A large one and a small one behind it, off the ground, where the emblem stands on a foot. Two strokes. It is a
parent and a child, and the two names in the story are both birds, which nobody in the game says.

| | strokes | 12 pixels of the game | over the emblem | over the leader | on a wall and the truck |
|---|---|---|---|---|---|
| the sprout | 3 | reads | hides the emblem | hides the face | reads |
| the closed eye | 5 | a thick bar with four stubs; an eye to somebody who knows it | reads, with the emblem's bar between two lashes | reads, and hides his own eyes | reads |
| the two birds | 2 | the small bird is lost | tangled | tangled | reads |

So the birds are best on a bare wall or the truck, and the eye is the one for the posters.

**Which closed eye.** The player said they like the eye, and both drawings were on the pull request by then; which one they meant is not said. The second is taken here, for
three reasons, all to be seen in `closed_eye_first_and_second.png`: the first one's middle lash lies on the emblem's bar, so that the two
join; its thin lid does not cover the leader's eyes; and at 12 pixels it is a flat bar with three stubs. If the player means the first,
its drawing is here.

## What each comes near

- **The sprout comes near a real party's sign.** Two leaves on a stem are the election symbol of the AIADMK in Tamil Nadu. Theirs has no
  broken bar, but two leaves are what both are known by. Sprouts and leaves are also used by green parties and on organic food.
- **The closed eye comes near no movement, party or religion that the builder or the reviewer knows**, and a search by each found none.
  It looks like the button that hides a password and like the signs of makeup shops. Turned over it is a rising sun, an arc with rays
  standing on it, which is the election symbol of the DMK in Tamil Nadu and a sign of parties elsewhere, and it is an open eye's upper
  lid, the opposite of what it is to say. It should never be drawn upside down.
- **The two birds come near two parties' signs.** The nearest is the Partido Popular's, one of the two largest in Spain: a gull in flight
  with spread wings, in a few sweeps. The Liberal Democrats' in Britain is a bird in flight too. Each has one bird, and here there are
  two, a large and a small, which is what this sign is known by. With straight wings it would become two letters V, and a V was chalked
  on walls against the occupation in the Second World War; the wings must stay round.

None has an arrow, and none uses red, amber or blue, which each mean something in the game.

## How they are drawn

- **The paint** is a pink, brighter than the one on the sprayed truck of the truck's own evidence, with a faint edge and a few drips. It
  stays clear of red, amber and blue. It is not the last word on color ("What is left").
- **The sizes**: on a ground floor up to 25 pixels high, between the window above and the stone foot of the wall; over a poster up to 23;
  on the truck's side up to 14 high and 19 wide, with the truck's blue-gray left on all sides.
- The eye is sprayed three pixels above the middle of a poster, the other two in the middle.

## What is left

- **Where they go, how many, and from which day** is the entry amber-plover's (graffiti that grows with each task done for the
  resistance), and so is putting them into the game on walls and posters. The sprayed truck is the entry quiet-bunny's.
- **Two colors.** The player asks for "different two color versions (use the same approach as with coloring cars). graffitis with outlines
  like the original one on the van and then two color pairs", "for variety", and "the color droops can come from each color in multiple
  places just make the inner color droop draw over the outer one" (inbox #2273). The pictures here are the shapes in one color.
- **A new chalk mark** for the tasks, in a pull request of its own.

## Tried and left

Shown to the player, in `sheet_2.png`:

- **The ring with the X** (A), today's chalk mark, whose drawing is `art/props/chalk_mark.svg` at the source revision above. Turned
  down by the player, as graffiti because it already marks a task, and then altogether because it comes near a hate symbol: the cross
  in a ring that white supremacists use. Its strokes meet at nearly a right angle, and one of them touches the ring. It also comes
  near Extinction Rebellion's sign, the traffic sign for no stopping and a close button, and over a face or the emblem it reads as
  "forbidden".
- **The ring with a true X** (A2, `a2_true_x.svg`), drawn to leave that symbol: two equal strokes that lean 45 degrees and end well
  short of the ring. Turned down with the ring and the X, which the player gave up altogether. It comes nearer to no stopping and the
  close button, and as near to Extinction Rebellion.
- **The broken ring** (B, `b_broken_ring.svg`), the regime's emblem with its ring forced apart at the top and its bar broken off short.
  Not among the ones the player named. It needs the emblem beside it to be understood, and over a poster it doubles the emblem and
  muddles the face. It comes near the power button, the sign for female, the omega that draft resisters in the United States used from
  1967, and the letters phi and psi. Its ring opened to one side only read as a trident, cut in two halves as a coffee bean, and with
  its ends rolled outward as a vase.

Left before the player saw them, or as a drawing of one of the three:

- An arc over a dot, a head under a pram's hood, two strokes: turned over it is the Arabic letter nun, which was sprayed on the houses
  of Christians in Mosul in 2014.
- Two arcs, one inside the other, a parent bent over a child: the game's own sign for noise, and the sign for a wireless network.
- A key, from the emblem's ring and bar: a real movement's sign, and it would give away the station's key.
- An anchor, from the emblem upside down: the sign of the Polish underground in the Second World War.
- For the closed eye: the first drawing (above); a deeper arc with longer lashes, which read as a horned animal's head; two lashes, a
  stool; lashes swept to one side, which read less as an eye and more as a torn comb.
- For the two birds: a drip from the large bird's middle, which joined it to the small one.

## Not tried

- Any of it in a run of the game; the colder light of the later days; dusk.
- The signs on the notices with pale paper, the rules and the curfew.
- Another color of paint. Two signs on one wall, or a hand that sprays them worse.
