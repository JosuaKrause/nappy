# leafy-chipmunk — the thought bubbles as street signs, sharp, small and blurred · 2026-12-28

**What it shows:** the drawings of the thought bubbles and of the warning at the screen's edge proposed for the game in Rust, each bubble alone on a plain light ground and a
plain dark one. In each picture, from left to right: sharp; in the pixels of the smallest phone, enlarged; blurred as a glance.
The game in Rust draws them (`leafy-chipmunk-street-signs-in-the-running-game-2026-12-29`); there the two dots of a cloud are pictures of their own.

**Its limits:** a bubble here is a mockup put together by `compose.py`, not a picture of the running game. That a drawing reads
is the drawer's own judgment, and nobody who had not seen the drawings was asked.

**How:** at the repository's root, `draw.py` writes the signs `art/ui/thought_*.svg` and the two clouds, and `compose.py OUT` puts
them into bubbles. `tools/svg-preview.sh --out RAW --scale 3.25 --png OUT/*.svg` paints those as a phone 390 CSS px high shows them
(3 pixels to a CSS px), and `tools/glance_sheet.py --out SHEETS RAW/*.png`, whose help and header say what small and blurred
are, lays each one out.

**What was asked and answered**, all of it in inbox #3062, newest last:

- "Keep the old style and colors that you already have. The references I have are meant for the symbols": the signs' shape, rim,
  grounds, colors and cloud are the set's.
- "The main thing is that the colors and line weights etc are consistent throughout. Also the ? needs to be blue since it is an
  action. Only the other symbol is brown."
- "For the loud noise use a loudspeaker with arc lines not perpendicular straight lines", and then: "No don't change the lines of the
  shouting man. The straight lines are to indicate shouting/a clear source. The arcs are general noise". So the shouting man, the
  dogs and the crash have straight strokes, and the loudspeaker and the van have arcs.
- "You can use thinner lines for certain things in the signs. Right now you're compromising a good picture by using lines that are
  too thick": the second width, below.
- "Also, actually use the references. Do not guess": every symbol an official sign has is that sign's own outline.

**Where each symbol is from.** `take_over.py` takes the outline over from the file, point for point, into `symbols.py`; `draw.py`
scales it, sets it into the set's sign and paints it in the set's colors. Every file is marked public domain at Wikimedia Commons, where
each link leads. Zeichen, Zusatzzeichen and Sinnbild are German road signs, found through
https://de.wikipedia.org/wiki/Bildtafel_der_Verkehrszeichen_in_der_Bundesrepublik_Deutschland_seit_2017, MUTCD ones are of the US, found through
https://en.wikipedia.org/wiki/Road_signs_in_the_United_States; both tables are the player's. `for-the-reviewer-beside-the-references.webp` lays each beside ours.

| Sign | Taken from | What was changed, and why |
|---|---|---|
| The dog that barks, and the loose dog | [MUTCD RS-017](https://commons.wikimedia.org/wiki/File:MUTCD_RS-017.svg) | The leash stands steeper, since the triangle is narrow at the top, and is a line `FINE` wide. Three thin strokes stand before the mouth: it barks. The loose dog has no leash. "all three dogs can go in depending on which one it is" (inbox #3062): these two and the sitting one, ours. And then: "or maybe we should simplify and just choose one of the three for all dogs". "if we choose only one dog for all then it's the sitting one": and, last, "actually, no, let's do the loose dog one": `thought_dog.svg` is the loose dog and stands for every dog. |
| The kids | [Zeichen 136-20 - Kinder, Aufstellung links, StVO 1992](https://commons.wikimedia.org/wiki/File:Zeichen_136-20_-_Kinder,_Aufstellung_links,_StVO_1992.svg) | Every line 0.5 px wider, since the small child's limbs gray when small. |
| The biker | [Zeichen 138-10 - Radverkehr, StVO 2013](https://commons.wikimedia.org/wiki/File:Zeichen_138-10_-_Radverkehr,_StVO_2013.svg) | Every line 0.8 px wider, which makes the frame `FINE`: as thin as in the file it is lost when small. |
| The loud van | [MUTCD W11-10](https://commons.wikimedia.org/wiki/File:MUTCD_W11-10.svg) | Two arcs over the roof. |
| The crash | Ours, no longer the sign's | Two flat cars without windows, the strokes lower: "I don't think the windows were what's missing. move the sound lines down a tad so they don't touch the rim anymore. make the cars a tad flatter", and "the middle thing should be like a crumpled frame or the hood bending up not a explosion symbol" (inbox #3062), after a jagged star between them. Of two, the one whose fronts were folded to a point was taken, "crash B but with more subtle crumpling": the hoods buckle and no point stands up. The noses touch in two places and all four wheel arches are alike: "let's use the front wheel ones and also add a bit more in the middle that they actually touch a bit". |
| People who are loud | [ISO 7010 M003](https://commons.wikimedia.org/wiki/File:ISO_7010_M003.svg) | The face is 0.84 of its size, so that there is paper between it and the ear defenders, and filled; in B it is 0.9 of its size and a line, as in the file. The band is a line `FINE` wide. |
| Use the crosswalk, Cross the street | [MUTCD W11-2](https://commons.wikimedia.org/wiki/File:MUTCD_W11-2.svg), she; [MUTCD RS-111](https://commons.wikimedia.org/wiki/File:MUTCD_RS-111.svg), the stroller; [Zeichen 350-10 - Fußgängerüberweg (rechts), StVO 1992](https://commons.wikimedia.org/wiki/File:Zeichen_350-10_-_Fu%C3%9Fg%C3%A4nger%C3%BCberweg_(rechts),_StVO_1992.svg), the stripes | Put together from three, since no sign has a woman with a stroller. W11-2's walker has an arm forward, which holds the stroller. Both are mirrored. The second and the fourth stripe are whole: the file cuts them for the walker's feet. |
| The park | [Zusatzzeichen 1006-39 - Eingeschränktes Lichtraumprofil durch Bäume (600x600), StVO 1992](https://commons.wikimedia.org/wiki/File:Zusatzzeichen_1006-39_-_Eingeschr%C3%A4nktes_Lichtraumprofil_durch_B%C3%A4ume_(600x600),_StVO_1992.svg) | The tree alone. A truck covers the lower left of its crown there: closed with its lower right, mirrored. The ground is a line of ours. |
| The walk home | [MUTCD RS-015](https://commons.wikimedia.org/wiki/File:MUTCD_RS-015.svg) | Without the flag on its roof. |
| The arrow | [Zeichen 211 - Vorgeschriebene Fahrtrichtung, hier rechts, StVO 2017](https://commons.wikimedia.org/wiki/File:Zeichen_211_-_Vorgeschriebene_Fahrtrichtung,_hier_rechts,_StVO_2017.svg) | Nothing. |
| Turn back, the wrong way | [Zeichen 272, Verbot des Wendens, StVO 1992](https://commons.wikimedia.org/wiki/File:Zeichen_272,_Verbot_des_Wendens,_StVO_1992.svg) | Without its red bar and rim. Mirrored and laid on its side, so that its end points left at the foot, as the arrow's before it did. Its size is the one at which its line is as wide as the straight arrow's. The file's arrow has no head wider than its line, only a pointed end. |
| Turn here | [Zeichen 209 - Vorgeschriebene Fahrtrichtung, rechts, StVO 2017](https://commons.wikimedia.org/wiki/File:Zeichen_209_-_Vorgeschriebene_Fahrtrichtung,_rechts,_StVO_2017.svg) | At the straight arrow's scale. Its line, 0.5 px thinner there than the straight arrow's, is widened to it. Five points at its tip, closer together than can be seen, are one. |
| The guardhouse | Ours, after the checkpoint's hut in the game (`art/illustrated/barrier-kit/hut_left_open.png`) | "draw a guardhouse instead" (inbox #3062): the high roof that stands out over the wall, the door on the left, the window on the right. A has the barrier's arm beside it, B the pipe on the roof. |
| A shut street | [Zeichen 267 - Verbot der Einfahrt, StVO 1970](https://commons.wikimedia.org/wiki/File:Zeichen_267_-_Verbot_der_Einfahrt,_StVO_1970.svg) | Nothing: the bar is drawn by the file's measures, 520 of the red round's 580 across and 90 high. |
| The question mark | [AIGA information](https://commons.wikimedia.org/wiki/File:AIGA_information.svg) | Nothing. It is one of the symbol signs of the US Department of Transportation. |
| The warning at the edge | [Zeichen 101 - Gefahrstelle, StVO 1970](https://commons.wikimedia.org/wiki/File:Zeichen_101_-_Gefahrstelle,_StVO_1970.svg) | The mark, at the height it has in its triangle there. The yellow triangle is ours, after [ISO 7010 W001](https://commons.wikimedia.org/wiki/File:ISO_7010_W001.svg). |
| The fire truck at the edge | Ours, `edge_parts.py` | The idea of one, short, with a raised ladder: "make it shorter and more stylized. like the idea of a fire truck not the ingame model", and before that "the firetruck silhouette uses the version from the us road signs which is a very old firetruck and is almost unrecognizable. let's use something that looks more like a stylized fire truck" (inbox #3062). |
| The robber at the edge | Ours, `edge_parts.py` | A knitted hat in one piece ("remove the white line in the beanie maybe?") and a mask over the eyes: "for the robber just do the beanie and the eye mask. nothing else". The running man of ISO 7010 E002, shown first, "doesn't look like a robber it looks like a running man" (inbox #3062). |

**No reference found, drawn by us:** the man who shouts, after the player's own example picture, which is not in the repository; the loudspeaker; the street musician's notes; the pigeons; the
paper boat, which is the chalk mark as the game draws it. The pigeons are three
birds of two arcs each: "let's do the original Bird B", "with three double arcs" (inbox #3062), over one that flies up, one alone of two arcs and one seen from above. Looked for in the two tables, in the symbol signs of the US Department of Transportation and
in ISO 7010. [MUTCD RS-103](https://commons.wikimedia.org/wiki/File:MUTCD_RS-103.svg), a radio, and [MUTCD RS-070](https://commons.wikimedia.org/wiki/File:MUTCD_RS-070.svg), a stage with rows before it, are no
loudspeaker and no music. For the pigeons, [MUTCD-PA W11-26](https://commons.wikimedia.org/wiki/File:MUTCD-PA_W11-26.svg), a duck, stands and does not fly up, and the eagle of
[Naturschutzgebiet altes Schild](https://commons.wikimedia.org/wiki/File:Naturschutzgebiet_altes_Schild.svg) was tried: blurred it is a slanted bar. For the boat, [MUTCD RS-056](https://commons.wikimedia.org/wiki/File:MUTCD_RS-056.svg)
is a sailing boat on waves. The brown sign's border follows the US manual of road signs (MUTCD 2009, section 2M.04 and figures 2M-4 and 2M-5,
https://mutcd.fhwa.dot.gov/htm/2009/part2/part2m.htm), whose designs are in the public domain.

**Two widths of lines inside a sign.** `LINE`, 3.7 px of the world, carries a sign: the three arrows have about that width.
`FINE`, 2 px, is for details: the leash, the bark, the strokes of the man who shouts and of the crash, the arcs of the loudspeaker and the van, the stems of the notes, the band over the head, the bicycle's frame.
2 px is measured: `measure.py` lays a black line on white where the pixels of the smallest phone meet it worst. At 2 px it keeps
all of its darkness there and 39 percent of it blurred; at 1.6 px 85 and 32, and at 1.2 px 62 and 24. Rims, borders and the cloud keep theirs.
The strokes over the crash are `FINE` since the player asked for thinner ones; blurred they are gray, and still three.

What the finer width gave: the dog has its leash and its bark and is still a dog when blurred, so that the three versions to choose from are one drawing;
the bicycle has its upper tube again; the loudspeaker is larger and its arcs stand apart; the notes have paper between their stems.

**The loud people's head, two to choose from:** A, `people-who-are-loud.webp`, the filled head the player chose, without its torso; B, `people-who-are-loud-b.webp`, the face
as a line, as the sign has it.

**The warning at the screen's edge, asked for:** "You can use 101 stvo for the warning exclamation mark for incoming objects", "Not in
a thought bubble but at the screen edge", and of the red-rimmed one shown first: "The off screen warning sign. Can you show two
variations. Yellow warning exclamation mark (either with lines only or solid yellow with black exclamation) and the version that is
currently in game. Showing what is coming should also be a pictogram and not the in-game graphic" (inbox #3062). So there are four,
each with the pictogram of what comes, turned the way it comes:

- **A1**, `edge-a1-*.webp`: the sign in yellow lines, open inside, with a dark edge along every line, without which yellow is lost on
  the light sidewalk.
- **A2**, `edge-a2-*.webp`: the same sign solid yellow with a black mark and a black line inside its edge, as US warning signs have one.
- **C**, `edge-c-*.webp`: the same sign white with a red rim, the German sign 101, which was shown first and is back since the player asked for it.
- **B**, `edge-b-*.webp`: the badge as `game/crates/screens/src/badges.rs` draws it today, by its own numbers: the dark round, its
  colored ring and pointer. The pictogram takes the place of the thing's picture, as large as that is, and is white, since
  black is lost on the dark round.
- **D**, `edge-d-*.webp`: B with A2's sign small on top of it (`SMALL` in `edge.py`), the player's idea: "how about B with a small A2 on top?" with "a gap between warning and object". **This is the one the player chose**: "off screen with the gap looks good" (inbox #3062).
  The yellow sign flashes and the badge does not: "can the yellow warning side be flashing?", "and the object stays opaque". `edge-d-flashing.clip.webp`, by
  `flashing.py`: 0.5 s on and 0.3 s off, ours, under the three flashes a second above which flashing may harm somebody. "blinking warning looks good". The robber stands smaller in the round
  than the truck's length: "right now it fills up the whole circle". Where the
  thing comes from above, the pointer is there and the sign stands under the badge.

In A1, A2 and C everything is laid at three quarters of its drawn size (`SIZE` in `edge.py`), so the sign is 45 by 41 px of the world with its edge, where the badge is a round of 25,
and the pictogram stands beside it on a white plate. **Today the badge is amber where the thing costs her and dark red where it ends
the day. B keeps that; in A the sign is yellow for both, and the pointer carries the two colors.** The fire
truck costs her (`fire_truck` in `game/crates/rows/src/catalogue_rows.rs`) and is amber, the robber ends the day and is dark red.

Each is laid at the place the badge has today, over stills of the new game: a phone of 844 by 390 CSS px held across, and the same phone
held upright, where the game lies on its side as it does today. A fire truck comes down the road and a robber along the sidewalk.
`edge-??-alone.webp` and `edge-b-alone.webp` are the warnings alone on the two plain grounds. Blurred, A2 reads best: a solid yellow
triangle with its mark on either ground, where the inside of A1 runs together on the light one. The robber's hat and mask are
still a hat and a mask when blurred, and the fire truck is a truck with something aslant on it. In D the triangle keeps its shape and its yellow, and its mark is a spot. **No version says how far off it is**: "remove the meters" (inbox #3062).

**What else the game warns of at the edge.** Every row that is warned of before it is there (`EventDef::announces_its_coming` and a
warning that runs first; `docs/EVENTS.md`, "What telegraphs") would need its pictogram. None of these is drawn:

| What comes | Its badge today | A sign that may have it |
|---|---|---|
| The cyclist on the sidewalk, and the pelican it now and then is | dark red | Zeichen 138-10, a bicycle |
| The dog that charges her | dark red | US sign RS-017, a dog |
| The guard of the van, the policeman, the guardsman and the masked man, who each run after her | dark red | a hat of his own each, as the robber's; none is drawn |
| The army's trucks | amber | US sign W11-10, a truck |
| The unmarked van | amber | the same, or the German Sinnbild for a car |
| The explosion on the last day | amber | none looked up |

**How the edge was made:** the stills are the page built on edfaed11f3cad699978c1f80d98c20b3b8968dd6 (with changes to its code for taking pictures alone), seed 4242, day 3, she walks south for 1.2 s and east for 1.5 s
(`game/crates/the-game/page/look.mjs --size 844x390 --ratio 3 --touch --bare --game-time`, and `--size 390x844`).
`edge_parts.py art/ui` writes the truck and the robber, `tools/svg-preview.sh --out RAW --scale 1.625 --scale 1.21875 --scale 0.52 --png art/ui/edge_*.svg` paints the pieces, `edge.py RAW ACROSS UPRIGHT` lays them on,
and `tools/glance_sheet.py` lays out what it writes into `RAW/alone`.

**The three arrows** have one line width, 3.8 px, and each stands in the round where its own sign has it, which is not the middle of its
box: so its ends keep about the same distance from the rim.

**The guardhouse**, `art/ui/thought_door.svg`: the hut alone, which the player chose over one with the barrier's arm beside it. Tried and left out as well: a guard in the
window, whose head runs into the wall when blurred, and the hut looks like a ticket booth; a hut with a door and no window, which is only a doorway.

**The U-turn arrow** is the turn arrow's line with the straight arrow's head. The one of Zeichen 272 has no wide head: small or blurred it is a hook that points
nowhere, and the player chose this one.

**`art/ui` is what holds, not `draw.py`**: the script wrote the signs as of 8d8070b72. The truck, the robber, the red sign and the
signs of the catalogue that the player chose in an earlier version are written over what it makes, so it is not run again whole.
The crash, the loudspeaker and the U-turn arrow are drawn by hand in their files.

**One set of values**, in px of the world, at the top of `draw.py`, and read back off the drawings by `measure.py`:

| Value | Width |
|---|---|
| Colors | red, blue, brown, near-black and paper-white; at the edge also the yellow of a US warning sign and the badge's amber and dark red |
| Red rim | 4.8 (`RIM`) |
| Outline of the cloud, white border of the brown sign, border of a plate | 2.2 (`OUTLINE`) |
| A line that carries the sign | 3.7 (`LINE`) |
| A detail | 2 (`FINE`) |
| Arcs of sound | three over 4 px apart at the loudspeaker, 7 and 12.5 over the van |
| Symbol to the red rim | 0.7 to 1.6 at the sides, bar the shouting man's stroke, 0.5; 1.2 or more at the foot |

A symbol taken over keeps the line widths of its file, bar where the table says that it was widened.

**For the reviewer alone** are the pictures whose names begin so: the official signs beside ours; the tutorial's old bubbles against the new ones, each sharp
and then blurred, over the sidewalk; one frame with the danger cues beside a bubble, sharp and blurred; and the two arrows each way they
are laid. `for_the_reviewer.py` composes the second and the third from the old bubble's own numbers and the game's pictures, a mockup too,
and `beside_the_references.py` the first.

**The catalogue** (`catalogue.webp`): every symbol the player has said yes to, each alone and once, large and small. Made by `catalogue.py PAGE.html` and a picture of that page in a headless Chrome. The pictures of the single bubbles beside it are older
than these choices.

**Both versions** (`both-*.webp`, made by `versions.py`): each settled sign that was drawn again, the earlier picture above
today's. "Before" is the picture of 185f27fab2 that the player said yes to, and of 98832c8e2 for `both-cross-the-street.webp`.
The player asked for it: "in general if you change something bring both versions up. also, normally you shouldn't change
something that was already approved" (inbox #3062). So the earlier one of each holds until they choose today's.

**Where:** drawn on c7b010881fa09580cc671ef803aa8b2d214692dd; the drawings are in the commit that adds this file, kept under the
pull request's `refs/pull/3058/head`.
