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
her place given, and everything else held to the bit; or her keys alone, and her slide held by a bound. Her place is
taken **after her own step and before the baby's**, since a door may put her elsewhere later in the step.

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
