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
the fork and the frame drawn to the hubs, as on the sign, each wheel blurs into one gray lump.

**The question mark** beside the chalk mark is an action and so is blue: "the ? needs to be blue since it is an action. Only the other
symbol is brown" (the player, 12-28).

**For the reviewer alone** are the three pictures whose names begin so: the tutorial's old bubbles against the new ones, each sharp
and then blurred, over the sidewalk; one frame with the danger cues beside a bubble, sharp and blurred; and the two arrows each way they
are laid. `for_the_reviewer.py` composes the first two from the old bubble's own numbers and the game's pictures, a mockup too.

**Where:** drawn on c7b010881fa09580cc671ef803aa8b2d214692dd; the drawings are in the commit that adds this file, kept under the
pull request's `refs/pull/N/head`.
