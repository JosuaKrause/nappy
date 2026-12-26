//! Replaces `src/run_config.gd`.

use crate::ChargerTiming;
use base::{CitySizes, GroundRule, Json, Vec2};

/// How long one section of the escape runs, on top of a real `DayController`'s own clock — each section is its
/// own day with a brief and a restart checkpoint of its own, and the player's answer was *"180s per section"*.
/// Stated on its own rather than reused from the ordinary day's length: the player asked that *"the escape
/// shouldn't be easy!"* (`docs/playtests/PLAYTEST-121.md`), so the escape does not grow when the ordinary day
/// does. Asked alongside the ordinary day's length and not yet answered whether it should grow too — open to
/// overturn.
pub const FINALE_LENGTH_SECONDS: f64 = 180.0;

/// The run's configuration: every developer flag and the page's query, resolved at boot and never changed
/// afterwards. Layer one, data and configuration: `main` resolves it (`at_boot()`), hands it to the observers
/// (`Telemetry`, `GameSave`, `VisitCounter`) and to the dev rigs, and hands the simulation the plain values it
/// needs out of it — a day's length, whether the clock stands still, whether a crowd is drawn — so nothing
/// below `main` reads a flag, the command line or the address bar.
///
/// **Immutable.** Every field is private and written once, by `parse()`, and nothing else writes one: no other
/// class may (`tools/check_field_reads.py` fails a write of another class's field under `src/`, an underscore
/// name included), and this one never does after `parse()`. What it hands out cannot reach it either: its
/// arrays are read-only and its words a copy. A test hands a component a config of its own by parsing the words
/// it wants (`RunConfig::parse(PackedStringArray(["--invincible"]), "", true)`), never by changing one.
///
/// **Read through its methods** (designing-classes, "Fields are not API"): one method a field, which keeps the
/// field's name when it holds a value and takes a new one when it answers yes or no, so a stored answer can
/// become a computed one with no reader changing. Every reader, `main` included, asks the methods under "What
/// it says" below. The class is the one value every reader is handed whole, rather than cut into a part per
/// reader, since the readers' needs overlap (a screenshot's path is the screenshot rig's and the scene
/// recipe's, a movie recording the rig lock's and the screenshot rig's) and several of its answers are derived
/// from more than one flag (`day_length_for()`, `rig_quit_seconds()`, `screenshot_rig()`), which a reader
/// handed plain values would derive again.
///
/// `DevFlags` is the parser and the flag manifest the shell tools read; what each flag means is its getter's
/// doc there.
#[derive(Clone, Debug)]
pub struct RunConfig {
    /// The words and the query this was parsed from, kept so `with_recipe()` can parse the same run again with
    /// a recipe on top, without asking the process or the page a second time. Starts as `PackedStringArray()`.
    given: f64,
    /// Starts as `false`.
    movie: bool,
    /// The `None` display server a headless run boots against: no window, so no player, and the run never
    /// touches the player's save (`GameSave::_uses_save()`). Read from the process at boot (`at_boot()`); a
    /// test that wants the saving of a windowed run parses `false`. Starts as `true`.
    headless: bool,
    /// A debug build: the gate on every command-line flag. Starts as `false`.
    debug_build: bool,
    /// `?debug=1` or `--debug`: the readout, and the gate on every release-safe query flag. Starts as `false`.
    readout_requested: bool,
    /// The release-safe bundle is open: a debug build, or a page that asked `?debug=1`. Starts as `false`.
    live_debug: bool,
    /// The page's query named one of the bundle's parameters while the bundle was open. Starts as `false`.
    web_debug_flag_used: bool,
    /// The page's query string as the browser gave it at boot, or "" off the web — for the few readers that
    /// parse a parameter of their own (`Telemetry`'s `?telemetry=1`, `WebDisplay`'s `?dpr=`). Starts as `""`.
    page_query: String,
    /// The command line on a debug build, or nothing: every dev flag given, as words. Every read is a copy,
    /// since a packed array is shared by reference and a reader's edit would otherwise reach every other
    /// reader. Starts as `PackedStringArray()`.
    active_args: f64,
    /// `--no-telemetry`, the player-facing opt-out, read on every build. Starts as `false`.
    no_telemetry: bool,
    /// Starts as `0`.
    seed_override: i64,
    /// Starts as `1`.
    day_override: i64,
    /// `-1.0` for "not given"; see `day_length_for()`. Starts as `-1.0`.
    day_length_override: f64,
    /// Starts as `1.0`.
    daylight: f64,
    /// Starts as `""`.
    parent_override: String,
    /// Starts as `false`.
    hard_mode_requested: bool,
    /// Starts as `0`.
    nerves_override: i64,
    /// `-1` for "not given"; see `tasks_override()`. Starts as `-1`.
    tasks_override: i64,
    /// Starts as `false`.
    invincible: bool,
    /// Starts as `false`.
    start_escape: bool,
    /// Starts as `""`.
    start_escape_at: String,
    /// Starts as `""`.
    ending_override: String,
    /// Starts as `""`.
    controls_word: String,
    /// Starts as `false`.
    no_save: bool,
    /// Starts as `false`.
    no_focus_pause: bool,
    /// Starts as `false`.
    title_requested: bool,
    /// Starts as `false`.
    no_title_requested: bool,
    /// `--touch`: the touch hardware question answers yes (`TouchInput::available()`). Starts as `false`.
    touch_forced: bool,
    /// `--steady-camera`: her camera looks from the tick's own place (`Stroller::use_a_steady_camera()`).
    /// Starts as `false`.
    steady_camera_forced: bool,
    /// `--web`: the quit question answers as the web export does (`QuitOption::available()`). Starts as
    /// `false`.
    web_preview: bool,
    /// `--lead-grows`: how far the camera's growing lead reaches, across the screen and down it
    /// (`Stroller::use_lead_growth()`).
    lead_growth: Vec2,
    /// Starts as `""`.
    spawn_target: String,
    /// Starts as `Vec2::new(-1.0, -1.0)`.
    meters_override: Vec2,
    /// `--chargers`' warning and radius factor, or `(-1, -1)`; see `charger_timing()`. Starts as
    /// `Vec2::new(-1.0, -1.0)`.
    charger_timing_override: Vec2,
    /// The sizes the run's city is laid out by and how a length up the screen counts beside one across it, and
    /// why the ones asked for are not the run's (`""` where they are, or none were).
    city_sizes: Option<CitySizes>,
    ground_rule: Option<GroundRule>,
    /// Starts as `""`.
    settings_refusal: String,
    /// Starts as `""`.
    forced_row: String,
    /// Starts as `0.0`.
    forced_interval: f64,
    /// Starts as `false`.
    pelican: bool,
    /// Starts as `false`.
    blackout_requested: bool,
    /// Starts as `false`.
    reloaded_requested: bool,
    /// `--escape-bag`: the bag the escape's city is drawn from (`DaySpec::ESCAPE_BAGS`). Starts as
    /// `day_spec::DEFAULT_ESCAPE_BAG`.
    escape_bag: String,
    /// `--building-flash-gap`: the least seconds between two flashes of the escape building's windows. Starts
    /// as `0.0`.
    building_flash_gap: f64,
    /// The validated `--skip` words; the four booleans below are the same set, read once.
    skip_words: Vec<String>,
    /// Starts as `false`.
    skip_events: bool,
    /// Starts as `false`.
    skip_crowd: bool,
    /// Starts as `false`.
    skip_shadows: bool,
    /// Starts as `false`.
    skip_motion: bool,
    /// Starts as `dev_flags::GROUND_MODE_DEFAULT`.
    ground_mode: f64,
    /// `--step-rate`: how much quicker the parent steps, sideways and up and down the screen. Starts as
    /// `Vec2::ONE`.
    step_rate: Vec2,
    layers_override: Vec<i64>,
    /// Starts as `false`.
    player_view_requested: bool,
    /// Starts as `false`.
    overview_requested: bool,
    /// Starts as `1.0`.
    zoom_override: f64,
    /// Starts as `""`.
    follow_target: String,
    /// Starts as `false`.
    spikes_requested: bool,
    /// Starts as `false`.
    frame_trace_requested: bool,
    /// Starts as `false`.
    frame_record_requested: bool,
    /// `--polygon-shadows`: every shadow the shadow page draws is drawn as a polygon instead. Starts as
    /// `false`.
    polygon_shadows_requested: bool,
    /// A rig rather than a person: a rig flag, a movie recording, or a scripted recipe. Starts as `false`.
    is_rig: bool,
    /// Godot's own movie writer is recording this run. Starts as `false`.
    recording: bool,
    route_targets: Vec<String>,
    /// Starts as `""`.
    screenshot_path: String,
    /// `--after`'s value, or `-1.0`. Starts as `-1.0`.
    rig_after: f64,
    /// Starts as `false`.
    quit_when_still_requested: bool,
    /// Starts as `1.0`.
    quit_when_still_seconds: f64,
    /// Starts as `-1.0`.
    zoom_out_seconds: f64,
    /// Starts as `0.0`.
    zoom_out_delay: f64,
    /// Starts as `""`.
    caption_text: String,
    /// Starts as `""`.
    title_card_text: String,
    /// Starts as `""`.
    recipe_path: String,
    /// Starts as `false`.
    recipe_scripted: bool,
    /// Starts as `false`.
    recipe_validate: bool,
    /// Starts as `""`.
    recipe_manifest_path: String,
    /// Starts as `""`.
    recipe_draft_path: String,
}

impl RunConfig {
    /// The configuration `args` and `query` describe on a build that is (`debug_build`) or is not a debug one,
    /// recorded by the movie writer or not, with a loaded recipe's data on top or `{}`, on a headless display
    /// server (the default: a test's run has no window) or a windowed one. Pure in its inputs: a test builds
    /// the run it wants by passing the words it would type.
    ///
    /// Where a caller has none of its own: `recording_movie` is `false`, `recipe_data` is `{}`,
    /// `headless_display` is `true`.
    pub fn parse(
        args: &[String],
        query: &str,
        debug_build: bool,
        recording_movie: bool,
        recipe_data: Option<&Json>,
        headless_display: bool,
    ) -> Self {
        todo!()
    }

    /// This run with a loaded recipe's data on top: the recipe's seed, day, escape part and parent in place of
    /// the flags' own. Parsed again from the same words and query, never from the process.
    pub fn with_recipe(&self, recipe_data: Option<&Json>) -> Self {
        todo!()
    }

    /// Whether this is a headless run: the `None` display server, so no player and no save.
    pub fn is_headless(&self) -> bool {
        self.headless
    }

    /// Whether this is a debug build, the gate on every command-line flag.
    pub fn is_debug_build(&self) -> bool {
        self.debug_build
    }

    /// Whether `?debug=1` or `--debug` asked for the readout.
    pub fn asks_for_the_readout(&self) -> bool {
        self.readout_requested
    }

    /// Whether the release-safe bundle of query flags is open.
    pub fn is_live_debug(&self) -> bool {
        self.live_debug
    }

    /// Whether the page's query named one of the open bundle's parameters.
    pub fn used_a_web_debug_flag(&self) -> bool {
        self.web_debug_flag_used
    }

    /// The page's query string as the browser gave it at boot, `""` off the web.
    pub fn page_query_string(&self) -> String {
        self.page_query.clone()
    }

    /// Every dev flag given on a debug build, as words (a copy, so a reader's edit reaches no other reader), or
    /// nothing.
    pub fn dev_flag_words(&self) -> Vec<String> {
        todo!()
    }

    /// Whether `--no-telemetry` was given: the player's own opt-out of the run log, on every build.
    pub fn refuses_telemetry(&self) -> bool {
        self.no_telemetry
    }

    /// `--seed`'s value, or `0` for the run's own seed.
    pub fn seed_override(&self) -> i64 {
        self.seed_override
    }

    /// The day `--day` starts on, clamped into the run, or `1`.
    pub fn day_override(&self) -> i64 {
        self.day_override
    }

    /// `--parent`'s word, or `""`.
    pub fn parent_override(&self) -> &str {
        &self.parent_override
    }

    /// Whether `--hard` begins the fresh run in hard mode.
    pub fn asks_for_hard_mode(&self) -> bool {
        self.hard_mode_requested
    }

    /// The nerves `--nerves` starts the run with, or `0` for the run's own.
    pub fn nerves_override(&self) -> i64 {
        self.nerves_override
    }

    /// The tasks of the resistance `--tasks` starts the run with (0 to 8), or `-1` for the run's own.
    pub fn tasks_override(&self) -> i64 {
        self.tasks_override
    }

    /// The share of its light a day starts with, `1.0` but for `--daylight`.
    pub fn daylight(&self) -> f64 {
        self.daylight
    }

    /// Whether `--invincible` was given.
    pub fn is_invincible(&self) -> bool {
        self.invincible
    }

    /// Whether `--start-escape` (or a recipe of kind `escape`) starts the boot in the escape.
    pub fn starts_in_the_escape(&self) -> bool {
        self.start_escape
    }

    /// `--start-escape`'s raw word, the building part it starts at, or `""`.
    pub fn start_escape_at(&self) -> &str {
        &self.start_escape_at
    }

    /// `--ending`'s raw word, or `""`.
    pub fn ending_override(&self) -> &str {
        &self.ending_override
    }

    /// `--controls`'s raw word, or `""`.
    pub fn controls_word(&self) -> &str {
        &self.controls_word
    }

    /// Whether `--no-save` was given.
    pub fn refuses_saving(&self) -> bool {
        self.no_save
    }

    /// Whether `--no-focus-pause` (or `--screenshot`, which implies it) turns off the pause the window losing
    /// focus opens.
    pub fn skips_the_focus_pause(&self) -> bool {
        self.no_focus_pause
    }

    /// Whether `--touch` forces the touch controls.
    pub fn forces_touch(&self) -> bool {
        self.touch_forced
    }

    /// How much further her camera leads the longer she keeps going one way, in px: across the screen, and down
    /// it (`--lead-grows`; none where both are 0).
    pub fn lead_growth(&self) -> Vec2 {
        self.lead_growth
    }

    /// Whether `--steady-camera` asks for her camera to look from the tick's own place on a screen too; `main`
    /// answers the question with the platform (no screen drawn) and this.
    pub fn forces_steady_camera(&self) -> bool {
        self.steady_camera_forced
    }

    /// Whether `--web` previews the web shape from a desktop debug build.
    pub fn previews_the_web(&self) -> bool {
        self.web_preview
    }

    /// `--spawn`'s raw target word, where she starts on the boot's first walk from her doorstep, or `""`.
    pub fn spawn_target(&self) -> &str {
        &self.spawn_target
    }

    /// The baby's bars `--meters` sets once the day runs (sleepiness, excitement), or `(-1, -1)`.
    pub fn meters_override(&self) -> Vec2 {
        self.meters_override
    }

    /// **How this run plays every charger's warning and notice**: `--chargers`' (or `?chargers=`'s), or the
    /// shipped timing (`EventCatalogue::shipped_charger_timing()`). `main` builds the run's catalogue from it
    /// at boot (`EventCatalogue::of_run()`) and hands that down.
    pub fn charger_timing(&self) -> ChargerTiming {
        todo!()
    }

    /// **The sizes this run's city is laid out by** (`--block`, `--tile`, `--streets-up`, `--streets-across`,
    /// `--house-rows`, `--archways`, `--roof-reach`), each one not given the game's own. `main` builds the
    /// run's lattice of them, which everything else is handed.
    pub fn city_sizes(&self) -> &CitySizes {
        todo!()
    }

    /// **How a length up the screen counts beside one across it in this run** (`--up-the-screen`), or the
    /// shipped rule. `main` builds the run's lattice with it and hands it to the building's map, and whoever
    /// moves asks the map it is on.
    pub fn ground_rule(&self) -> &GroundRule {
        todo!()
    }

    /// Why the settings asked for are not the run's, in one line, or `""` where they are.
    pub fn settings_refusal(&self) -> &str {
        &self.settings_refusal
    }

    /// Each setting the run is not on the game's own of, in the words its flag takes, for the readout and the
    /// run log: none where it is on the game's own altogether.
    pub fn settings_in_words(&self) -> Vec<String> {
        todo!()
    }

    /// The row `--force` sends, or `""`.
    pub fn forced_row(&self) -> &str {
        &self.forced_row
    }

    /// The seconds `--force` waits between two forced rows.
    pub fn forced_interval(&self) -> f64 {
        self.forced_interval
    }

    /// Whether `--pelican` draws every cyclist the day sends as the pelican.
    pub fn draws_cyclists_as_the_pelican(&self) -> bool {
        self.pelican
    }

    /// Whether `--blackout` stands in for the last night's sabotage, for the blackout alone.
    pub fn asks_for_the_blackout(&self) -> bool {
        self.blackout_requested
    }

    /// Whether `--reloaded` marks the run as resumed from a save written mid-walk.
    pub fn asks_for_a_reloaded_run(&self) -> bool {
        self.reloaded_requested
    }

    /// The validated `--skip` words, read-only.
    pub fn skip_words(&self) -> &[String] {
        &self.skip_words
    }

    /// Whether `--skip events` leaves the events out.
    pub fn leaves_out_the_events(&self) -> bool {
        self.skip_events
    }

    /// Whether `--skip crowd` leaves the crowd out.
    pub fn leaves_out_the_crowd(&self) -> bool {
        self.skip_crowd
    }

    /// Whether `--skip shadows` leaves the buildings' shadows out.
    pub fn leaves_out_the_shadows(&self) -> bool {
        self.skip_shadows
    }

    /// Whether `--skip motion` leaves the crowd standing still.
    pub fn leaves_out_the_motion(&self) -> bool {
        self.skip_motion
    }

    /// The bag `--escape-bag` names for the escape's city, `DaySpec::DEFAULT_ESCAPE_BAG` when none is given: a
    /// name `DaySpec::for_section()` takes.
    pub fn escape_bag(&self) -> &str {
        &self.escape_bag
    }

    /// The least gap `--building-flash-gap` asks between two flashes of the escape building's windows, in
    /// seconds, `0` for none when it is not given.
    pub fn building_flash_gap(&self) -> f64 {
        self.building_flash_gap
    }

    /// The city's ground mode `--ground-mode` names (`DevFlags::GROUND_MODE_DEFAULT` when none is given), as
    /// the number `SceneryGround::Mode` takes.
    pub fn ground_mode(&self) -> i64 {
        todo!()
    }

    /// How many times as quickly the parent steps as their own legs ask, walking with the stroller: sideways
    /// (x) and up and down the screen (y), as `--step-rate` or `?steprate=` says, or once for both.
    pub fn step_rate(&self) -> Vec2 {
        self.step_rate
    }

    /// The overlays `--layers` starts on, read-only; empty when none was given.
    pub fn layers_override(&self) -> &[i64] {
        &self.layers_override
    }

    /// Whether `--player-view` asked for the frame a player sees.
    pub fn asks_for_the_player_view(&self) -> bool {
        self.player_view_requested
    }

    /// Whether `--overview` frames the whole city at once.
    pub fn asks_for_the_overview(&self) -> bool {
        self.overview_requested
    }

    /// The camera's zoom `--zoom` asks for, or `1.0`.
    pub fn zoom_override(&self) -> f64 {
        self.zoom_override
    }

    /// The event id `--follow` has the camera follow, or `""`.
    pub fn follow_target(&self) -> &str {
        &self.follow_target
    }

    /// Whether `--spikes` asked for the run log's `spike` line and the frame graph.
    pub fn asks_for_spikes(&self) -> bool {
        self.spikes_requested
    }

    /// Whether `--frame-trace` asked for the frame trace.
    pub fn asks_for_a_frame_trace(&self) -> bool {
        self.frame_trace_requested
    }

    /// Whether `--frame-record` asked for the per-system frame record.
    pub fn asks_for_a_frame_record(&self) -> bool {
        self.frame_record_requested
    }

    /// Whether `--polygon-shadows` asked for every shadow the shadow page draws to be drawn as a polygon inside
    /// its object's own drawing.
    pub fn draws_shadows_as_polygons(&self) -> bool {
        self.polygon_shadows_requested
    }

    /// Whether this run is a rig rather than a person at the keyboard: a rig flag, a movie recording or a
    /// scripted recipe.
    pub fn runs_as_a_rig(&self) -> bool {
        self.is_rig
    }

    /// Whether Godot's own movie writer is recording this run.
    pub fn records_a_movie(&self) -> bool {
        self.recording
    }

    /// The `--route` targets the route rig walks, read-only; empty when none was given.
    pub fn route_targets(&self) -> &[String] {
        &self.route_targets
    }

    /// Where `--screenshot` saves its picture, or `""`.
    pub fn screenshot_path(&self) -> &str {
        &self.screenshot_path
    }

    /// `--after`'s value in seconds, or `-1.0` when not given.
    pub fn rig_after(&self) -> f64 {
        self.rig_after
    }

    /// Whether `--quit-when-still` is given at all, which is whether the still watch is built.
    pub fn quits_when_still(&self) -> bool {
        self.quit_when_still_requested
    }

    /// How long she stands still before `--quit-when-still` quits, in seconds.
    pub fn quit_when_still_seconds(&self) -> f64 {
        self.quit_when_still_seconds
    }

    /// How long `--zoom-out` takes to pull the camera out, in seconds, or `-1.0` for no zoom-out.
    pub fn zoom_out_seconds(&self) -> f64 {
        self.zoom_out_seconds
    }

    /// How long the zoom-out waits before it starts, in seconds.
    pub fn zoom_out_delay(&self) -> f64 {
        self.zoom_out_delay
    }

    /// `--caption`'s text, or `""`.
    pub fn caption_text(&self) -> &str {
        &self.caption_text
    }

    /// `--title-card`'s text, or `""`.
    pub fn title_card_text(&self) -> &str {
        &self.title_card_text
    }

    /// `--recipe`'s path, or `""` for none.
    pub fn recipe_path(&self) -> &str {
        &self.recipe_path
    }

    /// Whether `--recipe-mode scripted` has the recipe play itself, as a rig.
    pub fn plays_the_recipe_scripted(&self) -> bool {
        self.recipe_scripted
    }

    /// Whether `--recipe-validate` quits once the recipe is installed and its manifest written.
    pub fn validates_the_recipe(&self) -> bool {
        self.recipe_validate
    }

    /// Where `--recipe-manifest` writes the recipe's manifest, or `""`.
    pub fn recipe_manifest_path(&self) -> &str {
        &self.recipe_manifest_path
    }

    /// Where `--recipe-draft` writes a drafted recipe, or `""` for none.
    pub fn recipe_draft_path(&self) -> &str {
        &self.recipe_draft_path
    }

    /// How long day `day` runs: `--day-length` when given, else the day's own (`tuning::day_length()`). The one
    /// place a day's length is decided, handed to the day as a plain number.
    pub fn day_length_for(&self, day: i64) -> f64 {
        todo!()
    }

    /// How long one escape section runs: a day's own clock, compressed by `--day-length` exactly as a day is,
    /// since each section is a day.
    pub fn escape_section_length(&self) -> f64 {
        todo!()
    }

    /// Seconds until a rig quits itself: `--after` when given, else the length of the day it plays.
    pub fn rig_quit_seconds(&self) -> f64 {
        todo!()
    }

    /// Whether `AutoScreenshot` has a capture or a timed run to drive: a `--screenshot` path, or a frame trace,
    /// a frame record or a movie recording bounded by `--after`.
    pub fn screenshot_rig(&self) -> bool {
        todo!()
    }

    /// Whether the boot goes straight into the day rather than opening the title: a recipe, which is one
    /// authored day, or a rig photographing or driving that day, unless `--title` asks for the title itself. A
    /// `--route` walk is one: the rig steers only while the day is running, and a title in front of it would
    /// leave the run standing there until its wall-clock limit.
    pub fn skips_the_title(&self) -> bool {
        todo!()
    }

    /// Whether the boot warms the canvas shaders before the first frame. A recipe does not: its scene is
    /// installed and begun in the boot's own frame, with no awaited frame before it.
    pub fn warms_the_canvas_shaders(&self) -> bool {
        todo!()
    }
}
