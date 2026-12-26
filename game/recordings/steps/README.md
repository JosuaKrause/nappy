# A recorded walk: what both games write of each step

One day, walked once, written down step by step. The old game writes it while it plays, the new one while it plays
the same walk again, and `runner-and-comparer` says at which step, in which thing and in which number the two first
differ. It is rung 4 to 6 of the proof (`docs/todo/2026-12-25-sandy-bunny/plan.md`, section 8).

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
| `group` | once for each group, in order: its name, a tab, and its quantities as `name:width`, a tab between |

The `group` lines are those of `groups.tsv` beside this file, letter for letter. So a file made by another list is
refused with the line that differs, and a recorder needs no list of its own: it reads this one.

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
| `drawn` | fingerprint | each thing over the still ground, then the screen's own |
| `draws` | whole | one for each kind of generator: how many random draws those of today have taken |
| `answers` | a print for each question | each number of each answer at the seven seams |

**`given` is what the walk is played from.** A recording holds the keys and her place, so one file serves both proofs:
her place given, and everything else held to the bit; or her keys alone, and her slide held by a bound. She is taken
**right after the camera's place is noted** (`ports::StepPart::CameraPlace`): she has gone her own way by then, and what
may put her elsewhere in the same step, a door that lets her out, comes later.

**The step in which the day ends may have no `given`.** Where the day's clock, her goal or the cordon ends it, the old
game stops before her own step (`main.gd` steps before her and pauses the tree), so nothing is given in it: `given` is
whole with 0 things, and every other group is there as in any step, she as she stands. Only the walk's last step may be
so. `play` hands the game what the step before was given, which a game whose day ends there too never reads; one whose
day goes on differs in `day`. Where the baby, an event or a car ends the day, she has taken her step and `given` holds
it.

**`draws` counts and does not look at the generators' insides.** A generator's draws are the steps of its row from
where its seed put it to where it stands; those of one name are added up over all that are alive, the low 32 bits kept.
`draws_between()` in the crate works it out from the two states, and "For the recorder" below has it for the old game.

**`answers` are looked up by their question**, never by the order they were asked in. A question is:

- `seam`, 0 to 6, by the table under "What a walk may leave empty";
- `asked in`, the part of the step that asks, by its name in `ports::StepPart`: `Resistance`, `Her`, `Events`, `Crowd`;
- `asker` and `which asker`: `walker`, `car` or `event`, and its place among those of its kind as the game walks them,
  from 0; the empty word and 0 where the part itself asks;
- `asked`, the name of the function as `ports` has it;
- six numbers of what it asks about, 0 where it has fewer. A place is two numbers, a yes 1 and a no 0, a word its
  number, and -0 is written as 0. A question of more than six numbers puts Godot's `hash()` of the rest, from the sixth
  on, in the sixth. **What is hashed is an `Array` of floats**, each number made one with `float()`: Godot hashes `[1.0,
  2.0]`, `[1, 2]` and a `PackedFloat64Array` to three different numbers, and only the first is this one (188,094,798).

Each number of its answer is a thing: the question, `turn`, `line` and `answer`. Line 0 says how many numbers the answer
has, and they follow from line 1, as the question's are written but with -0 as it is. A question asked again with the
same answer as before is written once; where the answer has changed meanwhile it is written again with the next turn.
**They stand in the order of their bytes**, of seam to line, which is the order of those bytes as hex text.

**The same question answered differently is a difference**, a turn more or less included. **One that only one of the
games asked is none**: it is counted, compared with nothing, and named where both files have the step whole. The two
games are built differently and will ask differently from the first step on, so each question is compared by itself in
every step, and one more hides nothing that goes wrong later.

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
| `orders to her`: `which` and its numbers | the line of the order in `ports::HerOrder`, from 0, and its values in the order they stand there; a mark's level 0 to 2 and its source, 0 the crowd and 1 the events | the same |

`HerOrder::ComeFromBehind` has six numbers where there is room for four. It is given while she waits behind her door,
before the first step, so no walk holds it.

### What a walk may leave empty

A group or a seam that both games left empty is the same in both and says nothing, so the comparison calls it "not
proven" unless it stands here with a reason. `groups.rs` has the same list, and a test holds the two together.

| Group | Where it is empty |
|---|---|
| orders to her | nobody shoves, holds, leads or warns her |
| warnings | nothing is announced at the picture's edge |
| ground written | no body is laid on the ground or taken up |
| cars | in some steps, not in all |
| events | in some steps, not in all |
| told | in some steps, not in all |

Every other group has something in every step, but `given` in the walk's last.

The seams are those of the table in `ports`, 0 to 6 from the top:

| Seam | Where nobody asks |
|---|---|
| the live events | never |
| the way-finder | nobody looks for a way |
| the crowd's seams | nobody takes a passer-by, stands in a hut's line or has cars make way |
| what is in view | never |
| the generator's checks | they are dawn's, before the first step |
| a place judged and taken | nothing is placed after dawn |
| may it go on this way | no event comes to a corner |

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
| 3 | not proven: nothing differs, and something was not compared. Both files end before the walk does; both left a group or a seam empty that every walk has something of; or something was asked at a seam and no question by both |

Below it stands for every group how many things were laid beside each other in how many steps, for every seam how many
questions both asked and how many one game alone, and which groups were left out because `--only` or `--without` said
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

## For the recorder in the old game

It stands on the tag `last-godot`, beside `moments/`, which boots the game from `main.tscn`, holds its flags and its
fixed step, and hears its signals already. What this form asks beyond that:

- **When it writes.** A node of `process_physics_priority` above every other's, as `moments/count.gd` has, comes after
  the whole step. For `given` a second node, added to the stroller as its last child once she is in the tree: the
  children step in order after her, the baby first and `CameraTickPlace` last, and before all that stands beside her.
- **From the first step of the day that is walked** (`RunFlow.Mode.WALKING`, her way home included) to the one in which
  the day ends, that one included. The first is step 1. **A step counts by whether the tree was paused before it**,
  noted at its beginning by a node of the lowest `process_physics_priority` that runs always: one that begins paused is
  none and has no number. By the end of the last step the tree is paused always, since whatever ends the day pauses it
  on the spot; so `count.gd`, which asks only then, leaves that step out, and this recorder may not.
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
- **`answers`** need one variable that says who is stepping: the part, set by a line at the head of each node's step,
  and the walker, the car or the event, set where the crowd and the events go through theirs. A question's print is two
  short sums, so a step with 600 questions makes 1,200 of them.
- **Which steps are whole** comes from outside, as `moments/` takes its settings (`FROM-TO`), so that the first
  difference can be asked for again. It may quit after the last of them: it writes its end then, and the comparison
  finds the difference it was made for, or says that the rest of the walk is not proven.
- **What signals do not tell** is noted by one line added on the tag at the head of the old function, as the plan allows
  there: each function of `Stroller` that `ports::HerOrder` stands for (`shove()`, `detain()`, `lead()`, `release()`,
  `teleport_to()`, `warn()` and the rest), the functions that shut and open a tile of the day's map for `ground
  written`, and those behind the seven seams for `answers`. **The signals of `EventBus` that `ports::Told::signal()`
  names, with `about()`'s word, are `told`**; the others are left out.
- **`drawn`** is worked out from the nodes as `ports::fingerprint` says. It is the largest piece, and the walks are
  worth recording before it is there: a group that is not said has the byte 2.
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
  each), `lights` (`LightTurns`), `events` (`EventDirector`), `pelican` (the run's `MarbleBag`), `park`
  (`ParkPersonClock`, its three), `standing` (`StandingMotion`, its two), `van crew` (`VanCrewClock`), `task guard`
  (`ResistanceDirector._task_guard_moves`), `flashes` (`FlashRhythm` and the building's), `happenings`
  (`ResistanceHappenings`), and `opening shot`, the two that `main` hands to `Crowd` for `StreetsComingIn` and
  `PanTimetable`, where one of them is still there once the day is walked. One that is made, asked and thrown away
  within a step is seen in what it decided.
- **Three clocks of the machine stand still**, or a busy machine records another day than an idle one, which days 13 and
  14 did. `count.gd` stands beside with all three, two of them as each node comes into the tree
  (`get_tree().node_added`):
  - the work ahead of her: `EventManager.use_clock()` with a clock that always says 0, and `Engine.get_process_frames`;
  - the scenery made ready round her: `SceneryResidency.budget_usec`, set to more than is ever spent (`1 << 40`);
  - the limit on a rig's run: `RigLock._quit_deadline_msec` of `main._rig_lock`, set to 0 in every step. The recorder
    ends a run by its steps.
- **Every walk is recorded twice** and kept when `cmp` finds the two files the same.

**What ran in Godot 4.7.2:** the counting of draws, against five seeds and 1,000 draws each; the bytes of
`encode_float()` and its like; `hash()` of a text and of the lists above; and who is still called in a step in which the
tree is paused. To encode and sum 600 things drawn took about 0.5 ms. **What was not tried:** the last child of the
stroller, the prints of a step's questions, and what `drawn` costs, which are the recorder's first measurements.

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
  - for `answers`, each seam behind a small wrapper that hands the question on and notes it, and which part and which
    walker, car or event is stepping: an event stands in a question by its place among the live ones, a row or another
    name by its word's number, never by an `EventId`.
- **What it cannot say yet** it leaves out with `StepBook::does_not_say()`, and the comparison is asked `--without` it.
  So the proof can begin with her, the baby and the day.
- **The angles**: `tools/game.sh steps` builds the program with `base/old-game-angles`, so a day is played with the
  functions of the machine the old game was recorded on. The second run, on `libm`, needs a flag there.

## What a walk weighs

A day has 6,300 steps (210 seconds), and more only where `--invincible` holds its clock. As full as the old game's
streets get, a step takes about 370 bytes without its answers, 2.4 MB for the day, and each question in each step 10
more: with 300 questions a step the day is about 21 MB, with 600 about 40 MB. How many the old game really asks is the
recorder's to count. The answers of such a day whole would be about 600 MB.
