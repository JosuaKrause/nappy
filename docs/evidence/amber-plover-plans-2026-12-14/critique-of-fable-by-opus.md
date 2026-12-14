# Critique of the Fable plan (`design.md`), by the Opus planner

Read against main at `7ec245eda`, the player's recorded words and the probes of both sides. For the points where the
two plans differ I ran both placement rules on the same ten cities, the same routes and Fable's own view rule:
`probes-opus/graffiti_compare_5.gd`, printed in `run-5.txt`. The truck's dice are checked in `graffiti_hash_6.gd`,
`run-6.txt`. Places are given as `design.md`'s section and, where useful, line.

Most serious first. Points 1 to 4 are faults; 5 to 7 are choices I think are worse, with their numbers; 8 to 11 are
small. What it has that my plan lacks comes after, and it is not little.

## Faults

### 1. One of the four color pairs can never appear on a truck (section 4, `GraffitiSpread`, line 316 on: `sprays_the_truck_at`, `truck_pair_at`)

The two rolls are `hash(string)` modulo 4, on the same string, the second with `-pair` at its end. Godot's hash of a
string multiplies by 33 for each letter, and 33 leaves 1 when divided by 4. So modulo 4 it is only the **sum of the
letters**, and the second roll is the first plus a constant. Measured over 26,880 tiles on days 8 to 14:

| Share | Pairs that appear, as written | The same with a seeded generator |
|---|---|---|
| 2 quarters (2 to 4 tasks) | 1 and 2 only | all four, evenly |
| 3 quarters (5 to 8 tasks) | 1, 2 and 3 only | all four, evenly |

Pair 0, pink in pale green, is never on a truck; dark green in rose only from five tasks. The player said yes to four.
The first roll is no die either: along a sidewalk it runs `1230123012230123...`, so neighbors answer together: for two
trucks two tiles apart, as the pair that closes a street may stand, both are clean on 6% of the places at one half
(25% for real dice) and on under 1% at three quarters (6%).

No test in section 6 sees it. **Right:** seed a `RandomNumberGenerator` with the hash and take two values from it, as
`PosterWalls._job_for()` does, or the mixed tile hash of `LookSpec._tile_hash()`, which exists for this reason. And a
test that every pair comes up among the sprayed trucks of a few hundred tiles. The other `hash()` picks with a small
power of two inherit it: the pair offset `p` and the cell pick on a wall of 2, 4 or 8 accepted cells. Those only make a
pattern, not a hole.

### 2. Tearing or pasting makes paint vanish from bare wall in front of her (section 3, "Torn in her view", lines 254 to 260)

The plan says three things that cannot all hold: "a sign always lies on the wall on both sides of its sheet" (section
1), a tag "never appears or goes while she looks" (section 3, from every danger cue), and "torn in her view, the tag
goes with the paper ... is not drawn for the rest of the day". A sheet is 20px broad, a sign 26 to 30, and it reaches
about 7px above the sheet. She pushes a sheet, and the paint **on the wall beside it and above it** goes out too. The
same when a crew pastes: a 20px sheet wipes 30px of paint. She stands at the wall at that moment; a tear is the one time
she looks at this very cell.

**Right:** the paint goes under the paper instead of away. Pasted today, or torn: draw the sign, then the sheet. The
new sheet covers its middle and the edges stay; the torn one shows the sign on the wall where the paper came off. It
costs nothing (the same two pictures in another order) and removes `cover_at()`'s reason: what is handed is "under", not
"none". Its own flaw is smaller and I state it: the scrap of paper that stays hanging turns clean.

### 3. The trucks are counted without the ones that close streets, and the place of the boxy body is missed (section 1, line 103 on; "least sure")

"3 to 7 parked delivery trucks stand in the whole city" counts only the day's own plan (`GameDawn...placements()`).
`SealPlanner` closes streets with pairs of the same row, `delivery_van`. With those (my third probe) it is **34 on day 7,
35 on day 8 and 13 to 17 after**, and 0.8 to 2.7 in view on a route, not 0.3 to 0.7. The text names only the trucks sent
ahead of her as missing, so the "floor" it calls this is three to six times too low for the city. "The trucks are few whatever the share" is
wrong, and the shares were chosen on it.

The reverse error stands beside it. Only the boxy body is sprayed, and the entry busy-marten has that body **before
shops only**. Shops are 8 of about 120 blocks: a route has 0.00 to 0.21 trucks before shops in view. So with that
placing the plan's three-in-four gives about one sprayed truck in eight to seventy routes, and on day 10 none. The player's
"the truck should follow the same rule" is then built and not met. The plan measures "as today's one body" and says
step 6 will measure again; it does not say that the rule as it stands empties the step, and it asks the player about the
**plain van's paint** instead, which is not the question. **Right:** say in the plan that the boxy truck has to stand on
ordinary streets too (my pick: every second place), and have busy-marten built so.

### 4. Nearly every tag on a poster is put to the player, who has answered it (section 8, point 1; section 1, line 95 on)

The player's words are graffiti "on buildings **and** posters" (inbox #2259 in fluffy-finch), and the item says "on the
wall of a building and on a poster". The plan's result is 99% on posters from day 12, 82 to 93% on days 8 to 11. That is
the second half of the sentence only. `CLAUDE.md` says an open point their recorded words answer is never put back to
them, and the pick, "leave it so", is the one that goes against the words. That a sign's edges lie on the wall does not
make it a tag on a building.

The reason given against the cure is not right: keeping some cells free "changes what the posters paste for a seed".
`PosterWalls._paste_one()` takes exactly two values for every cell; take them, then skip, and every other sheet of the
run hangs where it did. Only the kept cells differ. **Right:** every second place is kept free of sheets for the whole
run, the same for a player who never helps. On my list that is at most 43 of some 550 cells, and at eight tasks a route
passes 2.65 tags on wall and 2.05 on posters. On Fable's list of 24 it would be 12 cells.

## Choices I think are worse

### 5. Nearest her door first: the paint stays on her own street (section 2, "The order is the run's")

Measured, every task done on its day; "far half" is the part of a route more than half its reach from her door:

| | Fable: 3 a task, nearest first | Opus: 6 a task, over the city |
|---|---|---|
| Day 7, routes with none | **26%** | 46% |
| Day 7, tag in view, half near her door / far half | 22% / **0%** | 5% / 6% |
| Day 9 (3 tasks), near / far | 43% / 4% | 21% / 16% |
| Day 11 (5 tasks), near / far | 44% / 8% | 30% / 28% |
| Day 14 (8 tasks), near / far | 51% / 18% | 37% / 41% |
| Newest task's tags: routes that see none of them, day 12 / day 14 | 69% / 73% | 59% / 44% |
| Tags standing at the end, mean steps from her door | 42 | 78 |

Three consequences the plan does not state:

- **Someone who does one or two tasks never sees a tag away from home.** The city she walks through says nothing.
- **Growth fades.** Each task's three are further out, where routes fan apart, so the later a task, the fewer walks
  show that anything was added: "each task done shows a little more" is what the item is judged by. The plan's own
  figure for it, "a third to three quarters of the routes", is admitted to be from another order (the block rings), and
  with the chosen order it falls to 27% on day 14.
- **Paint tells her which way home is.** Thick near the door and thin far off is a bearing, in a game about finding a
  way. Section 2 says a tag can tell nobody where a task is; it does not look at this. It is also a resistance that
  draws a ring round the house of the woman who helps it.

### 6. Three a task against six

Not a big difference at the end: 4.19 against 4.91 tags on a route, 30% against 39% of the way. "A few tags" (the
suggestion the player said yes to, #2268) is nearer to three than to six, and 24 is nearer to "sparingly" than 48. So
the number itself is not a fault. It works **only because of** point 5: three a task spread over the city would show
too rarely (Fable's own measurement: seven routes in ten with none). The two choices have to be judged together.

**What would be right, I think, is neither plan whole.** The Opus list with its three places nearest her door moved to
the front (`mixed` in the probe): on day 7 only **17%** of routes have none, better than both, the far half is not
empty (4%, then 13% on day 9 and 26% on day 11), and no two tags stand within 12 tiles. At six a task it ends high, 42%
of the way on day 14; four or five a task in that order should be tried before the number is fixed. That was not run.

### 7. The share of trucks has flat steps (section 1, the table)

0, 0, 2, 2, 2, 3, 3, 3, 3 quarters: tasks 1, 3, 4, 6, 7 and 8 change no truck, and the second turns half of them at
once. "The same rule" as the walls is more with each task, and the plan's own test for the walls calls "a flat step" the
thing that breaks it. **Right:** an even rise, the same at every task from the second on, for example one tenth a task
(0, 0, 0.2, 0.3, ... 0.8). Clean trucks are still met at the end.

## Smaller

8. **`progress_at_dawn()` is not the same all day** (sections 1 and 4). `RunCalendar.finish_day()` photographs the run
   after a **won** day, so the number rises while the same city still stands; the next day starts in that city without a
   reload (`main`, `RunFlow.Step.NEXT_DAY`). `GraffitiSpread` asks it live "at any moment of a day". Between the win
   and the next dawn a truck streamed in, or a front handed its tags again, would be dressed by tomorrow's count. The
   window is short and the game is mostly paused in it, so it may never show, but the sentence "right at any moment"
   is false. One reading at `day_dressed`, kept for the day, closes it.
9. **`BlankWalls.add()` fails the repository's own check.** It is public, used in the game only by its own file
   (`of()`) and called by the suites to fill a list by hand: `tools/check_test_only_members.py` calls that "own file
   only" and refuses it. The plan quotes that check in step 4. Hand the lists to the constructor instead.
10. **Step 4 ships a picture the plan calls wrong** (step 5's last line): a tag floating over a sheet torn under it.
    With the rule of point 2 there is nothing to split off; over and under belong to the first drawing.
11. **Weight.** Five new classes (one a node), a refactor of `PosterWalls.setup()` and a signal between two nodes,
    before a first tag. `PosterWalls` already knows the cells, the sheets and both moments; which of paint and paper
    lies on top is one fact about one cell, and here it is split over two nodes. `GraffitiSpread` as the one holder of
    the count, and the sites as a value with no count in it, are good and I would keep both; `BlankWalls` and
    `GraffitiWalls` are the two I would drop.

## What it has that mine lacks

- **The first task is seen.** My list leaves 46% of the day 7 routes with no tag, and more than half of them on later
  days for someone who stops at one task. Fable's 26% is simply better, and the first task is the one that matters
  most. Points 5 and 6 above are how I would take it over.
- **Blank wall on both sides of a tag.** My plan lets one stand right beside a door, a shop or a fire escape, whose
  platform's brackets reach 8px into the next column and would lie over the sign. I checked windows and storefronts and
  missed this. It should be in the final rule; my list of 80 to 85 places has to be counted again with it.
- **No sprayed truck on the day a truck holds the task.** On day 7 my one in ten lets a sprayed truck stand there while
  she looks for the truck with the package, and "that is the one" is the natural reading. None at one task is right.
- **A shift of up to 6px along the wall**, so signs do not sit on the grid of the cells. Mine do.
- **Looks that never repeat in a row**: sign and pair step by the place in the order, so twelve tags running are twelve
  looks. My bag also gives twelve different ones, but two neighbors can share a sign or a pair.
- **The count for each number of tasks in a table** (`TAGS_AFTER_TASKS`), which can give the first task more than the
  rest without a second rule. Mine is one multiplication.
- **`motif` instead of `sign`.** `sign()` is a function of the language and the project's warnings refuse a name that shadows
  one, as Fable notes. My `GraffitiLook.sign()` needs the other word.
- **Its cost of standing a city is measured** (9 to 18 ms, most of it paid today by the posters). Mine is a guess, and
  my comparison of every cell with every kept one is the dearer of the two.
- **Better proof around the edges**: that `run.posters().to_data()` is the same with no task and with eight, that a save
  keeps the count, which suite already covers the dev flags (`tests/test_run_config.gd`), the skills each step loads,
  that a pickup adds nothing, and that the escape can read nine tasks.
- **It says that the birds tangle with the leader's face** and that the pale notices were never tried. My plan does not
  mention that some sheets may carry some signs badly.
