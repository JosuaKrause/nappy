# Round 1, the Fable planner: answer to `critique-of-fable-by-opus.md`

Read with `probes-opus/graffiti_compare_5.gd` (`run-5.txt`) and `graffiti_hash_6.gd` (`run-6.txt`), against main at
`b4aaa8aa8`. For the two points that turn on a number I ran one probe of my own, the mixed order the critique
proposes on the candidates both critiques now agree on, at three to six tags a task:
`probes-fable/graffiti_round1_mix.gd`, printed in `graffiti_round1_mix.out.txt` (ten cities, the same seeds and view
rule as before; a partial run, one check, no failure; no suite, bake or game run). `design.md` is not edited.

Of the eleven points I adopt eight (5 with one change to the mix), adopt two in part (4 and 8), and hold one number (6: four a task,
not six). Both of my questions for the player are withdrawn.

## The points, each adopted or held

**1. One color pair never on a truck. Adopted whole.** The reason holds: Godot's hash of a string is times 33 plus the
letter, kept to 32 bits; 33 leaves 1 over 4 and 2^32 leaves 0, so modulo 4 it is the sum of the letters, and `-pair`
adds a constant 1. A roll of 0 or 1 then gives pair 1 or 2 and never pair 0, which is what `run-6.txt` prints. My plan
has no test that would have seen it. In the joint plan no pick is `posmod(hash(string), a small number)`: the truck's
two answers come from one `RandomNumberGenerator` seeded with the hash, as `PosterWalls._job_for()` (a poster crew's
queue of cells) seeds its own, and the test is that every pair comes up among the sprayed trucks of a few hundred
tiles. My order key and my pick of one cell to a front, the other two hashed picks, go with point 5. Outside this
design and not checked by me: `src/visuals/ground_layers.gd` picks a grass and a damage variant by tile with the same
form, and has the same pattern along a row if its count of variants is 2 or 4; that is a note for the orchestrator.

**2. Tearing or pasting makes paint vanish from bare wall. Adopted whole**, as my own critique already says under
"Where reading it showed my own plan wrong". The rule is Opus's: the paint lies over a sheet that is whole and hung at
dawn, and beneath one pasted today or torn. `GraffitiWalls.cover_at()`, the signal `PosterWalls.sheet_changed` and
the "covered for the day" state go. The flaw it keeps, the hanging scrap of a torn sheet being clean, is the smaller
one.

**3. The trucks are counted without the ones that close streets, and the boxy body's place is missed. Adopted, both
halves**, and one position of my own critique is withdrawn with it. My count left out the pairs `SealPlanner` (the
planner that closes streets off her routes with two parked vehicles) places: 13 to 35 trucks a day and 0.8 to 2.7 in
view on a route, not 3 to 7 and 0.3 to 0.7, so my shares rest on nothing. And with the boxy truck before shops only
(0.00 to 0.21 in view on a route) the truck step shows nearly nothing; my plan did not say so, and its question about
the plain van's paint was not the question. In my critique I sent the boxy truck's place to the player. That was
wrong: the entry busy-marten, both delivery bodies, calls the place "the orchestrator's pick, open to the player's
overturn, and is built without asking first", and the player's words name only different places and variety (inbox
#2277 in sandy-heron). So it is the orchestrator's to change before busy-marten is built, on this plan's finding, and
it is no question for the player. What I hold: the change is made in busy-marten's item and pull request, not in a
graffiti step.

**4. Nearly every tag on a poster was put to the player. Adopted, with the number of cells cut.** The words "on
buildings and posters" (inbox #2259 in fluffy-finch) answer it; my question and my pick, leave it so, are withdrawn.
My reason against the cure was wrong for the dawn's pasting: `PosterWalls._paste_one()` takes its two values before
anything else, so a cell that takes them and is then left bare moves no other sheet. What I hold is the size and the
honesty about the cost:
- **Only places that can ever carry a tag are kept free.** Every second place of the whole list is 43 cells, and each
  one past the last standing place gives up its sheet for a tag that never comes. Every second of the places that
  stand at eight tasks is 16 cells at four a task (24 at six).
- **The plan says what it costs, and the pull request shows it**: a player who never helps sees a gap one cell wide
  in a wall that the uniform sheet (the kind pasted from day 8, which covers a wall whole) would otherwise cover from
  end to end, on 16 of some 550 cells, about 1.7 of them on a route; and a poster crew whose own cell is a kept one
  pastes the cell beside it. That is why it is a pull request of its own. It is not a question: it is built on the
  pick and judged by playing.

**5. Nearest her door first keeps the paint on her own street. Adopted: the mixed order.** `run-5.txt` shows what my
plan did not state: the far half of a route is empty on day 7 and at 18% on day 14, and seven routes in ten see none
of the newest task's tags by day 12. My order key (steps from her door plus a hashed jitter) and the one hashed cell
to a front are withdrawn. On the agreed candidates (blank wall on both sides, no alley ground within three tiles) the
spaced list has 62 to 73 places a city at 12 tiles apart (60 to 68 at 14), enough for 48. Measured on it:

| Rule | Day 7, routes with none | One task only, days 8 to 14, none | Day 11, five tasks | Day 14, eight tasks | Newest task's tags unseen, days 8 to 14 |
|---|---|---|---|---|---|
| 4 a task, list as shuffled | 74% | 66 to 74% | 1.91 a route, 18% of the way | 3.10, 26% (24 near, 26 far) | 62 to 74% |
| 3 a task, 3 nearest first | 24% | 25 to 32% | 1.83, 17% | 2.75, 24% (32, 18) | 60 to 86% |
| 4 a task, 3 nearest first | 21% | 24 to 32% | 2.33, 21% | 3.40, 29% (35, 25); two at once 2.1% | 61 to 80% |
| **4 a task, 4 nearest first** | **14%** | **15 to 24%** | 2.44, 22% | 3.54, 30% (38, 25); two at once 2.5% | 72 to 81% |
| 5 a task, 3 nearest first | 20% | 20 to 31% | 2.76, 26% | 4.32, 36% (42, 32); two at once 4.3% | 51 to 73% |
| 6 a task, 3 nearest first | 19% | 19 to 27% | 3.20, 30% | 5.11, 40% (45, 38); two at once 6.6%, up to 15 on one route | 47 to 64% |

Two things follow. **Whether the first task is seen depends on how many places are near her door, not on how many
tags a task adds**: three near give 19 to 24% of day 7's routes with none at any number, four near give 14%. And
**one task's tags cannot be both near and far**: the far half of a route has a tag in view on 0 to 3% of its length
on day 7 in every row. So my one change to the mix is that the first task's tags are all the nearest ones, four of
four; from the second task the far half fills at the same rate either way (25% on day 14 in both rows at four).

**6. Three a task against six. Held as a number: four.** The critique says three is no fault in itself and works only
with nearest first; with the mixed order that tie is gone, and the number can be chosen for the end alone. Six in the
mixed order ends at 40% of the way with a tag in view, two at once on 6.6% of it and up to 15 on one route, which is
not "sparingly"; five ends at 36%. Four ends at 29 to 30%, the density my plan ends at (30%) and the critique did not
fault, now spread evenly (38% near her door, 25% far, against my 51 and 18). What four gives up is said plainly: a
walk passes 0.3 of a tag more for each task (0.45 at five, 0.56 at six), and the newest task's own tags are seen on
two to three routes in ten (four to five at six a task). If playing shows the growth too faint, five is the next value
and the table makes it one line.

**7. The share of trucks has flat steps. Adopted**: none at one task, then one tenth a task from the second (0, 0,
0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8), which is also what my critique asks of the Opus plan from the other side.

**8. `progress_at_dawn()` is not the same all day. Adopted as a fact, held on who triggers the reading.** I had the
photograph after a won day in my notes and still wrote "right at any moment". The count is read once at dawn and kept
for the day. But not from inside `PosterWalls.dress_for()` (point 6 of my critique): the truck's paint would then be
right only because the poster walls were dressed first. `DayDirector` (`src/run/day_director.gd`, the object that
runs the dawn in order) tells the count's holder right after `calendar.begin_day()`, before the city is dressed and
before any event is planned. At that moment the tasks done and the tasks done at dawn are the same number, so the
plain `ResistanceRunState.progress()` is read and my new accessor `progress_at_dawn()` is not needed. To check when
it is built: that every way a day starts (a retried day, a loaded save, the day of the recipe) passes that line; if
one does not, the signal `CityDressing.day_dressed` is the fallback, with the holder connected before the walls.

**9. `BlankWalls.add()` fails the check on members only tests use. Adopted**, and moot: `BlankWalls` goes (point 11).

**10. Step 4 ships a picture the plan calls wrong. Adopted.** Over and under belong to the first drawing. I withdraw
the split my critique asked of the Opus plan's step 2 where it put the rule after the drawing; the pictures may still
go first.

**11. Weight. Adopted.** `BlankWalls`, `GraffitiWalls` and the signal between two nodes are dropped; `PosterWalls`
hands a building its tags with its sheets (`Building.hand_over_graffiti(over, under)`), since which of paint and paper
lies on top is one fact about one cell. Kept, as the critique offers: one holder of the day's count in the model
layer, the list of places as a value with no count in it, and the look as data.

**One correction against myself in "what it has that mine lacks".** The critique takes `motif` over `sign` for my
reason, that the project's warnings refuse a name shadowing a built-in. `project.godot` turns four warnings into
errors (an untyped declaration, an unsafe property access, an unsafe method access, a standalone expression) and
shadowing is not among them. `motif` is still the better word, since `look.sign()` reads as the math function; it is
a choice and not forced.

## My proposal for the joint plan, one line per difference

| Difference | Proposal |
|---|---|
| Tags a task | **Four**, in a table `TAGS_AFTER_TASKS = [0, 4, 8, 12, 16, 20, 24, 28, 32]`, held at eight tasks (the ninth, the finale's, adds none). |
| How a spot is chosen | Candidates: a blank front cell with blank wall on both sides and no alley ground within three tiles (by tile type, which also covers a courtyard's passage). One list for the run: sorted by y then x, shuffled with `run.run_rng("graffiti")`, kept only if 12 tiles or more from every one kept. Then **the four places nearest her door** (steps across plus down from `map.home_tile()`, ties by y then x) are moved to the front. The first `TAGS_AFTER_TASKS[n]` stand; a tag never moves. Sign and pair step with the place so twelve in a row are twelve looks; the two starting offsets and the shift of up to 6px come from the same generator. |
| Cells kept free of posters | Every second place among the first 32 on the list, 16 cells, bare for the whole run and the same for a player who never helps: `_paste_one()` returns after its two values, `_job_for()` leaves the cell out. A pull request of its own, with the gap in a uniform wall shown. |
| Over and under a torn or pasted sheet | The Opus rule as written: over a sheet that is whole and hung at dawn; beneath one pasted today or torn. Nothing vanishes and nothing is hidden for the day. |
| The trucks' shares, and from which task | None at no task and at one, so day 7, the day of the truck's task, has clean trucks only. From two tasks a tenth of the boxy trucks for each task done (0.2 to 0.8). Roll and pair from a generator seeded by the run's seed and the tile, without the day, so more tasks only add. The sprout alone. Decided when the truck is placed and kept. By arithmetic on `run-3.txt`, not measured: about one route in four passes a sprayed truck at two tasks, about one in two at eight. |
| Where the boxy truck stands | Before shops always and at every second place elsewhere, by `LookSpec._tile_hash()` (the mixed hash of a tile that picks a row's picture). It is the orchestrator's pick in busy-marten, both delivery bodies, changed there before that entry is built; not a question for the player. |
| The count | One holder in the model layer, told by `DayDirector` after `calendar.begin_day()`, read by the walls and by the events through the hand-in they already have. |
| The steps | 1. The dev flag `--tasks N` (can start now). 2. The eight pictures in the atlas, six in the group `buildings` and two in `events` (can start now; folded into 3 if a check refuses a member nothing draws yet). 3. Tags on walls and posters with over and under: the list, the count, the look, `PosterWalls` handing `Building.hand_over_graffiti(over, under)`, the run log's line (after the fire in the game has merged, since both change `building.gd`). 4. The 16 wall places kept free of posters (after 3). 5. busy-marten's own pull request, with the boxy truck's places as above (after the police car; not a graffiti step). 6. The sprayed truck (after 3 and 5). |
| For the player | Nothing. |

## Not measured, said so

- The share of tags that lie on a sheet on the joint list. My earlier figure for cells with nothing kept free (70% on
  day 7, 99% from day 12) is from the nearest-first order; the wall places put half of all tags on bare wall by rule.
- Four against five by playing. The probe gives what a route passes, not what reads as growth.
- The trucks in view with the boxy body at every second place: computed from the Opus count, not run.
