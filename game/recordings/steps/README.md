# A recorded walk: what both games write of each step

One day, walked once, written down step by step. The old game writes it while it plays, the new one while it plays
the same walk again, and `runner-and-comparer` says at which step, in which thing and in which number the two first
differ. It is rung 4 to 6 of the proof (`docs/todo/2026-12-29-leafy-quail/plan.md`, section 8).

**A step is written as a fingerprint for each group of things** (the walkers, the cars, the live events, what is
drawn), so that a day stays small and a difference still names its group. The small groups are written whole in every
step. **Any step can be written whole**, which is asked for round the step a comparison has named: the day is played
again and written with those steps whole.

## The form

Little-endian throughout. A number of 32 or 64 bits is its bits, never its decimals. A file is a head, records, and an
end.

**The head**: the four bytes `NWLK`; a `u32`, the form's number, 1; a `u32`, how many bytes of text follow; the text,
UTF-8, one line for each of these in this order, name and value with a tab between, each line ended by a line feed:

| Line | Its value |
|---|---|
| `walk` | the walk's name in `walks.tsv` |
| `game` | which game wrote it, in words: `old last-godot`, `new` |
| `moved by` | `keys`, or `places` where her place was given |
| `seed` | the run's seed, a whole number |
| `day` | 1 to 14 |
| `steps a second` | 30, as the game steps; 60 in a scene recipe |
| `steps` | how many steps the walk has, from the first to its end, 1 at the least |
| `settings` | the dev flags the day was begun with, with one space between, or `-` |
| `run` | the run as the day began, the save's JSON in one line, or `-` for a fresh run of that seed |
| `answers` | the MD5 of `answers.tsv` beside this file, in hex (`FileAccess.get_md5()`) |
| `group` | once for each group, in order: its name, a tab, and its quantities as `name:width`, a tab between |

The `group` lines are those of `groups.tsv` beside this file, letter for letter. So a file made by another list is
refused with the line that differs, and a recorder needs no list of its own: it reads this one. So is one whose questions
were written down by another `answers.tsv`.

**`steps` is the walk's own number, and a file may hold fewer**: one that was ended early on purpose, or the new game's
whose day ended sooner. Two such files are never the same walk to its end, and the comparison says so.

**Three kinds of record** follow, each begun by one byte:

- `W`, a word: a `u32`, the word's number, which is Godot's `hash()` of the text; a `u16`, how many bytes; the text. It
  stands before the first step that has the word in a group written whole, and once in a file.
- `S`, a step: a `u32`, its number, 1 for the first and one more for each that follows; then every group in the order of
  the head:
  - a byte: 0 for a fingerprint, 1 for whole, 2 for a group this game does not say, 3 for a print of each question,
    which `answers` has in place of 0 and no other group has;
  - for 0, 1 and 3 a `u32`, how many things there are, for 3 how many questions;
  - for 0 eight bytes, the fingerprint; for 1 each thing in order, its quantities in the order of the head; for 3 each
    question's print of ten bytes, in the order of their bytes.
- `E`, the end, once and last: a `u32`, how many steps were written; sixteen bytes, the MD5 of every byte of the file
  before them. Nothing follows. A file without it was cut short, and is refused.

**A fingerprint** is the first eight bytes of the MD5 of what the group would be if it were whole, its count included.
MD5 is what Godot has built in (`HashingContext`), so that the old game reckons it fast; it guards against nobody.

**A question's print** is its seam, one byte; the first five bytes of the MD5 of the question, which is the first 65
bytes of each of its lines in `answers`, seam to `sixth`; and the first four of the MD5 of what stands behind those in
all of its lines, one after the other: turn, line and number, 13 bytes each.

**Widths**: `f32` and `f64`; `i32` and `u32`; `u8`; `word`, a `u32` that is a word's number.

## All that is planned

Beside each recording lies `NAME.plans.txt`, as the walk begins and as it ends, and for each section of the escape: a line
`== step N`, then a line for each event planned anywhere in the city (row, role, mast, places and times by the bits of the
numbers), then the city's ground row by row, `#` where nobody can walk. `steps play --plans FILE` writes the new game's.

## What the resistance sent

Beside each recording lies `NAME.sent`: what the old game's resistance sent among the live events, the neighbor who leaves
for work each morning and who waits at a task. The new game sends them itself, so nothing of
it is handed to it: the file says whom to look for where two walks differ. A line has four cells with tabs between: the step, 0 for the dawn; what was
done; a word; and places, each part the four bytes of an `f32` in hex, the lowest first.

| What | Word | Places |
|---|---|---|
| `draws` | how far, in px | round where the ground was drawn before a way was laid |
| `spawns` | the row | where, which way it faces, then its way |
| `goes in` | who, counted from 0 in the order they were sent: at the door its way leads to | none |
| `retires` | who | none |

What a task does to the run (its progress, the marks, what is told of it) is not in it.

## The groups

A step is taken at its end (`ports::StepPart::ToldIsRead`), but `given`, which is taken in its middle. What each
quantity means stands where the list is made: `ports::fingerprint` for twelve of them, `groups.rs` of
`runner-and-comparer` for `given`, `answers` and `draws`; where the old game has it, under "What some quantities are".

| Group | Written | Things |
|---|---|---|
| `given` | whole | one: the keys held in this step, and she and the camera right after her own step; none in a last step she did not take |
| `her`, `camera`, `baby`, `day` | whole | one each |
| `orders to her` | whole | one for each order of the step, in the order given |
| `walkers`, `cars` | fingerprint | each, in the order the crowd walks them |
| `events` | fingerprint | each live event, in the order they came |
| `warnings` | whole | each at the picture's edge |
| `ground written` | whole | each tile that was laid shut or opened in the step |
| `told` | whole | each thing that happened, in the order told |
| `drawn` | fingerprint | each thing over the still ground that touches the picture, then the screen's own; none in the walk's last step |
| `draws` | whole | one for each kind of generator: how many random draws those of today have taken |
| `answers` | a print for each question | each number of each answer at the seven seams |

**`given` is what the walk is played from.** A recording holds the keys and her place, so one file serves both proofs:
her place given, and everything else held to the bit; or her keys alone, and her slide held by a bound. She is taken
**right after the camera's place is noted** (`ports::StepPart::CameraPlace`): she has gone her own way by then, and what
may put her elsewhere in the same step, a door that lets her out, comes later.

**A walk may hold more than one section of the escape.** The screens between them are no steps. A section that was lost and is
tried again has ended in a step with the phase 2 in the middle of the walk; the building's exit is reached in the picture after
a step, which the next one shows. Once the city is won the steps go on, the phase 2 in each, until she is led into the tunnel or
across the bridge.

**The step in which the day ends may have no `given`.** Where the day's clock, her goal or the cordon ends it, the old
game stops before her own step (`main.gd` steps before her and pauses the tree), so nothing is given in it: `given` is
whole with 0 things, and every other group is there as in any step, she as she stands. Only a step with the phase 2 and
the walk's last may be so. `play` hands the game what the step before was given, which a game whose day ends there too never reads; one whose
day goes on differs in `day`. Where the baby, an event or a car ends the day, she has taken her step and `given` holds
it.

**`draws` counts and does not look at the generators' insides.** A generator's draws are the steps of its row from
where its seed put it to where it stands; those of one name are added up over all that are alive, the low 32 bits kept.
`draws_between()` in the crate works it out from the two states, and "For the recorder" below has it for the old game.

**`answers` are looked up by their question**, never by the order they were asked in. A question is:

- `seam`, 0 to 6, by the table under "What both games may leave empty"; it follows from the function;
- `asked in`, the part of the step that asks, by its name in `ports::StepPart`;
- `asker` and `which asker`: `walker`, `car` or `event`, and its place among those of its kind as the game walks them,
  from 0; the empty word and 0 where the part itself asks;
- `asked`, the function's name in `answers.tsv`;
- six numbers, those it is asked with, 0 where it has fewer; -0 is written as 0. A question of more than six numbers
  puts Godot's `hash()` of the rest, from the sixth on, in the sixth. **What is hashed is an `Array` of floats**, each
  number made one with `float()`: Godot hashes `[1.0, 2.0]`, `[1, 2]` and a `PackedFloat64Array` to three different
  numbers, and only the first is this one (188,094,798).

Each number of its answer is a thing: the question, `turn`, `line` and `answer`. Line 0 says how many numbers the answer
has, and they follow from line 1, as the question's are written but with -0 as it is. A question asked again with the
same answer as before is written once; where the answer has changed meanwhile it is written again with the next turn.
**They stand in the order of their bytes**, of seam to line, which is the order of those bytes as hex text.

**The same question answered differently is a difference**, a turn more or less included. **One that only one of the
games asked is none**: it is counted, compared with nothing, and named where both files have the step whole. The two
games are built differently and will ask differently from the first step on, so each question is compared by itself in
every step, and one more hides nothing that goes wrong later. But **in each step in which a seam is asked at all, both
have to have asked one question there**, or the two walks are not proven to be the same.

**One shared question is enough for a seam in a step, so "the same" says little of a seam where one game mostly asks
alone.** Under an answer that names no difference, each seam at which one game asked alone is named with how many
questions that was and how many both asked. **A seam with more of the first than of the second proves little, and a
person reads what was asked alone there before a part is called the old game's equal.**

### Which questions are written down

**`answers.tsv` has a line for every function of the seven seams** (the traits of `ports`' table), and both games go by it.
Its columns are the seam, the function's name, the parts of the step that ask it in the old game, what it is asked with,
what it answers, and what stands behind it in the old game. **Where the third says `-` it is not written down**, by
neither game, and the last says why. The program reads the file too: a game that tells a question it does not have is
stopped, and a whole step with one is refused. The file is a copy of the one in the crate's `data`, printed by
`tools/game.sh steps answers`.

**What is asked and answered is spelled in numbers, one after the other in the order of the column**; `nothing` is none.
What a question hangs on and does not name (the city of now, the plans a place is judged among) is left out by both.

**A part of a question that the old game does not fill or does not read is written as 0 by both games**, a `mover` as
`nothing`. The old game builds its `SpawnSiting.Ask` with what the rules at hand read and no more, and the new game's
`ports::StartAsk` has every part, so a value in such a part would make two questions of one. So at `allows` and
`is_open_where_legal`:

| Part | At `allows`, written where one of these rules is asked (by number), else 0 | At `is_open_where_legal` |
|---|---|---|
| `her` | 3, 6, 7, 8 | 0 |
| `drawing` | 3, 5, 6, 8 | 0 |
| `mover` | 2, 7, 8 | written |
| `in_sight` | none | 0 |

**Where a `mover` is read and the caller names none, both write `Mover.on_foot()`, which is what the old `Ask` then
holds** (`ask_of_ground()` puts it there), though `StartAsk` can hold none. Rules asked in one question (`allows_every()`,
`still_stands()`) read a part where one of them does. **`in_sight` is 0
in every question**, also at `comes_to_her`, `start_out_of_sight` and `across_the_street`: no `Ask` of the old game has
it.

| Kind | Numbers | Which |
|---|---|---|
| `yes` | 1 | 1 or 0 |
| `number` | 1 | itself, a count or a number of an enum too |
| `place` | 2 | x and y of a `Vector2`, as wide as Godot hands them out; infinite twice for nowhere, where no `maybe` stands before it |
| `cell` | 2 | x and y of a `Vector2i` |
| `rect` | 4 | a `Rect2`: x and y of `position`, then of `size` |
| `cells` | 4 | a `Rect2i`, the same |
| `mover` | 2 | `layers_blocked()`, then `body_reach()` |
| `row` | 1 | `hash()` of the row's id |
| `color` | 1 | `Color.to_abgr32()`: red the lowest, as the tint of `drawn` |
| `event` | 1 | its place among the live events as `EventWorld.instances()` has them now, from 0; -1 for one that is not there any more |
| `walker` | 1 | its place among the crowd's walkers, as `walkers` has them, from 0 |
| `hut` | 1 | its place among the day's huts, as `Crowd.door_holds()` has them, from 0 |
| `who` | 2 | 0 for a walker or 1 for an event, then its place |
| `location` | 4 | its `tiles()`, as `cells`; no two of a day have the same |
| `list(...)` | | how many, then each |
| `maybe(...)` | | 0 for nothing; or 1, and then it |

**What counts as asked**, so that both note the same:

- **From the start of a step to its end.** What a picture asks (`_process()`, `_draw()`), the rigs of `src/dev` and what
  is asked before the first step are left out.
- **The first asked alone.** What the one who answers at a seam asks at that same seam to find its answer is not noted;
  what it asks at another seam is. So `SpawnSiting.start_out_of_sight()` is one question to the way-finder, though it asks
  its own rules and the navigator, and the picture it places out of is a question to what is in view. One counter for each
  seam, up as a question begins and down as it is answered, is enough: noted is what finds it at 0.
- **The events ask themselves nothing.** At the live events, what `src/events` asks is not noted.
- **Of what is in view, the day's one view**, `EventWorld.visible_view()`. One made to ask it something is a value.
- **The question is written down before the function runs**, since `Navigator.walk()` takes the points it reaches off the
  very list it was handed.

- **What a listener of a signal asks is asked in the part that gave the signal.** The new game reads what was told later,
  so such a question, as the run log's after a loss, is asked by each alone, which is no difference.

**A question is noted by a function put in front of the old one**, in a subclass, which writes the question down, asks
it, and writes down what it answers: a line at its head would know no answer
of a function with many ways out. The few the table calls `no function` are noted where it says.

The parts of a step in the old game, each said by a line at the head of the function:

| `asked in` | Where the old game takes it |
|---|---|
| `Resistance` | `ResistanceDirector.tick()` |
| `Contact`, `TaskDone` | `ContactPoint._physics_process()`; `ResistanceDirector._on_contact_completed()`, which it calls |
| `Her`, `Baby`, `Posters` | the `_physics_process()` of `Stroller`, `Baby`, `PosterWalls` |
| `Events` | `EventManager._physics_process()`; an event asks while its `EventInstance.step()` runs |
| `CarFreeStart` | `Crowd._tick_the_car_free_start()`, after which it is `Crowd` again |
| `CarsMakeWay` | nowhere by itself: `recycle_cars_on` alone is noted as asked in it, by its line in the table |
| `Crowd` | `Crowd._physics_process()`; at the huts a walker asks from `_find_the_hut_in_front_of()` on, until the next one looks, and the one she bumps into while `_bump()` runs |
| `Hints`, `Observers` | the `_physics_process()` of `HintWatch`, `TelemetryObserver` |

### What some quantities are

Read off the old game, for those whose name leaves it open:

| Quantity | In the old game | In the new one |
|---|---|---|
| `day`: `phase` | `DayController.phase()`, by its number in `GameEnums.DayPhase`: 0 walking, 1 returning, 2 over | `base::DayPhase` in the same order |
| `events`: `phase` | `EventInstance._phase`, **renumbered**: `WAITING` 0, `WARNING` 1, `ACTIVE` 2, `STOPPED` 3, `PARKED` 4, `SPENT` 5, `LEAVING` 6, `DONE` 7 | the line in `ports::EventPhase`, whose order is another than the old enum's |
| `events`: `clock` | `EventInstance.age()`, the seconds since it came into the world, its warning included; not `_clock`, which its halo is measured by | `ports::EventSeen::age` |
| `events`: `intensity` | the share of its most that it has now, as `EventLook._share_of_its_peak_now()` works it out: `current_intensity()` over `peak()`, 0 to 1, and 1 for a row without a peak | `ports::EventSeen::intensity` |
| `events`: `gives her` | `source().contribution_at()` at her place at the step's end, excitement a second: walls counted, before the baby's own sensitivity, and before anything is left out because a door holds her or a stronger barrier counts | `ports::ExcitementSource::gives_at()` there, after 0 seconds |
| `walkers`, `cars`: `lane` | `LaneMover.lane_key()`, the one number made of street, lane and direction; not `_lane`, which is the lane's place across its street | `ports::LaneBodyNow::lane`, made by `facts::lane_key()` |
| `given`: `keys` | `Stroller.input_she_moves_by()`: the way on the picture, after the ground's rule | `ports::HerKeys` |
| `her`: `stride` | `DrawnStep.at_the_tick()` of her figure, which a walk and a run share | `ports::HerSeen::stride` |
| `walkers`: `doing` | `is_held_back()`; `_door_state` is not `WALKING`; it is `INSPECTION`; `_stands_at_the_curb()`; the tile it stands on is a road's | the same five |
| `cars`: `doing` | `is_held_back()`; `mood().is_startled()`; `waits_for_people()`; `_stopped_for_her` | the same four |
| `events`: `flock` | the places of its birds, `global_position` and offset narrowed to 32 bits, added up in 32 bits | the same |
| `ground written`: `shut for` | `BlockedLayer.blocks()` of each layer but the ground's own, once for each tile of `obstruct()` and `release()`: the body's, then its lanes' up, across and for walkers | the same |
| `orders to her`: `which` and its numbers | the line of the order in `ports::HerOrder`, from 0, and its values in the order they stand there; a mark's level 0 to 2 and its source, 0 the crowd and 1 the events | the same |

`HerOrder::ComeFromBehind` has six numbers where there is room for four. It is given while she waits behind her door,
before the first step, so no walk holds it.

### What is drawn

**A thing is one call of the old game's drawing**, or one picture, colored box or line of text of a node that draws itself.
What it holds:

| Quantity | What it is |
|---|---|
| `picture` | its name in the table of pictures; `rectangle` for a filled one along the axes and a colored box, `outline` for any other filled shape, a circle and the shade on a roof too, `line` for a line, an arc and the rim of a rectangle; `harbor` for the water and its splash up the wall, `harbor stone` for how wet the wall is (`paint::HarborPicture`); a line of text itself, without the spaces at its ends where a label broke it |
| `part.x` to `part height` | the part that is laid, in the picture's own px; 0 four times for the whole. Of the harbor as `paint::Harbor::region_for()` has it, the stone's too |
| `layer` | its number in `paint::Layer`; 12 for whatever is on the screen and not in the world |
| `at.x`, `at.y` | its upper left corner, of a turned one the corner it would have unturned about its middle; of a shape that is no picture the corner of the box round it; of a line of text the left end of its base line. In the world's px, on layer 12 in the screen's |
| `width`, `height` | as it is laid. A line of text has 0 and the size of its letters. How thick a line is stands nowhere |
| `turned by`, `is mirrored` | as `paint::Turn`. One that lies on its head is mirrored and turned by half a turn. A tape between two poles, which leans without being turned, has the angle of its upper edge, and its corner is its own |
| `coat` | 0 for a picture whose sheet holds numbers in place of colors, -1 for every other |
| `tint` | the call's color times that of everything it is a part of. The rim round what excites her has its glow's; a picture that fades from corner to corner is as strong as at its strongest |

- **The order** is the layer; on the two that stand on the ground (`Buildings`, `Entities`) and on `Warning`, where the
  engine orders them the same way, the feet, level where the engine takes them for level; then the place in the tree, and in one item the order of its calls. On layer 12 the number of the
  `CanvasLayer` stands in place of the feet, and layers of one number follow each one's place among its own parent's
  children, as the engine has them. **On every other layer the order is the tree's**, though the engine lets a
  shadow follow its owner's feet: which of two shadows lies on the other shows nowhere, since all are one color.
  **The rim round what excites her lies right behind its owner, on the owner's layer** (`EntityHalo`), and not on `Halo`.
- **It is on the list where it touches the picture**: what the camera's noted place shows, a tile more on each side. Each
  thing by itself, not the item it is a part of. What has no strength at all is not there.
- **Each thing where the step took it.** Whatever asks how far a picture is into the next step is told: all the way.
- **Left out:** the still ground (`SceneryRegion` but for the harbor's water and splash on it, `CityDecals`,
  `BuildingShadows`), eleven of the twelve places a halo is
  traced at, the outline round letters, the button's picture inside a line of help, the developer's lines in the corner, which tell what the machine measures, and the
  light over the world and what a shader makes of a picture, which are no quantity.
- **In the walk's last step nothing is drawn**, whatever ends it: the tree is paused, so no figure goes where the step took
  it, or the game is on its way out. A walk that was ended early by `--steps` or `--whole` has its last picture.

### Which groups can be compared when

The new game's page grows part by part, and what it does not have yet it leaves unsaid; `--only` names what is held then.

| Once the new page has | Comparable |
|---|---|
| her, the camera and the ground, no people, no cars, no events (the first page) | `given`, `her`, `camera`; her steps only as long as nobody stands in her way and nothing holds her, so with her place given |
| the day, the baby | `day` but for `owed ahead`, `baby` only where nothing excites her: both follow from the crowd and the events |
| the crowd | `walkers`, `cars`: the first difference is the crowd's own only until an event moves somebody |
| the events | `events`, `warnings`, `ground written`, `told`, `orders to her`, `baby` and `day` whole, `draws` whole, the seams of `answers` |
| all looks and the screen | `drawn` |

**`drawn` is one print for all layers**, so it is the same only when everything that is drawn is there: it is the last group.
Before that both walks are written with some steps `--whole`, and a person reads the first things that differ: the houses,
the fixtures and her stand there from the first page on, each with its place.

**What a player sees of `drawn` is held by `seen.py`**, on two walks written whole:

```sh
game/recordings/steps/record.sh old.walk day-01 --whole 1-1201 --once -- --seed 4242 --day 1 --route calm,home --invincible
tools/game.sh steps play old.walk new.walk --whole 1-1201
game/recordings/steps/seen.py old.walk new.walk
```

The prints of the two games differ in every step even where the pictures are the same: the new painter lays a roof's shade in
pieces and leaves out what is just outside the picture, a figure in a park lives on while nobody is near, and the old game
draws a thing anew only where its picture changes. Each of these has a name in `seen.py --help` and is left out by it, so
that whatever else differs is shown with its first step. What it passes over has its cases in `test_seen.py`, which
`tools/pycheck.sh` runs (alone: `uv run python game/recordings/steps/test_seen.py`).

### What both games may leave empty

A group or a seam that both games left empty is the same in both and says nothing. So the comparison calls it "not
proven" in every step in which the walk itself says that something has to be there: by its day, by whether an event is
live, by what `her` and `day` say. `owed.rs` has the same list, and `tools/ci_steps_readme.py` holds the two together.

| Group | Where both may leave it empty |
|---|---|
| given | in the walk's last step |
| orders to her | in a step in which neither a hold nor the mark over her comes up |
| cars | in all steps of day 1, which holds them back until she is some way off |
| events | in some steps, not in all |
| warnings | in all steps: nothing is announced at the picture's edge |
| ground written | in all steps: no body is laid on the ground or taken up |
| told | in some steps, not in all and not in the one in which the day ends |
| drawn | in the walk's last step: the world stands still before it is drawn |

Every other group has something in every step.

A hold and the mark over her are read from `her`. A game that says `her` decides whether one came up; where neither
file says `her`, nothing says that none did, and an order is asked for in every step after the first.

The seams are those of the table in `ports`, 0 to 6 from the top:

| Seam | Where nobody may ask |
|---|---|
| the live events | in the step in which the day ends |
| the way-finder | in some steps, and in all where no event is live in any |
| the crowd's seams | in all steps: no checkpoint has a hut, nobody takes a passer-by and no car makes way |
| what is in view | in the step in which the day ends |
| the generator's checks | in all steps: they are dawn's, before the first |
| a place judged and taken | in all steps: she comes near no street that was not drawn yet |
| may it go on this way | in all steps: no event comes to a corner |

The posters ask for the live events in every step and the count of encounters for the picture, so those two are never
silent while the day runs. The step in which the day ends is the walk's last, where `day` has the phase 2 in both games:
what ends the day stops the parts behind. A phase 2 in an earlier step excuses no seam.

## Comparing two walks

```sh
tools/game.sh steps play old/day-06.walk new/day-06.walk              # the new game walks it, her place given
tools/game.sh steps compare old/day-06.walk new/day-06.walk           # to the bit
tools/game.sh steps compare old/day-06.walk new/day-06.walk --only her,camera --bounds slide.tsv
```

`--help` has every flag. What comes out names the first step that differs, the first of its groups, the thing by its
place in the order (`walkers[17]`, from 0), each quantity with both values as numbers and as bits, what the same place
said in the steps before, and which other groups differ in that step. A thing that one side lacks is missing or extra,
and one that stands elsewhere in the order has moved. Then comes, for each group, in how many steps it differs and how
far each number was off at most, which is also how a bound is measured.

**"The same" is said only where everything was compared**, and the program ends with a number that says which it was:

| Ends with | What came out |
|---|---|
| 0 | the same, in every step of the walk |
| 1 | they differ |
| 2 | refused: a file is not sound, or the two do not go together |
| 3 | not proven: nothing differs, and something was not compared. Both files end before the walk does; both left a group or a seam empty where the walk has something of it; or in some step something was asked at a seam and no question by both |

What was not compared is named with the first step and how many there are. Below it stands for every group how many things
were laid beside each other in how many steps, for every seam how many questions both asked in how many steps and how many
one game alone, and which groups were left out because `--only` or `--without` said
so. Where a group was empty the reason stands beside it: whoever knows the walk sees that nobody can have been shoved on
it.

- **Where a fingerprint differs**, the answer is the group and the two numbers for `--whole`. Both games write the day
  again with those steps whole, and the second comparison names the thing.
- **A bound holds for what is whole.** A group kept as a fingerprint, or an answer as a print, is the same or it is not,
  so a comparison of the walkers by a bound needs their steps whole.
- **Two files are read to their ends before anything is said.** One that was cut, changed or mistyped is refused with
  what is wrong and where, also when the difference lies long before it; so are two that are not the same walk, and a
  group one of them does not say, unless `--without` names it, and two words that have one number.
- **A walk that ends sooner** is a difference like any other.
- **An event that the new game moves on purpose is left out by its row** (`--without-events alley_mouse`), so that the others are
  still held to the bit. It is taken out of what is whole; a fingerprint is the same only where it was made without it. How many
  were left out of each side stands below what was compared.

## The recorder of the old game

It left with the old game; [../README.md](../README.md) says how to have it again.

```sh
game/recordings/steps/record.sh day-06.walk day-06 -- --seed 4242 --day 6 --route mark,task,calm,home
game/recordings/steps/record.sh whole.walk day-06 --whole 400-405 --of 525 -- --seed 4242 --day 6 --route mark,task,calm,home
game/recordings/steps/record.sh alone day-06 -- --seed 4242 --day 6 --route mark,task,calm,home
```

`--help` has every flag. A walk is played twice and kept only where both files are the same. `alone` plays it with the
recorder and without it and holds the last step of both against each other. The old game says
every group. **After a walk the script names what it met and could not say:** a question in a part for which `answers.tsv`
does not have it, a drawing call of the engine that nobody hears, an item on the picture of a kind that is not read, a
picture without a name, and a generator nobody counts. It cannot name a question asked outside every part of the table, nor
a generator it did not find: it looks after the first and the last step, among what `main` holds, so one in a `static`
variable, one that lived only in between and the engine's own `randf()` are missed. In the old game as it stands there is
none of these.

**The same bytes come from the same machine alone.** The last digit of a sine is the machine's library's, so a set made on
another system can be another set, which is no fault of the walk.

**`small/` holds the walks of `small.tsv`, each packed with gzip**: `gunzip -c small/NAME.walk.gz > NAME.walk` before it is
compared. `record.sh small` made them.

**Nothing of `src/` is changed and nothing of it copied.** What no state and no signal tells is heard by the subclasses in
`heard/`: one is put on the living thing (`Notes.put_on()`), which keeps every value it holds, and each of its functions
notes what it is called with and calls the one it stands in front of. **What nobody can stand in front of is a `static`
function, and a thing that is made for one question and thrown away**: a warning at the picture's edge asks both. Those
questions stand in `UNHEARD` of `record.gd`, and the script names them after every walk. In the comparison they are asked by
the new game alone. The script names too what was asked in a part for which `answers.tsv` does not have it.

`draws` has a line for every name of `GENERATORS` in `state.gd`, in that order and in every step, 0 where none is alive.
After the first and the last step the recorder walks all that `main` holds and names each generator that nobody counts.
Under `route bag` stands the bag of what her route brings (`EventDirector._route`), under `resistance`
`ResistanceDirector._rng`. A bag that a unit of the streets draws from while its work is under way (`ViewBag`) is counted by
nobody: what it decided shows in the events.

### How it works, and why

It boots the game from `main.tscn` under a node of its own, with its flags and its fixed step:

- **When it writes.** A node of `process_physics_priority` above every other's comes after
  the whole step. For `given` a second node, kept the last child of the stroller: the
  children step in order after her, the baby first and `CameraTickPlace` last, and before all that stands beside her.
- **From the first step of the day that is walked** (`RunFlow.Mode.WALKING`, her way home included) to the one in which
  the day ends, that one included. The first is step 1. **A step counts by whether the tree was paused before it**,
  noted at its beginning by a node of the lowest `process_physics_priority` that runs always: one that begins paused is
  none and has no number. A walk may end sooner: after the number of steps it is given (`--steps`), or where a route rig
  that has arrived quits the game. By the end of the last step the tree is paused always, since whatever ends the day pauses it
  on the spot.
- **In the last step the second node may not be called**, the one that notes `given`: the tree was paused before her
  turn. Then `given` is written with 0 things.
- **The bytes.** A `PackedByteArray` for the step, filled with `encode_float()`, `encode_double()`, `encode_s32()` and
  their like by the widths of `groups.tsv`, which it reads in place of a list of its own. A fingerprint is a
  `HashingContext` with `HASH_MD5` over the count and the things; the sum at the end is a second one that every
  `store_buffer()` also goes through. `HashingContext.update()` refuses an empty array. `hash()` of a text is a word's
  number, and `FileAccess` writes little-endian by itself.
- **The head's `steps`** is known only once the walk is over. So the records go into a file beside, and at the end the
  head is written and they are copied behind it, piece by piece through the sum. A recording that quits early on purpose
  is handed the number of the whole one and writes that.
- **`answers`** go by `answers.tsv` and "Which questions are written down" above. `heard/notes.gd` holds who is stepping,
  the part and the walker or the event, and one count for each seam. A question's print is two short sums.
- **Which steps are whole** comes from outside (`FROM-TO`), so that the first
  difference can be asked for again. It may quit after the last of them: it writes its end then, and the comparison
  finds the difference it was made for, or says that the rest of the walk is not proven.
- **What signals do not tell** is noted in front of the old function: each function of `Stroller` that `ports::HerOrder` stands for (`shove()`, `detain()`, `lead()`, `release()`,
  `teleport_to()`, `warn()` and the rest), and the functions that shut and open a tile of the day's map for `ground
  written`. **The signals of `EventBus` that `ports::Told::signal()`
  names, with `about()`'s word, are `told`**; the others are left out.
- **`drawn`** is heard by `heard/canvas.gd`. A canvas cannot be asked what it was handed, and no subclass can stand in front
  of the engine's own `draw_texture()`. So before the game is made, each script of `src/` that draws is given its own source
  again, in memory alone, in which every drawing call goes to a function that notes it and hands it on; a new script that
  draws is heard without a word here, and a call the list does not have is named. A canvas item keeps what it was drawn with until it draws again, and so do the notes.
  The list is put together as the next step begins, since a canvas is drawn on between two steps: a step waits for its
  picture before it is written.
- **`draws`** counts a generator from the state its seed gives, one more generator seeded alike, to its own, one bit of
  the distance after another (whole numbers wrap in GDScript as this needs):

  ```gdscript
  var by := 6364136223846793005
  var plus := 2885390081777926815
  var distance := 0
  for bit in 32:
      if ((state ^ to) >> bit) & 1 == 1:
          state = state * by + plus
          distance |= 1 << bit
      plus = (by + 1) * plus
      by = by * by
  ```

  The names, and whose generators they add up, read off `src/` and open to more: `walkers and cars` (`LaneMover._rng` of
  each), `lights` (`LightTurns`), `events` (`EventDirector`), `pelican` (the run's `MarbleBag`,
  which `EventSpawner` holds), `park`
  (`ParkPersonClock`, its three), `standing` (`StandingMotion`, its two), `van crew` (`VanCrewClock`), `task guard`
  (`ResistanceDirector._task_guard_moves`), `flashes` (`FlashRhythm` and the building's), `happenings`
  (`ResistanceHappenings`), and `opening shot`, the two that `main` hands to `Crowd` for `StreetsComingIn` and
  `PanTimetable`, where one of them is still there once the day is walked. One that is made, asked and thrown away
  within a step is seen in what it decided.
- **Three clocks of the machine stand still**, or a busy machine records another day than an idle one, which days 13 and
  14 did. Two of them are stopped as each node comes into the tree (`get_tree().node_added`):
  - the work ahead of her: `EventManager.use_clock()` with a clock that always says 0, and `Engine.get_process_frames`;
  - the scenery made ready round her: `SceneryResidency.budget_usec`, set to more than is ever spent (`1 << 40`);
  - the limit on a rig's run: `RigLock._quit_deadline_msec` of `main._rig_lock`, set to 0 in every step. The recorder
    ends a run by its steps.
- **Every walk is recorded twice** and kept when `cmp` finds the two files the same.

**What ran in Godot 4.7.2:** the counting of draws, against five seeds and 1,000 draws each; the bytes of
`encode_float()` and its like; `hash()` of a text and of the lists above; who is still called in a step in which the
tree is paused; and the questions of five days, noted by functions put in front of the old ones. Three hard ones came out
as the table says, `in_sight` apart: `walk`, which leaves the list it was handed shorter; `start_out_of_sight`; and
`offer_on`, which is `nothing` or a plan with an empty list of walks. A test of the crate holds the
prints that Godot made of the first two. To encode and sum 600 things drawn took about 0.5 ms.

**What no walk has asked yet, so that nobody has seen it written:** `stance`, `closes_on`, `field_reaches`, `is_open_way`,
`path`, `comes_to_her`, `across_the_street`, all of a chaser's way (`keep_fresh` to `toward`), `walker_near`,
`walker_still_near`, `give_up_the_walker`, `hold_new_cars`, `wait_with_a_car_at`, `send_cars_by`, and of the places on her
way all but `record`. Days 1, 6 and 10 to their ends and 850 steps of day 13 were read for it.

## What the root owes

The root (`the-game`) is played through the trait `Game` of `runner-and-comparer`, and is handed to `cli::run()` in that
crate's `main.rs` in place of `None`. For its builder:

- **`begin()`** makes the run from the head: from the save's JSON in `run`, or a fresh one of `seed`; the day; each word
  of `settings`, by the table of dev flags in `rows`; a step of `1 / steps a second`. A flag it does not know is
  refused.
- **`step()`** takes one step of `ports::CITY_STEP`. With `Given::her`, she is put there at `StepPart::Her` in place of
  her own step, and the camera's place and margin at `StepPart::CameraPlace` in place of its own. Her keys are handed on
  either way. It answers false in the step in which the day ends. Where the day ends before `StepPart::Her`, `given` is
  read by nobody and `tell()` says it with 0 things.
- **To put her there is a head that `her` owes**, since it is that part's work and there is none: `her` moves only by
  its own step and by the orders it carries out, and a teleport takes her speed. It takes what `GivenHer` holds (place,
  facing, velocity, run excess, stride) in place of the keys' walk and the slide, and does the rest of her step all the
  same: the hold, the shove that is left and the mark over her run down, since `hold` and `alert` are compared, and
  `HerNow` is made anew with what hangs on where she came from (`went`, `steering`, the ground she stands on,
  `has_stepped`). The camera takes a place and a margin as they are, in place of following her and of reckoning the
  margin itself.
- **`tell()`** says every group from the same places in every step, each by the doc of its section. It needs of the
  parts:
  - from `her` the share of a cycle, the hold and the mark; from `crowd` each walker and car in the order it walks them,
    with what is in `doing`; from the events' manager each live event with its phase, clocks and flock, in the order
    they came, and the warnings;
  - the orders to her of the whole step, kept until its end though they are carried out at several places in it, those
    of `EventsPart::Doors` too;
  - each tile that was shut or opened since the last step, in the order written, which `facts::Today` does not list;
  - the list of what was drawn at `between` 1, without the still ground and the repeats of a halo;
  - every generator kept between steps, by the names above, its state and the seed it was last given: `base::Random` has
    both, and a part that keeps one has to show it;
  - for `answers`, each seam behind a small wrapper that hands the question on and notes it by `answers.tsv`, and which
    part and which walker, car or event is stepping. The wrapper has every function of its trait, those with a body in
    `ports` too, or `sees_any()` would be noted as the `picture()` it asks; what the table leaves out it hands on and
    does not note. An event, a walker and a hut stand in a question by their place, never by an `EventId`, a `WalkerId`
    or a `GateId`.
- **What it cannot say yet** it leaves out with `StepBook::does_not_say()`, and the comparison is asked `--without` it.
  So the proof can begin with her, the baby and the day.
- **The angles**: `tools/game.sh steps` builds the program with `base/old-game-angles`, so a day is played with the
  functions of the machine the old game was recorded on. The second run, on `libm`, needs a flag there.

## What a walk weighs

A day has 6,300 steps (210 seconds), and more only where `--invincible` holds its clock. As full as the old game's
streets get, a step takes about 370 bytes without its answers, 2.4 MB for the day, and each question in each step 10
more. A step of day 1 comes to 1 KB, one of day 6 to 1.3 KB and one of day 10 or 13, with checkpoints and what stands at
them, to 3 KB, most of it the prints of what the walkers ask the huts. So a day walked to its last second is 6 to 20 MB,
and its answers whole would be some hundred. gzip takes it to a quarter. What is drawn is 100
to 420 things in a step, up to 22 KB if it were whole, and as a fingerprint it is thirteen bytes; to put the list together
takes a fifth of the time. The old game plays 12 to 15 steps a second while it writes, so such a day takes seven to nine
minutes, and twice that since it is played twice.

## The log of a walk

`record.sh FILE NAME --log` writes the lines of the old game's run log beside the walk (`FILE.log.txt`), and `tools/game.sh
steps play --log FILE` those of the new one. The walks of `small.tsv` have theirs packed in `small/NAME.log.gz`, and the test
`small_walks` of `runner-and-comparer` holds the new game's to them, line for line, without the kinds the new log leaves out
and what the old route rig says of itself. A section's head is laid out otherwise than in a real log.
