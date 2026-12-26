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
| `steps a second` | 30 |
| `settings` | the dev flags the day was begun with, with one space between, or `-` |
| `run` | the run as the day began, the save's JSON in one line, or `-` for a fresh run of that seed |
| `group` | once for each group, in order: its name, a tab, and its quantities as `name:width`, a tab between |

The `group` lines are those of `groups.tsv` beside this file, letter for letter. So a file made by another list is
refused with the line that differs, and a recorder needs no list of its own: it reads this one.

**Three kinds of record** follow, each begun by one byte:

- `W`, a word: a `u32`, the word's number, which is Godot's `hash()` of the text; a `u16`, how many bytes; the text. It
  stands before the first step that has the word in a group written whole, and once in a file.
- `S`, a step: a `u32`, its number, one more than the last step's; then every group in the order of the head:
  - a byte: 0 for a fingerprint, 1 for whole, 2 for a group this game does not say;
  - for 0 and 1 a `u32`, how many things there are;
  - for 0 eight bytes, the fingerprint; for 1 each thing in order, its quantities in the order of the head.
- `E`, the end, once and last: a `u32`, how many steps were written; sixteen bytes, the MD5 of every byte of the file
  before them. Nothing follows. A file without it was cut short, and is refused.

**A fingerprint** is the first eight bytes of the MD5 of what the group would be if it were whole, its count included.
MD5 is what Godot has built in (`HashingContext`), so that the old game reckons it fast; it guards against nobody.

**Widths**: `f32` and `f64`; `i32` and `u32`; `u8`; `word`, a `u32` that is a word's number.

## The groups

A step is taken at its end (`ports::StepPart::ToldIsRead`), but `given`, which is taken in its middle. What each
quantity means stands where the list is made: `ports::fingerprint` for twelve of them, `groups.rs` of
`runner-and-comparer` for `given`, `answers` and `draws`.

| Group | Written | Things |
|---|---|---|
| `given` | whole | one: the keys held in this step, and she and the camera right after her own step |
| `her`, `camera`, `baby`, `day` | whole | one each |
| `orders to her` | whole | one for each order of the step, in the order given |
| `walkers`, `cars` | fingerprint | each, in the order the crowd walks them |
| `events` | fingerprint | each live event, in the order they came |
| `warnings` | whole | each at the picture's edge |
| `ground written` | whole | each tile that was laid shut or opened in the step |
| `told` | whole | each thing that happened, in the order told |
| `drawn` | fingerprint | each thing over the still ground, then the screen's own |
| `draws` | whole | one for each kind of generator: how many random draws those of today have taken |
| `answers` | fingerprint | each number of each answer at the seven seams |

**`given` is what the walk is played from.** A recording holds the keys and her place, so one file serves both proofs:
her place given, and everything else held to the bit; or her keys alone, and her slide held by a bound. She is taken
**right after the camera's place is noted** (`ports::StepPart::CameraPlace`): she has gone her own way by then, and what
may put her elsewhere in the same step, a door that lets her out, comes later.

**`draws` counts and does not look at the generators' insides.** A generator's draws are the steps of its row from
where its seed put it to where it stands; those of one name are added up over all that are alive, the low 32 bits kept.
`draws_between()` in the crate works it out from the two states, and "For the recorder" below has it for the old game.

**`answers` are looked up by their question.** Each number of an answer is a thing of its own: the seam (0 to 6, in the
order of the table in `ports`), the word of the function asked, six numbers of the question, 0 where it has fewer, the
turn, the line, and the number. Line 0 says how many numbers the answer has, and they follow from line 1; yes is 1 and
no 0, a word is its number, a place two lines. A question asked again with the same answer is written once; where the
answer has changed meanwhile it is written again with the next turn. A question of more than six numbers puts Godot's
`hash()` of a list of the rest, the sixth included, in the sixth. **They stand in the order of their bytes**, of seam to line, which is
the order of those bytes as hex text. A question only one of the games asked is counted and is no difference.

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

- **Where a fingerprint differs**, the answer is the group and the two numbers for `--whole`. Both games write the day
  again with those steps whole, and the second comparison names the thing.
- **A bound holds for what is whole.** A group kept as a fingerprint is the same or it is not, so a comparison of the
  walkers by a bound needs their steps whole.
- **Two files are read to their ends before anything is said.** One that was cut, changed or mistyped is refused with
  what is wrong and where, also when the difference lies long before it; so are two that are not the same walk, and a
  group one of them does not say, unless `--without` names it.
- **A walk that ends sooner** is a difference like any other.

## For the recorder in the old game

It stands on the tag `last-godot`, beside `moments/`, which boots the game from `main.tscn`, holds its flags and its
fixed step, and hears its signals already. What this form asks beyond that:

- **When it writes.** A node of `process_physics_priority` above every other's, as `moments/count.gd` has, comes after
  the whole step. For `given` a second node, added to the stroller as its last child once she is in the tree: the
  children step in order after her, the baby first and `CameraTickPlace` last, and before all that stands beside her.
- **From the first step of the day that is walked** (`RunFlow.Mode.WALKING` or its way home) to the one in which the day
  ends, that one included. A step in which the tree is paused is none and has no number. The first is step 1.
- **The bytes.** A `PackedByteArray` for the step, filled with `encode_float()`, `encode_double()`, `encode_s32()` and
  their like by the widths of `groups.tsv`, which it reads in place of a list of its own. A fingerprint is a
  `HashingContext` with `HASH_MD5` over the count and the things; the sum at the end is a second one that every
  `store_buffer()` also goes through. `HashingContext.update()` refuses an empty array. `hash()` of a text is a word's
  number, and `FileAccess` writes little-endian by itself.
- **Which steps are whole** comes from outside, as `moments/` takes its settings (`FROM-TO`), so that the first
  difference can be asked for again. It may quit after the last of them: it writes its end then, and the comparison says
  that the old walk ends there, behind the difference it was made for.
- **What signals do not tell** is noted by one line added on the tag at the head of the old function, as the plan allows
  there: each function of `Stroller` that `ports::HerOrder` stands for (`shove()`, `detain()`, `lead()`, `release()`,
  `teleport_to()`, `warn()` and the rest), the functions that shut and open a tile of the day's map for `ground written`,
  and those behind the seven seams for `answers`. **The signals of `EventBus` that `ports::Told::signal()` names, with
  `about()`'s word, are `told`**; the others are left out.
- **`drawn`** is worked out from the nodes as `ports::fingerprint` says. It is the largest piece, and the walks are worth
  recording before it is there: a group that is not said has the byte 2.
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

  The names, and whose generators they add up, read off `src/` and open to more: `walkers and cars` (`LaneMover._rng` of each), `lights` (`LightTurns`),
  `events` (`EventDirector`), `pelican` (the run's `MarbleBag`), `park` (`ParkPersonClock`, its three), `standing`
  (`StandingMotion`, its two), `van crew` (`VanCrewClock`), `task guard` (`ResistanceDirector`), `flashes` (`FlashRhythm`
  and the building's). One that is made, asked and thrown away within a step is seen in what it decided.
- **Every walk is recorded twice**, with the clock of `EventManager.use_clock()` standing still, and kept when
  `cmp` finds the two files the same.

**What was not tried:** nothing of this has run in Godot. How long a step takes to write there, the last child of the
stroller, and what `drawn` costs are the recorder's first measurements.

## What the root owes

The root (`the-game`) is played through the trait `Game` of `runner-and-comparer`, and is handed to `cli::run()` in that
crate's `main.rs` in place of `None`. For its builder:

- **`begin()`** makes the run from the head: from the save's JSON in `run`, or a fresh one of `seed`; the day; each word of
  `settings`, by the table of dev flags in `rows`; a step of `1 / steps a second`. A flag it does not know is refused.
- **`step()`** takes one step of `ports::CITY_STEP`. With `Given::her`, she is put there at `StepPart::Her` in place of
  her own step, and the camera's place and margin at `StepPart::CameraPlace` in place of its own. Her keys are handed on
  either way. It answers false in the step in which the day ends.
- **`tell()`** says every group from the same places in every step, each by the doc of its section. It needs of the parts:
  - from `her` the share of a cycle, the hold and the mark; from `crowd` each walker and car in the order it walks them,
    with what is in `doing`; from the events' manager each live event with its phase, clocks and flock, in the order they
    came, and the warnings;
  - the orders to her of the whole step, kept until its end though they are carried out at several places in it, those
    of `EventsPart::Doors` too;
  - each tile that was shut or opened since the last step, in the order written, which `facts::Today` does not list;
  - the list of what was drawn at `between` 1, without the still ground and the repeats of a halo;
  - every generator kept between steps, by the names above, its state and the seed it was last given: `base::Random` has
    both, and a part that keeps one has to show it;
  - for `answers`, each seam behind a small wrapper that hands the question on and notes it: an event stands in a
    question by its place among the live ones, a row or another name by its word's number, never by an `EventId`.
- **What it cannot say yet** it leaves out with `StepBook::does_not_say()`, and the comparison is asked `--without` it. So
  the proof can begin with her, the baby and the day.
- **The angles**: `tools/game.sh steps` builds the program with `base/old-game-angles`, so a day is played with the
  functions of the machine the old game was recorded on. The second run, on `libm`, needs a flag there.
