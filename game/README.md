# The new game in Rust

The game written again without Godot, in place of the one in `src/`. `/rc/` plays it, and the address itself does
once `tools/root-release.txt` names a release of it. The Godot game reads none of it: `.gdignore` keeps Godot out.

## How it is laid out

- **The contracts** are five crates, each naming only those before it: `base`, `rows`, `facts`, `ports`, `paint`
  (`paint` does not name `ports`).
- **Every other crate is a part.** It names contracts and no other part, in its code and in its tests, so that it is
  written and tested alone. `the-game`, the root, puts the parts together, and what plays the whole game
  (`rigs`, `scene-recipes`, `runner-and-comparer`) names it.
- **`the-callers`** is no part: in its `tests/` stand the calls of the old scripts against the contracts, written before
  the parts were. A change of a contract may give a line of it another name and takes none out.
- What a crate holds is the first line of its `src/lib.rs`. All of them list all five contracts, so that nobody has
  to edit a manifest to use one.
- A crate from outside stands in `Cargo.toml` in one version, and one crate alone may name it: `libm` and `indexmap`
  are `base`'s, `wasm-bindgen`, `js-sys` and `web-sys` the `shell`'s.
- **What meets each name** one part of the old game takes from another is a line of `contracts.tsv`, and which part
  answers for which old script a line of `parts-of-the-old-game.tsv`. **What meets each call**, every function, field
  and signal one part asks of another, is a line of the three lists in `calls/`: a head, or why nobody asks it any
  more. `tools/game_contracts.py` holds all of them to the old scripts and to the contracts' source. **A part that
  needs one more head adds it to the contract with its line here**, names it in the architecture questions and checks
  the whole workspace (`tools/game.sh check` without a name). A head that is there is changed or taken away only where
  the brief says so.
- **The order of a step** is one list, `ports::CITY_STEP`, and what of a step is compared with the old game another,
  `ports::fingerprint`.

## How it is checked

```sh
tools/game.sh check            # format, names, clippy, all tests
tools/game.sh check crowd      # the same for one crate
tools/game.sh test crowd       # its tests alone
tools/cost-table.sh --check    # docs/COSTS.md, what each event costs, held to the rows (crate rigs)
tools/game.sh placements       # how many of each row each day places over 18 cities; takes minutes
```

The game played and photographed:

```sh
tools/game.sh serve --open                                  # builds what is stale, serves it, opens the browser
tools/game.sh serve --day 6 --seed 4711 --invincible        # the old game's flags, as words of the address
tools/game.sh shot door.webp 4 --seed 4242 --walk 2s3e      # one still from a headless Chrome
tools/game.sh burst turn 3 --from 1 --seed 4242 --walk 2s3e # a folder of pictures, which tools/clip.sh makes a clip of
```

A new run draws a city of its own. `shot`, `burst`, `look.mjs`, `try.mjs` and `kept.mjs` play city 4242 where none is
named, so that two runs of one can be laid beside each other. `serve`, `shot` and `burst` build the page where its code,
its pictures or the words it is built from (below) have changed (`--no-build` takes it as it is), and serve a copy of it
to this machine alone. `--help` of each lists the flags it takes; one the page does not act on yet is refused.

**`shot` and `burst` step the page; they do not time it.** The browser that takes the pictures puts a few lines into the
page before its own scripts run (`crates/the-game/page/stepped.mjs`): no picture comes but the one asked for, and the
page's clock goes on by a sixtieth of a second with each, so every second one has a step. A sheet that is still on its
way is waited for with the clock standing. So the same words give the same pictures, to the byte where the processor
draws, and a slow machine only takes longer. The page holds no code for it, and a published one cannot be asked for it.
`burst.json` names the step of each picture. **The old game's picture of the same moment** is
`tools/shot.sh --exact` with the same seconds and flags; where it takes `--spawn`, its run log names the tile she starts
on, and `tile=X,Y` puts her there on the page.

**What a Mac needs for them**, beside git:

- uv: `brew install uv`
- Node: `brew install node` (22 or later for `shot` and `burst`)
- Apple's command line tools, for their linker: `xcode-select --install`
- for `shot` and `burst` alone, Chrome: `brew install --cask google-chrome`

The first start needs the network: it fetches Rust, its crates and Python, about 1 GB on disk.

The page's own scripts, and the shell tried out alone:

```sh
tools/game.sh page                                                 # into game/target/page/game
node game/crates/the-game/page/look.mjs --browser /path/to/chrome --slow --picture door.png  # walks, a still, the start's seconds
node game/crates/the-game/page/kept.mjs --browser /path/to/chrome  # closes it and opens it again: the run is kept
tools/game.sh page one_box                                         # into game/target/page/one_box
node game/crates/shell/page/check.mjs --browser /path/to/chrome    # plays it and says what does not hold
```

`page` bakes the sheets without Godot and lays them beside the program, packed, with the table of the pictures
(`tools/page-files.py`). There every file but `index.html` lies under a name that carries what is in it, which
`index.html` says and the shell looks up, so that a browser never lays the files of two versions beside each other; the
game asks by the plain names. The page takes the old game's flags as words of its address
(`?seed=4711&daylight=0.1&controls=joystick`; without a seed each new run draws its city), `at=700,1000` puts her down at that place of
the ground, and `tile=97,107` in the middle of a tile, as the old game's log names a place; a place off the ground is
none, and a published page takes neither. `starttimes=1` shows the
seconds of its start and saves them as a file, as on the old game's page (`docs/TELEMETRY.md`).
**What the page is built from is handed to the compiler**: the version in `NAPPY_BUILD`, the short commit in
`NAPPY_COMMIT` and where it is published in `NAPPY_CHANNEL`, `release` or `rc`; a channel of another name stops the
build. The version heads a log, and a whole commit handed in as either word is cut to its first seven characters. A
page of either channel shows the version on its title and no line that calls it a first look. The candidate has the
links "Save the figures" and "Save the log" over the picture's lower left, since it is there to be tried; the release
has them only under `?debug=1`. A page that has them shows them on the title and in the pause, not while she walks or
over any other screen. Where the game has stopped on a fault they are put away, since a stopped game hands no file
over, and the page's sentence says that the log can be saved on the title. Either channel is built only while `THE_NEW_GAME_HAS_TAKEN_OVER` (`crates/base/src/build_info.rs`) is set.

The page built with no channel is a debug build, which a published one is not. On it the number keys, `M` and
`?layers=1,4,map` show the debug view, `P` and `B` keep pictures (these keys and words the page built as `rc` has too, asked
with `?debug=1`: `/rc/?debug=1&layers=map` is the day's map on a phone),
`?framerecord=1` keeps a record of what each picture cost (`docs/TELEMETRY.md`, "The debug view"). `?frame-trace=1` keeps the bare
time between any two pictures while she walks, and the same link saves it in the record's place. `?force=cyclist,5` sends
that row to her every five seconds, and `?pelican=1` draws every rider as the pelican.
**There a run is kept at the plain address alone**: any word behind the `?` makes it a day tried out, which neither reads nor
writes the save. A published page keeps its run whatever stands there, but for a word that `?debug=1` opens.

`check` runs no browser. CI's job `page` builds both pages, holds the game's page to what
`game/crates/the-game/page/try.mjs` says (run it as `look.mjs` above, with `--browser`), runs `kept.mjs` on it and
plays the shell's try-out page with `check.mjs`; the skill **verify** says what that holds and what it does not. wasm-bindgen, which makes the page of what the compiler
wrote, is installed as Rust is, by `page-tools.sha256`. **The root starts the page from its `main`**, with
`shell::run`: the browser calls a `main` by itself, and so no crate but the shell needs a word of wasm-bindgen's.

It installs the one Rust of `rust-toolchain.sha256` on first use, outside the repository, and no setting of the
machine's own Rust or Cargo takes part. What it holds a crate to:

| Not allowed | But in | Caught by |
|---|---|---|
| naming another part, a later contract, a crate from outside | see above | `tools/lib_game_crates.py` |
| a key or table of a `Cargo.toml` the check does not know; a file that sets a tool, or a link | nowhere | `tools/lib_game_crates.py` |
| `#[path]`, `include!`, and `include_str!` or `include_bytes!` of what is not the crate's own | nowhere | `tools/lib_game_crates.py` |
| `HashMap`, `HashSet`, `RandomState`: they differ from run to run | nowhere | clippy, `clippy.toml` |
| a float function whose last digit differs between machines (`sin`, `powi`, `to_radians`, ...) | `base` | clippy, `clippy.toml` |
| a machine's clock | `shell` | clippy, `clippy.toml` |
| unsafe code | nowhere | the compiler |
| a `pub` field beside a closed one | nowhere | clippy |
| a `pub` field on a struct that does not derive `Clone` | one whose every field is a borrow | `tools/lib_game_crates.py` |
| an `allow` of one of clippy's rules above | nowhere | the compiler; in `shell` `tools/lib_game_crates.py` |
| a read of a size the city is laid out by (a block, a sidewalk, a road, `tuning`'s): ask `lattice.sizes()` | `base`, where `CitySizes` reads them | the compiler: the constants are `pub(crate)` |
| shutting a street, or building a closure: ask the closure planner | the files of `RULES` | `tools/lib_game_crates.py` |
| a street lattice or the city's sizes made anew: take the lattice handed in | the root and the run's configuration | `tools/lib_game_crates.py` |
| a place turned into a tile, or a tile into a place, by a tile's size, and the grid of no map: ask `map.grid()` | the files of `RULES` | `tools/lib_game_crates.py` |
| a `static` that is written while the game runs, or a `thread_local!`: hand it in | the files of `RULES` | `tools/lib_game_crates.py` |
| a `pub` item that nothing outside tests names: delete it | the lines of `tools/game_test_only_members.txt` | `tools/lib_game_members.py` |

The rows of `RULES`, from the closures to the statics, stand at the end of `tools/lib_game_crates.py`: each names the
files that may, with why, a listed file that no longer does its thing or is gone fails too, and code under
`#[cfg(test)]` is not read.

A lint, a table of a manifest or a file that a crate needs and the check does not know is added to the lists at the top
of `tools/lib_game_crates.py`, in the pull request that needs it.

**Not held**: that one object never reads another's fields, where the fields are `pub(crate)` or the two types share a
module (review holds it), and a length asked of the map's ground rule. Nor, since the checks are there against a slip
and not against somebody who wants to get past them: a `pub`
that a macro is handed (`$v:vis`), a file read while a test runs, and which zero comes back from `max`, `min` and
`clamp` for `0.0` and `-0.0`, which Rust does not promise and a comparison to the bit may meet.

`tools/test_game.sh` puts in one break of each kind and has the check name it. GitHub runs both on every commit of
`main` and on every pull request whose tests are asked for.
