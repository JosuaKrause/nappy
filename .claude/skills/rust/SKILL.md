---
name: rust
description: Rules for the game in Rust — how a part is laid out and what it may name, ownership with nothing kept between steps, the traps of carrying GDScript over to the bit, where a part may panic, and how a part's tests and recordings work. Load this BEFORE writing or changing anything under game/.
---

# The game in Rust

**The whole game is written again in Rust, in `game/`, and plays the same as the old one** (inbox #2897 in
calm-ibis). What the old code computes stays the same to the bit; how it is shaped does not. **The ones not to
miss:**

- **A part names the five contracts and no other part**, in its code and in its tests.
- **Nobody keeps a reference between steps**: a number stands for the thing. What is told goes on a list where
  nothing later in the step reads what it changes.
- **The old `v.x` is `v.x()` here, never the field**: GDScript reckons in 64 bits and keeps a place in 32. The
  field compiles too and gives another number.
- **Order is behavior**: of a dictionary, of a sort's ties, of random draws, of the parts of a step.
- **Rust's `clamp`, `signum`, `max_by_key`, `sort` and `len()` of a text answer otherwise than the GDScript
  they look like.**
- **A fault of the old game is carried over as it is** and written into the report, never mended on the way.
- **A part panics only on what cannot be.** What the old code reports and survives is a line in the log here.
- **A recording that differs is a fault of the port.** It is never recorded again to make a port pass.
- **`tools/game.sh check <part>` is green before a part is handed in**, on your own machine; GitHub runs the
  same command when the pull request lands.

## How a part is laid out

`game/` is one Cargo workspace, a crate for each contract and each part under `game/crates/`. The first line
of a crate's `lib.rs` says what it holds.

- **The contracts are `base`, `rows`, `facts`, `ports` and `paint`**, each naming only those before it;
  `paint` does not name `ports`. **Every other crate is a part**, lists all five in its `Cargo.toml` whether
  it uses them or not, and names no other part. Then a part is written and tested while every other part is
  empty, and a wrong dependency does not pass the check (inbox #2897 in calm-ibis). Four crates may name
  parts: `the-game`, the root, which puts them together and owns the order of a step, and `rigs`,
  `scene-recipes` and `runner-and-comparer`, which play the whole game.
- **What a part needs of another part, it asks of a contract**: a finished value in `facts`, a trait with a
  fake in `ports`, a function or a number in `base`. Where none meets it, ask the contracts' keeper, who alone
  changes a contract; a copy in the part is a second place that decides the same thing.
- **A crate from outside belongs to one crate**: `libm` and `indexmap` to `base`, the browser's to `shell`. A
  part reaches them through that one, and no other crate from outside comes in.
- **A field is `pub` only on a plain value**, a struct that derives `Clone` and has every field open, since
  what can be copied has nothing to guard; **or on what is lent for one call**, a struct whose every field is
  a borrow. Every other struct has all its fields closed and is asked through its functions.
- **Names say what a thing is, in American English**, never the mother's or the baby's name ("Names are
  content" in `CLAUDE.md`).
- **A doc comment says what the thing is and why it is so, in the present tense.** A module that answers for
  an old file names it once, `Replaces src/player/baby.gd.`, since the reviewer lays the two side by side.

## Who owns what

**A step is one function in the root**, and it hands each part `&mut` its own state, `&` what it reads, and a
list for what it wants to tell. That is what lets the compiler accept a game in which everybody reads
everybody.

- **Nothing that is kept between steps holds a reference.** What is lent for one call may be a struct made
  only of borrows, with its fields open: `ports` lends what a part may ask about the others in this way, and a
  part may write a small one of its own. Where the old code keeps an object, keep its number (an event's is
  `EventId`) and ask for it at each step.
- **`emit()` runs its listeners before the next line, and a list is read later.** Look at what the listener
  changes. Where nothing after it in the step reads that, what happened is a value on the list that was handed
  in, in the order the old code emits. Where the rest of the function or a later part of the step reads it
  (she is let out of a door, and the next lines are written for a mother who has moved), it is a returned
  value or an order that the root carries out at that place, before what reads it. If none fits, ask the
  keeper.
- **`queue_free()` frees at the end of the tick.** Until then `is_instance_valid()` is true, and a walk over a
  copy of the list still gives the thing its step. So its number finds it until the end of the step, unless
  the old code takes it off the list at once or asks `is_queued_for_deletion()`; from then on the number finds
  nothing. `set_deferred()` and `call_deferred()` wait for the end of the tick in the same way.
- **A thing with abilities keeps its core and its abilities in separate fields.** Then an ability is handed
  the core while it runs; one that is handed the whole thing that holds it does not compile (E0499).
- **A box is right where one list holds several kinds behind one trait** (abilities, street rules, dawn
  phases, hint watchers: `Box<dyn ...>`), and for a value many hold and nobody changes (`Rc<T>`: the rows, the
  map).
- **`Rc<RefCell<T>>` stands in the shell only**, where the browser calls back: elsewhere it moves the
  compiler's check to the moment of play, where a second borrow stops the page. The player allows boxes as the
  way out where ownership is awkward (inbox #2897 in calm-ibis), so one that is needed in the simulation is
  asked of the keeper, and no design is bent for days to avoid it.
- **An `Array`, a packed one too, a `Dictionary` or an object given to a second holder is shared in GDScript
  and moved or copied here.** Before writing `.clone()`, look whether the old code changes it afterwards: then
  the other holder sees the change, and one owner with a question is the port.

## Carrying the old code over to the bit

None of these gives an error. **What Godot does is in `base`: use it before writing a helper of your own.**
Places are in its module `vec2`, draws in `random`, then `sort`, `ordered_map`, `hash`, `floats` (`clampf`,
`signf`, `fposmod`), `whole` (wrapping), `angles`, and numbers written as text in `words`.

**Numbers**

- **`float` is `f64`; a place, a `Rect2`, a `Color` and a `PackedFloat32Array` hold `f32`.** GDScript widens a
  part before it reckons, a bare number beside an `f32` field becomes `f32` here, and nothing warns. **Write
  `v.x()`, the 64-bit number, in every expression and comparison, and narrow only by putting the result into a
  place**, never with `as f32` on a constant:
  - right: `Vec2::new(v.x() * 0.1, v.y())` and `a.x() * b.y()`;
  - wrong: `v.x * 0.1` and `a.x * b.y`, whose last bits differ.
- **A place as a whole reckons in 32 bits**: `v * 0.1` narrows the 0.1 first, so it is not the same as its two
  parts by 0.1. `length()`, `distance_to()`, `angle()` and `lerp()` work in 32 bits too. Write the one the old
  line has.
- **A generator's `randf()` and `randf_range()` give 32 bits**, widened afterwards.
- **`int` is `i64`, and a `Vector2i` holds `i32`.** Divide whole numbers where the old code does: `7 / 2` is 3
  there too, whatever it is multiplied by next. `/` and `%` cut toward zero in both languages (`-7 / 3` is -2,
  `-7 % 3` is -1); `posmod()` and `fposmod()` are `rem_euclid()` for a divisor above zero only, and
  `fposmod()` never gives -0.0.
- **GDScript's whole numbers wrap.** Where the old code means that (a hash, a seed), use the wrapping function
  by name. Anywhere else an overflow is a fault, which stops a test and passes silently in the page's build.
- **`as` never fails**: -1 as `usize` is an enormous index, and a float past the end becomes the largest
  number. An index of -1 is the last element in GDScript and must be written out here.
- **`round()` goes away from zero at a half in both**; `round_ties_even()` does not.
- **A number of more than 15 digits, or with a large exponent, can be read a last digit off by Godot**: read
  texts with `base`'s reader, and write such a literal by its bits.
- **`clamp` panics when the ends are the wrong way round, of floats and of whole numbers**, and GDScript's
  does not: `clampi(i, 0, list.size() - 1)` on an empty list is such a case, -1 for an `i` of 0 and 0 for one
  below. Use `base`'s; where it has none, it is an `if` for the least, `else if` for the most. **`signum()` of
  0.0 is 1.0**, and `signf()` gives 0. `is_equal_approx()` and `is_zero_approx()` have a tolerance: `==` is
  not the port.
- **The `sum()` of no floats is -0.0**, and a log shows it. Start a `fold` from 0.0, or write the loop.
- **Sine, cosine, `atan2`, `exp` and `pow` come from `base`'s module of angles, never from `f64`.** Their last
  bits differ between Linux and a page, and the way a body is turned decides how near it is. The module has
  two sources: `libm`, the same on every device, for the page and the tests; and those of the Linux the
  recordings are made on, which the old game used, for the runs that are held to a recording. `+ - * /` and
  `sqrt` are exact everywhere; `mul_add` is not the same as `*` and `+`.

**Order**

- **A `Dictionary` keeps the order in which its keys came in.** Use `base`'s ordered map and remove with the
  function that keeps the order; writing to a key that is there keeps its place, and taking it out and in
  again puts it last. A `BTreeMap` is right only where the old code sorts its keys or nobody goes through it.
  `HashMap` and `HashSet` do not pass the lint.
- **Godot's sort is not stable, and its ties fall in one certain way.** Where two entries can compare equal,
  use `base`'s sort: Rust's own puts nearly all tied entries of a long list elsewhere.
- **`max_by_key()` gives the last of equals and `min_by_key()` the first**; a loop with `>` keeps the first.
  Write the loop where a tie can happen.
- **`Vec::remove` keeps the order, `swap_remove` does not.** `erase()` takes out the first equal one only.
- **A loop over a list sees what happens to it**: in GDScript one that takes an entry out skips the one after,
  and one that puts an entry on visits that too. Carry both over by index, with the length asked anew at each
  turn; `range(n)` asks once.
- **A call's arguments are worked out before what it is called on** (`a().f(b())` runs `b` first), in Rust
  after it: where both draw or change something, write them as two lines in the old order.
- **The same draws, in the same order, from the same generator.** A chain of `filter` and `map` draws entry by
  entry where the old code draws for all of them first; `any()` stops early; a condition whose halves change
  places draws at other times. Which asks draw nothing or twice (`randi_range(3, 3)`, `randf()`) is `base`'s
  to know: never save a draw.
- **An enum whose number reaches a hash, a save or a draw has that number written out.**

**Texts**

- **`length()` counts characters and `len()` bytes**: use `chars().count()`. The hash of a text goes over
  characters.
- **`str(1.0)` is `1.0`, and Rust's `{}` prints `1`.** A line of the log, a save and a seed made of a text are
  held to the old text.

**A missing value.** A typed variable starts at 0, `""` or an empty list, and an object at null. `get()` of a
missing key gives null, or the default the call names: an `Option` where the old code asks, the same default
where it does not. **`d[key]` with no such key, and an index past the end, end the function there**: its later
lines do not run, and the caller goes on with 0, `false`, `""` or null.

## Where a part may panic

**A panic stops the whole page**, where GDScript prints an error and plays on.

- **Only what cannot be may panic**, with `expect("why it cannot be")`. No bare `unwrap()`, and `todo!()` only
  in a head whose body is somebody else's work.
- **What the old code reports with `push_error()` and survives is a line in the log here**, and the step goes
  on with the value the old code went on with. After an error of the engine's own that is the empty value
  above, and the rest of that function did not run.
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
- **A recording is what the old game did**, written down by the recorder on the tag `last-godot`: twice, and
  kept only when both runs agree. It is made again by the recorder's own script and never by hand. The small
  set is checked in beside the tests; of the large set only the checksums are.
- **The answers of another part in a recording are looked up by step and question, never by their order**, so
  that a port may ask once where the old code asks twice.
- **A step is compared by named quantities** (place, pace, phase, who is there, what is drawn where), never by
  a class's fields, and **to the bit**: a recording holds a number's bits, never its decimals. The first step
  and the first thing that differ are where to look: all after them follows from that.
- **Her place is given from the recording** in every comparison but her own: one digit in her place would make
  each later step differ for no fault.
- **A recording does not see a moment it does not hold.** A gap of 14 px carried over as 15 passed a proof of
  132,000 places, bit for bit, in `trials/rust-and-typescript/README.md`. So every number is also read against
  the old line, and every rule has a test of its own: the recordings go when the old game goes, the tests
  stay.
- **One thing is held by its rules and not to the bit**: the escape's building, whose numbers the player does
  not hold to (inbox #2890 in plush-hedgehog). **Her slide is held to the bit**, with the old machine's angles:
  it is Godot's solver cut down to her two circles, every sum in the engine's order. One thing of it cannot be
  handed in, the order in which the engine goes through several things she touches at once, so a step in which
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
  files that may, each with why. No `pub` item is named by tests alone (`tools/lib_game_members.py`;
  **writing-tests**, "In Rust"). `game/README.md` has the table.
- **Time is handed in.** A part that reads a clock plays differently on every machine and has no test.
- **Each checkout has a build folder of its own** (`game/target`, ignored by git), since Cargo locks it for a
  whole build. A conflict in `Cargo.lock` is solved by letting Cargo write it again.

## Proposed, not asked for

The player decided the move, that parts are written side by side with tests that need no other part, and that
boxes are an accepted way out (inbox #2897 in calm-ibis). All else here is the two planners' plan or the
builder's reading of it, and open to the player's correction; the file for a module's tests and the rule on
`#[allow]` are the builder's own.
