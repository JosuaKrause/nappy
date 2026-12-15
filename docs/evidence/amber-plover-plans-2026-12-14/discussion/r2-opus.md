# Round 2: the Opus planner's answer to `plan.md`

**Signed, with the replacements below.** No decision is fought. Every figure taken from `run-8.txt` is copied right, and the
comparison of the two orders agrees with `graffiti_round1_mix.out.txt`. What follows are places where a builder would
be stopped, or would build something else than is meant.

## The drafter's three decisions

- **Paint over and beneath in pull request 3: agreed.** The hand-over with two lists is the rule itself.
- **`GraffitiPlaces` and `Graffiti`: agreed.** A list with no count in it, and one holder of the count.
- **Wall places at the even positions: agreed.** Checked: the eleven nearest are positions 0 to 3 and 4, 8, ... 28, and
  nine of them are even. So near her door the paint is on walls, and the sprayed posters are met mostly further out.

## Can each section be handed to one builder?

| Pull request | As it stands | After the replacements |
|---|---|---|
| 1, `--tasks N` | nearly: the README's flag table is missing (12) | yes |
| 2, the pictures | yes; one thing to know about names (11) | yes |
| 3, the tags | no: 1, 2, 5 and 6 | yes; it is the largest, but one mechanism |
| 4, the wall places | nearly: 2 and 7 | yes |
| 5, both bodies | not ours; its line names a private function (8) | yes |
| 6, the sprayed truck | no: 9 and 10 | yes |

One thing is confirmed by a run: the seeded dice of 6, next to `LookSpec`'s tile hash for the body. At one half, two
trucks 1 to 12 tiles apart are both sprayed on 23 to 25% of the places, and the body does not go along with the paint
(24% sprayed and boxy). No pattern.

## Replacements

Each is the text in `plan.md`, then what stands there instead.

**1. The end of the list follows the table.** "Five a task is one line of the table" is not true while the list
says four, three and 32.

Old:
```
3. Order them. The first task's four are the four kept places nearest her door (steps across plus down from
   `map.home_tile()`, ties by y then x). Every later task takes first the nearest place still free, then three in the
   shuffle's order. The list ends at 32.
```
New:
```
3. Order them. How many places a task takes is the table's step, `GRAFFITI_AFTER_TASKS[n] - GRAFFITI_AFTER_TASKS[n - 1]`,
   four today, and never a number of its own. The first task's are the kept places nearest her door (steps across plus
   down from `map.home_tile()`, ties by y then x). Every later task takes first the nearest place still free, then the
   rest of its step in the shuffle's order. The list ends at the table's last number, 32 today, or where the places do.
```

**2. How a look is made, and no method before its caller.** `is_wall_place()` has no caller until pull request 4, and
`tools/check_test_only_members.py` refuses a member only a test reads.

Old: `` `which_sign()`, `fill()`, `outline()`, `shift()`. The four pairs ``
New: `` `static func of(which: Sign, pair: int, shift := 0.0)`, `which_sign()`, `fill()`, `outline()`, `shift()`. The four pairs ``

Old:
```
- **Files:** new `src/city/graffiti_look.gd`, `src/city/graffiti_places.gd`, `src/city/graffiti.gd` (without
  `keeps_bare()` and `on_a_truck_at()`); `tools/layer_map.py`; `src/palette.gd`; `src/autoload/tuning.gd`;
```
New:
```
- **Files:** new `src/city/graffiti_look.gd`, `src/city/graffiti_places.gd` (without `is_wall_place()`),
  `src/city/graffiti.gd` (without `keeps_bare()` and `on_a_truck_at()`); `tools/layer_map.py`; `src/palette.gd`;
  `src/autoload/tuning.gd` (without `GRAFFITI_TRUCK_TENTHS`);
```

**3. "Never near a task's" is not true and not wanted.** A tag can stand beside a task by chance, since only alleys are
kept clear; keeping clear of the others would itself tell where they are.

Old:
```
- **Nothing happens at a tag**: no thought, no arrow, no line she can read. Its look comes from its place on the list
  and means nothing, and its place is never near a task's (PLAYTEST-02 14).
```
New:
```
- **Nothing happens at a tag**: no thought, no arrow, no line she can read. Its look comes from its place on the list
  and means nothing, and its place is chosen without looking at any task, neither toward one nor away from one
  (PLAYTEST-02 14).
```

**4. The last line of "Paint and paper".** The scrap does turn clean and a crew's sheet does cover paint.

Old:
```
sheet, the sign is on the wall behind and the scrap that hangs is clean. Nothing appears, vanishes or is hidden while
she looks.
```
New:
```
sheet, the sign is on the wall behind and the scrap that hangs is clean. The paint on the wall beside a sheet never
changes while she looks; only the paper does, torn by her or pasted by a crew.
```

**5. The drawing's order cannot be tested as written.** `tests/recording_front_drawer.gd` records what goes through
`FrontDrawer`; a sheet does not go through it (`Building._draw_posters()` asks `PosterArt.texture_for()` and draws itself).

Old:
```
| `test_city_decay.gd`, through `tests/recording_front_drawer.gd` | A tag paints outline, then fill, each in its color, at its shift; beneath before the sheet and over after it, both before the door and the fire escape; a burnt front paints none | swapped order or color; the order in `_draw()`; the missing return |
```
New:
```
| `test_front_graffiti.gd` (new): a `Building` with `tests/recording_front_drawer.gd`, and for the sheet a fake `PosterArt` handed in by `use_poster_art()` whose `texture_for()` adds a line to the same record, since a sheet is not painted through the front drawer | A tag paints outline, then fill, each in its color, at its shift; beneath before the sheet and over after it, both before the door and the fire escape; a burnt front paints none | swapped order or color; the order in `_draw()`; the missing return |
```

**6. The order inside `PosterWalls`, and the log's line.**

Old:
```
  `dress_for()` empties a set `_pasted_today` first; `_work_the_crews()` adds the cell it pasted. `_refresh_wall()`
```
New:
```
  It keeps the object alive: a signal's connection does not hold a `RefCounted`.
  `dress_for()` empties a set `_pasted_today` first; `_work_the_crews()` adds the cell it pasted before it calls
  `_refresh_wall()`, or the new sheet would be drawn under the paint. `_refresh_wall()`
```
Old:
```
  After the dawn's count it writes one line to the run log if any stand, such as "12 tags of the resistance stand
  after 3 tasks". Written, never read.
```
New:
```
  At the end of `dress_for()` it writes one line to the run log if any stand, with the walls' own kind:
  `trace.note("scar", "12 tags of the resistance stand")`, the number from `standing()`. Written, never read.
```
(The old line names the tasks, which no method answers.)

**7. Pull request 4, how the dawn skips.** The dawn calls `_paste_one()` in two places; the second, for torn sheets, has
to stay as it is.

Old:
```
  `src/city/poster_walls.gd`: the dawn's call of `_paste_one()` (the function that pastes one sheet on one cell, for
  the dawn and the crews alike) takes its two values first and then pastes nothing if the cell is kept bare and
  `PosterState.has_sheet()` says none hangs there; a crew's call is untouched, and so is `_job_for()`.
```
New:
```
  `src/city/graffiti_places.gd` (`is_wall_place()`);
  `src/city/poster_walls.gd`: `_paste_one()` (the function that pastes one sheet on one cell, for the dawn and the crews
  alike) gets a last parameter, `may_hang_the_first := true`. It takes its two values, then returns if that is false
  and `PosterState.has_sheet()` says none hangs there. Only the first loop of `_paste_the_dawn()`, over the cells the
  wall's working covers, hands it `not _graffiti.keeps_bare(tile)`. The dawn's second loop, over torn sheets, a crew's
  call and `_job_for()` are untouched.
```

**8. Pull request 5: `_tile_hash()` is private.**

Old:
```
  `LookSpec._tile_hash()` (the mixed hash of a tile that already picks a row's picture), and the body a parked truck
  has can be asked of it. Before shops only, a route has 0.01 to 0.21 boxy trucks in view and a sprayed one is met on
```
New:
```
  `LookSpec.variant_at()` with two pictures (what already picks a row's picture by its tile), and the live event answers
  which body it has. Before shops only, a route has 0.01 to 0.21 boxy trucks in view and a sprayed one is met on
```

**9. Pull request 6: a file is missing, and three facts for the drawing.** The picture names of events are constants of
`event_pictures.gd`. `EventDrawer.paint()` cannot mirror, and need not.

Old:
```
  beside the picture's variant, `paint()`); `src/events/simulation/views/event_vehicle_look.gd` (if the body is the
  boxy truck and `paint()` is not null, outline then fill at 3 across and 20 down from the truck picture's corner,
  with `EventDrawer.paint()`, which takes a color); `docs/EVENTS.md`.
```
New:
```
  beside the picture's variant, `paint()`); `src/events/simulation/views/event_pictures.gd` (the two pictures' names);
  `src/events/simulation/views/event_vehicle_look.gd` (if the body is the boxy truck, it shows its side heading east,
  the one way the game parks it, and `paint()` is not null: outline then fill at 3 across and 20 down from the truck
  picture's corner, with `EventDrawer.paint()`, which takes a color; no other view wears paint). The 3 and 20 are
  measured on the evidence's `boxy_truck_east.png`; if pull request 5's picture has another size or corner, they are
  measured again there. The thought bubble and the badge at the screen's edge show the clean truck; `docs/EVENTS.md`.
```

**10. Pull request 6: a test with a number.** "Not more often than the share allows" cannot be written as a check.

Old:
```
  the same pair and wears the sprout; **every pair comes up** among the sprayed trucks of a few hundred tiles, and two
  tiles two apart are not sprayed together more often than the share allows (broken by a hash modulo 4).
```
New:
```
  the same pair and wears the sprout; **every pair comes up** among the sprayed trucks of a few hundred tiles; and at
  five tasks, over a grid of at least 1000 tiles, a tile and the one two east of it are both clean on 15 to 35% of the
  places (a fair roll gives 25%; a hash modulo 4 gives 6% and fails).
```

**11. Pull request 2: the names.** Add to its "Files": "The region's name is the path under `art/` without the ending,
`graffiti/sprout_wall_outline`: one folder and one slash, the shape `tests/test_atlas_events.gd` reads a picture's name
by, so no folder inside `art/buildings/` or `art/events/`."

**12. Pull request 1: two lines.** Add to its "Files": "`README.md`, the table of the flags, beside `--nerves`. The flag's
help says that five or more also offers the last night's sabotage, since that reads the same number."

**13. A test that holds nothing, and one that cannot see its order.** In the row of `test_graffiti_places.gd`:

Old: `On a made grid of three cells the list has three; making it draws from no generator but the one handed in | an index past the list; a shared stream`
New: `On a made grid of three cells the list has three | an index past the list`

(It is handed its one generator and knows no other.)

Old: `positions 4, 8, ... 28 are each the nearest still free; the rest keep the shuffle's order | sorting the whole list by distance`
New: `positions 4, 8, ... 28 are each the nearest still free; the places between them are not in the order of distance | sorting the whole list by distance`

**14. Who closes which entry.** Add after the first paragraph of "The pull requests": "Pull request 4 finishes amber-plover
and 6 finishes the third item of quiet-bunny and the truck's item of pebbly-squirrel: each takes its entry out of the
queue and writes its record (the skill **committing**)."

**15. "Seen on the way", the ground: it can be said.** `GRASS_VARIANTS` is 8 and `DAMAGE_VARIANTS` is 6.

Old:
```
  string's letters and so runs in step along a row, the fault `probes-opus/run-6.txt` shows for the truck. Not
  checked: what the two counts are, and whether the ground shows a pattern.
```
New:
```
  string's letters and so runs in step along a row, the fault `probes-opus/run-6.txt` shows for the truck. The grass
  has 8 pictures, and 33 leaves 1 when divided by 8 too, so its pick does run in step; the damage has 6, where only odd
  and even do. Not checked: whether an eye sees it on the ground.
```
