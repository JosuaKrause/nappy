---
name: designing-classes
description: How a class and its collaborators are shaped — the player's principles, the layers and which way a dependency may point, dependency injection, a mode as configuration, derived state held by one object that derives it once and is handed around, how an API's quality is checked, and how an interface and its implementations are named. Load this BEFORE designing or changing a type or a trait under game/, or writing a brief that does.
---

# Designing classes

This is about the game in Rust; the old game in `src/` keeps these rules under its own names,
still ships and gets nothing new.

- **A layer depends only on the layers below it**: the contracts in their order, the parts, the root.
- **A lower layer tells a higher one what happened by a value on a list or one it returns**, never by calling it.
- **A component is handed what it depends on**, never fetching it from a static or a global, so a test hands it a fake.
- **A mode is a configuration of the shared code, never a copy of it.**
- **Fields are not API**: one object reaches another only through its methods.
- **An event is asked through one interface**, and an ability is a part it is composed of.
- **A fact derived from stored data lives in one object that derives it once** and is handed around.
- **Code nothing reaches is deleted.**
- **A pull request that changes code answers the architecture questions.**

## Code is designed by layer

**Every design, brief and change keeps to the player's principles** (minty-lemur #785, #796):
separation of concerns, composability, cohesion, low coupling and a layered architecture, with
**dependency injection** for modular, testable code (minty-lemur #794). A layer depends only on the
layers below it, through their interfaces, and tells a higher one what happened by a value on a list
or one it returns, never by calling it; a component is handed what it depends on rather than
fetching it from a static or a global, so a test hands it fakes. A mode, the escape
included, is a configuration of the shared code, never a parallel copy of it (minty-lemur #785).

**The layers, lowest first**, each a crate under `game/crates/`, which reaches only what its
`Cargo.toml` lists; `tools/lib_game_crates.py`, which `tools/game.sh check` runs, holds the lists:

1. **`base`**: places, shapes, the street lattice, draws, the float functions and the balance numbers.
2. **`rows`**: what the game is made of as data: the catalogue, the specs, the run's configuration, the
   on-screen texts and the value types the rows are written in.
3. **`facts`**: finished results: the map and its lookup, the routes, the plans, the run's state.
4. **`ports`** and **`paint`**, neither naming the other: what is asked while the game runs, each question
   a trait with a fake, and what is told; the list of what is drawn.
5. **The parts**, every other crate: what moves and happens, the run's flow, the observers and the view.
   A part names the five crates above and no other part.
6. **`the-game`**, the composition root, which makes each part and hands it what it needs. `rigs`,
   `scene-recipes` and `runner-and-comparer` play the whole game and may name parts too.

**The observers only listen** (the run log, GoatCounter, the save, the developer's readouts), and the
view is the screen's own furniture (the HUD, the screens, the badges, the controls). **The two are
siblings, neither above the other and neither naming the other** (inbox #904 in freckled-moose).

**No break of the layers stands, and the rule outlives the list that held them** (inbox #1268 in
olive-ferret). A break that has to stand is the exception, and it is held in two places in the
pull request that adds it: listed in `tools/lib_game_crates.py` with its reason, and declared in this
section with the same reason. The declaration here is held by the review, through
**pr-review**'s architecture questions, and no check fails a break that is listed but not declared.
`src/`'s layers, and the breaks it lists, are in `tools/layer_map.py`, held by `tools/check_layers.py`.

**The map lookup stays with the city maps** (inbox #904 in freckled-moose), in `facts`, and a
record the map holds goes there as it appears. A fix lands in the shared mechanism rather than a branch
keyed on one row's id or picture; new code follows these layers; a brief names the crate its work belongs
to.

**A legacy implementation never holds back a clean design** (minty-dolphin #852): the clean design
is established, and the old implementation is replaced, not kept beside it.

**Code that nothing reaches is deleted, not kept, and so is code that only serves a feature the game
no longer has** (inbox #1180 in gray-dolphin). It costs maintenance, and it misleads whoever reads it, an agent
included: a doc comment on unreached code reads as live behavior. A feature wanted back is built
fresh, which also makes it keep to the current principles. The compiler finds what is private or
`pub(crate)` and unreached, what only tests reach included, and the check fails on the warning; a `pub`
item that nothing outside tests names fails it too, by `tools/lib_game_members.py`, which looks by name.
What only tests read is **writing-tests**' to rule on (`tools/game_test_only_members.txt`), so "nothing
reaches" does not delete one a test holds on purpose.

**An event is asked through one consistent interface** (inbox #1173 in gray-dolphin). A caller uses it without
knowing its details: it never reads an event's settings or fields to work out an answer the event can
give itself, and callers never filter the raw list of the day's event plans themselves, since the
interface is there to carry that question. This holds for every aspect of events, not only the one a
change is about. An ability an event has is a part it is composed of (`Ability`, in `ports`), never a
subclass, of which Rust has none: composition over inheritance (inbox #1173 in gray-dolphin). The same
holds for anything many types use.

**Fields are not API** (inbox #1173 in gray-dolphin). One object never reads or writes another object's fields: every
interaction between objects goes through the other's methods, so a stored field can become a
computation without any of its readers changing. A field is private unless it says `pub`; open fields
stand on plain values and on what is lent for one call (**rust**, "How a part is laid out"). **Review
holds the rule where the compiler leaves a field open**: privacy is by module, so a `pub(crate)` or
`pub(super)` field is read by others, and two types of one module read each other's. **What the player asked of the old
game's code for this rule, the compiler does here**: a read that a conversion of a field to a method left behind does not
compile, so no search for the field's old name is shown (inbox #1385 in silver-tapir), and every receiver has a type and
every line is typed (inbox #1268 and #1280 in olive-ferret). In `src/`, **godot** has those rules, a conversion shows
that search in its pull request, and a property is used only inside its own class (inbox #1173 in gray-dolphin).
There `tools/check_field_reads.py` fails a new read of another class's field, but a read that only moved passes
it (inbox #1350 in grassy-trout): its reader file renamed, code moved into a new file with no more uses of the
field, or an inner class lifted into a file of its own, whose diff review reads for a new reader.

**The shape a design takes in Rust**:

- **What several kinds share is a value the others hold, or a function they call.** A trait says what a
  caller asks and carries no state for those who implement it; a trait in `ports` holds what the parts
  ask and no more (minty-dolphin #852).
- **A closed set of kinds is an `enum`, an open one a trait.** A `match` on an `enum` names every kind and has
  no `_ =>`, so a new kind that is forgotten somewhere does not compile.
- **Values with known keys are a struct with named fields**; where the keys come from the game, it is
  `base`'s ordered map. Two numbers of one kind that travel together get names too, so that nobody swaps them.
- **An ability is a value beside the core, not inside it** (**rust**, "Who owns what", has why).

**Every pull request that changes code answers the architecture questions** in
**pr-review**'s `references/architecture-questions.md`, so the layering does not drift (plush-egret
#892): its layer, its dependencies, what it is handed and what it
fetches, what it reuses, where a fix lands, how a test builds it, and the docs that say where it
lives. A brief asks for them; the builder answers them in its report and under the description's
`## Architecture questions`; CI checks they are there and the reviewer that they are true.

## Derived state lives in one object, derived once

**A fact worked out from stored data lives in an object that derives it once, and that object is
passed around; nothing derives it again** (inbox #1156 in gray-dolphin). One object holding the answer removes the
private methods that each re-derive it and the risk that two of them resolve it differently.

- **How the game is stored is free, as long as one unified reader has the job of deriving the
  current state from it** (inbox #1156 in gray-dolphin). A save file and a save state are not necessarily the same
  thing: the reader is what derives the current state from whatever is stored.
- **That is encapsulation and isolation** (inbox #1156 in gray-dolphin): the stored form is the reader's own
  business, and everything else asks the reader.
- **A state object's interface is chosen from what its readers want out of it** (inbox #1156 in gray-dolphin):
  explore what the tests that build the real objects today want to get out of them, and use that to
  inform the design of the state object; then mock that out. It is judged and named as any
  interface is (below).
- **The resulting objects are injectable, so a test mocks them** (inbox #1156 in gray-dolphin), and a suite that is
  not about them hands in a fake holding the answers it needs (**writing-tests**).
- **A fact derived in more than one place is a code smell to look for** (inbox #1156 in gray-dolphin): the same
  reading of raw data written twice, or a private method working out what another place already
  has. Its fix is the one object above.
- **A design where a fake has nothing to be handed to is wrong.** Where a test can reach a reading
  only by building the real objects it reads from, the
  reading becomes a public piece of its own that is handed the object, and its test hands it a fake.

## An interface is judged by its callers

An API's quality is checked by these tests (inbox #1156 in gray-dolphin):

- would any caller miss a method, an argument or a field if it were removed? What nobody would
  miss goes;
- can the implementation underneath be swapped without breaking the interface?

Three distinct implementations are a good sign that an API is robust, as a rule of thumb and not a
requirement: nothing adds implementations to reach three (inbox #1156 in gray-dolphin). A fake or a mock is not an
implementation for either the swap test or that count: it only looks up what the API should return
in the situations its test sets, and gives no meaningful answer outside them (inbox #1156 in gray-dolphin).

**An interface, base class or abstract class is named for what a caller gets out of it, not for how
it is built, and a concrete implementation is named for what the implementation is** (inbox #1156 in gray-dolphin).

## Proposed, not asked for

These rules above are the filer's or the builder's proposals and readings, not the player's words,
and hold until the player corrects them. An entry cites the player's word it extends or the record
that proposes it, and says so where the player's words name nothing on the point:

- **No break of the layers stands**: the design review's reading of the player's wish that no
  listed break be forgotten, which the player approved (inbox #1268 in olive-ferret). **That one
  that has to stand is listed with its reason and declared in "Code is designed by
  layer" with the same reason, in the pull request that adds it** is the design's own addition,
  open to the player's correction; the player objected to marking what they had approved as only
  proposed (inbox #1268 in olive-ferret), so the two parts are told apart here.
- **Which layers there are**, apart from the two points the player decided, the observers and the
  view as siblings and the map lookup with the maps (plush-kestrel).
- **A fix lands in the shared mechanism, new code follows the target shape, and a brief names its
  layer** (plush-kestrel).
- **The composition root above everything**, proposed by the builder of the layer map (minty-quail-35).
  The player's words on the layers (inbox #904 in freckled-moose) decide the siblings and the map
  lookup, and do not name it.
- **"A legacy implementation never holds back a clean design" covers an old path, a forwarder kept
  for an old name so callers or tests need not change, and a rule that holds only "in practice"**,
  the filer's reading of minty-dolphin #852, whose words are general: not to let legacy
  implementations prevent a clean design.
- **A member a test holds on purpose is not deleted as unreached**, a reading of inbox #1180 in
  gray-dolphin.
- **One interface and composition for anything many types use, not only events**, a reading of
  inbox #1173 in gray-dolphin.
- **Which members "Fields are not API" covers**, a reading of inbox #1173 in gray-dolphin.
- **New code reads no field across objects, and a touched read moves behind a method**
  (inbox #1173 in gray-dolphin).
- **Which moves count as a read that only moved** (a reader file renamed, a new file with no more
  uses, an inner class lifted out), the planning agent's proposal (minty-quail-breezy-bison). That
  such a read passes the field-read check and the list gains its lines is the player's
  (inbox #1350 in grassy-trout).
- **A design where a fake has nothing to be handed to is wrong** (inbox #1156 in gray-dolphin).
- **What no caller would miss goes** (inbox #1156 in gray-dolphin).
- **"The shape a design takes in Rust"**: the plan of the move to Rust and the builder's reading of it.
