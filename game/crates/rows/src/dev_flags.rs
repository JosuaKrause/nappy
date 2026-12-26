//! Replaces `src/dev/dev_flags.gd`.

use base::{Json, OrderedMap, Vec2};

/// The query parameter names `live_debug_requested()`'s bundle answers to, but for the settings a run is
/// started on, whose names are `_settings()`' alone (`_is_a_live_debug_name()`). `GameSave::_uses_save()` reads
/// `web_debug_flag_used()` against both, so a release page's visitor who typed one of these never touches the
/// save a real player's page shares, as against `?debug=1` alone, which opens the bundle without using any of
/// it.
const LIVE_DEBUG_QUERY_KEYS: &[&str] = &[
    "day",
    "invincible",
    "layers",
    "controls",
    "escape",
    "meters",
    "chargers",
    "daylength",
    "ending",
    "blackout",
    "escapebag",
    "buildingflashgap",
    "groundmode",
    "framerecord",
    "polygonshadows",
    "steprate",
];

/// The words `--skip`/`?skip=` may name: one per measured cost a phone frame reading can rule out (M124's
/// desktop rows and M139's crowd motion). One place, so `_validate_skip_words()` and `RunConfig`'s four
/// booleans cannot spell the set differently.
const SKIP_KNOWN_WORDS: &[&str] = &["events", "crowd", "shadows", "motion"];

/// Short, so the same encounter is seen several times without walking a day for each, and long enough that two
/// are never on screen together: a `cyclist` is warned for a second, reaches her under a second later at
/// 257px/s and is out of sight a second or so after that.
const FORCED_INTERVAL_DEFAULT: f64 = 6.0;

/// The least and the most `--step-rate` takes: past them it is no walk.
const STEP_RATE_LEAST: f64 = 0.25;

const STEP_RATE_MOST: f64 = 4.0;

pub const GROUND_MODE_DEFAULT: i64 = 2;

const QUIT_WHEN_STILL_DEFAULT: f64 = 1.0;

/// The most tasks of the resistance `--tasks` can start the run with: the eight that earn progress, on days 6
/// to 13.
pub const MOST_TASKS: i64 = 8;

/// PLAYTEST-133: "since those are godot apps that launch in my view it could be that accidentally pressed a
/// button maybe? since it takes the focus away from what I'm doing every time" — and, on the same fix, "will it
/// also prevent godot windows from staying open indefinitely?" `main.gd` reads `RunConfig::runs_as_a_rig()`
/// once, at boot, to strip its own window's focus, gate out real input and start the wall-clock quit timer
/// below; `tools/shot.sh` and `tools/run.sh` read the identical `RIG_FLAGS` list (the marker block above) to
/// decide the same three things on the shell side. The `RIG_FLAGS` list above, spelled out for GDScript, which
/// has no reader for its own file's doc comments; kept in step with that block by hand.
const RIG_FLAGS: &[&str] = &[
    "--screenshot",
    "--walk",
    "--flee",
    "--press",
    "--tap",
    "--route",
];

/// The margin added to a rig's own known script length, and the hard ceiling neither may push the deadline past
/// — a full day (`tuning::DAY_LENGTH_SECONDS`, 210s) plus this margin is 225s, so 240s leaves headroom without
/// extending a short rig's wait needlessly. Read by `tools/lib_dev_flags.sh` out of the `RIG_QUIT_SECONDS`
/// marker block above.
pub const RIG_QUIT_MARGIN_SECONDS: f64 = 15.0;

pub const RIG_QUIT_CEILING_SECONDS: f64 = 240.0;

/// The parser behind `RunConfig`: every developer flag, read from a command line and a page query handed in,
/// never from the process itself. `RunConfig::at_boot()` builds one of these, from the real command line and
/// the page's query (`page_query()`), and keeps the answers; nothing else in the game constructs one or asks
/// the process for a flag.
///
/// **The command-line half answers only on a debug build.** `debug_build` is false for an exported release
/// template, which is what `tools/export-web.sh` produces, so every getter here answers "not given" there
/// whatever the command line says: a public build cannot be made to jump to a day or write a screenshot by
/// flags nobody documented for a player. Two smaller sets answer to a release page too, behind its own
/// `?debug=1` (`readout_requested()`): the readout itself with `?skip=` and `?seed=`, and the bundle
/// `live_debug_requested()` opens, the flags that choose where a run starts or how it is drawn and never one
/// that drives input or takes a picture (M193, the live page's ?debug=1 reaches the debug flags).
///
/// **`--no-telemetry` answers on every build.** It is a documented player-facing opt-out (see
/// docs/TELEMETRY.md), not developer furniture, so `no_telemetry()` reads the ungated command line.
/// `AutoScreenshot::from_config()` parses `--screenshot`, `--after`, `--walk`, `--smooth-walk`, `--flee`,
/// `--press` and `--tap` itself, from the gated words this hands it.
///
/// **The table below is the one manifest of the whole surface, even the half parsed elsewhere.** `tools/run.sh`
/// and `tools/shot.sh` forward whatever a caller gives them straight to the game as a dev flag (see the
/// **cli-tools** skill), so they reject a typo before spending a Godot launch on it, reading this table out of
/// this file the way `tools/lib_dev_flags.sh` does. Each row is `<flag> <arity>`: arity is the exact count of
/// words the flag always consumes, `?` marks one more consumed only when it looks like a number, `w?` marks one
/// more consumed only when it does not itself start with `--` (`--start-escape`'s own target word), and `*`
/// marks a flag that may repeat (`--press` only, two words each time). A flag the game reads without a row here
/// is invisible to the shell tools and rejected by them as unknown.
///
/// DEV_FLAG_TABLE --seed          1 --day           1 --day-length    1 --daylight      1 --meters        2
/// --chargers      2 --block         1 --tile          1 --streets-up    1 --streets-across 1 --house-rows    1
/// --archways      1 --roof-reach    1 --up-the-screen 2 --step-rate     2 --spawn         1 --follow        1
/// --route         1 --force         1? --pelican       0 --overview      0 --zoom          1 --start-escape
/// 0w? --blackout      0 --escape-bag    1 --building-flash-gap 1 --ground-mode   1 --ending        1
/// --reloaded      0 --controls      1 --layers        1 --debug         0 --skip          1 --invincible    0
/// --no-focus-pause 0 --no-save       0 --spikes        0 --frame-trace   0 --frame-record  0 --polygon-shadows
/// 0 --no-telemetry  0 --screenshot    1 --after         1 --walk          1 --smooth-walk   0 --flee
/// 0? --press         2* --tap           2 --touch         0 --steady-camera 0 --lead-grows    1? --web
/// 0 --title         0 --no-title      0 --quit-when-still 0? --player-view   0 --parent        1 --hard
/// 0 --nerves        1 --tasks         1 --zoom-out      1? --caption       1 --title-card    1 --recipe
/// 1 --recipe-mode   1 --recipe-validate 0 --recipe-manifest 1 --recipe-draft  1 END_DEV_FLAG_TABLE
///
/// **What the value of a setting may be** (`_settings()`): after the flag the form of each value, its numbers'
/// least and most with the letter or comma that parts them, and then what it is, in words.
/// `tools/lib_dev_flags.sh` refuses a value of another form before Godot starts and prints the words in
/// `--help`. The numbers are the ones the game refuses by (`CitySizes::refusal()`, `GroundRule::LEAST`,
/// `lead_growth()`), and a number the flag takes only if one is there (`?` above) has its form after a slash,
/// which `tests/test_run_config.gd` holds these lines to.
///
/// DEV_FLAG_VALUES --block 10..14x10..14 a block in tiles, wide x deep, each way 10 to 14: 10x13 --tile
/// 28..48x28..48 a tile inside a block in px, wide x high, each way an even number, 28 to 48: 32x32
/// --streets-up 64..96,64..208 a sidewalk (64 to 96) and the road (64 to 208) of a street running up the
/// screen, in px: 80,128 --streets-across 64..96,64..208 a sidewalk (64 to 96) and the road (64 to 208) of a
/// street running across the screen, in px: 72,96 --house-rows 2..6 the fewest rows of tiles a building is
/// deep: 2, 4 or 6 --archways 1..2 the ways into a courtyard: 1 or 2 --roof-reach 0..32 how far a roof is drawn
/// over the sidewalk behind its building, in px, 0 to 32: 16 --up-the-screen 0.4..1 how fast she goes and how
/// far reaches go up and down the screen beside sideways, each from 0.4 to 1: 0.643 1 --lead-grows 0..125/0..45
/// how much further the camera leads her the longer she goes one way, in whole px across the screen, 0 to 125,
/// and down it if a second number is given, 0 to 45: 110 45 END_DEV_FLAG_VALUES
///
/// Which of the flags above mark a run as a **rig** rather than a person at the keyboard: the ones that supply
/// the input themselves. A run Godot's own movie writer records (`--write-movie`, which `tools/record.sh` and
/// `tools/trailer.sh` launch with) and a scripted scene recipe are rigs too, whatever their flags — see
/// `is_rig()`. `tools/lib_dev_flags.sh`'s own `rig_flag_present()` reads this exact block, so the shell's
/// decision to strip a window's focus, disable vsync, gate input and enforce the wall-clock limit names the
/// same set of flags the game locks real input out for; `RIG_FLAGS` below is the GDScript spelling of it. A
/// plain `tools/run.sh` session, with no flag on this list, is a person's and is untouched by any of it.
///
/// RIG_FLAGS --screenshot --walk --flee --press --tap --route END_RIG_FLAGS
///
/// The numbers `rig_quit_seconds_from()` below turns into a rig's own deadline, read by the same shell helper
/// (`tools/lib_dev_flags.sh`) so an external kill (`kill_grace` past the deadline) can never compute a shorter
/// wait than the deadline the game itself is timing against. See `rig_quit_seconds_from()`'s own doc for what
/// `margin` and `ceiling` mean. `kill_grace` is how long `tools/shot.sh`'s (and a rig-flagged `tools/run.sh`'s)
/// external kill waits past the deadline it computes with the same formula, before it decides the in-game timer
/// did not fire: generous enough that a slow atlas rebuild or a slow machine's boot never races it.
/// `movie_slowdown` is how many wall-clock seconds a recorded game second may take before `tools/record.sh` and
/// `tools/trailer.sh` kill Godot from outside. Under the movie writer the game counts its own deadline in game
/// seconds (`RigLock::_process()`), so a wall-clock limit is only the outside backstop for a process that
/// stopped running; this factor stretches the game-second deadline into one, generous against the slowest
/// measured recording (a frame-by-frame PNG at 60fps records a game second in about four).
///
/// RIG_QUIT_SECONDS margin 15.0 ceiling 240.0 kill_grace 15.0 movie_slowdown 10.0 END_RIG_QUIT_SECONDS
#[derive(Clone, Debug)]
pub struct DevFlags {
    /// The command line as given, every word, gated or not — read directly only for the flags that answer on a
    /// release build (`--debug`, `--skip`, `--no-telemetry`). Starts as `PackedStringArray()`.
    given: f64,
    /// The page's query string (`window.location.search`), or "" off the web. Starts as `""`.
    query: String,
    /// Whether this is a debug build, the gate on the command-line half. Starts as `false`.
    debug_build: bool,
    /// Whether Godot's own movie writer is recording this run (`OS.has_feature("movie")`). Starts as `false`.
    movie: bool,
    /// A loaded scene recipe's data, or `{}`. Its seed, day, escape part and parent stand in for the flags'
    /// own, since a recipe is a whole authored setup rather than a set of overrides.
    recipe: Option<Json>,
}

impl DevFlags {
    /// Where a caller has none of its own: `movie` is `false`, `recipe` is `{}`.
    pub fn new(
        args: &[String],
        query: &str,
        debug_build: bool,
        movie: bool,
        recipe: Option<&Json>,
    ) -> Self {
        todo!()
    }

    /// Whether the command-line half is readable at all: a debug build. A release build answers no flag of that
    /// half from anywhere, so the entry point to it stays what it is: run a debug build (2026-09-06, the
    /// player: "for dev you need it to be controllable from the getgo -- for release there should be no
    /// modifiers").
    pub fn enabled(&self) -> bool {
        self.debug_build
    }

    /// The command line, or nothing at all outside a debug build — the one choke point every gated getter below
    /// reads through, and what `RunConfig::dev_flag_words()` answers.
    pub fn active_args(&self) -> Vec<String> {
        todo!()
    }

    /// Whether the developer readout was asked for — `?debug=1` or `--debug`, read without `enabled()`'s gate.
    /// It shows the readout on a release page and gates every other release-safe query flag in turn: `?skip=`
    /// (`skip_words()`), `?seed=`'s positive integer (`seed_override()`), and the bundle
    /// `live_debug_requested()` opens. `Telemetry`'s own `?telemetry=1` is not part of any of this: it stays
    /// behind the debug build alone (docs/TELEMETRY.md), since a stranger's browser collecting a trace is a
    /// different question from a stranger's browser reading a day number back.
    pub fn readout_requested(&self) -> bool {
        todo!()
    }

    /// The gate for the release-safe bundle: the flags that choose where a run starts or how it is drawn
    /// (`day_override()`, `invincible()`, `layers_override()`, `controls_word()`, `start_escape()`,
    /// `meters_override()`, `charger_timing_override()`, `settings_asked()`, `step_rate()`,
    /// `day_length_override()`, `ending_override()`, `blackout_requested()`, `escape_bag()`,
    /// `building_flash_gap()`, `ground_mode()`, `frame_record_requested()`, `polygon_shadows_requested()`, and
    /// `WebDisplay`'s `?dpr=`) — never the input-driving or picture-taking half, and no file but the frame
    /// record's, which leaves only through the browser's download when the player taps its page button. Open on
    /// a debug build whatever the page says, and on a release page once `readout_requested()` holds, so a
    /// release page nobody asked `?debug=1` of reads exactly as an ordinary one.
    pub fn live_debug_requested(&self) -> bool {
        todo!()
    }

    /// Whether the page's query named one of `live_debug_requested()`'s parameters while the bundle is open, as
    /// against merely being allowed to. `false` on a release page nobody asked `?debug=1` of, and off the web.
    pub fn web_debug_flag_used(&self) -> bool {
        todo!()
    }

    /// `--no-telemetry`, the player-facing opt-out: read on every build. See the class doc.
    pub fn no_telemetry(&self) -> bool {
        todo!()
    }

    /// The validated `--skip`/`?skip=` words, read without `enabled()`'s gate but **honoured only while
    /// `readout_requested()` holds**, so a release page without the DEBUG MODE note never skips anything.
    /// `events` stops every `EventInstance` drawing, `crowd` every `CrowdAgent`, `shadows` the building
    /// shadows, and `motion` the crowd's own ticks; nothing else moves, so a frame reading differs from an
    /// ordinary run by the drawing and motion named and nothing more.
    pub fn skip_words(&self) -> Vec<String> {
        todo!()
    }

    /// `--seed N` regenerates a specific city, so a layout bug can be looked at twice: the command line is
    /// unbounded and unvalidated, and wins when present. Failing that, the page's own `?seed=N` fills in
    /// wherever `readout_requested()` holds, and only for a positive integer. `0` is "not given", which is also
    /// the game's own fresh seed per run. A recipe's seed wins over both.
    pub fn seed_override(&self) -> i64 {
        todo!()
    }

    /// `--day N` (or `?day=N` in the open bundle) starts on a later day, clamped into the run. `1` is the
    /// default. A recipe's own day wins.
    pub fn day_override(&self) -> i64 {
        todo!()
    }

    /// `--spawn <target>`, the raw word, or "". What a target means reads the live city's parts, so that lookup
    /// is `DevRig::for_spawn_target()`'s.
    pub fn spawn_target(&self) -> String {
        todo!()
    }

    /// `--follow <event id>`, the raw id, or "".
    pub fn follow_target(&self) -> String {
        todo!()
    }

    /// `--route mark,task,calm,home`, the ordered target words `RouteRig` walks to in turn, split on commas
    /// with nothing else validated: the live city decides what a word means, so an unknown one is `RouteRig`'s
    /// own warning. `[]` for an absent flag or an empty value: no rig. In the escape the building is walked by
    /// `BuildingWalker` (it presses the building's brief and walks her to the service exit), and the city by
    /// the rig, built with the city section, which presses that section's first brief itself: a run booted into
    /// the building follows on to a city exit.
    pub fn route_targets(&self) -> Vec<String> {
        todo!()
    }

    /// `--force <event id> [seconds]`, the raw id, or "". **The flag for checking one row rather than one
    /// city**: the director hands out that row and nothing else, refilled as fast as it is spent, every
    /// `forced_interval()` seconds. It bypasses `first_day` and the day's count of moments on purpose: the
    /// question is what the row does when it reaches her. `--seed` and `--day` still decide the city and the
    /// act, so everything around the row is the ordinary game.
    pub fn forced_row(&self) -> String {
        todo!()
    }

    /// Seconds between two forced rows — `--force`'s optional second word when it is a number, else
    /// `FORCED_INTERVAL_DEFAULT`, never below half a second.
    pub fn forced_interval(&self) -> f64 {
        todo!()
    }

    /// `--pelican`: every cyclist the day sends is drawn as the pelican, so the drawing can be looked at on
    /// demand. A picture only: the riders, their warnings and their fields are the run's own.
    pub fn pelican(&self) -> bool {
        todo!()
    }

    /// `--meters <sleepiness> <excitement>` (or `?meters=sleepiness,excitement` in the open bundle), clamped
    /// into range, or `(-1, -1)` for "not given". It only seeds `Baby`'s starting numbers.
    pub fn meters_override(&self) -> Vec2 {
        todo!()
    }

    /// `--chargers <warning> <reach>` (or `?chargers=warning,reach` in the open bundle): every charger warns
    /// for `warning` seconds and notices her within `reach` times the radius its row is written with, in place
    /// of the shipped timing (`ChargerTiming`, `EventCatalogue::shipped_charger_timing()`), so other numbers
    /// can be played on the released page without a rebuild (minty-dolphin #834). `(-1, -1)` for "not given".
    pub fn charger_timing_override(&self) -> Vec2 {
        todo!()
    }

    /// **The settings the run was asked to start on** (`_settings()`), each one's name to the words it was
    /// given, from `--block 10x13` or, in the open bundle, from `?block=10x13`; two words (`--up-the-screen
    /// 0.643 1`) are joined by a comma, as the page writes them. What the words mean and whether they are
    /// refused are for the object that holds the setting (`CitySizes::read()`, `GroundRule::read()`).
    pub fn settings_asked(&self) -> OrderedMap<String, String> {
        todo!()
    }

    /// `--step-rate <sideways> <up-and-down>` (or `?steprate=sideways,up-and-down` in the open bundle): how
    /// many times as quickly the parent steps as their own legs ask, walking with the stroller, going sideways
    /// and going up and down the screen (`PushingFigure::step_at()`), so other rates can be played without a
    /// rebuild (inbox #2514 and #2515). Only the drawing: nobody goes faster or slower for it. `(1, 1)` for
    /// "not given".
    pub fn step_rate(&self) -> Vec2 {
        todo!()
    }

    /// `--overview` frames the whole city at once.
    pub fn overview_requested(&self) -> bool {
        todo!()
    }

    /// `--blackout` (or `?blackout=1` in the open bundle) stands in for the last night's sabotage, for the
    /// blackout alone: `Blackout` goes dark the moment she is `Blackout::BLACKOUT_DISTANCE` from the power
    /// station, on whatever day is running. No task, ending or save sees a sabotage, which keeps it a way to
    /// photograph the moment rather than a way to reach the good ending.
    pub fn blackout_requested(&self) -> bool {
        todo!()
    }

    /// `--escape-bag A|B|C|D|E|F|G` (or `?escapebag=` in the open bundle): which of `DaySpec::ESCAPE_BAGS` the
    /// escape's city is drawn from, `DaySpec::DEFAULT_ESCAPE_BAG` when none is given. It chooses what stands on
    /// the escape's streets, to play the measured bags against each other.
    pub fn escape_bag(&self) -> String {
        todo!()
    }

    /// `--building-flash-gap S` (or `?buildingflashgap=S` in the open bundle): the least gap in seconds between
    /// two flashes of the escape building's windows, `0` (the default, and what a value that is not a number of
    /// at least zero answers) for none, the building's own timing. `0.4` is the gap the city's flashes keep
    /// (`FlashRhythm::LEAST_GAP`), so the two can be played side by side.
    pub fn building_flash_gap(&self) -> f64 {
        todo!()
    }

    /// `--lead-grows ACROSS [DOWN]`: how much further the camera leads her once she has kept going one way, in
    /// px, across the screen and down it (up it the lead keeps its share of the reach down). The game's own
    /// reach where the flag is not given, and its own reach down where only ACROSS is; `--lead-grows 0` leaves
    /// the growing lead out. Neither may be longer than the longest that keeps things from appearing in her
    /// view.
    pub fn lead_growth(&self) -> Vec2 {
        todo!()
    }

    /// `--ground-mode 1|2|3` (or `?groundmode=` in the open bundle): how a needed nearby ground region is
    /// scheduled, as `SceneryGround::Mode` numbers it — `1` every needed region whole in its frame under the
    /// soft budget, `2` (the default) at most one whole region a frame, `3` one region spread across frames
    /// (2026-10-03, tawny-stork; mode 2 the default after a phone test, inbox #510 in quiet-yak: "mode 2 felt
    /// to have the fewest stutters"). It chooses how the ground is drawn, not what is drawn.
    pub fn ground_mode(&self) -> i64 {
        todo!()
    }

    /// `--start-escape` (or `?escape=1` in the open bundle) skips the title and a day's city and starts `main`
    /// straight in the escape, whose two sections are days of their own: none of an ordinary day's rows from
    /// the event director (`DaySpec::director_sends()`) and no crowd. A recipe of kind `escape` does the same.
    pub fn start_escape(&self) -> bool {
        todo!()
    }

    /// `--start-escape`'s own optional word — `stairwell:left`, `stairwell:right`, `lobby`, `basement`,
    /// `floor:N` or `city` — so a rig or a person can start anywhere in the escape: the part words choose where
    /// in the building she starts, and `city` boots the escape's second section with no building built. "" for
    /// a bare flag (her own door on the top floor) or none; mapping the word onto a building part's name is
    /// `main._escape_part_for()`'s. Read only right after `--start-escape`, and never a word that starts with
    /// `--`, so the next flag is not swallowed.
    pub fn start_escape_at(&self) -> String {
        todo!()
    }

    /// `--day-length N` (or `?daylength=N` in the open bundle) compresses every day and every escape section to
    /// `N` seconds, so dusk and the timeout loss can be looked at without the whole three minutes. `-1.0` is
    /// "not given"; `RunConfig::day_length_for()` falls back to the day's own.
    pub fn day_length_override(&self) -> f64 {
        todo!()
    }

    /// `--daylight SHARE` starts a day with that share of its light and of its clock left, `1` at dawn and
    /// `0.05` near dusk, so that dusk can be looked at at once, with `--invincible` for as long as one likes.
    /// `1.0` is "not given"; a value that is no number over 0 and up to 1 is refused with a warning and read as
    /// that.
    pub fn daylight(&self) -> f64 {
        todo!()
    }

    /// `--zoom <factor>`: the gameplay camera's zoom relative to its normal one, so `0.5` shows twice as much
    /// of the world each way with everything else exactly as a player sees it. `1.0` is "not given".
    pub fn zoom_override(&self) -> f64 {
        todo!()
    }

    /// The bare parsing of a `--zoom` value. Anything that is not a positive number refuses the whole flag, a
    /// warning and the normal zoom, rather than being clamped into one: a capture at a zoom nobody asked for is
    /// a picture of the wrong thing that says nothing about it.
    pub fn parse_zoom(raw: &str) -> f64 {
        todo!()
    }

    /// `--ending bad|neutral|good` (or `?ending=` in the open bundle), the raw word, or "". Mapping it onto
    /// `game_enums::Ending` is `main._show_an_ending_for_a_rig()`'s. The screen is drawn over a day already
    /// running: it neither ends nor saves a run.
    pub fn ending_override(&self) -> String {
        todo!()
    }

    /// `--reloaded` marks the run as resumed from a save written mid-walk, as a real resume does
    /// (`RunFacts::note_a_reload_mid_day()`), so that `--ending` draws the screen with the line that says the
    /// run's total time is short. Command line only, and it neither writes nor reads a save.
    pub fn reloaded_requested(&self) -> bool {
        todo!()
    }

    /// `--controls joystick|joystick-left|joystick-right|tap` (or `?controls=` in the open bundle), the raw
    /// word, or "". `ControlsMode::from_word()` and `side_from_word()` say what it means.
    pub fn controls_word(&self) -> String {
        todo!()
    }

    /// `--layers 1,3` (or `?layers=1,3` in the open bundle): which of the debug layers start on, so a rig
    /// screenshot of a particular disagreement is reproducible without a keypress — `1`-`3` are `DebugLayers`'
    /// geometry, `5` the day's routes (`RouteLines`), `6` the spike view (`FrameGraph`) and `7` every live
    /// event's own route (`EventRouteLines`). `4`, the readout, defaults on already and is not part of this
    /// list.
    pub fn layers_override(&self) -> Vec<i64> {
        todo!()
    }

    /// `--invincible` (or `?invincible=1` in the open bundle): nothing ends the day but a win, the day clock
    /// stands still and nothing adds to the excitement meter, though decay may still run it down — so a capture
    /// waiting for a moment gets quiet held time rather than a flashing alarm and a darkening day (2026-09-11,
    /// the player: "when invincible the timer should never go down and excitement should never go up").
    /// `DayController::set_invincible()` and `Baby::freeze_excitement()` are the two places the run hands it
    /// to.
    pub fn invincible(&self) -> bool {
        todo!()
    }

    /// `--no-focus-pause` (or `?nofocuspause=1`, a debug web build only) turns off the pause the window losing
    /// focus opens — see `ReturnWindow` and `main._pause_on_focus_lost()`. **`--screenshot` implies it**: a
    /// screenshot rig's window opens behind whatever the operator is doing, so a game that paused on that would
    /// photograph the pause screen rather than the day it was asked to capture. Whether the game can be walked
    /// away from behind another window stays a developer question, so this is the debug build's alone, query
    /// included.
    pub fn no_focus_pause(&self) -> bool {
        todo!()
    }

    /// `--no-save` (or `?nosave=1`, a debug web build only): the flag whose whole job is to be *a* flag when no
    /// other is wanted, so a plain playtest session run from a shared checkout never touches `user://`'s real
    /// save. Every other dev flag already keeps a run off the save by being one — see `GameSave::_uses_save()`.
    pub fn no_save(&self) -> bool {
        todo!()
    }

    /// `--spikes` turns on the run log's own `spike` line — see `TelemetryObserver`. Off by default, since the
    /// line can be noisy (2026-09-14, the player: "make that toggleable separately though since it can be quite
    /// noisy"); honoured only while a run is being traced.
    pub fn spikes_requested(&self) -> bool {
        todo!()
    }

    /// `--frame-trace`: buffered post-draw measurements, available with the ordered run log disabled.
    pub fn frame_trace_requested(&self) -> bool {
        todo!()
    }

    /// `--frame-record` (or `?framerecord=1` in the open bundle): every frame's time by system for the last few
    /// minutes of play, slow frames marked, with a readout line naming the last slow frame's three largest
    /// costs; on the page a button saves the record through the browser's download, and on the desktop it is
    /// written on scene exit (see `FrameRecorder`).
    pub fn frame_record_requested(&self) -> bool {
        todo!()
    }

    /// `--polygon-shadows` (or `?polygonshadows=1` in the open bundle): every shadow that is drawn from the
    /// shadow page (hers, the pram's, the crowd's, the props', the signal heads', the closure causes', the
    /// cordon officers' and the events') is drawn the old way instead, as a filled polygon inside the object's
    /// own drawing (`GroundShape::shadow_outline()`), the long shadows rendered from models as the ovals under
    /// them. One build can then be read both ways on the same seed and stretch, a frame record each, which is
    /// how a phone says what the shadow page buys.
    pub fn polygon_shadows_requested(&self) -> bool {
        todo!()
    }

    /// `--quit-when-still` is present at all — whether `StillWatch` is built.
    pub fn quit_when_still_requested(&self) -> bool {
        todo!()
    }

    /// `--quit-when-still [seconds]`: how long she must stay within a few pixels of one spot, once armed,
    /// before `StillWatch` saves a picture and quits. About a second by default, the player's own phrase for it
    /// (2026-09-23: "if the player doesn't move for a second or so"); the optional value is read only when it
    /// is a number, so `--quit-when-still --seed 4242` does not swallow the next flag as a duration.
    pub fn quit_when_still_seconds(&self) -> f64 {
        todo!()
    }

    /// `--touch` answers the touch hardware question yes on a debug build (`TouchInput::available()`), so a
    /// touch-only screen can be photographed on a machine with no touchscreen.
    pub fn touch_forced(&self) -> bool {
        todo!()
    }

    /// `--steady-camera` has her camera look from the tick's own place instead of the eased, interpolated one a
    /// screen draws (`Stroller::use_a_steady_camera()`), so a window shows what a headless run plays.
    pub fn steady_camera_forced(&self) -> bool {
        todo!()
    }

    /// `--web` answers the quit question as the web export does (`QuitOption::available()`) on a debug build,
    /// so the hidden-`Q` shape can be looked at without exporting. It changes what a screen shows, never what
    /// quitting does.
    pub fn web_preview(&self) -> bool {
        todo!()
    }

    /// `--title` photographs the title screen; `--no-title` skips it for a run that drives nothing (a
    /// screenshot rig and a `--route` walk skip it without being asked).
    pub fn title_requested(&self) -> bool {
        todo!()
    }

    pub fn no_title_requested(&self) -> bool {
        todo!()
    }

    /// `--screenshot <path>`'s path, or "" — read by `RunConfig::screenshot_rig()` and `AutoScreenshot`, which
    /// owns the capture.
    pub fn screenshot_path(&self) -> String {
        todo!()
    }

    /// PLAYTEST-139: "the trailer will be a set of paths in pre determined seeds with fixed events so we can
    /// reproduce it easily" · "we shouldn't show something that will never be visible". `tools/record.sh`
    /// records any rig run through Godot's own movie writer, and `tools/trailer.sh` records every shot in
    /// `tools/trailer/shots.json` the same way, with the flags below beside the ones that already choose a
    /// seed, a day, a spawn and a walk. Whether Godot's own movie writer is recording this run
    /// (`--write-movie`, an engine flag rather than one of this table's): the game then advances exactly `1 /
    /// --fixed-fps` a frame however long a frame takes to save, so nobody can be playing it. A debug build's
    /// only, like every flag here.
    pub fn recording(&self) -> bool {
        todo!()
    }

    /// `--player-view` draws the frame a player sees: the release build's own HUD, and the developer readout
    /// off unless `--debug` asks for it.
    pub fn player_view_requested(&self) -> bool {
        todo!()
    }

    /// `--parent mother|father`: which presentation the run shows, instead of the roll `RunState::start_run()`
    /// makes from the seed. `""` for "not given"; an unknown word is refused with `push_warning` and treated
    /// the same, since a shot of the wrong parent that said nothing would be the one failure the shot list
    /// exists to rule out. A recipe's own parent wins.
    pub fn parent_override(&self) -> String {
        todo!()
    }

    /// `--hard`: the fresh run begins in hard mode, and the title's Hard Mode checkbox opens checked.
    pub fn hard_mode_requested(&self) -> bool {
        todo!()
    }

    /// `--nerves N`: the fresh run begins with `N` nerves instead of `tuning::STARTING_NERVES`, so a rig
    /// reaches what the last nerve does on the first loss. `0` for "not given".
    pub fn nerves_override(&self) -> i64 {
        todo!()
    }

    /// The bare parsing of a `--nerves` value: anything but a whole number from 1 to `tuning::STARTING_NERVES`
    /// is refused with `push_warning` and treated as "not given".
    pub fn parse_nerves(raw: &str) -> i64 {
        todo!()
    }

    /// `--tasks N`: the fresh run begins with `N` tasks of the resistance counted, so a late day can be looked
    /// at with any count. `-1` for "not given", since `0` is a count.
    pub fn tasks_override(&self) -> i64 {
        todo!()
    }

    /// The bare parsing of a `--tasks` value: anything but a whole number from 0 to `MOST_TASKS` is refused
    /// with `push_warning` and treated as "not given" (`-1`).
    pub fn parse_tasks(raw: &str) -> i64 {
        todo!()
    }

    /// `--zoom-out <seconds> [delay]` pulls the camera back from her to the whole city over `seconds`, after
    /// holding on her for `delay` — the trailer's last shot. `-1.0` for "not given"; a value that is not a
    /// positive number refuses the whole flag the way `parse_zoom()` refuses a malformed `--zoom`.
    /// `ZoomOutCamera` is what moves.
    pub fn zoom_out_seconds(&self) -> f64 {
        todo!()
    }

    /// `--zoom-out`'s optional second value: seconds held on her before the camera moves, read only when it is
    /// a number, so `--zoom-out 4 --seed 1` does not swallow the next flag.
    pub fn zoom_out_delay(&self) -> f64 {
        todo!()
    }

    /// `--caption <text>`: one line of on-screen text for a trailer shot, or "". See `TrailerText`.
    pub fn caption_text(&self) -> String {
        todo!()
    }

    /// `--title-card <text>`: the game's name, large and centred over the shot, or "".
    pub fn title_card_text(&self) -> String {
        todo!()
    }

    /// `--recipe <path>`: the authored scene to boot, or "".
    pub fn recipe_path(&self) -> String {
        todo!()
    }

    /// `--recipe-mode free|scripted`, `free` by default: a free-play recipe keeps real controls and no
    /// recording deadline; a scripted one plays itself and is a rig.
    pub fn recipe_mode(&self) -> String {
        todo!()
    }

    pub fn recipe_scripted(&self) -> bool {
        todo!()
    }

    /// `--recipe-validate`: quit once the recipe has been installed and its manifest written.
    pub fn recipe_validate(&self) -> bool {
        todo!()
    }

    /// `--recipe-manifest <path>`, where the recipe's manifest is written, or "".
    pub fn recipe_manifest_path(&self) -> String {
        todo!()
    }

    /// `--recipe-draft <path>`, where a drafted recipe is written, or "".
    pub fn recipe_draft_path(&self) -> String {
        todo!()
    }

    /// Whether this run is a rig rather than a person at the keyboard: a flag on `RIG_FLAGS`, a movie
    /// recording, or a scripted recipe.
    pub fn is_rig(&self) -> bool {
        todo!()
    }

    /// Pure: seconds until a rig quits itself. `after` is `--after`'s own value (a screenshot or timed-trace
    /// rig's wait, the common case) or `-1.0` for "not given"; `day_length` is the longest a rig with no such
    /// bound can run, the day it plays, since nothing else ends it sooner.
    pub fn rig_quit_seconds_from(after: f64, day_length: f64) -> f64 {
        todo!()
    }

    /// `--after`'s own value, or `-1.0` for "not given or not a number" — the sentinel
    /// `rig_quit_seconds_from()` reads as "fall back to the day's own length". `AutoScreenshot` waits this long
    /// before its capture, through `RunConfig::rig_after()`, or its own default when not given.
    pub fn rig_after(&self) -> f64 {
        todo!()
    }
}
