# Nappy — Architecture

Rust, built to WebAssembly and drawn with WebGL 2 in a browser; there is no engine under it. The game is one
Cargo workspace in `game/`, and a 2.5D look comes from the order the picture is drawn in.

This document is the picture of the whole: the layers, what each crate decides, and why the parts that are
not plain from the code are built as they are. What a crate holds is written at the head of its
`lib.rs`, and each module says its own at its head; [game/README.md](../game/README.md) has the
commands and the whole list of what the check holds a crate to.

## Directory layout

```
game/                     the game: a Cargo workspace
  crates/                 one folder for each contract and each part (see "The crates")
  fonts/                  the font the sheet of letters is drawn from
  recordings/             walks and answers that tests are held to
  rust-toolchain.sha256   the one Rust, each of its archives with its checksum
  page-tools.sha256       the tool that turns the compiler's output into the page, the same way
art/                      every picture as drawn or rendered; the bake packs them into sheets
assets/                   what the bake and the page read beside the art: the list of which picture is on which
                          sheet (atlases/membership.json) and a few tables
scene-recipes/            staged scenes, a file each
tools/                    every script: game.sh (check, test, build the page), the bake, the lints, the release
docs/                     design documentation (this folder)
.claude/                  the skills and hooks a session works under
```

## Which commit holds which game

The game was first made with Godot, in the folders src, tests and scenes, and then written again in Rust, in `game/`. None of
the three folders is on `main`; the game made with Godot is kept in git:

| What | Where |
|---|---|
| The release the site's address plays while `tools/root-release.txt` names it, made with Godot | tag `v0.29.2`, commit [094536ab0](https://github.com/JosuaKrause/nappy/commit/094536ab0a34842aa4dfd523dde2191d8c6814e5) |
| The game made with Godot, last and whole: what [/old/](https://nappy.josuakrause.com/old/) is built from (`tools/old-game.txt`) | tag `last-godot`, commit [73e2808cf](https://github.com/JosuaKrause/nappy/commit/73e2808cf3c5a07ee1fe5943aafe2aa19c5fe581) |
| Its code as changed on `main` after that tag, in two commits, neither of which changes how it plays | [1122e0cd8](https://github.com/JosuaKrause/nappy/commit/1122e0cd8598c9fd3328eb87d0e61ecb7b19acdf): the words of a comment in the event catalogue and in two test files. [772d6e730](https://github.com/JosuaKrause/nappy/commit/772d6e730147a045fe6ce07567c031b9c889be1d): two tests, which leave out the pictures of the street signs that are the game in Rust's alone |
| The game in Rust as what [/rc/](https://nappy.josuakrause.com/rc/) plays | from [d1f4ec2f1](https://github.com/JosuaKrause/nappy/commit/d1f4ec2f1d6bcc46bddf44bf3cb029ffbb1e54a8) on: `main` is the game in Rust since then |
| The last commit of `main` that holds both games | [bb9a3a63f](https://github.com/JosuaKrause/nappy/commit/bb9a3a63fbf5c7ddcbbbd951c51aebc79936fe4c); the old game's code went with the next, [e5b131efc](https://github.com/JosuaKrause/nappy/commit/e5b131efcfb6983e732fa56cfa2f42e289526506) |

## Layers

A crate reaches only what its `Cargo.toml` lists, so which way a dependency may point is held by the
compiler and by `tools/lib_game_crates.py`, which `tools/game.sh check` runs. Lowest first:

1. **`base`**: places, shapes, the street lattice, random draws, sort, hash, the float and angle functions, and
   the game's numbers (`base::tuning`).
2. **`rows`**: what the game is made of as data: the event catalogue, the day's spec, the texts, the run's
   configuration, the city's kinds and sizes. Nothing in it moves or is drawn.
3. **`facts`**: finished results, such as the map, a day's routes, an event's plan and the run's state.
4. **`ports`** and **`paint`**, neither naming the other: `ports` is what is asked while the game runs, each
   question a trait with a fake, and what is told; `paint` is the list of what is drawn.
5. **The parts**, every other crate. A part names these five contracts and no other part, in its code and in
   its tests, so that it is written and tested while every other part is empty.
6. **`the-game`**, the root, which puts the parts together and owns the order of a step.

Three more crates may name parts, since each needs more than one: `rigs`, `scene-recipes` and
`runner-and-comparer`. `tools/lib_game_crates.py` also holds each crate from outside to the one crate that may
name it (`libm` and `indexmap` to `base`, the browser's to `shell`), and keeps a few things to a few files:
shutting a street, making the run's lattice or sizes, reckoning a tile by its size, keeping state in a `static`.
No `pub` item is named by tests alone but those `tools/game_test_only_members.txt` lists
(`tools/lib_game_members.py`).

### How the parts reach each other

A part that needs something of another asks a contract for it, in one of four forms:

- **a finished value** in `facts`, made by one part and read by others (the day's routes, the walls and doors);
- **a trait** in `ports`, implemented by the part that knows and handed to the one that asks, with a fake beside it
  for the asker's tests (what is in view, the way-finder, the live events);
- **a function or a number** in `base`;
- **a list of what happened or what is ordered**, filled in one call and read later (`ports::Told`, `HerOrder`,
  `FrontOrder`). A part tells what is above it that way and never calls it.

**Nothing that is kept between steps holds a reference.** A number stands for the thing (`facts::EventId`), and
what a part asks about the others is lent to it for one call, a struct made only of borrows (`ports::AroundHer`,
`AroundAnEvent`, `Streets`). The root makes each part once, keeps them in separate fields, and in each call hands
one `&mut` itself and `&` what it reads, which is what lets the compiler accept a game in which everybody reads
everybody. What a part needs several of, or anew for a day, it asks a maker for that the root hands in
(`MakesEvents`, `MakesBodies`, `MakesTheRules`, `MakesTheDraw`, `MakesBags`). `the-callers` is no part: in its
tests stand calls against `ports` and `paint` together, so that a question with no head does not compile.

**A mode is a configuration of the shared code, never a copy of it.** The escape at the run's end is a day with a
spec of its own, and its building is one more world behind the same traits.

## The crates

The contracts are above. Each part is handed what it works on and fetches nothing. `the-game` makes and asks the
parts; who else asks one, through a contract, is named with it.

### The city

- **`city-making`** makes the city of a seed: streets, blocks and what each becomes, parks, the home and what
  stands in the streets for good. It is handed the seed, the run's street lattice and `ports::CityChecks`, the
  three questions only other parts can answer (the run's routes, a lesson's route, the regions).
- **`city-dressing`** lays what is on a made city: fixtures and street trees once, then sacks, litter, graffiti and
  the rooms behind the windows. It is handed the map and, each day, the day's ground; the heaps it lays stop her.
- **`routes`** finds the day's ways from her door to the calm areas, the ground round them and the lesson walks,
  from the finished city and the day. `city-making` asks for the run's reference tree through the root.
- **`closures-and-regions`** divides the city into regions once, and at each dawn plans the walls and doors, the
  streets kept open for a fire engine and the closed streets, from the day's ground and routes.
- **`seals`** shuts, at each dawn, what lies off the day's routes, and lets house fronts fall into some of it.

### The day's plan and what happens in it

- **`street-judge`** says whether an event may stand at a place: each rule of the street a value of its own, asked
  in one order. It is handed the day's ground and plans; dawn and whoever places something later ask it.
- **`dawn-draws`** keeps the day's places and the units they are drawn in, draws each unit from its bag and says
  what can be walked to. `dawn-phases` and the live events ask it, each through `ports`.
- **`dawn-phases`** plans what stands in the city as she steps out, in phases that run one after another, from the
  day's spec and streets, the run and the judge and draw handed to it.
- **`the-event-manager`** holds the live events, steps their parts in one order (`ports::EVENTS_STEP`), brings
  plans into the world as she comes near and sends what comes to her while she walks. The poster walls and the
  last night's blackout are its too.
- **`an-event`** is one live event: its core and, beside it, its abilities (pursuit, grab, flock, a vehicle that
  drives or parks). The manager makes and steps them through `ports::LiveEvent`.
- **`resistance`** holds the day's one task and what the story puts in the street beside it. It is lent the city,
  the live events and her, and steps the cordon.
- **`the-cordon`** is day 12's park closed by police. The resistance commands it; the root asks it what is solid
  near her and draws it.
- **`picture-tables`** says which picture an event shows, how large and over which ground, from a row, the map and
  the sheets' sizes. The judge and the looks ask it.
- **`event-looks`** draws an event from the value the event made of itself. The root makes the looks at each dawn.

### Her, the baby and who else is about

- **`her`** is her step, the baby's meter and the camera. It is handed her keys, the world she walks, what is solid
  near her and the excitement sources.
- **`slide`** moves her circle and the stroller's along solids; `her` asks it through `ports::Slide`.
- **`crowd`** is every walker and car: the keeper that holds them and each body's own step. It is handed the streets,
  the lights and what is in view.
- **`finding-the-way`** answers where a body may go on a map: ways, where a thing may start, how a chaser follows
  her, and whether a vehicle may drive past her. The crowd and the events ask it through `ports`.
- **`park-people`** puts the people of the parks there by day and clock. They have no body and no noise, which is
  what keeps a park quiet.

### Drawing

- **`atlas-and-ground`** turns the city and the day's ground into the pieces of the ground, in order.
- **`houses`** says which piece of a house stands where, which wall can fall, her front door and which rooms run.
- **`shadows`** works out the dark that houses and roofs throw, from the lots and what stands on the roofs.
- **`street-things`** draws what stands on a street and in a park: props, lamps, lights, closure markers, trees.
- **`water-and-edge`** draws the sea wall, the ways out of the city, what hangs over the street and a fountain's water.
- **`figures`** picks which picture a figure shows at which stride: her, a walker, a car, the thought over her.
- **`painter`** turns the sorted list into few calls to WebGL 2, and holds the shaders.

### The run, the screens and the page

- **`day-flow`** begins and ends a day: its moment, clock and how it is lost or won, the scenes at its two ends,
  and `RunFlow`, which screen stands in front of the walk and where its continue leads.
- **`screens`** draws the HUD, title, pause and summary, the badges at the edge and who gets a rim, from values
  handed in, and answers a press as a value. No screen asks the game anything.
- **`text-and-menus`** holds the baked sheet of letters: which are on it, how wide, and where.
- **`controls`** makes keys, fingers and the mouse into the way she walks, draws the buttons and says how the screen
  is turned.
- **`hints`** picks which thought helps her now, from what is live, and keeps the bubble over her.
- **`saves-and-counts`** holds the save and the names sent to the page counter.
- **`the-run-log`** writes the run log line by line from shared borrows; it sets and orders nothing.
- **`frame-figures`** keeps what a picture cost, split by system, and the developer's debug view.
- **`shell`** is the page: loading, keys and touches, the store, sheets on demand, the fault page. **It is the only
  crate that knows the browser.** The root hands it a `shell::Game`, and it calls that once a picture.

### The escape

- **`escape-building`** is the building she leaves by on the last night (floor plan, doors, flashes, light and
  what is drawn) and the two ways from it to the city's exits. Its building answers the same traits as the city.

### The root and what plays the whole game

- **`the-game`** holds everything that changes: `Made` (what is there once for the page: the pictures' table and
  every look), `City` (one city with all that stands in it), `People` (the crowd), `Day` (a day with her in it),
  `Events`, and `Play`, which alone says who steps and who draws before whom. `Page` hands it to the shell.
- **`runner-and-comparer`** plays the root with no screen, reads a recorded walk and names the first step and
  thing that differ.
- **`rigs`** walks the game by a script or to named places, and prices each row of the events for `docs/COSTS.md`.
- **`scene-recipes`** reads a staged scene's file, refuses what is wrong in it before anything is built, and
  stands its city and what is in it by the rules of the parts that stand the same on a played day, and plays it to
  its end with no screen (`tools/game.sh scenes`).

## The order of a step

The world moves in steps of one length, thirty a second (`shell::STEPS_A_SECOND`), and pictures are drawn as
often as the browser asks for them. **Who steps before whom is one list**, `ports::CITY_STEP`, which
`Play` walks; nothing else decides it, and `ports/src/order.rs` says at each entry what that part may
read. It matters because a part reads what those before it wrote in this step and what those after it wrote
in the last one.

In outline, a step of a day is: the run's header; the resistance; the day's clock and the scenes that lead
her; her step, the baby and the camera's place; the touch of a task's place and what it does; the posters; the
live events, in an order of their own (`ports::EVENTS_STEP`); the crowd; the second ease of the camera; the
blackout, the thoughts, the scenes over the world and the run log's look. Between them stand the places where
what one part ordered is carried out: cars are taken off ground a body was laid on, the house fronts do what
they were told, and the orders to her are carried out before the crowd reads where she is. The escape's
building has a shorter list, `ports::BUILDING_STEP`.

**A stopped game still steps a little, and which parts is one value**, `ports::Pause`: nothing but the scenes
under a pause or a brief; the city alone behind the title; she and the city while she steps out of her door;
she alone while she is led out of the city. **A step in which the day ends is cut short**: the part it ends in
runs to its own end, and of those behind it only what the end leaves going and what carries out orders
already given (`StepPart::still_runs_once_the_day_is_over()`).

**A next day is dawned in pieces**, one a picture, behind the evening's screen once that has been seen, so that
no picture waits for the whole of it: the ground is painted, then the routes, the closures and the seals are
laid, the day's events are planned a phase at a time, the live events begin and draw what stands round her, and
last come the heaps, the parks' people, the resistance, what she walks into first and the crowd. A press that
comes before it is done finishes it at once, and the first day in a new city is dawned in one go.

## The world's map

**Whoever asks about the ground is handed a `&dyn facts::WorldMap`** and never reaches for one: which tile a
place is on, whether a mover may stand there (`passable()`, asked with a `Mover` that names what stops it),
whether a line is clear (`clear_line()`), whether a wall keeps a source's noise from her (`wall_between()`), and
the street questions, which a map with no streets answers "none". The line walk, the wall's depth and the tile
conversions are written once in the trait, over each map's own answer about its ground. Three maps matter:

- **the city of a day**, `facts::CityNow`: `CityMap`, everything laid once from the seed and then only read
  (a city that is still being made is a `CityDraft`, and a finished one cannot be written to), with `Today`,
  what the day paints, shuts and stands on it;
- **the escape's building**, `escape_building::Building`, so that she, the camera and the events ask one
  contract whether she is inside or out;
- **open ground**, `facts::OpenGround`, where nothing is walled and every way is straight.

**`Today` is one value for as long as its city**, dawned again each day and never made anew: a new one would
count its version from 0 again, so that a reader comparing versions might keep an old answer. A dawn writes it
in one order, which its doc comment holds. Who stands a body on the ground is handed `ports::HoldsGround`, the
map plus the writers that shut and release its tiles; the root implements it over the fields it keeps apart.
Who means to step where is not the map's: `facts::Moves` is the one list the crowd and the driving events meet
in, each step proposed, checked by its mover and then committed. The way round is not the map's either; that
is `finding-the-way`'s.

**How the streets are laid out is one object's, `base::StreetLattice`**, built from the run's `CitySizes`: a
block's size, a tile's size inside it, the sidewalk's and road's width of each direction, so the streets up the
screen and those across it may differ in width. The root makes the run's lattice once, and no size the city is
laid out by can be read outside `base`; ask `lattice.sizes()`. **Where every tile lies in px is one object's,
`base::TileGrid`**, which the map hands out as `grid()`: a street's tile need not be 32 px, so no part divides a
place by a tile's size. **How a length up the screen counts beside one across it is one object's,
`base::GroundRule`**: a reader says what its length is of, `travel()` for what a mover covers, `reach()` for how
far a reach goes, `drawn()` for a shape that matches a picture.

**The city's fixtures** (street trees, the crossings' lamps, the main road's lights, a precinct's posts) are
`facts::CityFixtures`, laid once by `city-dressing` when the city is finished and asked through the map.
Whether a standing body reaches over a lamp's foot is asked of them in px (`has_a_foot_under()`).

## Excitement aggregation

**The baby does not know what an event or a tile is.** At each step it is handed the world, what the ground
under her does to it (`ports::GroundForTheBaby`: how fast excitement goes out, how fast it gets sleepy, whether
it is an alley) and the owners of what excites it, each a `ports::ExcitementSources`: the live events and the
crowd. It asks each owner what every source gives where she is (`sources_at()`), adds them, and tells the owner
its source's exact share of what landed (`take_what_landed()`). Of several barriers that count as one the
strongest alone gives anything, and while a hut is looking her over nothing outside its owner's list reaches
her. Adding an event never touches the meter's code, and the meter's tests hand it a fake owner.

**The sums stand once.** An event's core and a body of the crowd each implement `ports::Gives` (what it gives
at a place now and some seconds on, how it moves, whether its own way strikes her), and `ports` works from that:
`expected_impact()`, the number every caret shows, and `all_that_lands()`, all that will land on her in the next
seconds, from which each source is given its share of what walking takes back. Each source keeps what it has put on the
meter lately, which colors its rim, so a rim says what a source cost and never how far it reaches. No second
table of costs stands anywhere. A wall between gives nothing, unless the row says its noise passes walls.

**The scan is linear, with no spatial hash**: a day's live events never grow past a few dozen, so a hash would
be more code and more ways to be wrong for nothing measurable. A far source is cheap without one. An event
farther from her than `EventDef::silent_beyond()` answers zero before its field is worked out, a flock apart,
whose birds stand away from its middle; a body of the crowd does the same, and the sums ahead leave one out
altogether where it and she cannot come within reach of each other in the seconds looked ahead. Each is a
distance no field reaches past, so the sums are the same to the last bit.

## Determinism

**A day is a function of the run's seed and of what she does.** The same seed and day give the same city and the
same plan, which is what "learn the run" needs. It rests on five things.

**There is one kind of generator, `base::Random`, and no global one.** Whoever draws is handed one or makes it
from a seed. The city is drawn from one stream begun by the seed, but for what has a stream of its own so that
it moves nothing else (the main road and the precincts, a square's monument, the regions, the park with the
swing). Each day draws from streams named for what draws them (`day_rng(day, stream)`, a hash of the seed, the
day and the name), so two consumers never start from the same state, and what lasts the whole run draws from
`run_rng(stream)`.

**Order is behavior.** The order of the draws is the city, of the parts of a step is the walk, and of a
dawn's planners is the day, since each reads what those before it wrote on the ground. Sets and maps keep the
order their keys came in (`base::OrderedMap`); `HashMap` and `HashSet` fail the lint; ties in a sort fall one
way (`base`'s sort).

**Her path moves nothing but what waits for her.** The day's units are drawn as she comes near, each after
every touching unit of lower rank, so a unit's draw is the same whatever order they are asked for in. A draw may
be worked out ahead under a time budget and kept; the machine's clock decides only whether it was ready, never
what it is.

**No part reads the machine's clock or its math library.** Time is handed in, and the lint forbids a clock
outside `shell`. Sine, cosine, `exp` and `pow` come from `base`'s module of angles, which gives the same bits on
every device (`libm`), so a seed gives the same day on every phone; a float function whose last digit a machine
decides fails the lint outside `base`.

**What a decision asks about the screen is the place the camera noted on the step, never the drawn picture.**
The fire counted as seen, a charger's warning, a pursuer setting off, the director sending or holding, where a
thing is placed out of sight: all are asked of `ports::InView`, which `her` answers from the place her camera
noted right after it followed her in the step. The picture is drawn between the last two steps' places, so the
drawn view can stand a little off the noted one, and what places a thing out of sight asks of a picture grown
by a margin that follows how far the camera went in the last step (`Camera::margin()`,
`InView::to_place_out_of()`). The root's `the_same_day_twice` tests walk a day twice with different numbers of
pictures between the steps and ask that she, every event and the crowd stand in the same places.

## The run's state

`facts::RunState` is what is kept from one day to the next, in parts: `RunHeader` (the seed, the day, the
nerves, how it ended), `ResistanceRunState`, `AttemptSpendState` (the once-only events spent, the scars, the
blocks' arcs), `SettledState` (the calm block she settled in each day), `RunFacts`, `PosterState`,
`PelicanState`, `HintLedger` and `RunCalendar` (the day and act, the day's random streams, the mode and the
checkpoint of days 4, 8 and 12). **Each field is declared once, in the part that owns it, and every walk over
the parts** (a new run, the photograph at dawn, what a lost day gives back, the save) **takes the struct apart
by name with no `..`**, so a part that is added does not compile until each walk has said what it does with it.
The root owns the run and lends it, or the one part or value of it that is asked for, to one call at a time.

A normal run's last nerve carries it back to the checkpoint in a city made anew, so that nothing that happened
to the city after it stands there; a run thrown away and the hand-over to the escape make a new city too. What
outlives a city is `Page`'s: the pictures and looks (`Made`), the configuration, the controls with the title's
answer, the painter, the run log and the save.

**Which screen stands in front of the walk, and what its continue leads to, is `day_flow::RunFlow`'s**: `mode()`
is the screen, `continued()` answers a press with the step it leads to, and a press from a screen the run has
already left leads nowhere. A lost day, the escape's sections and an authored scene are its settings. The screens
themselves are handed what to say and answer with a value (`screens::Pressed`); `Page` carries it out.
`saves-and-counts` holds the save, the run as JSON part by part, whether this run has one at all and the order it is
written in. The play says what is owed and when, since it alone sees the step a day begins or ends in, and a
save counts as kept only when the browser's store says so.

## A device that falls behind

**A picture runs two steps at most** (`shell::Pace`), so real time is held down to fifteen pictures a second and
below that the world goes slower. Without the bound a step that costs more than its thirtieth of a second makes
every picture owe more steps than the last, and she is seen to jump by all of them (inbox #2808).

**Every second promised to her is counted on the world's time**: a step's length, or a picture's seconds less
what was left out (`Turn::seconds`). So a badge's warning, a line on the HUD, a fade, the opening shot and the
day's clock slow down together. What reads the device's clock belongs to the person or the device and not to
the world: the timing of a double press, the title's restart guard, how long a returned page hears nothing,
how long an unused sheet is held, the time budgets of work done ahead, the frame record and the debug view's
frame graph. A page that is not seen rests, and the time until its next picture does not count.

## Rendering / 2.5D

**No thing draws itself.** Whoever owns a thing makes a value of what is to be seen of it (`EventSeen`,
`CrowdSeen` and their like), a `paint::Look` draws from that value alone, between the last two steps, by writing
on one `paint::DrawList`, the root sorts the list, and `painter` turns it into few calls to WebGL 2 that `shell`
carries out. So no part names the painter, a test reads the list, and what all looks of one picture share (the
ground in view, the light, the lamps, the scenery's clock) is on the list too (`paint::PictureNow`).

- **One list of layers for the city and the building**, `paint::Layer`, from the ground up: what lies flat, the
  building's walls and doors, the lamps' light on the ground, the chalk, the halo, the shadows, the entities,
  what hangs over the street, the marks that warn, what lies over all of the world, the developer's lines and the
  screen's furniture. It is the only place that says what is drawn over what.
- **A thing stands on its feet.** Its place is where its feet are, and `Drawn::standing()` draws up from there.
  Among the entities (and among the warnings) the feet are the depth. A house is an entity like any other, walls
  and roof in one, its feet the south edge of its lot; only its yard lies flat.
- **A footprint longer than a tile is drawn as slices**, each at its own feet (`paint::slice_feet()`), so that a
  run going away from the camera sorts slice by slice against her.
- **What hangs over the street says so** (`paint::Overhangs`), and a mark under it is drawn on the warning layer.
- **The ground** is `atlas-and-ground`'s: each tile's picture drawn into the rectangle the map's grid gives the
  tile, a floor repeating by its place in the city, an edge lying flush on its side, a mark unscaled in the
  middle, so nothing is stretched. Curbs, lines, crossings, covers and cracks are worked out for a whole
  junction, street, park or alley from the px the street has, and each tile draws the part over it. A square of
  tiles is laid the first time the view reaches it and kept; a new day's `Ground` is made anew.
- **A house is put up once** (`houses`), with all that is rolled for it, and what it has on the list is kept until
  something of it changes. Its front wall and roof fit its lot, and its height is whole tiles, since a tiled front
  cannot take a fraction without stretching a tile.
- **Shadows** of houses and roofs are cut once for a city, each when first asked for and ahead of the view a few
  at a time (`shadows`); a thing's own shadow is an oval or a rendered picture on the shadow layer.
- **A halo, a coat, added light and a glass that shines** are a number on each quad (`paint::Shine`), so they end
  no call; a call ends where a seventeenth picture would have to be read, or where a lost day drains the colors
  under it.
- **The camera** is `her`'s: ahead of her the way she faces, farther up the screen than down it, since what comes
  down the screen is seen whole that much later, and farther the longer she keeps going one way. It shakes by a
  blast and eases, its rates worked from her walking pace so that she stands at the same place on the screen
  whatever her pace. How far off a thing is that nobody can see (`tuning::OUT_OF_SIGHT`) is worked from the view's
  size, the leads and the shake, and a test holds it to them.
- **The screen is laid out in a box of 1280 by 720.** A phone held upright turns the whole layer when it is
  painted, so a screen only turns back the places it is given.

**The pictures are baked before the page is built.** `tools/bake-atlases.sh`, which
`tools/game.sh page` runs, draws `art/` into sheets, by the one list of what is on which
(`assets/atlases/membership.json`), one too heavy to be waited for alone on several (docs/VISUALS.md, "Baked
atlases"), with a table of where each picture lies. **A day's pictures are there before
they are seen**: all that can show up on the day is asked for as it is made (`the-game/src/play/days_sheets.rs`)
and held until another day says otherwise (`shell::DaySheets`), and a press into the day waits for them, going on
without them only where nothing has arrived for 20 s (`the-game/src/page/wait.rs`). The sheets of every
title's street are asked for before there is a city. A sheet no day needs and nobody draws from is let go after half a
minute, and a thing whose sheet is still to come is not drawn yet.

## The escape's building

The last night's building is `escape-building`'s: a floor plan that is the same every time, six parts far apart
on one grid and joined by doors, which answers as a `facts::WorldMap`, a `ports::HoldsGround` and
`ports::SolidThings` like the city. Beside the plan stand the flights of stairs, the ways through it, who and
what is in it, the doors with the black between two parts, the night's flashes, the light over each part and what
is drawn, each a module of its own. Little is kept between steps and none of it is saved, so a load begins the
building again from her own door. `the-game` holds it while she is in it and makes it new each time she goes in.

## The page: touch, controls, flags and the debug view

### Playing on a touch device

**Whether there is a touchscreen is the browser's answer, not the kind of device** (`navigator.maxTouchPoints`,
forced on by `?touch`): one page runs on a phone and on a desktop computer. It is a hardware fact only. It says
that fingers steer and that the mouse is not heard, since a browser makes a click of every tap as well, which
would double each press into its own double tap, and that an upright window is turned. It says nothing about
where a heading is measured from. The browser page cannot close itself, so the title and the pause offer no quit.

### Choosing the controls

**Where a heading is measured from is the player's own choice**, `rows::controls_mode::Mode`, apart from the
hardware: a mouse can have the joystick and a phone the tap. The title's three buttons choose it (a joystick on
either side, the tap between them), a walking key, `space` or `enter` begins in tap, since a key has told the screen
nothing about a thumb, and `?controls=` names the one a page starts with. The choice is kept for as long as the
page is open and is not saved.

`controls::Controls` is the whole of the pointer scheme. With the tap the way is measured from herself, and a press
on her stops her. With the joystick it is measured from the steering half's focus: a dead zone round it
(not drawn, and no button) and a band at the edge of that half stop her, a press past the edge holds the run and
never steers, and a finger keeps the part its press gave it wherever it wanders. A press or a drag makes a heading
of length 1, held with nothing pressed down until the next one, and pressed as the four directions she has to hold
to walk that way on the screen (`GroundRule::travel()`). A second press soon after the first and near it runs.
The finger is turned into a place on the ground through the camera (`controls::Glass`), so zoom, lead and a turned
screen come for free, while whether it lies in the dead zone or on the run's side is asked in the screen's layout,
where "two thirds of the way to the run button" means what it says. A button catches a little more than is
painted, for a thumb, and the pause button acts when it is let go, so a thumb can slide off. A stop of the game
lets go of all that is held, and a press on a stopped game steers nothing, but for a finger that goes down while
her door holds a day's start and is still down when she may walk.

### Dev flags and release builds

**The run's configuration is resolved once, at the page's start, and never changed.** `rows::RunConfig` is built
from the words behind `?` in the address, read as flags (`?daylight=0.1` is `--daylight 0.1`): its fields are
private and only `parse()` writes them. The root hands it on whole to the few parts that read many of its answers
(`controls`, `frame-figures`, `saves-and-counts`, `the-run-log`) and plain values to the rest, so no part reads the
address and none asks for a flag every step. A test builds the run it wants with `RunConfig::parse()`.
`rows::DevFlags` is the parser and the manifest of every flag there is.

**A flag answers only on a debug build.** A published page, whose channel is `release` or `rc`, is a release build
and a page tried out is a debug one (`the-game/src/words.rs`). A release page takes a smaller set behind
`?debug=1`, so that the published page itself can be debugged (M193, the live page's ?debug=1 reaches the debug
flags): where a run starts and how it is drawn (such as the day, invincibility, the debug view's layers, the
controls, the escape, the meters, the day's length, the settings below and `?dpr=`), never one that drives input
or takes a picture. `?starttimes=1` answers on any build, since it only shows how long the page's start took,
and `?no-telemetry` is a player's opt-out, not developer furniture. **A release page whose address actually used
one of the debug words keeps no save**, as a debug build with any flag keeps none.

**A setting a run is started on is read, refused, shown and kept from the save in one way, whatever it sets.** The
object it belongs to names it (`base::city_sizes::SETTINGS`, `base::ground_rule::SETTINGS`), `DevFlags` reads both
lists, and `RunConfig` hands out what was made of them. One that is refused leaves every one of them the game's own
(`settings_refusal()`), which the developer's readout says; a scene recipe takes the game's own alone. The readout
and the run log name the ones that are not the game's (`settings_in_words()`).

### The debug view

`frame-figures` holds it: the layers of the number keys (a field's falloff, the shadows' ground, every body's
outline, the readout, the day's routes, the frame graph and each live event's way) and the day's map on `M`, drawn
on their own layer from what the parts answer at that moment. It only reads, so a day is the same with everything
on and without, and off it costs nothing. A build that is no debug one and was asked for no readout has no layer
at all, and a key is answered by a debug build, and by the page at `/rc/` asked with `?debug=1`, alone. `?layers=` says which start on. What a picture cost is kept the same
way, by a ledger that is charged around each part's call. See docs/TELEMETRY.md, "The debug view".

## Testing

```sh
tools/game.sh check          # format, what each crate may name and use, clippy, all tests
tools/game.sh check crowd    # the same for one crate
tools/game.sh test crowd     # its tests alone
```

**A part is tested with every other part empty.** A module's tests stand in a file of their own beside it
(`foo/tests.rs` for `foo.rs`), reach its private functions there, and use the fakes of `ports` and `paint`,
plain values and a hand-drawn map; `base`'s test lattices give streets whose two directions differ, since an
answer taken from the wrong direction is right where they are alike. A rule that takes two parts is tested in the
root, `the-game`, which plays the whole game as the page does: her days, real days of a real city, the curbs
where no car may strike her, the walk through the escape's building and every text laid on its screen. **A part's
own tests cannot see the order between parts**, so only the root's can. Some tests are held to recorded walks and
answers (`game/recordings/`), compared by named quantities and to the bit, which `runner-and-comparer` can play
again step by step. How a test is written is the **writing-tests** skill's.

**A test reads the draw list and no picture**, so a passing check says nothing about whether the game looks right.
The page is built with `tools/game.sh page` and opened in a browser; `game/crates/the-game/page/look.mjs` walks it
by keys and takes stills, and CI's `page` job builds it, plays it in a headless Chrome, closes it and opens it
again. `tools/game.sh serve` plays it, `shot` takes a still and `burst` a row of pictures at exact steps.
