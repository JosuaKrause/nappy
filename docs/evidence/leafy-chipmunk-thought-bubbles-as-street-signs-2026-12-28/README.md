# leafy-chipmunk — the thought bubbles as street signs, sharp, small and blurred · 2026-12-28

**What it shows:** the drawings of the thought bubbles and of the sign at the screen's edge proposed for the game in Rust, each bubble alone on a plain light ground and a
plain dark one. In each picture, from left to right: sharp; in the pixels of the smallest phone, enlarged; blurred as a glance.
Nothing in the game draws them yet.

**Its limits:** a bubble here is a mockup put together by `compose.py`, not a picture of the running game. That a drawing reads
is the drawer's own judgment, and nobody who had not seen the drawings was asked.

**How:** at the repository's root, `draw.py` writes the signs `art/ui/thought_*.svg` and the two clouds, and `compose.py OUT` puts
them into bubbles. `tools/svg-preview.sh --out RAW --scale 3.25 --png OUT/*.svg` paints those as a phone 390 CSS px high shows them
(3 pixels to a CSS px), and `tools/glance_sheet.py --out SHEETS RAW/*.png`, whose help and header say what small and blurred
are, lays each one out.

**What the signs follow:** the chalk mark's brown square with its white border follows the US manual of road signs (MUTCD 2009,
section 2M.04 and figures 2M-4 and 2M-5, https://mutcd.fhwa.dot.gov/htm/2009/part2/part2m.htm), whose designs are in the public
domain. Every figure is drawn for this set and none is copied.

**The table of German signs**, https://de.wikipedia.org/wiki/Bildtafel_der_Verkehrszeichen_in_der_Bundesrepublik_Deutschland_seit_2017,
is the player's reference for the symbols alone: "Keep the old style and colors that you already have. The references I have are
meant for the symbols" (12-28). So which figure it is, its stance and how it is simplified come from there; the signs' shape, rim,
grounds, colors, lines and cloud are the set's. No file of the table is in the repository. Leaned on, each marked public domain at
Wikimedia Commons:

- Zeichen 136-20, children: the kids.
- Zeichen 138-10, a bicycle: the biker.
- Sinnbild Fußgänger, a walker: the one in the open door takes his stance, long straight legs wide apart and arms off the body.
- Sinnbild LKW and Wohnmobil (Sinnbild nach § 39 StVO), vehicles: the loud van is one body with its window cut out and its
  wheels set off from it.

The other open ones were held against the table and keep their symbols. Cross the street: Zeichen 350-10, 101-11 and 293 and Sinnbild
Fußgängerüberweg show a walker alone over the stripes, and she with the stroller is the player's choice. The chalk mark: Zeichen
386.1 is brown with a white border, as ours is, and holds words; the table has no paper boat. The pigeons: the table has no bird.

**The dog and the loud machine, asked for:** "https://en.wikipedia.org/wiki/Road_signs_in_the_United_States RS-017 for the leash dog
shape. For the loud noise use a loudspeaker with arc lines not perpendicular straight lines" (inbox #3062). RS-017 is "Pets on leash"
of the US manual; its file at Wikimedia Commons, "MUTCD RS-017.svg", is marked public domain and is not in the repository. Taken over:
the dog stands from the side, blocky, head and snout one raised wedge, a short tail, three legs, the leash up from its neck.
`the-dog-that-barks.webp` is the dog the man walks; `the-loose-dog.webp` is the same dog without the leash and with no arrow, since
that thought is to keep away.

What gave way so that leash and sound strokes both fit: the leash stands steeper than on the sign, because at the sign's slant it is
short and looks like a second ear; the gap at the collar is closed, because it is lost when small; the tail points up. The loudspeaker
has two arcs: with three, the outer one ran into the rim and the inner one into the loudspeaker.

**Straight strokes or arcs, asked and answered:** "No don't change the lines of the shouting man. The straight lines are to indicate
shouting/a clear source. The arcs are general noise" (inbox #3062). That is the rule of the set: straight strokes say that somebody or
something shouts or barks, a clear source; arcs say general noise. The shouting man, the dogs and the honking crash have strokes; the
loudspeaker and the van have arcs.

**The loud van, asked for:** "You can try arcs above the truck" (inbox #3062). Its two arcs are the loudspeaker's, open upward over the
roof; the outer one reaches 25 degrees to either side and not 37, since the triangle narrows there. With nothing in front of it the
van is half as long again as the one with strokes was, and lower, since the arcs take the height. Blurred it is a van with something over it.

**The dogs, three to choose from:** A, `the-dog-that-barks.webp` and `the-loose-dog.webp`, as described above. B, the same names with
`-b`: the dog larger, its legs `LINE` wide as any leg of the set, the strokes close before its mouth. It gives up little size to the
strokes and still smears with the leash on. C, with `-c`: larger still, without strokes, so that nothing says it barks. Blurred, C is the
one that reads as a dog at once, on the leash and off it. The triangle's slope at the rump sets the limit for both.

**The loud people's head, two to choose from:** A, `people-who-are-loud.webp`, the head that stands in the player's choice. B,
`people-who-are-loud-b.webp`: the head as large as the space between the ear defenders and narrower at the chin, with the ear defenders
1.3 px further out on either side to leave a gap. Blurred, B is a head with something round it, and A a dot under a bow. A
head behind the ear defenders, touching them, was tried and dropped: it blurs into one dark lump.

**The loud people, asked and answered:** three drawings were shown for whatever people are loud: A, a
head with ear defenders over a strip of shoulders; D, two people face to face; E, two speech bubbles. The player: "Loud people A is
best but remove the torso and move everything a bit down" (inbox #3062). So `people-who-are-loud.webp` shows A's head and ear
defenders as they were, without the shoulders and 3 of the drawing's units (2.75 px in the world) lower, which puts their middle
at the middle of the white triangle. A bit of neck was tried and left out: blurred, it joins the head to the rim. A as it was
shown, D and E are in 740cc0e14817344f9f3e1e90069a319498ac5eee. The sign is for the cafe tables and the protest; the schoolchildren have their own.

**The kids and the biker, asked for:** "Zeichen 138-10 for the biker" and "Zeichen 136-20 for the kids" (inbox #3062).
`the-kids.webp` is the schoolchildren's and holds no arrow, since that thought is to keep away; `the-biker.webp` is for the cyclist
on the sidewalk, who raises no thought in either game yet. The bicycle stands alone, as on the sign. Its wheels are left empty: with
the fork and the frame drawn to the hubs, as on the sign, each wheel blurs into one gray lump. The frame has no upper tube, since at
the set's line width it closes the frame when small.

**The warning at the screen's edge, asked for:** "You can use 101 stvo for the warning exclamation mark for incoming objects", "Not in
a thought bubble but at the screen edge", and of the red-rimmed one shown first: "The off screen warning sign. Can you show two
variations. Yellow warning exclamation mark (either with lines only or solid yellow with black exclamation) and the version that is
currently in game. Showing what is coming should also be a pictogram and not the in-game graphic" (inbox #3062). So there are three,
each with the pictogram of what comes, turned the way it comes:

- **A1**, `edge-a1-*.webp`: the sign in yellow lines, open inside, with a dark edge along every line, without which yellow is lost on
  the light sidewalk.
- **A2**, `edge-a2-*.webp`: the same sign solid yellow with a black mark and a black line inside its edge, as US warning signs have one.
- **B**, `edge-b-*.webp`: the badge as `game/crates/screens/src/badges.rs` draws it today, by its own numbers: the dark round, its
  colored ring and pointer, the meters. The pictogram takes the place of the thing's picture, as large as that is, and is white, since
  black is lost on the dark round.

In A1 and A2 the sign is as large as a red one in a bubble, 60 by 55 px of the world with its edge, where the badge is a round of 25,
and the pictogram stands beside it on a white plate. **Today the badge is amber where the thing costs her and dark red where it ends
the day. B keeps that; in A the sign is yellow for both, and the pointer and the plate of the meters carry the two colors.** The fire
truck costs her (`fire_truck` in `game/crates/rows/src/catalogue_rows.rs`) and is amber, the robber ends the day and is dark red.

Each is laid at the place the badge has today, over stills of the new game: a phone of 844 by 390 CSS px held across, and the same phone
held upright, where the game lies on its side as it does today. A fire truck comes down the road and a robber along the sidewalk.
`edge-??-alone.webp` and `edge-b-alone.webp` are the warnings alone on the two plain grounds. Blurred, A2 reads best: a solid yellow
triangle with its mark on either ground, where the inside of A1 runs together on the light one. The man who runs is one in all three; the
fire truck is a long vehicle in A and a white bar in B. The meters are lost, as any number is.

**What else the game warns of at the edge.** Every row that is warned of before it is there (`EventDef::announces_its_coming` and a
warning that runs first; `docs/EVENTS.md`, "What telegraphs") would need its pictogram. None of these is drawn:

| What comes | Its badge today | A sign that may have it |
|---|---|---|
| The cyclist on the sidewalk, and the pelican it now and then is | dark red | Zeichen 138-10, a bicycle |
| The dog that charges her | dark red | US sign RS-017, a dog |
| The guard of the van, the policeman, the guardsman and the masked man, who each run after her | dark red | the runner of the robber's; what tells the four apart is open |
| The army's trucks | amber | US sign W11-10, a truck |
| The unmarked van | amber | the same, or the German Sinnbild for a car |
| The explosion on the last day | amber | none looked up |

**How the edge was made:** the stills are the page built on edfaed11f3cad699978c1f80d98c20b3b8968dd6 (with changes to its code for taking pictures alone), seed 4242, day 3, she walks south for 1.2 s and east for 1.5 s
(`game/crates/the-game/page/look.mjs --size 844x390 --ratio 3 --touch --bare --game-time`, and `--size 390x844`).
`tools/svg-preview.sh --out RAW --scale 1.625 --png art/ui/edge_*.svg` paints the pieces, `edge.py RAW ACROSS UPRIGHT` lays them on,
and `tools/glance_sheet.py` lays out what it writes into `RAW/alone`.

**The question mark** beside the chalk mark is an action and so is blue: "the ? needs to be blue since it is an action. Only the other
symbol is brown" (the player, 12-28).

**One set of values.** "The main thing is that the colors and line weights etc are consistent throughout" (the player, 12-28).
`draw.py` names them at its top, in px of the world, and every sign takes them from there. `measure.py` reads them back off the
drawings and their pictures. "Before" is 7b70202211d8cb1b5fd8ecb7a713ac650ea93897.

| Value | Before | Now |
|---|---|---|
| Colors | red, blue, brown, near-black and paper-white, the same five in every sign | the same |
| Red rim | 4.8 at the sides, 4.6 at the foot | 4.8 (`RIM`) |
| Outline of the cloud | 2.2, and 1.8 on its two dots | 2.2 (`OUTLINE`) |
| White border of the brown sign | 1.9 | 2.2 (`OUTLINE`) |
| Arms, bands, stems, tail, the bicycle | 2.2 to 3.1 | 3 (`THIN`) |
| Sound strokes, straight or in arcs | 3.7, and 3 over the crash | 3.7 (`LINE`) |
| Arcs of sound | none | 7 and 13.7 from their middle, 37 degrees to either side (`ARCS`, `ARC_REACH`); the outer one over the van 25 |
| Legs | 3.3 and 3.4 | 3.7 (`LINE`), the small child's 3 |
| Trunks, the door's frame, the question mark | 4 to 4.7 | 4.6 (`BODY`), the small child's trunk 3.7 |
| Shaft of the arrow; of the U-turn | 6.2; 4.6 | 5.4 for both (`ARROW`): at 6.2 the U-turn's hook fills up |
| Corners | red rim 4.1, squares 5.9 | red rim 4.8, squares 5.9 |
| Symbol to the red rim, at the sides | 0.9 over the rim to 2.2 from it | 0.5 to 2.2 |
| Symbol to the red rim, at the foot | 0.5 to 3.3 | 1.2 to 2.8 |
| Symbol to the edge of a square; of a blue round | 2.2 to 4.4; 3.1 to 4.2 | 3.2 to 4.2; 3.1 to 4.2 |

Changed for this in what the player had said yes to, with no symbol and no layout changed: every cloud (its dots' outline); the
arrow and the U-turn (their shafts) wherever they stand; every red rim (its foot); the crosswalk (arm, trunk and legs, and the two
stripes on the right about 1 px nearer, so that the four stand in the middle); the crash
(its strokes thicker and shorter, and all of it 1.3 px lower, since a stroke touched the rim); the street musician's notes (1.3 px to
the left and 0.9 lower, since a corner ran over the rim, and their stems); the head with ear defenders (its band, by a hair). The
shouting man, the park, the home and the red round are as they were.

**For the reviewer alone** are the three pictures whose names begin so: the tutorial's old bubbles against the new ones, each sharp
and then blurred, over the sidewalk; one frame with the danger cues beside a bubble, sharp and blurred; and the two arrows each way they
are laid. `for_the_reviewer.py` composes the first two from the old bubble's own numbers and the game's pictures, a mockup too.

**Where:** drawn on c7b010881fa09580cc671ef803aa8b2d214692dd; the drawings are in the commit that adds this file, kept under the
pull request's `refs/pull/N/head`.
