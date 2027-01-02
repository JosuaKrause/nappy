# merry-rabbit — A sheet has an upper limit, and the title waits for its own picture alone · 2026-12-29

**The player's words** (inbox #3107 in breezy-llama), in the order said:

- "loading is slowest on 11 of 12 pictures"
- "2. let's do an upper limit per atlas so the file sizes stay roughly the same maybe?"
- told that a house or a person stays together on one sheet: "2. yeah keep like things together"

And of the same start (inbox #3062 in amber-hedgehog): "load everything that can show up at that day [...] let the title screen /
next day screen come up as fast as possible (load what they need first) and stall when clicking next before everything needed has
been loaded".

**What is built:**

- **The bake lays a page over the limit on several sheets by itself** (`tools/bake-without-godot/src/page_limit.rs`). The limit is
  250,000 bytes of the PNG the bake writes, about 160 kB as the page fetches it (`cuts.json` beside it). 11 pages lie on several
  now, 84 sheets where there were 59.
- **A thing is never taken apart**: a folder is one thing, so a person stays on one sheet with every pose and their long shadow. A
  folder of many things (the parts of the fronts, of the park, of the street, the events) is named in `cuts.json`, and its things
  fill the sheets in the order of their names.
- **The title waits for what is in its picture and nothing else.** She is not in it, so her sheet, 0.63 MB for the mother and 0.68
  for the father, comes right after the title. Before, it was asked for first of all and waited for.
- **A day waits for all that can show up on it, as before**, each part of a page among it.

**The heaviest sheets**, as the page fetches them, before and new:

| | before | new |
|---|---|---|
| the houses' fronts | 707 kB | 221 · 192 · 130 · 116 · 41 |
| the people and cars of the crowd | 430 | 377 (the people) · 47 (the cars) |
| the park | 397 | 148 · 133 · 106 |
| what stands in the street | 249 | 171 · 76 |
| events | 196 | 129 · 68 |
| who walks a dog | 523 | 325 · 189 |
| the escape's rooms | 626 | 172 · 134 · 126 · 99 · 39 |
| a fallen front | 580 | 135 · 115 · 115 · 109 · 95 |
| the fire in the fronts | 365 | 129 · 118 · 107 · 101 · 82 |

**What is one thing can still be heavier than the limit**, a kind of part too (the front's heaviest sheet is 330,000 bytes as a PNG).
Of the people and machines it is the father 683 kB, the policeman 645, the mother 634, the
crew at a dug-up sidewalk 622, the police with the barrier's poles 556, the parents carrying the baby 549 and 519, the man who
shouts 415, the guard 379, the crowd's people 377, the robber 365, the dog walker 325, the charging dog 266 and the
repair van 258. All together the sheets weigh as much as before (13.68 MB, 13.60 before) and take as much memory (132 MiB, 131 before).

**The start, before and new**, in a headless Chrome that held nothing, on a line held to that speed, everything pressed as soon as
it could be. Several numbers are several starts. The machine was busy with other work throughout.

| | the title stands, s | she can walk, s | fetched before the title | files until she walks |
|---|---|---|---|---|
| a new run, 10 Mbit/s | 4.83 to 4.94, new 3.89 to 4.19 | 7.70 to 8.03, new 7.47 to 8.13 | 5.69 MB, new 4.50 | 41, new 54 |
| a new run, 2 Mbit/s | 23.2 and 24.9, new 18.3 | 36.1 and 37.7, new 35.7 | the same | the same |
| a run saved on day 5, 10 Mbit/s | 5.19, new 4.13 | 11.6, new 11.5 | the same | 51, new 68 |
| the same, 2 Mbit/s | 23.3, new 18.6 | 47.8, new 48.2 | the same | the same |
| a run saved in the escape, 10 Mbit/s | 5.68, new 3.69 | 11.1, new 10.7 | 6.35 MB, new 3.90 | 51, new 72 |
| the same, 2 Mbit/s | 25.9, new 16.9 | 51.3, new 51.5 | the same | the same |
| the three heaviest cities, 2 Mbit/s | 26.1 · 25.3 · 25.0, new 21.2 · 20.3 · 20.2 | 35.2 · 35.0 · 34.8, new 34.7 · 35.1 · 34.6 | 6.45 · 6.24 · 6.17 MB, new 5.21 · 5.00 · 4.98 | 38, new 51 |

So the title comes about 0.8 s sooner at 10 Mbit/s and 5 s at 2, and **the moment she can walk is where it was**: a day waits for
as many bytes as before.

**A picture of the street costs no more time here.** At 135 places over the city on days 1, 5 and 11 the painter takes 0.040 to
0.042 ms for a picture with either set of sheets (optimized, on our machine, the two in turns, the least of 30 each). It hands the
card 1.4 to 1.7 calls a picture on average where it was 1.0 to 1.1, since one call reads 16 sheets and a busy street now draws from
16 to 17, at most 23. **Not measured: what the further call costs on a phone's own graphics card.** No limit was found that costs
time, so none was chosen for that.

**Every picture is the same, and a few pixels at an edge are not.** All 17,362 pictures have the same name, size and pixels in both
bakes. Eight moments of play were drawn by software with the old and the new sheets under the old and the new program. The program
never changed the street. The sheets did in three of the eight, by 52, 168 and at most 322 of 921,600 px: single rows along the edge
of a walker's head, a car and a white rim. The shader takes the whole pixel a place on the sheet falls in, and a place exactly
between two can fall to either, depending on where on its sheet the picture lies (read from the shader and from the every-second-row
pattern, not proven). In two more only the developer's readout differed, which shows the number of draw calls itself.

**Which limit**, by what the first picture of 16 cities is drawn from (the mean, with the sheets the title always has):

| the limit, as a PNG | sheets | the title's pictures |
|---|---|---|
| none | 59 | 2.64 MB |
| 400 kB | 71 | 2.37 |
| 300 kB | 79 | 2.28 |
| **250 kB** | 84 | **2.11** |
| 160 kB, with things told more finely | 104 | 2.12 |

Her own sheet is in none of these figures. Under 250 kB only what is one thing is left to weigh.

**Tried and rejected:**

- **A later day that begins with what is near her door, the rest right after.** It was built: with the parts of a page that nothing
  within 1280 px of her door is drawn from, about 0.7 MB could come while she walks, some 3 s of the dark at 2 Mbit/s and 0.6 s at 10.
  It was taken out again, since the player's words are that a day stalls until everything that can show up on it is there, and "don't
  make the "just to look at" distinction" (both inbox #3062 in amber-hedgehog). **Open to the player**, should they want the shorter
  dark.
- **The parts of a front told apart by whether they are lit, burnt or boarded up.** A lit window and the same room with its lamp off
  are one thing, and the title shows some of both.
- **Another order of the pictures on a sheet**, to make a person lighter: the file came out the same to 4 % for the father, the
  policeman and the crowd.
- **The ground and the buildings** stay whole: some of the ground's pictures are put together from others on the page, and the
  buildings' outlines are read off theirs. Both are small.

**A house is not on one sheet, and the player was told it would be.** A house has no picture of its own: every front is put together
from the same parts, bricks, windows, doors and shops, so there is no sheet a single house could have to itself. What stays
together is each kind of part.

**Our picks, open to the player's overturn:** the number itself; how the fronts' parts are told apart; that a person's long shadow stays with
them; that the crowd's cars lie apart from its people.
