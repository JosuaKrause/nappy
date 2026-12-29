---
name: telemetry
description: Rules for the run log — the one invariant it must never break, where a per-frame check belongs, and how to add an entry. Load this BEFORE touching the the-run-log, saves-and-counts or frame-figures crates, RunTrace, the Observer, or adding any logging to a part.
---

# Telemetry

This is about the game in Rust; the old game in `src/` keeps these rules under its own names,
still ships and gets nothing new.
A path below that begins with a crate's name is under `game/crates/`.

**The rules not to miss:**

- **Telemetry never touches gameplay**: no draw from a generator, nothing that changes a placement
  or a roll. A logged roll is the existing roll hoisted into a variable, never a new one.
- **Anything derivable from the seed, `tuning` or the catalogue stays out of the log.**
- **A check at every step goes in the `Observer` of `the-run-log`**, never in the part it is about.
  The frame record's timing is one exception, and the day's arrival check the other (below).
- **No part reads a clock or wraps its body to be timed**: the root charges the time round each
  part's call.
- **A part writes through the `RunTrace` it is handed**, and no part names `the-run-log`.
- **A new entry answers a question open in the queue or a playtest doc**, and reuses a kind from
  the table in `docs/TELEMETRY.md`.

The run log is an **ordered log, not a metrics dump** — what happened, in what order, readable top
to bottom with no tool. It records what the code **cannot recompute**, above all the random outcomes
that branch a run: a one-shot that fired, a block arc that advanced. Those depend on run history, so
no seed reproduces them.

A page keeps the runs in the browser's store and saves them by a link. **The release's page logs nobody**, but for a
debug build whose address asks by `?telemetry=1`; every other page, the candidate at `/rc/` among them, is there to be
tried and logs without being asked (`the-run-log/src/gate.rs`). `./tools/telemetry.sh` reads the old game's folder, which
no run of this game writes. The table of
entry kinds is `docs/TELEMETRY.md`, and so are the kinds the log leaves out and why it takes no
picture by itself (the list is `is_left_out_of_the_log()` in `base/src/run_trace.rs`).

## Telemetry never touches gameplay

**No draw from any generator. Nothing that changes a placement or a roll.**

Where a part logs a random outcome it **hoists the existing roll into a variable** to print it; it
never adds one. The shape, for a roll compared against a threshold:

```rust
// Hoisted out of the comparison purely so it can be written down.
let roll = draws.randf();
if roll > threshold {
    trace.note("roll", format!("{what}: {} > {} — not today", fixed(roll, 2), fixed(threshold, 2)));
    continue;
}
```

That hoist is a one-line edit with a way to be **catastrophically wrong**: consume one extra value
from a day's generator and every event placed after it moves, and the determinism invariant takes
every other guarantee in the game down with it. The trace itself takes the finished value, so writing
it cannot draw.

A maker is always handed a trace and only adds to it; a caller with no log drops the lines. The log
is lent shared borrows of the walk, so it sets nothing: `the-run-log/src/tests.rs` holds that what it
is lent is the same after a logged walk, to the bit. `the-game/src/run_log/tests.rs` walks a stretch of a real
day with the log open and again without (`a_day_with_the_log_open_is_the_day_without()`), and every step of the
two has to be the same. **No test does so over a whole day, or for the other days.**

## Per-frame checks go in the observer

Anything needing a check at every step goes in the `Observer` (`the-run-log/src/observer.rs`), which
the root asks once after each finished step, **not** in the part it is about. The telemetry stays out
of the files that decide things, which is what makes the rule easy to keep.

**The first exception is the frame record's timing** (docs/TELEMETRY.md, "Per-system frame
records"). It records what makes a frame spill over its 2ms budget (quiet-yak #510), since the
stutter comes with many objects on screen and influence, pathing or drawing may each be the
culprit, and the player accepted the exception itself (azure-tapir #526): a phone has no profiler,
so what a system cost in a frame can only be timed where it runs, which an observer cannot do from
outside.

**The root does the timing** (`the-game`): it calls every part one after the other, enters the part's
bucket on the `FrameTiming` it is handed (`base/src/frame_timing.rs`, whose `NoFrameTiming` counts
nothing) and leaves it after the call, so no part wraps its body (the builder's reading, which leaves
open how something inside a part would be timed). No part reads a clock, which the lints hold: the one
that does is the shell's.

- **A new bucket** is a variant of `Bucket` and its `name()` in `base/src/frame_timing.rs`, its place in
  `BUCKETS` and its short name in `frame-figures/src/ledger.rs`, the root's charge to it, and a row in
  the bucket table of docs/TELEMETRY.md.
- **What is drawn is counted by kind** (jolly-trout #541), by `DrawList::count_as()` as it is put on the
  list. **A new drawn kind** is a variant of `DrawKind` (`base/src/frame_timing.rs`), its name in
  `COUNTER_NAMES` (`frame-figures/src/ledger.rs`) in the same order, and its column in
  docs/TELEMETRY.md.

Nothing else about the frame record goes in a part: no reading of state, no counting, no
deferred markers, no branch that changes what the body does.

**The other exception is the arrival check in the day's `tick()`** (`day-flow/src/day.rs`): each step
she takes onto a road or crossing, or onto calm ground, from anywhere else, told as `Told::RoadEntered`
and `Told::CalmGroundEntered`, and on a day that walks a tutorial route (day 1 and day 2), each step into
one of the route's places (day 1's park; on day 2 the park junction, the remembered park, the dead end,
the second park), told as `Told::TutorialPlaceEntered`. The page counter
(`saves-and-counts/src/counter.rs`) counts the first of each of the road and calm-ground arrivals in an
attempt at day 1 as GoatCounter's day-one milestones and the first of each place in an attempt at day 2
as day 2's, and ignores a place on day 1. It cannot live in the observer, which is asked only while a
run is logged, while GoatCounter counts the runs nobody logs. It lives in the day's flow because that
is handed her place and the ground at every step, which is what seeing a step takes. The exception
covers these three and no other check: it reads her tile, changes nothing gameplay reads, and the
counter only listens. On a walk home the run log's own `cross` and `calm` lines (the observer's) are
the same two moments, derived apart, and **no test holds the two to agree step for step**; on the
escape's city walk neither is told, while the observer still writes both lines. A further arrival that
GoatCounter needs is added to this paragraph by name. Unlike the first exception, no word of the
player's accepts this one: it is the builder's placement, recorded under "Built" in striped-marten and
among the picks of merry-lark-grassy-lynx, and open to the player's overturn.

**GoatCounter's names stay as they are**: a renamed event starts a new series.

## The parts never name the run log

A part that decides things writes its own account through the `RunTrace` it was handed
(`base/src/run_trace.rs`). A walk's start reaches the log as the root asks `the-run-log`'s `session` as
the run flow gets there — a world stands, a day is planned — and its end the same way, for a day and
for an escape section alike (docs/TELEMETRY.md, "Who writes it").

**What goes wrong and is played on after is a line of the log**, of the kind `fault`. A panic is the
shell's to report, to the log and to GoatCounter (**rust**, "Where a part may panic").

## Adding an entry

1. `trace.note("kind", text)` where the thing happens, on the `RunTrace` the part was handed; a line
   about the walk itself goes in the `Observer`, and one about a day's or a section's start or end in
   `session`.
2. A row in the table in `docs/TELEMETRY.md`.
3. **A kind reused from that table**, not a synonym for one.

Positions, directions and block purposes are written with `run_trace`'s `tile()`, `compass()` and
`purpose()`: two spellings of a position in one log is two things to grep for.

**It has to answer a question that is open in the queue or a playtest doc.** If it does not, it
is a metric and does not belong.

**While a recording stands, its comparison holds the log's lines letter for letter**, the order and how
a number is written included (**rust**, "Tests of a part, and recordings").

## What the log is for

Reading a played minute back is how a run's behavior is checked — see the **verify** skill, "What
each one cannot see". The `cue` entry exists because no test of the carets can see a *moment*.

## Whose run is it

**A log says whether anybody was playing**: it is headed `run` when a person is at the controls and `rig` when nobody
is (`Book::open()`), since tests that look like plays skew what is read off the logs (PLAYTEST-17 3). A size-based
proxy cannot tell the difference. **Nothing in the page meets this rule**: it heads every log `run`, a walk a script drove
by keys included, so such a log is long, busy, entirely unplayed and not told apart by its heading.
