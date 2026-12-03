# brisk-quail — A roadblock's catch, a dog's and the closing roadblock's name their cause on the loss screen · 2026-12-02

## What was filed

A catch by the escape city's roadblock ended the day with "It went wrong."
(`Texts.DAY_LOST_DEFAULT`): the loss-text table `Texts.HARD_FAIL_TEXT` had no `roadblock` line, so
`DayController._on_hard_fail()` fell back to the default. No playtest note is behind it. The rule it
breaks, that every loss names its cause, is the table's own (M100).

## What was built

`Texts.HARD_FAIL_TEXT` gains four lines, each for an id a day could end on that had none:

- `roadblock` and `closing_roadblock`: "The roadblock's guard caught up with you. They took you
  in." The catch is the hunting guard's (`HuntSpec`, the same man as `masked_pursuer`), on a
  day and in the escape city alike, so the line carries no place and ends the way `door_guard`'s
  does, a detention said plainly. The first sentence stays short because the loss title wraps one that
  is longer than the label's width, which `tests/test_sentence_lines_render.gd` checks for every line of the
  table.
- `charging_dog` and `charging_dog_tutorial` (the day-3 lesson's copy of the dog): "The dog was on
  you before you could run." It is the run button's lesson, in the ordinary voice of the cyclist's
  and the lorry's lines.

`tests/test_loss_lines.gd` holds that every id that can end a day has a line. It reads the ids where
the game reads them: every row that ends the day (`EventDef.ends_the_day()`) or strikes as a car that drives (`EventDef.drives()`, the patrol car and the fire engine)
at every heat it is met
at, over the rows a day can roll (`CatalogueRows.every()`, `EventCatalogue.heated()`), and the rows
of their own the escape, a task and an investigating vehicle's man stand as. It adds the two endings
that are not catalogue rows, a car's strike and `ParkCordon.TRAPPED`. A row added to the catalogue
that ends the day is held to the table with no list to extend, and the suite fails with the
roadblock's line removed. The suite combines the table with the catalogue because the guarantee is
between them, and says so in its header. The check swept every id; the four above were the only ones
missing.

## The filer's readings

The wording of the four lines is the builder's pick in the table's voice, open to the player's
overturn; the player's words name none of them. That the roadblock's guard takes her in rather than
kills her is read from `docs/NARRATIVE.md`'s tone rule that the baby is never in narrative danger from
the regime directly, and from `door_guard`'s and the pursuers on foot's lines. A car's strike is the
one ending id that names no row; `Crowd.CAR_STRIKE` names it for the emit and the suite to share.
