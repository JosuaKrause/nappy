# Nappy — Architecture

Rust, built to WebAssembly and drawn with WebGL 2 in a browser; there is no engine under it. The game is one
Cargo workspace in `game/`, and a 2.5D look comes from the order the picture is drawn in.

This document is the picture of the whole: the layers, what each crate decides, and why the parts that are
not plain from the code are built as they are. What a crate holds is written at the head of its
`src/lib.rs`, and each module says its own at its head; [game/README.md](../game/README.md) has the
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
No `pub` item is named by tests alone (`tools/lib_game_members.py`).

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

The contracts are above. Each part is handed what it works on and fetches nothing, and `the-game` asks every one
of them unless another is named here.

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
- **`rigs`** walks the game by a script or to named places.
- **`scene-recipes`** reads a staged scene's file, refuses what is wrong in it before anything is built, and
  stands its city and what is in it by the rules of the parts that stand the same on a played day.

### Dev flags and release builds

**The run's configuration is resolved at each boot, and handed out from `main`.**
`RunConfig.at_boot()` (`src/run_config.gd`) reads the command line and, on the web, the page's
query (`window.location.search`, the one read of the address bar the game makes) and keeps every
answer in an immutable `RunConfig`: its fields are private, written by `parse()` alone and read
through one method each, and the arrays it hands out are read-only. `main` is the one place it is read, at each boot (no static holds it; a scene reload parses the same
words again, and an immutable config makes that the same configuration; a malformed flag's warning prints again at each boot). It hands the config itself to the
observers — `Telemetry.configure()`, `GameSave.configure()`, `VisitCounter.configure()` — and to
the dev rigs (`AutoScreenshot.from_config()`, the scene-recipe runtime), and hands the world, the
day and the baby the plain values they need out of it: a day's length
(`RunConfig.day_length_for()`, the one place it is decided) to `DayController.start()`, the
resistance and the run log, and an escape section's length (`RunConfig.escape_section_length()`)
to its `DaySpec`; `DayController.set_invincible()` and the baby's frozen meter
(`Baby.freeze_excitement()`); on `City` before `build()`, the ground mode, the frame lock and
`--skip shadows`, which are the city's own drawing; and to the simulation's builder
(`SimulationBuilder`), the other three `--skip` words, the forced blackout, `--pelican` and
`--force`, which it hands the part each belongs to as it stands it. Nothing in the simulation reads a flag, the command line
or the address bar, and nothing asks for them every frame. A test builds the run it wants with
`RunConfig.parse(words, query, debug_build)` and hands it in (`main.configure()`), or hands a
component its plain value directly.

`DevFlags` (`src/dev/dev_flags.gd`) is the parser behind it, over a command line and a query it is
handed, and the manifest of every flag the shell tools validate against. Its command-line half —
`--seed`, `--day`, `--spawn`, `--follow`, `--meters`, `--overview`, `--day-length`, `--ending`,
`--controls`, `--layers`, `--blackout`, `--start-escape` and the rest — answers only on a debug
build: `OS.is_debug_build()` is `false` for an exported release template, so none of this
furniture, nor the snapshot key `DebugReadout` reads directly, is reachable from a public build's
command line, which a visitor has no way to set regardless. `--start-escape` takes an optional value — `stairwell:left`,
`stairwell:right`, `lobby`, `basement` or `floor:1` — that teleports straight to that
part of the escape scene's one building-wide map instead of starting at her own door on the top
floor, or `city`, which is the one value that is not a part of the building: it boots the escape's
second section on its own, with no building built at all. `main._escape_part_for()` maps the word
onto a building part's name, with the command line taken out of it; the real `main` booted on each word is what shows she lands on ground she can stand on.

**A named subset of that same list also answers a release page's own query string, behind
`?debug=1`.** *(2026-09-25, docs/DECISIONS.md, M193, "the live page's ?debug=1 reaches the debug
flags": "on the published site behind debug=1 we'd want some of the debug flags (like day,
invincible, etc.) so debugging the live build is easier".)* `RunConfig.is_live_debug()` — a debug
build, or `?debug=1` (`RunConfig.asks_for_the_readout()`) — is the gate: `?day=`,
`?invincible=1`, `?layers=`, `?controls=`, `?escape=1`, `?meters=`, `?chargers=`, `?steprate=`, `?daylength=`,
`?ending=`/`?blackout=1`, `?escapebag=`, `?buildingflashgap=`, `?groundmode=`, `?framerecord=1`, `?polygonshadows=1`, `?trial=walking` (the page's alone), the settings a run is
started on (the city's sizes, `?block=`, `?tile=`, `?streets-up=`, `?streets-across=`, `?house-rows=`, `?archways=` and `?roof-reach=`, and
`?up-the-screen=`) and `?dpr=<x>` each read it; the frame record is the one of them that hands
over a file, through the browser's download when its page button is tapped.

**A setting a run is started on is read, refused, shown and kept from the save in one way, whatever it sets.** The object it
belongs to names it (`CitySizes.SETTINGS`, `GroundRule.SETTINGS`), `DevFlags._settings()` is the one list of them, which the
command line and the page are read by and the save is kept from alike, and `RunConfig` hands out what was made of
them: one that is refused, or any but the game's own under a scene recipe, leaves every one of them the game's
(`settings_refusal()`), and `main` ends the game on it before anything is built. The readout and the run log name the ones
that are not the game's (`settings_in_words()`). `DevFlags`' `DEV_FLAG_VALUES` has a line for each, which
the shell tools refuse a value by and print in `--help`.
`--seed` past a positive integer, `--spawn`, `--follow`, `--overview`, `--zoom` and anything that
drives input, takes a picture or writes a file — the frame record's download aside — stay behind
the debug build alone, with no release-page door at all. `GameSave._uses_save()` refuses the
player's own save the moment a release page's query actually used one of the flags above
(`RunConfig.used_a_web_debug_flag()`), the same way it already refuses a debug build's own argv.

`src/dev/auto_screenshot.gd` drives `--screenshot` and the flags nested under it. It takes the
picture's path and `--after`'s wait from the configuration (`RunConfig.screenshot_path()`,
`RunConfig.rig_after()`, worked out once for every rig that reads them) and parses `--walk`,
`--smooth-walk`, `--flee`, `--press` and `--tap` itself, from the gated words the config holds
(`RunConfig.dev_flag_words()`, empty on a release build), so none of it has a release-page door.
One rig list decides what a rig is — `DevFlags`' `RIG_FLAGS`, `--tap` included, plus a movie
recording and a scripted recipe (`RunConfig.runs_as_a_rig()`) — for the window lockdown, the wall-clock
quit and whether the run log is a playtest; `RigLock` (`src/dev/rig_lock.gd`) applies the
lockdown and the quit from inside the game. `--no-telemetry`
is not part of this: it is a documented player-facing opt-out (see docs/TELEMETRY.md), not
developer furniture, and stays live in every build. The right-hand readout (`DebugReadout`,
`src/dev/debug_readout.gd`: seed, frame rate, the meter's incoming/decay/net arithmetic) is gated
on `_debug or _readout_requested` rather than asked of the OS inside `_process()` every frame, so
the string is never assembled unless one of the two holds, rather than merely hidden behind an
invisible label.

### The debug view

`DebugLayers` (`src/dev/debug_layers.gd`) draws three world-space overlays over the live game
state — a field's inner and outer falloff boundary, the ground extent a shadow is drawn over, and
every collision body's own outline — read from `EventInstance`, `CrowdAgent`, `Building`, `Prop`
and `Stroller` rather than drawn by any of them. `RouteLines` (`src/dev/route_lines.gd`), a sibling
node rather than a fourth case on that class, draws a fourth: the day's own `RouteTree` as one
purple polyline per route, and `EventRouteLines`, a third such node, draws every live event's own
route as a hot-pink polyline (layer `7`). Each of those, plus the readout and the frame graph, is a
numbered layer (`1`-`7`, `4` is the readout) `DebugReadout._unhandled_input()` toggles on raw keycodes rather than an input-map
action, so `project.godot` carries no binding a release build could ever reach. `DevFlags.layers_override()`
(`--layers 1,3` or the page's own `?layers=1,3,5`, also open to a release page behind `?debug=1`)
sets which of the non-readout layers start on; the readout defaults on regardless, so an
unflagged debug run looks exactly as it always has.
See docs/TELEMETRY.md, "The debug view", for the key mapping and what each layer draws.

### Quitting on the web

`SceneTree.quit()` does nothing on a Web export — the tab stays open — so `Q` is only offered
where it works. `QuitOption` (`src/ui/quit_option.gd`) answers with `OS.has_feature("web")`, the
platform axis rather than the build one, since a debug Web build has the same dead quit as a
release one — the same axis `Telemetry.begin_run()` already uses to stay silent on the web.
`TitleScreen` and `PauseScreen` each read it once into their own `_can_quit`, so their hint text
and their `Q` handler always agree, and so a test — never itself a web export — can set the member
and drive both platform shapes; `main` hands each screen its answer (`use_platform()`) before it
enters the tree. A debug build can preview the web shape without a real export: `--web`
(`RunConfig.previews_the_web()`, handed in as `QuitOption.available(config)`) forces the answer false, the
same role `TouchInput`'s own `--touch` (`RunConfig.forces_touch()`) plays for its platform fact;
neither class reads the command line.

### Playing on a touch device

`TouchInput` (`src/ui/touch_input.gd`) answers `DisplayServer.is_touchscreen_available()` rather
than `OS.has_feature("mobile")`, because the game ships as one Web export that runs unchanged on a
phone browser and a desktop browser — `has_feature("mobile")` is a tag baked in at export time and
cannot vary with the device that opens the page, while `is_touchscreen_available()` asks the
browser what the visiting device actually has. `TitleScreen`, `PauseScreen`, `DaySummary` and
`TouchControls` each read it once into their own `_touch`, the same shape `_can_quit` uses, so a
test can drive both platform shapes. **This is a hardware fact only.** It decides whether a real
`InputEventScreenTouch` is on offer at all — and so whether a same-instant emulated
`InputEventMouseButton` from that same finger has to be ignored rather than read as a second,
doubling press — and nothing about where a heading is measured from.

### Choosing the controls

`ControlsMode` (`src/ui/controls_mode.gd`) is the player's own choice of aiming origin, independent
of `_touch`: a touchscreen can be set to `TAP` and a mouse can be set to `JOYSTICK`. In `JOYSTICK`
it carries a `ControlsMode.Side` too, the half that steers. `TitleScreen`'s three `ModeButton`s are
the only pointer way into a run — two `Symbol.JOYSTICK` discs centred on `TouchControls.FOCUS_LEFT`
and `FOCUS_RIGHT`, each choosing its own side, and a `Symbol.TAP` disc midway between them; a press
that lands anywhere else on the screen does nothing — and a direction key or `space` begins one in
`Mode.TAP` instead, on the reasoning that a player pressing a key has told the screen nothing about
a thumb. `main._add_touch_controls()` gives `TouchControls` a starting mode and side from
`ControlsMode.from_word()` and `side_from_word()` over `RunConfig.controls_word()` (the command
line's `--controls joystick|joystick-left|joystick-right|tap`, then the page's own `?controls=`,
then `TAP`) before the title screen
exists at all — the answer a rig gets if it skips the title (`--no-title`, a screenshot rig) — and
`main._on_title_start()` overrides both the moment a player actually presses a button. The side is
never saved: it lasts until the title asks again. The day-14 hand-over to the escape and a run
carried on to its checkpoint reload the scene and open no title, so `main._on_title_start()` keeps
the title's answer on the `Sitting` (`keep_controls_word()`, read back by `controls_word()`, in the words `--controls` takes, written by
`ControlsMode.word_for()`), and those boots' `_add_touch_controls()` take it instead of the
configured word. The command-line door stays behind the debug build; the query door behind
`RunConfig.is_live_debug()`, so a release page's own `?debug=1&controls=` reaches it too
(docs/DECISIONS.md, M193, "the live page's ?debug=1 reaches the debug flags").

`TouchControls` (`src/ui/touch_controls.gd`) is the whole of the pointer scheme, and the two modes
disagree about where a heading is measured from. `Mode.TAP` sets a direction toward its own world
position, aimed from wherever she currently stands, and a press within `TAP_STOP_RADIUS` of her stops
her instead. `Mode.JOYSTICK` instead aims from `_steering_focus`, `FOCUS_LEFT` or `FOCUS_RIGHT` as
`set_mode()` was told by the title, and nothing in play changes it — the ring at `RING_RADIUS` has
a knob (the dot) at the currently-held direction, which at rest sits on the focus. The dead zone
(`DEAD_ZONE_RADIUS`, 16 design px) is not drawn and never takes the buttons' 5% catch;
`TAP_STOP_RADIUS` is half of it in world px, the same 16px on screen. It is stopped by a press in that dead zone (`_in_dead_zone()`) or in the stop band at
the steering half's edge (`_is_in_stop_band()`), never by a press near her own position. The edge,
`_boundary_x()`, is `STEERING_REACH` (two thirds) of the way from the steering focus to Run's;
everything beyond it is Run's (`_is_on_run_side()`). Either way the direction locked in is walked
with nothing held down until the next press changes it, and a double press holds `run` until the
next press changes or releases it. `run_button_center()` puts Run's disc on the other focus from
the first frame of play, or returns no disc in `Mode.TAP`. `_on_pointer()` gives Run every press
that begins on Run's side, tracking its owners in `_run_touches` until release wherever they
travel; `_run_held` and the double press's `_run_active` independently hold the same run action.
A steering drag keeps steering from the same focus wherever it travels, and never acquires Run;
its release re-aims at the lift point in `Mode.JOYSTICK`, so a swipe that ends outside the dead
zone walks toward where it ended. `_set_direction()` always normalizes, so every steering path gives
a full-speed heading. Pause, hiding controls, and a change of mode or side release pointer holds. A press on a paused
tree does nothing, so that the press dismissing a screen is no heading; the one exception is a pointer that goes down
while her door holds a day's start (`wait_at_her_door()`) and is still down when control begins, which presses then
(`walk_with_the_held_finger()`, both said by `main`).

`ButtonGeometry` shares the 1.05 visible-radius multiplier, the least a button catches; no catch is
smaller than it was before that multiplier. Run's painted
radius matches the steering ring including its stroke; the texture rectangle compensates for
the SVG's transparent border. Pause uses the same compensation, and its catch is the larger of 1.05 times its radius and
`PAUSE_OLD_CATCH_RADIUS` (46px). `ModeButton.contains_design_point()` tests the 1.05 circle or the
control's rectangle grown by a third of its radius, after undoing the control transform; title,
pause and summary screens use it
for both hover and press after converting presented coordinates to design coordinates.
The joystick dead zone and Run's half do not use this multiplier.
The pause button shows only during a running day. `PauseScreen` and `DaySummary` also handle
background presses (a finger, or a left click on a device with no touch hardware), so a press away from restart continues;
`TitleScreen` requires a press on one of its three mode buttons.

A press or a drag computes a heading — `(target - origin)`, normalised — and presses it through
`set_axis()`, one signed value onto a pair of opposite actions. There is no target and nothing to
arrive at: she walks the heading until the next press or motion event changes it. A double press
needs both a time window (`DOUBLE_TAP_SECONDS`) and a distance window (`DOUBLE_TAP_DISTANCE`) to
read as a modifier on the same direction rather than a new one, and holds `run` until the next
press changes the direction or stops her; a drag that started on a doubled press keeps holding
`run` through every motion event. The screen press itself is mapped to a world position with
`get_viewport().get_canvas_transform().affine_inverse()` — the reverse of what `DangerEdge` and
`HomeArrow` already do forwards every frame — so it tracks the camera, the zoom and the rotated
presentation for free. Whether a press lands in the dead zone, in the stop band or on Run's side is
asked in **design space** instead, through `ScreenOrientation.to_design_space()`, since that is
where "two thirds of the way to Run" means what it says — the steering focus then makes the same
design→presented→world trip a raw touch's own position already takes, in reverse, before it can be
used as the heading's own origin. **The pause button's own corner and Run's side are other places
this remap is needed**: a new press there is subtracted from the aiming surface, against
`PAUSE_CENTRE` while the controls are drawn, or `_is_on_run_side()`. Mouse clicks use the same
path.

A real touch device emulates a mouse click from every tap it makes, so every mouse branch in
`TouchControls`, `TitleScreen`, `PauseScreen` and `DaySummary` is gated on `not TouchInput.available()`
— without that gate a single real tap would fire twice, once through each event, and read as its
own double tap (or a doubled button press). `--tap X Y` (`src/dev/auto_screenshot.gd`) sends one
synthetic touch the same way a finger would, which is what makes the direction it sets
photographable — `tools/shot.sh out.webp 3 --touch --tap 640 420`.

## Autoloads

### `Tuning`
Pure constants + the fairness checks a row's own geometry is held to (`validate_event()`,
`validate_pursuit()`). No state. Everything balance-related lives here so a designer touches one
file. The contracts that are about shared numbers rather than about a row (traffic, the signals, the
return patrols) are `tests/test_tuning_fairness.gd`'s checks, so an unfair number fails the suite.

### `EventBus`
Global signal hub. Decouples systems that should not know about each other. The observers and the
view listen on the autoload. The baby is handed it rather than fetching it (`Baby.use_bus()`, which
`main._make_player()` calls), and a baby handed none tells nobody. Every emitter in the world and
the simulation is handed its bus the same way: the events through `EventManager.use_bus()` and the
one `EventReports` (`event_reports.gd`) their parts share, the resistance through
`ResistanceDirector.use_bus()`, which hands it on to its happenings and their park cordon, and the
crowd, the poster walls and the blackout through `SimulationBuilder.use_bus()`. Every
signal is declared in `src/autoload/event_bus.gd`, grouped by what it reports — meters, day/run
state, events, bodies, resistance, the escape, presentation — read it directly for the current
list and each signal's payload type; `event_telegraphed` and `event_activated` are deliberately
untyped, since this autoload loads before `EventInstance`'s class does.

### `Telemetry`
The run log: one plain-text file per run, written as it happens. **Inert until
`begin_run()`**, which only `RunSession.open()` calls — so the test suite, which never opens one
unless a test boots the game, writes no files and pays nothing. It is an observer: `RunSession`
writes the run flow's lines off the run flow's signals and the bus, `TelemetryObserver` the walk's, and game logic its own
account through the `RunTrace` it is handed — see docs/TELEMETRY.md, "Who writes it". `begin_run()` is also inert on a web export
(`OS.has_feature("web")`), since `user://` there is a stranger's browser storage that nothing
ever prunes — **unless the page's own `?telemetry=1` asks otherwise**, read from the query the run
read at boot (`RunConfig.page_query_string()`), since the deployed page has no command line, and honoured
on a debug export only. See `docs/TELEMETRY.md` for the format and what belongs in it.

The rule that governs it is one line long: **telemetry must not touch gameplay.** No RNG, no
`day_rng()` stream, nothing that changes a placement or a roll. Where a system logs a random
outcome it hoists the existing roll into a variable to print it; it never adds one.
`tests/test_telemetry.gd` plans all fourteen days with the log off and again with it on and
requires the two plans to be identical, because that hoist is exactly the edit that could
quietly consume one extra value and break determinism for every other guarantee here.

### `RunState`
The run. Holds the run's state as a registry
(`run_parts`, a `RunStateRegistry`) of parts, each a `RunSubState` with one interface: `reset`,
`photograph`, `give_back`, `to_data`, `restore`. **A field is declared once, in the part that owns
it**, together with its dawn copy and its save shape; starting a run, the dawn photograph, a lost
day's give-back, the snapshot and the save all walk the list, so a part on the list is walked by every one
of them and no part can be missed in one; within a part, each field is written in each of its methods,
and `tests/test_run_state.gd` checks that every field reaches its data and that a lost day gives back
what was photographed. The parts are `RunHeader` (the seed, the day, the nerves, the
ending, play time), `ResistanceRunState`, `AttemptSpendState` (consumed one-shots, scars, block
arcs), `SettledState`, `RunFacts`, `HintLedger` (the thought-bubble shows), and `PosterState` and `PelicanState`. A part says where the
save puts it (`RunSubState.Slot`): inside the `"state"` snapshot, whose keys a save must all carry,
beside it with a default for absence, or under a key of its own. Readers take the part that owns a
fact through the run's method and ask the part through its own (`run.header().day()`,
`run.attempt_spend().scars()`), since every part's fields are private; code written against a part
takes it as an argument. **The `Sitting` is where the run lives** (`Sitting.take_the_run()`): the sitting outlives the
scene reloads that carry a run on (the day-14 hand-over, a run carried to its checkpoint), and a
held restart hands it a fresh run (`main._restart_run()`), which the boot after starts
(`start_run()`). `main`, the composition root, takes it off the sitting once a boot and hands it,
typed `RunState`, to every reader it builds — the
`City` (which hands it to its `PosterWalls`, which hands each `Building` whether the neighbor was
taken, the one thing `PosterArt` draws from the run), the HUD, the pause and title screens,
`RunSession` and its `TelemetryObserver`, the frame trace and recorder, `DayController`,
`VisitCounter`, the route rig and the scene recipe runtime — so a test hands a reader whichever run
it built. `GameSave` is a node under the `Sitting` (`main` makes it on the first boot), handed the run
on every call that reads or writes one (`write(run, …)`, `try_resume(run)`, `load_in_memory(run)`,
`_file_data(run, …)`, the last a static); the registry's own `run_data()` and `restore_run_data()` are what a save and a
checkpoint carry, so the calendar needs no `GameSave`, and `GameSave` clears the save when `run_ended`
fires. The run is handed per call rather than held; what the save holds (the web flush's page-side
objects, the flushes waiting, the operation ids, its file path) outlives the scene reloads that
free the `main` holding a run, so the `Sitting` is its home and no static holds any of it. A test
builds a `GameSave` at a scratch path and hands it to its boots (`main.use_save()`). The resistance is handed it by
`ResistanceDirector.setup()`, with the parts of the city it reads. **No autoload is the run.** Each test makes a `RunState` of its own and hands it to the part it
tests, to a city (`RunCity`) or to the `Sitting` a booted `main` is handed, so the test runner
puts no run back between suites; the visit counter, under the sitting, holds only the run that
`main` hands it, and holds none otherwise, and then sends nothing. `RunState` is a plain `RefCounted`: the
`Sitting` holds it by reference, it goes when its last holder lets it go, and it reaches nothing in
the scene tree.
**The calendar is `RunCalendar`** (`src/run/run_calendar.gd`, a plain `RefCounted` that `RunState`
builds over the parts and exposes as `run.calendar()`): the day and act, a day's attempt begun
(`begin_day()`, the dawn photograph) and ended (`finish_day()`, the nerve a loss spends and the day
a win moves on to), the mode and the checkpoint a normal run goes back to, where she settled
(`settled_this_act()`), and the day's random streams (`day_rng()`). `DayDirector` is handed it, with
the run's facts and spend, and never the run. `tests/test_run_state.gd` replays a run against a
save written before the parts existed (the fixture `tests/fixtures/run_state_saved_by_main.json`, dumped
on commit e1cc7c7f) and checks every part is on the list.

### `RunFlow`
Not an autoload: a `RefCounted` (`src/run/run_flow.gd`) that `main` builds once per boot, the run's
way through its screens. Its `mode` is the screen in front of the walk — the title, a day brief, the
walk itself, an ordinary day's end, a lost day that spent a normal run's last nerve, day 14 handing
over to the escape, a lost section, the day that ended the run, the ending, the escape's epilogue —
and `continued(raised_in)` answers the one continue every summary screen sends, carrying the mode
the screen was raised in, with the step it leads to (engage the day, start the next attempt, carry
the run to its checkpoint, retry the section, show the ending, go back to the title, reload the
scene) and the mode that leaves. A continue from a screen the run has already left, or with no
screen up, leads nowhere. `DaySummary` sends a tap's continue two frames after the tap, to show the
continue button pressed, and drops it once the screen tapped has been dismissed or replaced since,
so a tap and a key reaching one screen are one continue, whichever screen it is. `main` tells it
each time a screen comes up or a day ends (`DayDirector`'s `DayEnd` picks the screen), carries out
its steps, and records how the boot came to the run (`Opening`: fresh, resumed, carried from a
checkpoint, the escape handed over, resumed or from the flag). **A scene recipe is a configuration
of it** (`author(scene)`, an `AuthoredScene`, which `SceneRecipeRuntime` extends and a test hands
bare): every continue plays the authored scene again, a lost escape section is the scene's to
retry, a won last day hands over to nothing, the city is built on the scene's own map
(`authored_map()`), the scene installs its own walk in place of the plan (the day director is handed
it), and the HUD says none of the control lessons the scene has learned (`lessons_learned()`,
handed to `HUD.configure()`). `main` keeps no recipe of its own: every place an authored scene
differs asks the flow. It starts every walk, a day or a section of the escape alike:
`start(director, spec, restarted)` has the director start it (`DayDirector.start()`, the one
start), which tells it when the walk has begun and when its world stands, and announces it planned
once the director returns. It is where every observer and the view hear a walk begin, the same way
for every spec: `day_started(spec)` once the dawn is photographed and before the world stands,
`world_stood(spec, world, restarted)` as the world stands and before anything is placed in it, and
`day_planned(spec, world)` once it is placed. `main` connects the HUD (its clock's format, its
lessons, yesterday's contact cleared), the page's counter (`VisitCounter`, a day's `began`) and the
developer readout's day line to `day_started`; the run log (`RunSession`) to `world_stood` and
`day_planned`; and the readout's routes and the route rig to `day_planned`. An authored scene's walk
is installed rather than planned, and never announced planned.

### `Sitting`
Not an autoload: a plain `Node` (`src/autoload/sitting.gd`, on the model's layer) that holds what one
sitting keeps across the scene reloads a run makes, the held restart, the day-14 hand-over to the
escape, a run carried on to its checkpoint and a recipe's lost section played again, since
`reload_current_scene()` frees every node `main` built. It holds these facts and is one home: the run
carried over (`carries_the_run_over()`), the title's answer (`controls_word()`), the instant of the last
held restart, which the title's restart guard measures a press against (`restart_requested_at_msec()`), the
desktop frame record's one file (`frame_record_file()`), the run (a `RunState`, which `main`
takes off it once a boot, `take_the_run()` starting one of the sitting's own on its first boot, and hands a fresh one on a held restart, `use_run()`), the ground's composition recipe, read once
per process (`ground_recipe()`), the baked atlas pages and which of them are held (`atlas()`, the one
`AtlasLibrary`, so the pages a boot holds for the process and its loading moments outlive the
reload), the save symbol a reload carries, which
`SaveIndicator.outlive_the_scene()` reparents under it, and the `GameSave`, a child `main` makes
and finds there (the sitting names neither: it is on the model's layer, they are not). Process memory only, never saved itself: only its run is, by the `GameSave`. `main`
takes the one the boot before parked at the tree's root, or builds one as its own child on the
sitting's first boot, parks it at the root just before every reload (`main._park_the_sitting()`),
and hands it to the title (`use_sitting()`), the frame recorder (`setup()`) and the save symbol, its
run to every reader it builds (see "`RunState`"), its recipe to every city it builds (`main._new_city()` calls `City.use_ground_recipe()`), and its library
to everything that acquires a group or draws a region (the city, which hands it on to its
furniture, crowd and events; her; the escape's building and its events; the
screens, which hand it to their buttons and lines; the touch controls; the badge and the save
symbol);
nothing below the composition root fetches it. A test hands its boots a node of its own in place
of the root (`main.use_sitting_home()`), so the boot standing for a reload takes the sitting the
boot before parked there, holding the run the test built where the test hands one (`Sitting.use_run()`).

### `SummaryModel`
Not an autoload: a pure `RefCounted` (`src/run/summary_model.gd`, the domain model) saying what one
summary screen says — a day brief, a day's or a lost section's summary, an ending, the escape's
epilogue — built by `main` from the run, the day's end (`DayEnd`, which carries the loss's own
sentence and the way out) and `Texts`. `DaySummary` only renders it, breaking its prose between
sentences to each label's width, and sends back the `RunFlow` mode it was raised in with its
continue. It is also the one place the run's standing (the day of fourteen, the nerves as stars)
and the resistance tally are worded; the pause screen reads `standing_line()`.

### `DayDirector`
Not an autoload: a `RefCounted` (`src/run/day_director.gd`, the run flow) that `main` builds for the
world as it stands when a walk starts or ends, and a test builds over whatever world it has.
**`start(spec, started, stood)` is the one start**, for the fourteen days, an authored scene's day
and both sections of the escape, in one order: the spec to the clock; the dawn photograph where the
spec takes one; `started` called; the spec's world asked for, and `stood` called with it; the city
dressed for the day where the world
is one (its repaint and closures, the act, the night); the events planned (`EventManager.start_day()`)
and, in a city, the street trees refreshed and a handed-in walk tinted; the resistance's day where
the spec runs it, or an authored scene installing itself instead; the events streamed round her
start, the crowd at the spec's density, her and the baby put down, the baby asleep where the spec
says so; and the clock — drawing every random stream from the run's seed. `started` and `stood` are
the run flow's, which announces the walk at those two moments (`RunFlow.day_started`,
`world_stood`) and announces it planned once `start()` returns. What
differs between walks is the spec's settings (`DaySpec.photographs_the_dawn()`,
`runs_the_resistance()`, `starts_with_the_baby_asleep()`, `start_point()` and the rest), never a
question of which walk it is. The world comes from a `DayWorldSource` it is handed
(`src/day/day_world_source.gd`, which `main` implements): asked to stand a spec's world, it answers
a `DayWorld` (`src/day/day_world.gd`) — the map of the ground she walks, its events, her and the
baby in it, where she is
put down and facing which way, the city's parts where the world is one (its map, today's streets, its
crowd, its poster walls and what dresses it for the day, `CityDressing`; an authored scene is handed
the same world and installs itself into it), the
walk's own random stream where it has one (the building's), and what the walk is won at in it: the
map her front door is on for a walk home, the ways out of the city for the escape's. The director
hands those on, the ways out to the spec and her and the home's map to the day's clock
(`DayController.use_the_walk()`), so a source only stands a world. `finish_day(result)` ends it:
the won last night's fire, the cause (`LossCause`), the charges still running closed, `day_ended`, and for an
ordinary day the calendar's move. It returns a `DayEnd`; the save and the summary screen are
`main`'s. `finish_day()` requires only the clock and the run, since the escape's building has no
city, crowd or resistance, and reads the events, the crowd, player and baby where there are some. It
calls no observer: every observer and the view hear the walk from `RunFlow`. It is handed
the run's parts rather than reading them off a global.

### `VisitCounter`
Sends anonymous GoatCounter events for how far a run gets, and what a day actually ended on and
met — see docs/TELEMETRY.md, "The page counts visits" for the full event list. Only listens: every
method answers the run flow's `day_started` (a walk begun, its day read off the spec; `main` hands
it each boot's flow, `listen_to_the_flow()`) or an `EventBus` signal — `run_begun`, `day_ended`
(which carries what ended the day), `run_restarted`, `run_ended`, the resistance's own `resistance_contact_available`/
`resistance_step_completed`/`_step_failed`/`_mark_seen`, `event_sighted`, `event_lit_unmet`,
`city_gone_dark`, `pursuit_warned`/`pursuit_began`/`pursuit_caught`/`pursuit_cut_short`/`pursuit_ended`, `poster_torn`, `poster_pursuit_sent`, `passer_by_taken`,
`player_detained`, `escape_begun`/`escape_city_entered`/`escape_lost`/`escape_out`,
`tutorial_place_entered` (the places of day 2's route, told by `DayController`), `controls_chosen`, `run_mode_chosen` and `went_back_to_a_checkpoint` — decides nothing and writes nothing back. Sends only on a released web build
with `?debug=1` unasked and `window.goatcounter.count` actually present — `GoatCounterOutbox.may_ever_send()` and `send()`'s `present` are the gate, and
`tests/test_visit_counter.gd` drives its truth table through them and the event names through a bus
the counter is handed with `listen(bus)`, and what reaches the page through the outbox it is handed
with `send_through(outbox, platform)`.

## WorldMap

The city and the building implement one map interface, `WorldMap` (`src/world/world_map.gd`):
`CityMap` is the city's, `InteriorMapPlan` the building's. Everything that stands in a world is
handed its map by whoever builds it, never fetches it — the event manager and each event, the
navigator, the stroller and the run log — and asks it every question about the ground: which tile a
point is on, whether a mover may stand there (`passable()`), whether a line is clear
(`clear_line()`), whether a wall keeps a field from her (`wall_between()`), the list every mover's move for the tick stands on (`moves`, a `ProposedMoves`
of `MoveProposal`s, each proposed, checked by its mover and then committed) and the pass over it a
crowd body gives way through (`separation`, a `SeparationPass`), what the ground does to her walk
(`slope_dir_at()`, the building's flights), and the street questions, which a map with no streets answers
"no street here". The line walk, the wall's depth, the blocked record and the tile conversions are
written once in `WorldMap`, over each map's own answer about its ground. A rig with no world stands
an event on open ground (`WorldMap.open_ground()`), where nothing is walled and every way is
straight; nothing asks whether it has a map. **The map names nothing of the world**: the way round
is the navigator's (`Navigator`, over a map, which whoever builds a world builds and hands on: the
city holds its own, `City.navigator()`, `SimulationBuilder` hands it to the events and the crowd and
`main` to the resistance; the building holds its own, `InteriorScene.navigator()`, which `main` hands
to the builder as it hands the city's), and what is drawn in the world is the world's
(`WorldContext`, handed to the event manager in the surroundings it is made over,
`EventSurroundings.drawn_in()`, which every event it makes is set up in). Which world a day spec
is walked in is the run flow's choice (`main`), which hands that world's map down.

**How the streets are laid out is one object's, `StreetLattice`** (`src/city/street_lattice.gd`), built
from the city's sizes, `CitySizes` (`src/city/city_sizes.gd`): a block's width and depth, a tile's size inside it, the
sidewalk's and the road's width of each direction, which the tiles of a street share out, what a building needs, and how far its roof is drawn over the sidewalk.
Their defaults are `Tuning`'s; a run's own are its configuration's (`RunConfig.city_sizes()`, `docs/CITY.md`, "The sizes
are settings"). `main` makes the run's lattice of them and hands it to the generator, which builds the map on it,
and to the catalogue, whose rows' reaches are read against a street's width. Whoever has a map asks
`WorldMap.lattice()`, null on a map with no streets; a helper with no map is handed the lattice, or the one
`StreetSection` it needs. Nothing else reads those numbers (`tools/check_lattice_readers.py`), so
the streets up the screen and the streets across it may differ in width. A suite stands on
`Lattices.game()`, on a lattice whose two directions differ or on one whose tiles across a street are not 32 px
(`Lattices.the_players_streets()`, `tests/lattices.gd`).

**Where every tile lies in px is one object's, `TileGrid`** (`src/tile_grid.gd`, data layer): the columns along x and the
rows along y, each a `TileAxis` (`src/tile_axis.gd`) of tile sizes that repeat. Each `StreetSection` holds its own axis,
the `StreetLattice` joins the two (`StreetLattice.grid()`) and `WorldMap.grid()` hands the map's out, the even grid of
`Tuning.TILE_SIZE` px on a map with no streets. A reader asks `world_to_tile()`, `tile_to_world()` or the grid, and none
divides a place by the tile's size or multiplies a tile's number by it (`tools/check_tile_arithmetic.py`); what a body
closes (`GroundShape.tiles_under()`) is asked of the grid it is handed.

**How a length up the screen counts beside one across it is one object's, `GroundRule`** (`src/ground_rule.gd`, data
layer): made once from the run's configuration (`RunConfig.ground_rule()`, `--up-the-screen`), held by the
`StreetLattice` the composition root builds and handed out by the map (`WorldMap.ground_rule()`; the building's map,
which has no streets, is handed it by `main`). A reader names what its length is of, `travel()` for what a mover
covers, `reach()` for how far a reach goes and `drawn()` for a shape that matches a picture, and asks the `UnshortenedGround`
it gets. `Stroller`, `WalkPlan` and `EventDirector.is_under_way()` ask the first and `CarTurn` the third; every other length under `src/` is a vector's own, and
`tools/check_ground_lengths.py` lists each file that still has to ask, with its step, and each length that stays the
screen's, with its reason.

**The city's fixtures are one object's, `CityFixtures`** (`src/city/city_fixtures.gd`, model layer), a `Fixture`
(`src/city/fixture.gd`, data layer) for each, the street trees, the crossings' lamps and the main road's two kinds of light (a precinct's posts are in the map's
own record). The map lays it once when
it is finished (`CityMap.lay_fixtures()`, called by the generator, by `CityMap.restored()` and by the scene recipes' city
builder after it changes the trees) and `WorldMap.fixtures()` hands it out, one that holds nothing on a map that is no city.
It asks each placer once (`StreetTrees.planted()`, `StreetFixturePlan.laid_on()`) for the kinds it is told to lay, the game's
own (`FixtureKinds.laid()`) or the ones a suite or a probe hands to `lay_fixtures()`, and no reader asks a placer.
A street fixture's sizes and pictures are one row of `FixtureKinds` (data layer), which its placer sites it by and its
`FixtureSprite` (world layer) draws it by; a fixture in a junction's box says it is on no street. Whether a standing body reaches over a lamp's foot is asked of it in px (`has_a_foot_under()`),
by `FixtureGroundRule` (model layer) alone, which the day's placement asks of every plan and the resistance's
director asks of the van it stands for a task. Its lists and sets are read-only, so a
reader that takes something out of one duplicates it, and a copy of a map shares it.

**Whether the street lamps are lit, and how strong their light on the ground is, is one object's,
`StreetLamps`** (`src/city/street_lamps.gd`, world layer). The city holds it, tells it the day's light
(`City.set_daylight()`) and connects every lamp's sprite to its `glowing` signal; `Blackout` is handed it
through the world (`CityDressing.street_lamps()`) and cuts and restores its power. It speaks only on a
change, so a lamp is drawn again only when it comes on or goes out, and a stronger light is a `modulate`.
Every lamp's glass and light (`LampShine`) share two materials, which the boot draws once with the other canvas
shaders (`main._warm_the_canvas_shaders()`), and a fixture whose row has no light has neither.

## WorldContext

`Baby` never learns what a tile or an event is. It asks a `WorldContext` four questions —
`sleepiness_multiplier()`, `decay_multiplier()`, `is_alley()`, `excitement_sources_at()` — and that
is the entire surface between the meters and the world. Whether a point is calm ground at all is
the map's question (`CityMap.is_calm_zone()`), asked by the run log and the debug readout.
The debug world answers with hand-placed test data; the generated
city and the event manager answer for real. **No world sums its events itself**: it is handed the
sets of things that charge her (`WorldContext.use_excitement_sources()`, by whoever stands its
simulation, `SimulationBuilder`; each an `ExcitementSources` in the world layer) — the manager's events (`EventSources`) and the crowd's walkers and cars
(`CrowdSources`) — and `WorldContext.excitement_sources_at()` hands the baby every set's pairs, the
door rule stated once (`ExcitementSources.all_at()`). The world names no event and no crowd, so it
depends on nothing above it. `InteriorScene` (the escape's building) is a third implementor: its
set is the day's own `EventManager`'s, run on the building's map, it has no crowd, and its basement
gives no decay back. `WorldContext` is also the world's own service to what stands in it: the draw layers a node is
added on (`add_entity()`), a bang from outside the walls (`bang_outside()`) and what its ground does
to her each frame (`process_player()`, the building's doors and light), which the run flow asks of
the world she walks. `main` hands her the world she walks
(`Baby.set_world()`) each time it puts her into one. Adding an event type therefore never touches
the meter code, and the meters can be unit-tested against a fake world.

## Excitement aggregation

`Baby` does not know about event types. Each frame it asks the world for every source contributing
at her position, as `[source, contribution]` pairs, sums them, and hands each source its exact
share of what landed (`ExcitementSource.accumulate_landed()`). Every source is an
`ExcitementSource`, composed by its body — an `EventInstance` as `EventExcitement`, a `CrowdAgent`
as `CrowdExcitement` — which keeps once what the two have in common: the ledger and its window, the
walls, what she is doing, the cached present rate, the projection of the next five seconds and the
caret's strength. A type states only its own field, reach, course, clock and lethal course:

```gdscript
# ExcitementSource: the present rate for every kind of source (behind a cache for a kind that
# keeps one, as an event does on its age)
func contribution_at(at: Vector2) -> float:
	var field := _field(at)  # the type's own field, no wall asked
	if field > 0.0 and _walled_off_now(body.global_position, at):
		return 0.0
	return field
```

`EventInstance.field_at()` implements the falloff from `docs/MECHANICS.md` and applies the
telegraph fraction if the instance is still in its telegraph phase; `EventExcitement` caches its
rate on the instance's age. Adding an event type never requires touching `Baby`. The halo
(`ExcitementHalo`) is handed the same sets and reads each source's ledger back for the rims and
its projection for the carets; a set leaves out, before it is asked, a source that could answer
nothing to either (`ExcitementSources.every_source_with_anything_for()`).

The scan is linear. An earlier draft of this document called for a uniform spatial hash;
the day's live event count never grows past a few dozen, so a hash would have been more
code and more ways to be wrong in exchange for nothing measurable. Revisit if an act ever
wants hundreds of sources.

A far source is cheap in the scan without one. An event further from her than
`EventDef.silent_beyond()` answers zero before its intensity, speed or shape is read, and the crowd's
half skips a body past `CrowdSources.silent_beyond()` without calling into it. Each is a distance no
field can reach past, at any speed or heading, so the sums are the same to the last bit. Two kinds of
event are exempt and always work the field out: a flock, whose birds stand away from the node, and
an instance that is leaving (a guard walking away from his barrier), whose band stands away from it.

The projection leaves a far source out by the same distances: where she and it, each on its present
course, never come within it of each other in the five seconds, every sample would be zero, so none
is taken (`ExcitementSource.expected_gross_at()`), though the pair may be close enough to matter if
one of them turned. An event and a crowd body each state theirs for this
(`_projection_silent_squared()`), an event the same one its present rate reads.

## Determinism

Two independent RNG streams, both derived from `run_seed`:

- `RNG_CITY = RNG(run_seed)` — used once, at run start, for layout.
- `RNG_DAY = RNG(hash(run_seed, day_index))` — re-created every day for event selection.

Nothing gameplay-relevant may use the global `randi()`. A day replayed with the same seed
and day index produces the identical event set — required for the "learn the run" design.

Cosmetic-only randomness (leaf flutter, NPC idle animation) may use the global RNG, and is
kept strictly out of anything that touches the meters.

**Which events a street holds, and where, is the seed's, and so are the yes-or-no decisions about
when something comes.** The dawn's plan, a unit's draw as she comes near and the streaming read her
position and no camera. The fire counted as seen, a vehicle stopping and its men's raised hands, a
charger's warning, the checkpoint guard stepping out, a pursuer setting off, the director sending or
holding a row, lesson 3's dog walker, day 13's task guard, the chalk mark noticed, the poster crews
and where a thing is placed out of sight are decided against `VisibleView`, which `EventManager`
tells each tick from its `ViewFocus`: the place her camera held right after its own physics step
(`CameraTickPlace`, `StrollerViewFocus`). The engine takes the camera's smoothing on the tick with
its physics interpolation on, so that place is the tick's own and agrees across runs on every tick;
the drawn frames then overwrite the camera's own place with one between two ticks by the frame's
wall-clock timing, which no decision reads. The picture keeps the eased, interpolated camera, which is
drawn on the line through the last two ticks' places, up to about one and a half ticks of the camera's
travel past the earlier one. So the view a decision read stands that far from the picture, and placing a
thing out of sight and asking whether a point is on the view grow the view by a margin that follows how
far the camera travelled on its last tick (`ViewFocus.margin()`, `VisibleView.margin_after()`,
`VisibleView.placement_view()`): 1.5 times that travel plus twice how much it grew on the tick (a camera that
speeds up outruns the last tick's travel), and 6.5 px, the look-ahead's first step from rest, which also
covers an ease's first step from a standing camera at a checkpoint's distances.
A walk's margin is about 13 px, a run's about 18 and an ease's several times that. It is measured on every drawn
frame, with the camera moved inside the tick as the game's events move it, of a walk, a run, a reversal, dodges
every nine and every three ticks, the ease onto a hut and its release with her standing and running, a
checkpoint's moves at its own distances, and a day's start (`tests/test_camera_view_gap.gd`,
which fails a margin the camera outruns). The events run after her in the tick, once her camera's place
is held, so what they decide reads the place of that tick; the day's own step (`main`, with the
resistance), which runs before her, reads the view the events were told on the tick before. Two runs of a
day compare equal on every tick with their drawn frames put out of step on purpose
(`tests/test_repeatable_day.gd`).

## A device that falls behind

**A frame runs two physics ticks at most** (`physics/common/max_physics_steps_per_frame` in
`project.godot`), so real time is held down to fifteen frames a second and below that the world slows
down. Without the bound a tick that costs more than its thirtieth of a second makes every frame owe more
ticks than the last, and she is seen to jump by all of them (inbox #2808).

**Every second promised to her is counted on the world's time**: a tick's delta, or a frame's, which
the engine shortens by the ticks it leaves out, as it does for tweens and scene timers. So a
badge's warning, a line on the HUD, a fade, the opening shot and the day's clock slow down together.
What reads the machine's clock (`Time`) is what belongs to the person or the device and not to the
world: the timing of a press, the title's restart guard, the return window, the save's flush, the
work budgets, the frame record and the run log's `frame` and `spike` lines. A movie (`--fixed-fps`) is not bounded, since its frames are of one
length. A rig's `--after N` counts the same seconds of the world, and on a machine drawing fewer than
fifteen frames a second it takes longer to reach them, against the rig's own wall-clock limit.

## Rendering / 2.5D

- **One list of draw layers for both worlds**, `DrawLayer` (`src/world/draw_layer.gd`), from the
  bottom: the ground, the building's walls and the city's bridge, the building's
  doors, the street lamps' light on the ground, marks on the ground, the halo, the shadows drawn from the shadow page, the entities, what of
  the city's edge hangs over the street (the tunnel's front and dark, the bridge's towers), a figure warning and every
  mark over the street, the building's chandeliers, and the debug view. It is the only place a `z_index` is written
  (`tests/test_draw_layers.gd` reads `src/` and `scenes/` for any other). A world holds a node per
  layer it draws on (`WorldLayers`) and adds what it is handed through `add_entity(node, layer)`
  (`WorldContext`), `ENTITIES` unless another is named; the city's are `city.tscn`'s `Buildings`
  and `Entities`, both y-sorted, and the building's are its own. Whatever is not a world's own —
  the halo, a lamp's light, the debug view, the warning roadblock guard, a caret raised over something that hangs over
  the street — asks `DrawLayer.draw_on()` for its layer.
  Everything that stands on the ground goes in `ENTITIES`. **A city building is an entity like any
  other**, walls and roof in one, its feet the south edge of its lot: whatever stands beside or
  behind it is under it and whatever stands in front of its wall is over it. The marks that warn are
  drawn on `WARNING`, over the buildings; what of the world's frame hangs over the street says what it covers
  (`Overhangs`, `WorldContext.overhangs()`), and the caret over a car or an event there is drawn on a node of its own on
  that layer (`MarkNode`). See docs/CITY.md, "Rendering".
- **A footprint longer than a tile is drawn as slices**, each a node standing at its own feet
  (`DrawLayer.slice_feet()`, `DrawLayer.add_slices()`), so a run going away from the camera sorts
  slice by slice against her: an event's spread (`SpreadLook.Slice`, the roadblock's band among
  them) along its solid footprint, a protest or a firefight one figure a slice, a wide scene one
  tile of its run a slice, each drawing its band of the picture, what fills a closed street that runs across the screen one
  trestle, sign, cone or heap a slice at that thing's own feet (`StreetFilling.Picture.pieces()`), the barricades beside a burst
  water main cut the same way (`StreetFilling.one_under_the_other()`), a park's
  fence panel by panel, post to post, and day 12's cordon tape one
  tile-long stretch a slice. Broadside a slice stands at the middle of its share;
  end-on at its near end, the last exactly on the run's end, so a post there shares its feet.
- Ground: freeable `SceneryRegion` children of `SceneryGround`, fed by `GroundTiles`,
  which is the only place that decides which
  tile a cell gets. A region draws each tile's picture into the rectangle the map's grid gives the
  tile (`TileGrid`, so a street's tiles may be wider or deeper than a block's 32 px), by what the
  source is (`GroundPieces`, which has a row for every source): a floor repeats by its place in the
  city and is cut at the tile's rectangle (`RectCut`), an edge (the sea wall, the fence) lies flush on its side
  with the floor beside it, and a mark (a tile of grass) lies unscaled on the rectangle's middle over its floor.
  What lies on the floors is `GroundPaving`'s, one made for each painting of the city: it works out from the
  lattice's px what lies over a whole junction, street beside a block, alley or park, once, and lays the part over a tile
  on the tile's region (`SceneryRegion.put()`), so a region needs nothing of the one beside it. `GroundKit` is
  the table of the modelled pictures. `GroundSheet` says where each picture lies on the composed sheet. Source ids in
  `assets/ground_tileset.tres` are `ground_tiles.gd`'s, which mirrors them by hand; the modelled pictures that lie on a
  floor have sources of their own from `GroundKit.FIRST_SOURCE` up, added when the sheet is built.
  Each source names its picture's region on the baked `ground` page instead of holding a texture,
  and `GroundLayers` puts the page's pictures, the grass it composes and the tinted curbs on one sheet the `TileSet`
  holds. A picture the page does not carry is a `push_error` naming it. Grass atlas
  coordinates vary deterministically by seed and cell; the selected source and gameplay geometry
  remain the map's own.
- `SceneryResidency` prepares the view plus an offscreen margin and frees distant ground,
  water, shadow and decal chunks beyond a wider boundary. Buildings keep their identity,
  collision and poster-frontage facts; window patterns, roof layers and retained drawing are
  reconstructed from fixed seeds and current state on return. A building frees its roof
  objects, which are its children, and their rotors on eviction and stands them at their feet on
  its roof again on return. Props and closure markers retain
  placement facts and release renderer commands. The residency asks each of them through the
  `SceneryResidence` it is composed of, since a building, the home door and a scenery sprite
  share no class below `Node2D`. Shared atlas pages and ground composition stay
  at loading moments. `SceneryGround.Mode`, set by `--ground-mode`, schedules an off-screen
  ground region inside the soft CPU budget, which each frame applies afresh to what the last
  one left: mode 1 prepares every needed region whole in its frame, as many as the
  budget allows; mode 2, the default, at most one whole region a frame, the rest waiting; mode 3 advances
  each region at most one quadrant of four by four tiles per process frame, its incomplete regions separately owned until complete and paused
  between the load and retention boundaries. State edits and leaving retention cancel them.
  In every mode the safety guard completes a region synchronously. The camera's transformed viewport determines coverage, including rotation
  and overview; lifecycle relocations prepare their destination before play. A city clock drives
  the harbor's water, which every resident water surface draws from, and restores
  returning roof animation phases.
- Buildings: `StaticBody2D` whose collision is the whole lot, plus a `_draw()` that
  assembles that same lot out of 32px tiles — a front wall (the southern `Building.height()` px) and a
  roof (the remainder), whose far edge alone is drawn past the lot, a little over a sidewalk behind it
  (`Building.reach_over_the_sidewalk()`, docs/CITY.md, "Rendering"). Fitting the mass inside the lot keeps extrusions off the *ground* she
  walks on, which is not the same as keeping them off *her* — see the layer note above. A taller building therefore shows more wall and less roof, which is
  what an oblique view of a taller building should look like.
- Building heights are quantised to whole tiles, because a tiled facade cannot honour a
  float height without stretching a tile. `Building` clamps the requested height itself, so
  a caller cannot ask for a wall that eats the roof.
- Fills are authored near-white and drawn with the variant colour as `draw_texture`'s
  modulate; windows, plinth and parapets are overlays drawn at full colour on top. One set
  of assets therefore covers every building colour.
- The player's `position` is the *feet*, and drawing is offset upward from there. This
  keeps y-sort and collision consistent. `Sprites.draw_standing()` is the single place that
  rule is written down; everything that stands on the ground goes through it, and its shadow is a `GroundShadow` child drawn from the shadow page wherever it is a long shadow
  rendered from a model (the crowd, a park's people, the main road's traffic lights, the street lamps, the policeman on foot, day 12's cordon officers with him, the robber, the guard, and the police car) or a level oval (her, the pram, the props, the closure cause lying across the street, the other events) or the polygon
  `GroundShape.shadow_outline()` gives, filled inside its own drawing, where it is a capsule or a
  rectangle and under `--polygon-shadows`.
- A single `Camera2D` on the player, with `position_smoothing_enabled` and a small
  look-ahead in the movement direction, longer straight up the screen than down it by a grown figure's
  height (`Stroller.lead_for()`), since what comes down the screen is seen whole that much later; that
  further reach eases in more slowly than the rest (`CAMERA_UP_REACH_EASE`), to keep a turn soft. The
  smoothing and the eases are worked from her walking speed (`Stroller.CAMERA_SMOOTHING`,
  `CAMERA_LOOK_AHEAD_EASE`): from her first steps the view stands 28 px ahead of her sideways and 14 down the
  screen, up it that much further still, and a turn swings it over in the same ground, whatever her pace. The
  longer she keeps going one way, the further the lead reaches that way (`LeadGrowth`, which `Stroller`
  tells her way on every tick): how far is `Tuning`'s, or `--lead-grows`', handed by `main` from
  `RunConfig`, and how soon is worked from her walk too. The distance past which things are taken away
  (`Tuning.OUT_OF_SIGHT`) is derived from the
  view's size, the leads, the longest the growing one may be asked for, and the shake, so a longer lead
  moves it; whatever asks where her view can come to asks `Stroller.longest_lead_for()`. A run with no screen, or one given `--steady-camera`,
  has neither smoothing nor physics interpolation on it (`Stroller.use_a_steady_camera()`,
  handed by `main` from `RunConfig` and the platform); a scene recipe's headless walk asks for both
  back, since its observations read the picture. The steady camera has smoothing off, so it needs no
  switch before it enters the tree, which a camera with smoothing on and interpolation off would: the
  decisions read the place her camera held on the tick (`CameraTickPlace`), which a screen's eased
  camera and the steady one agree on.

## Testing

`tools/test.sh` runs `tests/tests.tscn` headless. It is run as a *scene*, not via
`--script`: `--script` replaces the main loop, which skips the autoloads, and every test
needs `Tuning`. The runner loads every `tests/test_*.gd`, calls its `run(t)`, and exits
non-zero on any failure. After each suite it compares the shared state (`InputMap` and the
actions `Input` holds pressed, the autoloads' variables, those of each part an autoload holds, and their signal connections, every `static var`
under `src/`) with what it was before, and a suite that left any of it changed fails, naming the
field with its value before and after (`tests/shared_state.gd`). Before the first suite it loads
every script under `src/` and ends the run, naming each, when one does not compile; `tools/test.sh`
kills a process whose log passes 50 MB.

- `test_meters.gd` — falloff shape, the telegraph fairness contract, and every meter rule
  in docs/MECHANICS.md, driven at a fixed timestep against a fake world.
- `test_generator.gd` — 200 seeds: connectivity, park count/spread, home-to-park distance,
  exact building coverage, and route redundancy under street closures.
- `test_power_station.gd` — the power station across a spread of seeds: exactly one, outside the
  home's region, its door a reasonable walk away on a real street, and reachable on its day only
  through a region door with that day's walls, seals and closures in place; and the station's
  hall lit only on the last night.
- `test_precinct_posts.gd` — a generated map's precinct posts: every gap in a row narrower than her
  body, and a post's tile closed to a pursuer's step, the walk field and the reachability grid.
- `test_monument_footing.gd` — a quiet square's statue or fountain: its body is its base's footing
  circle, covers exactly the footing tiles the map records, and stops her real rig from every side
  while she walks past beside it.
- `test_ground_floor.gd` — what a front shows behind another house, on buildings set up by hand: nothing
  under that house's roof, a door, a shop, a portico and a fire escape only in the open, and the roof in
  front carried up the wall; that a house is the same each time it is built, and that her block has no fire escape.
- `test_events_catalogue.gd` — the catalogue's own static contract, asked of the rows alone:
  the telegraph fairness contract, a spread body fitting its ground, one picture and one badge
  silhouette per row.
- `test_events_solid.gd` — anything that stands still is solid, and a lethal thing can still be
  reached.
- `test_events_costs.gd` — what a row costs her: running answers only what follows her, nothing
  is cheaper to walk through than around, and the rows free on purpose are named.
- `test_events_emission.gd` — a row's field asked of the row alone: its pulse and a two-part
  field's core.
- `test_events_scheduler.gd` — the dawn's plan on a real city: determinism, one-shot
  consumption, the usable-park rule and what a planned day holds.
- `test_repeatable_day.gd` — day 8 walked twice on real frames by the route rig: her place and
  every event's place agree on every tick, through the first thing sent in while she walks.
- `test_events_placement.gd` — placement by role: walls off the routes, friction on them, and a
  route's junctions and own sidewalk left clear.
- `test_events_fire.gd` — day 3's fire, sited by the director from her walk.
- `test_events_chat.gd` — a detainer's hold and what it charges by the baby's state.
- `test_events_scenery.gd` — rows that move on their own: a flock as birds, a mobile row on its
  path, a crouching row that holds still until it bolts.
- `test_events_pursuit.gd` — the chase on a rig that accelerates: the three answers she can
  give, a pursuer kept waiting, and one stopped by a wall.
- `test_in_view_rule.gd` — `InViewRule` over a fake of the pictures' boxes, and
- `test_placement_pictures.gd` — the boxes `PlacementPictures` answers for plans built on drawn
  streets.
- `test_event_manager.gd` — the manager over drawn streets, with plans of the case's own:
  retirement, successors, summed excitement, streaming. Its header says which cases stand it on
  the generated map (a day started through it) or in a city (the city's own dawn), and why: an
  instance freed but left in the list and a successor spawned but never tracked are invisible to a
  data-level test of one part, so the manager is real.
- `test_event_manager_units.gd` — the manager over a generated map, the day's units drawn as she
  comes near them: a unit draws before the streaming looks at its ground, a beat her walk lays
  stands in a unit before it draws (the one case in a city, for the blank walls a crew pastes),
  what the resistance swaps in or takes away draws the units round it first, and a day started
  twice or walked two ways draws the same units. Its header gives the reason it plans a day on a
  generated map: each rule is the order of two parts the manager owns.
- `test_walk_siting.gd` — the siting that lays the rows her walk places, over stand-ins for the
  route tree, the locations and the judge: the nearest free location on her branch, a
  unit's that has not drawn first (a location still open), takes a beat which the location then holds, a placed beat gives its
  location back only once it has another, a row a mark rigs takes the nearest free location
  straight ahead of her and out of her view, a mast near the mark and the fire lit at dusk take the
  first location offered; and
  `test_sited_ground.gd`, the tiles a row her walk lays may stand on.
- `test_blocks.gd` — block purposes and arcs: arcs only move forward, enough calm survives
  the whole run, a cause only fires where its arc expects it, and — the one that matters —
  pushing every block to the end of its arc moves no walkable tile.
- `test_crowd_traffic.gd`, `test_crowd_field.gd` and `test_crowd_streets.gd` (cases in `crowd_rig.gd`) — the crowd against a real city: population per act, determinism, agents
  staying on the right surface through a corner, and the emergent noise floor (a busy street
  never lets the meter fall; a back street does; a park is out of earshot).
- `test_tuning_fairness.gd` — the traffic, signal and return-patrol contracts over `Tuning`'s numbers.
- `test_tuning_fairness_table_64.gd`, `_96.gd` and `_128.gd` — the traffic contract asked of a car's own way at a
  table of places beside and in front of her, straight on and committed to turns, one suite a road width
  (`way_table_rig.gd`); they and `test_tuning_fairness.gd` let their cars go on `pull_off_rig.gd` (helpers the
  runner does not load).
- `test_vehicle_footprint.gd` — a vehicle's ground: one rectangle on the ground, asked point by point at every heading, and held to
  the pictures' length and width
- `test_car_before_a_shut_road.gd` — no car stands for good before a road shut close past a junction, or comes over a curb turning round there
- `test_event_car_past_the_curb.gd` — the patrol car and the fire truck go past her at the curb, touch her nowhere, and never wait there for good
- `test_lane_berth.gd` — how a car steers over for somebody at the curb, and back, and how far a wide one may
- `test_long_turn.gd` — the four turns of a vehicle longer than a road is wide, with no part of it over a sidewalk
- `test_road_share.gd` — how far an event's long car gets before one of the crowd's, and whose a junction is
- `test_long_car_in_traffic.gd` — the fire truck among the crowd's cars: behind them, at a junction's line and through it
- `test_car_past_the_curb.gd` — every car goes on past somebody who stands still at the curb of a crosswalk and touches her nowhere
- `test_vehicle_touch.gd` — how soon she could be where a vehicle goes past her, held against her walking there, and when she
  stays clear of all it could drive over
- `test_way_past_her.gd` — how fast a vehicle may go past her on its way, where it holds, and when it may set off
- `test_way_past_her_unchanged.gd` — the same answers to the bit as the question's meaning with nothing worked out beforehand
  (`fixtures/way_past_her_reference.gd`), over cases drawn from a seed
- `test_car_strike.gd` — the strike box in front of a car, and its straight way worked out against the box asked
  along it.
- `test_acts.gd` — act gating, protest growth, scar persistence, and walkability under
  accumulated street closures.
- `test_masts.gd` — the loudspeaker masts: fixed sites from `Tuning.MAST_FIRST_DAY`, none
  reaching the doorstep or a calm interior, the field's own edge, the shared broadcast clock,
  silencing one or all for the rest of the day, and a queued mast kept out of a planned lethal
  field.
- `test_day_loop.gd` — the two phases, all four day outcomes, nerves, ending selection.
- `booted_main.gd` — a helper the runner does not load, shared by the suites that boot the real
  `scenes/main.tscn`: it hands each boot a save at a scratch path, lets real frames pass until she
  stands in a world (everything after her is built in the same frame), finds what `main` built by
  the names it gives (`City`, `Interior`, `Day`, `Resistance`, `Entities/Stroller` and her `Baby`,
  the screens), and presses the title and the summary through the viewport. `main` has no public
  read surface: no game class reads anything back off the composition root, so a suite reads its
  tree rather than a query only tests would call. A boot handed `maps` builds its cities on what
  that source returns (`main.use_city_maps()`) rather than generating them.
- `test_start_times.gd` — the page's line of start seconds on a fake page
  (`start_times_page_fake.gd`, a helper the runner does not load): the word that asks, the two
  moments, the line and the saved file.
- `lattices.gd` — a helper the runner does not load: the street lattices a suite stands its ground on, the
  game's and one whose streets up the screen are a tile wider than those across it.
- `city_map_cache.gd` — a helper the runner does not load: each seed's city generated once per test
  process and kept, every caller handed its own `CityMap.copy()` of it, so the rigs that build the
  same seed's city again and again generate it once and nothing one suite does to its map reaches
  another. Its `source()` is what a booted suite hands `booted_main.gd`'s `boot()`.
- `test_resistance_*.gd` — the resistance subquest, one suite per subject over the shared rig in
  `resistance_rig.gd` (a helper the runner does not load), which can build a test's city in a run of
  its own and read what the director put in the street from the street (`steps`, `traps`,
  `reach_contacts`, `reach_marks`, `reach_narrow`, `reach_relocated`, `sent_places`, `crossing`,
  `replacement`, `placement_kinds`, `arrow` and `alley_siting` do; `reach_narrow` (through the
  rig's circle), `reach_relocated` and `sent_places` read the day's obstruction (`ResistanceReads.day_reachability()`) and
  the way home over it from `ReachabilityGrid`, in `tests/resistance_reads.gd` with the red arrow's
  tip and what stands under it): `steps` (the step table, touch-completion, a
  task activated the same day its mark is touched, the seeded dawn draws, an expiring step, a
  finished task shown by the world and the sabotage putting the city's masts out once she has
  walked away), `replacement` (an unseen mark moving to an alley she comes near), `alley_siting`
  (where a mark and its guard stand, asked of the director's public draws), `traps` (a task riding
  on a look-alike, and the robber or
  guard set on her from off screen), `placement_kinds` (the four placement kinds a perform step
  may use, each task's own site, a day built in its order), `arrow` (the red
  arrow: what it points at, chosen and swept by the director's ticks), `crossing` (day 9's door
  done by crossing it), `reach_marks`, `reach_contacts`, `reach_relocated` and `reach_narrow`
  (every mark and contact placed where she can reach it) and `sent_places` (whatever contact
  stands on days 6 to 13, a mark moved near her, a mast the arrow moves the contact to and a
  look-alike it rides onto: inside the ground drawn round her, with a way from home whose
  ground has drawn, or, for day 8's burnt building when no sidewalk below its door can be reached,
  on the facade with nothing asked).
- `test_destination_drawing.gd` — on every task day, the mark on offer draws its chalk and keeps
  its touched picture once read, and the task's destination draws none, untouched or done, while
  the red arrow ends on it.
- `test_blackout.gd` — the last night's blackout over the parts `Blackout` is handed (a map,
  buildings, signals, street lamps, the run's resistance and a fake event manager), no city built: nothing off
  without the sabotage or beside the station, every window, light, lamp and mast told off in one call
  past the distance, dark for as long as the sabotage stands and lit again on a retry, and the
  escape's blackout dark from its first frame. What the switched parts do dark is theirs:
  `test_traffic_light.gd` (a signal head in its dark picture), `test_traffic_signals.gd` (a dark junction
  left to the box rule), `test_fixture_sprite.gd` (a lamp's lit and dark pictures, its glass and light, and a kind with none) and
  `test_crowd_streets.gd` (the dark spine still carrying its traffic, on a real city and crowd).
- `test_street_lamps.gd` — whether the street lamps are lit and how strong their light is
  (`StreetLamps`): from which share of the day's light, how it grows to dusk, out with the power off,
  and said only on a change.
- `test_full_run_a.gd`, `_b.gd` and `_c.gd` — three seeds, one per part (`tests/full_run_rig.gd`), each
  played through all 14 days with the real City, EventManager and ResistanceDirector, each day started
  by the real DayDirector, with time actually advancing. This is the check
  that catches "day 12 throws", which no amount of unit coverage does.
- `test_events_start_clearance.gd` — no lethal row, a waiting charging dog included, stands inside its
  clearance of where she steps out, so no "!!" shows on her first frame: on a hand-drawn map for the
  dog, on a generated day 13 for the firefight and the roadblock (each phase of the dawn that can place
  a lethal row is handed her start), and over a few runs' days (`tests/day_starts.gd`, the one setup of
  a run's days that `tests/full_run_rig.gd` shares, each day started by the real DayDirector and read on
  its first frame).
- `test_resistance_traps.gd` — the guards and traps the resistance sets, including that the alley robber a
  chalk mark sets at dawn stays outside his clearance of where she steps out, on a door laid by hand
  where the doorstep rule alone lets him stand.

These are the places a bug is invisible until it ruins a run, so they are the places with
tests. Anything a screenshot would catch is checked with `tools/shot.sh` instead.

`tools/test.sh crowd balance` runs only the suites whose file name contains one of those words,
which is seconds rather than the whole run. A filtered run says `PARTIAL RUN` under its count,
because a partial pass that could be mistaken for a green build is worse than no filter at all —
a commit still rests on the unfiltered run.

**A rig that steps the parts is not running the whole.** Several suites walk the crowd by hand so
that a minute of traffic does not take a minute; what that skips is the frame *around* the agents,
which is where the traffic queue is resolved and the `TrafficIndex` emptied. `Crowd.step()` is that
tick, and it is what a rig calls — see the **verify** skill for what stepping only the
agents cost, in both time and truth.
