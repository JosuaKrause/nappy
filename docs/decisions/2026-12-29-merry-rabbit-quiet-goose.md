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

MEASURED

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
