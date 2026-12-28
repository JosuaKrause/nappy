# leafy-chipmunk — the thought bubbles as street signs, sharp, small and blurred · 2026-12-28

**What it shows:** the drawings of the thought bubbles proposed for the game in Rust, each alone on a plain light ground and a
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
- Sinnbild LKW and Wohnmobil (Sinnbild nach § 39 StVO), vehicles: the loud van is one tall body with its window cut out and its
  wheels set off from it.

The other open ones were held against the table and keep their symbols. Cross the street: Zeichen 350-10, 101-11 and 293 and Sinnbild
Fußgängerüberweg show a walker alone over the stripes, and she with the stroller is the player's choice. The chalk mark: Zeichen
386.1 is brown with a white border, as ours is, and holds words; the table has no paper boat. The pigeons and the loud machine: the
table has neither a bird nor anything loud but the word on Zusatzzeichen 1012-36.

**The loud people, asked and answered:** three drawings were shown for whatever people are loud: A, a
head with ear defenders over a strip of shoulders; D, two people face to face; E, two speech bubbles. The player: "Loud people A is
best but remove the torso and move everything a bit down" (inbox #3062). So `people-who-are-loud.webp` shows A's head and ear
defenders as they were, without the shoulders and 3 of the drawing's units (2.75 px in the world) lower, which puts their middle
at the middle of the white triangle. A bit of neck was tried and left out: blurred, it joins the head to the rim. A as it was
shown, D and E are in 740cc0e14817344f9f3e1e90069a319498ac5eee. Whether this sign also stands for the loud van was asked with
them and is open; the van keeps its own. The sign is for the cafe tables and the protest; the schoolchildren have their own.

**The kids and the biker, asked for:** "Zeichen 138-10 for the biker" and "Zeichen 136-20 for the kids" (inbox #3062).
`the-kids.webp` is the schoolchildren's and holds no arrow, since that thought is to keep away; `the-biker.webp` is for the cyclist
on the sidewalk, who raises no thought in either game yet. The bicycle stands alone, as on the sign. Its wheels are left empty: with
the fork and the frame drawn to the hubs, as on the sign, each wheel blurs into one gray lump. The frame has no upper tube, since at
the set's line width it closes the frame when small.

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
| Sound strokes | 3.7, and 3 over the crash | 3.7 (`LINE`) |
| Legs | 3.3 and 3.4 | 3.7 (`LINE`), the small child's 3 |
| Trunks, the door's frame, the question mark | 4 to 4.7 | 4.6 (`BODY`), the small child's trunk 3.7 |
| Shaft of the arrow; of the U-turn | 6.2; 4.6 | 5.4 for both (`ARROW`): at 6.2 the U-turn's hook fills up |
| Corners | red rim 4.1, squares 5.9 | red rim 4.8, squares 5.9 |
| Symbol to the red rim, at the sides | 0.9 over the rim to 2.2 from it | 0.5 to 2.2 |
| Symbol to the red rim, at the foot | 0.5 to 3.3 | 1.2 to 2.8 |
| Symbol to the edge of a square; of a blue round | 2.2 to 4.4; 3.1 to 4.2 | 3.2 to 4.2; 3.1 to 4.2 |

Changed for this in what the player had said yes to, with no symbol and no layout changed: every cloud (its dots' outline); the
arrow and the U-turn (their shafts) wherever they stand; every red rim (its foot); the crosswalk (arm, trunk and legs, and the two
stripes on the right about 1 px nearer, so that the four stand in the middle); the dog (its tail, and its upper stroke, which ran over the rim); the crash
(its strokes thicker and shorter, and all of it 1.3 px lower, since a stroke touched the rim); the street musician's notes (1.3 px to
the left and 0.9 lower, since a corner ran over the rim, and their stems); the head with ear defenders (its band, by a hair). The
shouting man, the park, the home and the red round are as they were.

**For the reviewer alone** are the three pictures whose names begin so: the tutorial's old bubbles against the new ones, each sharp
and then blurred, over the sidewalk; one frame with the danger cues beside a bubble, sharp and blurred; and the two arrows each way they
are laid. `for_the_reviewer.py` composes the first two from the old bubble's own numbers and the game's pictures, a mockup too.

**Where:** drawn on c7b010881fa09580cc671ef803aa8b2d214692dd; the drawings are in the commit that adds this file, kept under the
pull request's `refs/pull/N/head`.
