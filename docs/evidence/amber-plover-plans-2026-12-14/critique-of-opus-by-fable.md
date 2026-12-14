# The Opus plan for the resistance's graffiti, read by the Fable planner

Read whole: `plan-opus.md` and the four scripts and three printed runs in `probes-opus/`, against
the code on `origin/main` at `7ec245eda`, the records M180, M185 and M181, the queue entries the
plans stand on, and my own probes in `probes-fable/`. Nothing was run again for this; every figure
below is one that one of the two plans' probes printed, and says whose. Neither plan is edited.

The short of it: the Opus plan is right about three things my plan has wrong or thin (how many
delivery trucks there are, what a torn or freshly pasted sheet does to a tag, and that the city is
not built anew each day), and it has an answer where mine only reports a problem (tags on bare
wall late in a run). It is wrong, I think, about where the tags go and so about how many are
needed, it keeps clear of less than the task asks, its truck share starts one task too early, and
it says there is nothing for the player while it changes the posters for every player and another
entry's pick.

## What it has that my plan lacks

1. **The delivery trucks are counted right there and wrong in mine.** Its third probe counts the
   day's plan *and* the pairs of trucks that close a street off her routes (`SealPlanner`): 13 to
   35 delivery trucks a day in the city, 0.8 to 2.7 in view on a route, and 11 to 30 of them are
   those pairs. My truck probe read the day's plan alone and printed 3 to 7 in the city and 0.3 to
   0.7 in view, which is the Opus count less the pairs (5.6 against my 5.8 on day 7). So my
   sentence that the trucks are few whatever the share is false by a factor of four to five, and
   my shares (one truck in two from two tasks, three in four from five) rest on the wrong count:
   with every body sprayed they would put about 1.2 sprayed trucks in view on a route on day 8,
   beside the 1.4 tags my plan shows that day. A sprayed truck would not be the rare second sign I
   described.
2. **It found that the boxy truck is almost never met where the queue puts it.** Only 8 of about
   120 blocks are shops, so a truck before shops is in view 0.00 to 0.21 times a route (its probe,
   by the purpose of the block), and a sprayed one a few times in a hundred walks. My plan says
   "only the boxy truck is sprayed" and never asks how many boxy trucks there are. Whatever is
   decided, this finding has to be in front of whoever decides it.
3. **A torn or pasted sheet is handled better.** Its rule, that the paint lies over a sheet that
   is whole and hung at dawn and beneath it otherwise, keeps the sign in sight when she tears the
   sheet (it shows on the wall through the tear and beside the scrap) and when a crew pastes over
   it (its edges show round the new sheet, which is 20 pixels broad under a sign of 26 to 30). My
   plan hides the whole tag for the rest of the day in both cases. That is wrong twice: the parts
   of the sign that lie on bare wall beside the sheet vanish with the paper, and her tearing a
   regime poster takes one of the resistance's signs off the street, which is the opposite of what
   the tear means. Its torn half is also read from what the run already saves
   (`PosterState.is_torn()`), so it holds on the days after with no memory of its own; mine needs
   a new signal on the poster walls and a day's set in a new node, for a worse picture.
4. **It has an answer for bare wall.** Both probes agree that nearly every blank cell is papered
   late (97% of cells on day 12 in its second probe; 99% of my standing tags over a sheet from day
   12). My plan reports this and leaves it. Its cells kept free of sheets give 2.65 tags on bare
   wall beside 2.05 on sheets on a route at the end. I think the way it gets there costs more than
   it says (point 4 below), but it is the only one of the two plans that delivers "on buildings
   and posters" on day 12.
5. **The city is not built anew between two days**, as it says (`main._on_summary_continued()`
   starts the next day in the same scene). My plan says in two places that the graffiti's node
   lives and dies with the day's simulation and that the sites are derived once per day's scene.
   My mechanism still holds, since it hands every front its tags again at each dawn and reads the
   count from the run each time, but the sentences are wrong.
6. **No two tags within twelve tiles of each other.** A plain spacing rule over the whole list. My
   plan has one tag to a front and nothing between two fronts that stand side by side.
7. **Tags over the whole city.** With all eight tasks done a walk to a far park still meets tags
   at its far end. In my plan the twenty-four nearest fronts are all within about three blocks of
   her door, and the outer two rings of blocks stay clean on every day of every run.
8. **Fewer pieces.** Four pieces and no new node, against six pieces, a new node and a move of the
   posters' own wall list in mine; five pull requests against six. For a weaker builder that
   counts.
9. **A real measure of the frame.** It reads the run log's `frame` lines (draw calls, objects,
   primitives) on the same still with and without tags. My plan counts paints through the
   recording drawer, which says what a front was told to paint and nothing about what the frame
   cost.

## What is wrong with it

### 1. Six tags a task, anywhere in the city: the first tasks are not seen, and nearness was not really tried

**Where:** "The design in short", section 1's table, section 2 ("A new task's six come anywhere in
the city").

**The case.** The entry judges that each task done shows a little more. In the plan's own table
53% of the routes pass no tag on day 7, with one task done, and 51% on day 8, with two: the second
task adds 0.14 of a tag to a route (0.70 to 0.84). A player who does one task and no more has 0.43
on a route by day 14, with nothing on 64% of the walks. A player who does the first two tasks and
then looks for what they did has even odds of seeing nothing, twice. The six tags of a task are
spread over 121 blocks and a walk's view takes in a small part of them, so most of the paint is
sprayed where she does not go.

**What was tried against it.** The plan turns nearness down on one trial: one tag of every six
taken from within 28 tiles of her home (`graffiti_plan_opus_2.gd`, "near28"). One in six is not
nearness, and its own lines show it moving the figures only a little because it was only a little.
My second probe orders every site by its distance from her door with a block of seeded spread: at
**three** a task 82% of routes pass a tag on day 7 (0.96 a route) and 90% on day 8 (1.43 a route),
against 47% and 49% at six a task here. My first probe measured the Opus scheme's ground too (six
tags anywhere in the city: 0.72 a route, nothing on 53%), so the two probes agree and the
difference is the order.

**The end is the same.** At eight tasks the plan has 48 tags, 4.70 on a route and a tag in view on
35% of the way; nearest-first has 24 tags, 4.2 on a route and 31% of the way. Twice the paint buys
nothing at the end and much less at the start. "Sparingly" (inbox #2259 in fluffy-finch) is the
player's word, and 48 of the 80 to 85 places a city has is more than half of them.

**What would be right.** Order the list by nearness to her door, at least for the first tasks,
and then three or four a task do what six do here. The plan's twelve-tile spacing can stay; my
order has nothing like it. The honest weakness of nearest-first is point 7 of the list above, and
a list that is near her door for the first three tasks and anywhere after would answer both; it
is measured by neither plan.

### 2. It keeps clear of less than the task asks

**Where:** section 2, "The candidates" and "One more filter".

**The case, by a shop.** Every blank cell is a candidate, so a tag can stand on the cell directly
beside a storefront. A shop that is shuttered carries its own small red scribble, and any shop can
shutter as the days wear on. The resistance's piece then stands a few pixels from the scribble the
task says it keeps clear of, and "told at a glance" is asked of two sprays side by side. The same
holds beside the entrance door and beside a fire escape's column, whose platform brackets reach 8
pixels into the cell next to it and are drawn in front of anything there
(`Building._draw_posters()`'s own comment). Section 3's row for the shuttered shop says only that
a tag is never *on* a storefront.

**What would be right.** Take a cell only where both neighbor cells are blank wall too. My probe
counted what is left: 203 to 253 cells on 67 to 76 fronts a city, which is enough for the spacing
rule at three or four a task and tight at six.

**The case, by a courtyard's passage.** The alley filter reads `CityMap.alley_lots()`, which holds
the through-alleys only. A courtyard's passage is laid as alley ground too
(`GameEnums.TileType.ALLEY`, in `CityGenerator` and `CityMap._repaint_block()`) and is not in that
list, while a chalk mark is placed by the tile's type (`ResistanceSteps`, placement `[ALLEY]`). So
a tag can stand at the mouth of a passage where a mark lies. **Right:** ask `map.tile_at()` for
alley ground round the cell, which is what my check does.

### 3. The truck's share starts at the first task, which is the day a truck holds the task

**Where:** section 1, "Trucks" and the paragraph "A truck's paint is not tied to the task".

**The case.** Day 7's task is the package at a delivery truck's drop, and day 7 is the first day
the count can be one. In the plan's own table that is the first day any truck is sprayed: 34
trucks in the city, 2.7 in view on a route, one in ten sprayed. So on about one walk in seven the
first sprayed truck she ever sees turns up on the day she is looking for a truck. An independent
hash makes the paint say nothing true about the package's truck; it does not stop the player
reading it as "that one", and nine times in ten the reading is false. The entry's rule is that no
tag shows which task or where one is (PLAYTEST-02 14); a false pointer breaks it as a true one
does.

**What would be right.** No truck sprayed at one task, with no look at the task: the share is zero
at a count of one, so day 7 has clean trucks only and day 8's sprayed trucks read as what the
package was for. That is in my plan. Its gentle ramp of a tenth a task is the better one of the
two after that, given the count in point 1 of the first list: a tenth for each task after the
first.

**A smaller slip in the same place.** "48 at the most" and eight in ten trucks do not hold on the
walk out of the city, which the plan counts "like any other": if the last night's step earns
progress as the others do (its `grants_progress` is the default, true), the count there is nine,
so 54 tags and nine trucks in ten. Nothing breaks, since the list is longer, but the plan's
maximum is not its maximum. Mine holds the count at eight.

### 4. The cells kept free of posters change the posters for every player, and the plan says there is nothing for the player

**Where:** section 2, "Wall or poster"; step 3; section 8.

**What holds.** The claim about the random numbers is true: `PosterWalls._paste_one()` always
takes its two values before anything else, so returning after them leaves every dawn's stream
where it was. Putting it in a step of its own, because it alone changes what a non-helper sees,
is right too.

**The cases where it costs more than it says.**

- **A player who never helps gets different walls.** About 43 cells are bare from day 4 on in
  every run. The task's condition is that the graffiti changes no existing draw of the seed; the
  numbers drawn are the same and the walls are not. Act III's walls of the dark uniform sheet are
  pasted whole (`PosterWalls._sheets_for()`, "whole walls, edge to edge" in its comment, the
  record M180), and one cell in such a wall is now a hole for the rest of the run, for a reason
  the player cannot see. The plan says so in half a sentence.
- **A poster crew pastes round a hole at its own hands.** `fronts()` still names the kept cell, so
  a crew can be sited in front of it. `PosterWalls._job_for()` starts a crew's queue with the cell
  it stands at; with that cell left out the crew, which she meets while it works, papers the
  cells to its left and right and never the one it faces. That is about one crew in thirteen.
- **"Every other sheet hangs where it hung before" is not true of a crew's wall.** A queue that
  skips a cell takes the next one out instead, so a crew papers a cell it would not have, and the
  sheets pasted over that one later show differently. Step 3's proof (the walls' sheets before and
  after, the same but for those cells) holds for the dawns and fails here.
- **It is the player's to decide, and section 8 says "Nothing".** It changes the regime's posters,
  which the player shaped over several playtests, to solve a problem of the resistance's paint. It
  should be put to them with a picture of a uniform wall with its gap and a crew at a kept cell.

**What would be right.** Keep it as its own step, as the plan does; name the three costs; ask the
player. If the answer is no, the tags are on sheets late in the run and the sign's breadth beside
the sheet is all the bare wall there is, which is my plan's position and the weaker picture.

### 5. Moving the boxy truck is another entry's decision, made in passing

**Where:** "The design in short" (its "one change to another entry"), section 1's "My pick", step 4.

**The case.** The entry busy-marten, both delivery bodies, has the boxy truck before shops and the
plain van on the streets people live in, as the orchestrator's pick that the player can overturn.
The plan replaces it with the boxy truck at every second place everywhere, by a hash of the tile,
and asks busy-marten's builder to build that. With it, half of what stands on a residential street
is the boxy truck, and "the plain van on residential streets" is gone as a rule. The finding is
right and needed. The decision is the player's: it changes what stands on every street of every
day, for all players, and the plan lists it under nothing for the player. Its column "sprayed,
seen on a route" also rests on the half as arithmetic, which the plan says itself.

**What would be right.** Put the finding and three ways to the player, each with its figure: the
boxy truck before shops only (a sprayed truck on a few walks in a hundred); the boxy truck on
every second place (the plan's pick); a sprout drawn for the plain van as well (two more pictures
and the player's yes). Build the truck's step so that it does not care which is chosen, which the
plan's "a look that wears paint" already does.

### 6. The count is refreshed by the poster walls, when the run already keeps the number

**Where:** section 2, "The count is read once a day, at dawn"; section 4, `count_the_tasks()`.

**The case.** `Graffiti` holds a copy of the count that is right only after
`PosterWalls.dress_for()` has called `count_the_tasks()`. The trucks read the same object, so what
a truck wears depends on the poster walls having been dressed first: one module's freshness hangs
on a call in another, and a path that plans events without that call (a rig, a later change to
the dawn's order) sprays by yesterday's count with no error. The plan's reason for the copy is
that reading on every question would be the live reading. That is true of `progress()`. The
resistance's run part already keeps the count as the dawn photographed it (`_dawn_progress`,
saved, put back by `give_back()`).

**What would be right.** One reader of that field (`progress_at_dawn()` in my plan), asked
whenever anything asks. No `count_the_tasks()`, no copy, no order to keep, and the test "nothing
changes until it is called again" becomes "a task done today changes nothing until the dawn".

### 7. Step 2 is several mechanisms in one pull request

**Where:** section 7, step 2.

**The case.** The task asks for one mechanism a pull request. Step 2 brings the six pictures and
the atlas list, two tuning constants, the list of places, the count, the building's two
hand-overs, the paint over and under a sheet (which reaches into `PosterWalls._refresh_wall()`
and `_work_the_crews()`) and a line in the run log, with suites for each. A reviewer cannot hold
"is the placement right" and "is the layering right" apart in it, and a weaker builder who gets
the layering wrong holds up the tags.

**What would be right.** The pictures first (they can start today, beside the fire's change of
`building.gd`); the tags drawn over whatever is on the cell; then the over-and-under rule as its
own step. My plan splits it that way and pays for it with one more pull request and a move of the
posters' wall list that the Opus plan shows is not needed.

### 8. Smaller points

- **Section 3, the shuttered shop's row:** "always one of the three signs in two of the four
  pairs" does not parse; a piece is one sign in one pair. The row needs the adjacency of point 2.
- **Section 4, `Graffiti._init(run: RunState, ...)`:** it is handed the whole run where it reads a
  seed, one stream and the resistance's part. The project hands the part, not the whole
  (`CityFronts`' header says why). A test then builds it without a run.
- **Section 6:** no test that a run saved and loaded shows the same walls, and none that holds
  what a tag keeps clear of, since the plan has no such rule of its own.
- **Section 2, the look:** a bag of twelve from the stream gives twelve different looks in a row
  but lets two neighbors on the street wear the same sign or the same pair. Cheap to rule out: the
  place's number modulo three and modulo four.

## The differences, one by one

| | Opus | Fable | Which I would take now |
|---|---|---|---|
| Tags a task | 6, 48 at most | 3, 24 at most | 3 or 4, with the order below. Six is what a spread over the whole city needs to be seen at all, and it is still not seen after the first two tasks. |
| How a spot is chosen | one shuffled list over the city, 12 tiles apart | one tag to a front, the fronts nearest her door first | Nearest first for the first tasks, with Opus's spacing; open and unmeasured whether the later tasks should go anywhere in the city, which would mend my empty outer rings. |
| What a spot keeps clear of | windows, doors and shops by the posters' own list; 2 tiles from a through-alley | the same, and blank wall on both sides, and 3 tiles from any alley ground | Mine. The task names the shuttered shop's tag and the mark's alley. |
| Bare wall late in the run | every second place kept free of sheets for the whole run | none; 99% of tags over a sheet from day 12, put to the player | Opus's, **if the player says yes** to a hole in a papered wall and a crew at a bare cell; it is theirs to say. |
| Trucks | a tenth a task from the first; the boxy truck moved to every second place | none before two tasks, then a half, then three quarters; the boxy truck where busy-marten puts it | Opus's count and its ramp, from the second task; where the boxy truck stands goes to the player with Opus's finding. My shares are withdrawn: they were set on a count four to five times too low. |
| A sheet torn or pasted in her view | paint beneath a torn or freshly pasted sheet, over a whole one hung at dawn | the tag hidden for the day, back at dawn | Opus's. Mine removes a sign of the resistance when she tears a poster. |

## Where reading it showed my own plan wrong

- The truck count, and with it section 1's last paragraph, the second row of its table and the
  truck lines of "least sure" (point 1 of the first list).
- The tear and the paste (point 3 of the first list): step 5 of my plan should be Opus's rule.
- "Lives and dies with the day's simulation" and "once per city scene" (point 5 of the first
  list).
- The move of the posters' wall list into a class of its own is not needed if the poster walls
  hand the tags over, as Opus has it; it is one pull request my plan can lose.
- My reason for calling a sign a `motif` in code says the project's warnings refuse a name that
  shadows `sign()`. The project turns four warnings into errors (`project.godot`) and that one is
  not among them, so Opus's `enum Sign` and `func sign()` are not refused; `motif` is a
  preference, not a need.
