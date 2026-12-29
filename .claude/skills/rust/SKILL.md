---
name: rust
description: Rules for the game in Rust — how a part is laid out, ownership with nothing kept between steps, the traps of Rust's numbers and order that change what a day does, where a part may panic, and how a part's tests and recordings work. Load this BEFORE writing or changing anything under game/.
---

# The game in Rust

**The game is in `game/`.** How a type and its collaborators are shaped, the layers included, is
**designing-classes**'. **The ones not to miss:**

- **How it plays changes where an entry asks for it, and nowhere else** ("What it plays, and what may change of it", below).
- **Nobody keeps a reference between steps**: a number stands for the thing. What is told goes on a list where
  nothing later in the step reads what it changes.
- **A place's number is `v.x()`, never the field**, in what is reckoned: a place is held in 32 bits and
  reckoned in 64. The field compiles too and gives another number.
- **Order is behavior**: of a map, of a sort's ties, of random draws, of the parts of a step.
- **`clamp` panics, `signum(0.0)` is 1.0, `max_by_key` gives the last of equals and `len()` counts
  bytes.**
- **A part panics only on what cannot be.** What goes wrong and is played on after is a line in the log.
- **A recording that differs is a fault of the change**, unless the change means to move what it holds. It
  is never recorded again to make a change pass.
- **`tools/game.sh check <part>` is green before a part is handed in**, on your own machine; GitHub runs the
  same command when the pull request lands.

## What it plays, and what may change of it

**The game is refined here, by the queue** (inbox #3106 in breezy-llama; **orchestrating**, "The game in Rust and the old one"). It was written to play the
same as the old game, which is proven (inbox #3109 in breezy-llama), and features resume (amber-kestrel under "Keep everything the same"). So:

- **What an entry asks for changes how it plays**, and the pull request names what it moves on purpose: the recordings that leave or
  change ("Tests of a part, and recordings").
- **A difference in play that no entry asked for is a fault of the change**, whether a recording finds it or not.
- **A fault that the old game had too is a fault like any other**: it is filed and mended here.

## How a part is laid out

`game/` is one Cargo workspace, a crate for each contract and each part under `game/crates/`. The first line
of a crate's `lib.rs` says what it holds.

- **A part lists all five contracts in its `Cargo.toml` whether it uses them or not.** With no other part
  named, in its code or in its tests, it is written and tested while every other part is empty, and a wrong
  dependency does not pass the check (inbox #2897 in calm-ibis).
- **What a part needs of another part, it asks of a contract**: a finished value in `facts`, a trait with a
  fake in `ports`, a function or a number in `base`. Where none meets it, the contract is what changes, never
  the part: a copy in the part is a second place that decides the same thing. A part's builder adds
  the head that its own part needs, with its line as `game/README.md` says, names it in the architecture
  questions and checks the whole workspace (`tools/game.sh check` without a name). A head that is there is
  changed or taken away only where the brief says so.
- **A crate from outside belongs to one crate**: `libm` and `indexmap` to `base`, the browser's to `shell`. A
  part reaches them through that one, and no other crate from outside comes in.
- **A field is `pub` only on a plain value**, a struct that derives `Clone` and has every field open, since
  what can be copied has nothing to guard; **or on what is lent for one call**, a struct whose every field is
  a borrow. Every other struct has all its fields closed and is asked through its functions.
- **Names say what a thing is, in American English**, never the mother's or the baby's name ("Names are
  content" in `CLAUDE.md`).
- **A doc comment says what the thing is and why it is so, in the present tense.**

## Who owns what

**A step is one function in the root**, and it hands each part `&mut` its own state, `&` what it reads, and a
list for what it wants to tell. That is what lets the compiler accept a game in which everybody reads
everybody.

- **Nothing that is kept between steps holds a reference.** What is lent for one call may be a struct made
  only of borrows, with its fields open: `ports` lends what a part may ask about the others in this way, and a
  part may write a small one of its own. A thing is kept by its number (an event's is `EventId`) and asked
  for at each step.
- **A list is read later.** Look at what reads it. Where nothing after it in the step reads what changed,
  what happened is a value on the list that was handed in, in the order it happened. Where the rest of the
  function or a later part of the step reads it (she is let out of a door, and the next lines are written for
  a mother who has moved), it is a returned value or an order that the root carries out at that place, before
  what reads it.
- **A thing with abilities keeps its core and its abilities in separate fields.** Then an ability is handed
  the core while it runs; one that is handed the whole thing that holds it does not compile (E0499).
- **A box is right where one list holds several kinds behind one trait** (abilities, street rules, dawn
  phases, hint watchers: `Box<dyn ...>`), and for a value many hold and nobody changes (`Rc<T>`: the rows, the
  map).
- **`Rc<RefCell<T>>` stands in the shell only**, where the browser calls back: elsewhere it moves the
  compiler's check to the moment of play, where a second borrow stops the page. The player allows boxes as the
  way out where ownership is awkward (inbox #2897 in calm-ibis), so one that is needed in the simulation is
  asked of whoever wrote the brief, and no design is bent for days to avoid it.

## Numbers, order and texts

None of these gives an error. **What a helper of `base` does, use it rather than writing your own**: places
are in its module `vec2`, draws in `random`, then `sort`, `ordered_map`, `hash`, `floats` (`clampf`,
`signf`, `fposmod`), `whole` (wrapping, `posmod`), `angles`, and numbers written as text in `words`.

**Numbers**

- **A place, a rect and a color hold `f32`; everything else reckons in `f64`.** A bare number beside an `f32`
  field becomes `f32`, and nothing warns. **Write `v.x()`, the 64-bit number, in every expression and
  comparison, and narrow only by putting the result into a place**, never with `as f32` on a constant:
  - right: `Vec2::new(v.x() * 0.1, v.y())` and `a.x() * b.y()`;
  - wrong: `v.x * 0.1` and `a.x * b.y`, whose last bits differ.
- **A place as a whole reckons in 32 bits**: `v * 0.1` narrows the 0.1 first, so it is not the same as its two
  parts by 0.1. `length()`, `distance_to()`, `angle()` and `lerp()` work in 32 bits too.
- **A generator's `randf()` and `randf_range()` give 32 bits**, widened afterwards.
- **A whole number is `i64`, and a tile's `Cell` holds `i32`.** `/` and `%` cut toward zero (`-7 / 3` is -2,
  `-7 % 3` is -1).
- **Where a number is meant to wrap** (a hash, a seed), use the wrapping function by name. Anywhere else an
  overflow is a fault, which stops a test and passes silently in the page's build.
- **`as` never fails**: -1 as `usize` is an enormous index, and a float past the end becomes the largest
  number.
- **`clamp` panics when the ends are the wrong way round, of floats and of whole numbers**: clamping an index
  to an empty list's ends is such a case. Use `base`'s; where it has none, it is an `if` for the least,
  `else if` for the most. **`signum()` of 0.0 is 1.0**, and `signf()` gives 0.
- **The `sum()` of no floats is -0.0**, and a log shows it. Start a `fold` from 0.0, or write the loop.
- **Sine, cosine, `atan2`, `exp` and `pow` come from `base`'s module of angles, never from `f64`.** Their last
  bits differ between Linux and a page, and the way a body is turned decides how near it is. The module has
  two sources: `libm`, the same on every device, for the page and the tests; and, behind the feature
  `old-game-angles`, those of the Linux the recordings are made on, for the runs that are held to a
  recording. `+ - * /` and `sqrt` are exact everywhere; `mul_add` is not the same as `*` and `+`.

**Order**

- **A map whose order is behavior is `base`'s ordered map**, which keeps the order in which its keys came in:
  remove with the function that keeps the order; writing to a key that is there keeps its place, and taking
  it out and in again puts it last. A `BTreeMap` is right only where the keys are wanted sorted or nobody
  goes through it. `HashMap` and `HashSet` do not pass the lint.
- **Where two entries of a sort can compare equal, use `base`'s sort**, whose ties fall in one certain way:
  Rust's own puts nearly all tied entries of a long list elsewhere.
- **`max_by_key()` gives the last of equals and `min_by_key()` the first**; a loop with `>` keeps the first.
  Write the loop where a tie can happen.
- **`Vec::remove` keeps the order, `swap_remove` does not.**
- **A change that draws in another order, or saves a draw, moves everything drawn after it.** A chain of
  `filter` and `map` draws entry by entry and `any()` stops early. Which asks draw nothing or twice
  (`randi_range(3, 3)`, `randf()`) is `base`'s to know.
- **An enum whose number reaches a hash, a save or a draw has that number written out.**

**Texts**

- **`len()` counts bytes**: count characters with `chars().count()`. The hash of a text goes over characters.
- **Rust's `{}` prints `1` for 1.0.** A number in a line of the log, a save or a seed made of a text is
  written by `base`'s `words`.

## Where a part may panic

**A panic stops the whole page.**

- **Only what cannot be may panic**, with `expect("why it cannot be")`. No bare `unwrap()`, and `todo!()` only
  in a head whose body is somebody else's work.
- **What goes wrong and is survived is a line in the log**, of the kind `fault`, and the step goes on with a
  value that is safe.
- **An index, a division by a whole number and a subtraction of `usize` can each panic.** Ask with `get()`, or
  see that the line above rules it out.
- **Nothing from outside may stop the page**: a save, the browser's store, a fetched sheet and a word in the
  address are read into a `Result` or an `Option`, and a bad one has an answer.
- **A part never catches a panic.** The shell does: it says so in one sentence, sends what broke, and the day
  begins again at no cost of a nerve.

## Tests of a part, and recordings

**writing-tests** holds; "In Rust" there says what differs.

- **The tests of a module stand in a file of their own**, declared with `#[cfg(test)] mod tests;`:
  `foo/tests.rs` for `foo.rs`, and `tests.rs` beside `lib.rs`. They reach private functions there, and the
  hook that names **writing-tests** sees a file and not a module inside one.
- **A part's tests use the fakes of `ports`, plain values and a hand-drawn map**, and pass while every other
  part is empty.
- **A recording is what the old game did**, written down on the tag `last-godot`: twice, and kept only when
  both runs agree. It is never made or changed by hand. The small set is checked in beside the tests; of the
  large set only the checksums are.
- **The answers of another part in a recording are looked up by step and question, never by their order**, so
  that a part may ask once where the recording asked twice.
- **A step is compared by named quantities** (place, pace, phase, who is there, what is drawn where), never by
  a type's fields, and **to the bit**: a recording holds a number's bits, never its decimals. The first step
  and the first thing that differ are where to look: all after them follows from that.
- **Her place is given from the recording** in every comparison but her own: one digit in her place would make
  each later step differ for no fault.
- **A recording does not see a moment it does not hold**, so every rule has a test of its own.
- **A recording leaves once the rule it stood in for has a test of its own**, and so does one whose rule a
  change means to move.
- **A number no command prints comes from a throwaway test**: in the part, or in `the-game` where a whole day is asked. It
  ends in a panic that says its numbers, since `tools/game.sh test` shows what a failed test printed and nothing of one
  that passed, and it is deleted before the commit.
- **One thing is held by its rules and not to the bit**: the escape's building, whose numbers the player does
  not hold to (inbox #2890 in plush-hedgehog). **Her slide is held to the bit**, with the old machine's angles:
  it is the old engine's solver cut down to her two circles, every sum in that order. One thing of it cannot be
  handed in, the order in which that engine goes through several things she touches at once, so a step in which
  two press on her together may end elsewhere. With the page's angles a corner can turn out otherwise for a
  moment, so a bound measured there is that walk's alone.

## The one command

`tools/game.sh` runs everything with one pinned Rust, which it installs on first use; `--help` lists what it
can do. `check <part>` is the format, what the crate may name and use, `clippy` with warnings as errors and
the part's tests; without a name it checks the whole workspace.

- **What the compiler and the check hold is not worked round**: no `HashMap` or `HashSet`, no float function
  of `f64` or `f32` whose last digit the machine decides outside `base`, no clock outside the shell, no
  `unsafe` code anywhere, no `pub` field but on a plain value or on what is made only of borrows. An `allow`
  of one of these fails the check too; one of any other lint carries its reason on its line. No size the city
  is laid out by is read outside `base` (ask the lattice's `sizes()`), no street is shut and no closure built
  but through the closure planner, no lattice or sizes are made anew, no tile is reckoned by its size (ask
  the map's grid), and no `static` is written while the game runs: `RULES` in `tools/lib_game_crates.py` names the
  files that may, each with why. `game/README.md` has the table.
- **Time is handed in.** A part that reads a clock plays differently on every machine and has no test.
- **Each checkout has a build folder of its own** (`game/target`, ignored by git), since Cargo locks it for a
  whole build. A conflict in `Cargo.lock` is solved by letting Cargo write it again.

## Proposed, not asked for

The player decided that everything stayed the same for the rewrite and features resume after it (amber-kestrel under "Keep everything the same"), that both games are proven
equivalent (inbox #3109 in breezy-llama) and that `/rc/` is where the game is refined (inbox #3106 in breezy-llama); that parts are written side by side with tests that need no other part, and that boxes are
an accepted way out (inbox #2897 in calm-ibis). All else here is the two planners' plan or the builder's
reading of it, and open to the player's correction; the file for a module's tests and the rule on `#[allow]`
are the builder's own.
