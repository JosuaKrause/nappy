//! The developer's debug view and the record of what a picture costs, joined to the page: which key turns which layer, what
//! each is drawn from, and when each of `frame_figures`'s mechanisms is asked.
//!
//! It only reads the play, so a day is the same with everything on and without. **Off, a picture asks the switches and nothing
//! else**, and a step keeps her way for the map alone: one distance compared.

mod frame_trace;

use self::frame_trace::KeptTrace;
use crate::front::{Stands, paper};
use crate::{City, Play};
use base::{Bucket, BuildInfo, Cell, DrawKind, FrameTiming, Json, NoFrameTiming, RunTrace};
use day_flow::{Mode, Moment};
use facts::{RouteTree, WorldMap as _};
use frame_figures::{
    Abroad, Bursts, CAPACITY, Counter, DayMap, DebugLayer, FrameWatch, GRAPH_AT, Graph, Ground,
    Ledger, MAP_KEY, Manifest, MapNow, Pictured, READOUT_TEXT, Readout, ReadoutNow, Shots,
    Switches, Timed, capture_context, draw_mode_note, draw_readout, view,
};
use paint::{DrawList, Drawn, Shape};
use ports::{Key, LiveEvents as _, Page, ScreenFit, ScreenInput, SolidThings};
use rows::RunConfig;
use rows::day_spec::World;
use shell::Figures;

/// How long a display shows a picture, in microseconds: a browser does not say it.
const DISPLAY_BUDGET: i64 = 16_667;
/// How wide the readout's column is and how large its letters, which the record's line has to fit.
const READOUT_WIDTH: f64 = 310.0;
const READOUT_LETTERS: f64 = 12.0;
/// The words of the page's link to the record.
pub(crate) const LINK: &str = "Save the frames";

/// When a key is pressed or a step is through, by the page's clock in milliseconds, and whether anything can be drawn.
#[derive(Clone, Copy, Debug)]
pub(crate) struct At {
    pub now: f64,
    pub can_draw: bool,
}

/// What a picture took of the card and of the page's time, for the readout.
#[derive(Clone, Copy, Debug)]
pub(crate) struct Took {
    /// The page's clock once it was drawn, in milliseconds.
    pub now: f64,
    /// Since the picture before.
    pub seconds: f64,
    /// All the work of the picture but its steps.
    pub work_ms: f64,
    /// Calls to the card, lines on the list, pictures laid.
    pub calls: usize,
    pub lines: usize,
    pub quads: usize,
}

pub(crate) struct DebugView {
    switches: Switches,
    readout: Readout,
    /// The readout's lines as they were made last.
    says: String,
    note: Option<String>,
    graph: Graph,
    map: DayMap,
    watch: FrameWatch,
    /// The record of every picture, where the address asks for one.
    record: Option<Ledger>,
    trace: Option<KeptTrace>,
    bursts: Bursts,
    shots: Shots,
    build: String,
    /// She walks in the city. The escape's building has no map: one left on is not drawn there and takes no tap.
    is_in_a_city: bool,
    /// Shift is held: she runs, and a key pressed meanwhile is still the developer's.
    is_shift_down: bool,
    /// Which screen stood in the last picture, and whether the run was in a walk.
    stood: Option<(Stands, bool)>,
    /// The day was over after the last step.
    was_over: bool,
    longest_step_ms: f64,
    /// The px the picture is drawn with.
    drawn: (i64, i64),
}

/// The page's milliseconds as the record's microseconds.
fn microseconds(milliseconds: f64) -> i64 {
    (milliseconds * 1000.0).round() as i64
}

/// The number of a layer's key.
fn number_of(key: Key) -> Option<u8> {
    let Key::Sign(sign) = key else { return None };
    let number = u8::try_from(sign.to_digit(10)?).ok()?;
    (1..=7).contains(&number).then_some(number)
}

/// A file's name for what the old game kept in the run's own folder: a browser saves no folder.
fn file_name(kept: &str) -> String {
    let name = kept.trim_start_matches("asked/").replace('/', "-");
    name.trim_end_matches(".png").to_owned()
}

impl DebugView {
    /// `opens_with_the_readout` where the address asks for it among the layers.
    pub fn new(config: &RunConfig, build: &BuildInfo, opens_with_the_readout: bool) -> Self {
        let mut switches = Switches::new(config, build);
        let build = build.text();
        if switches.writes_the_readout()
            && !opens_with_the_readout
            && !config.asks_for_the_readout()
        {
            // Whoever opens this page is a player until a key or a word of the address says otherwise.
            switches.start_without_the_readout();
        }
        let chargers = config.charger_timing();
        Self {
            note: switches.mode_note(&build, Some((chargers.warning(), chargers.notice(1.0)))),
            switches,
            readout: Readout::new(config, &build),
            says: String::new(),
            graph: Graph::default(),
            map: DayMap::default(),
            watch: FrameWatch::default(),
            record: config
                .asks_for_a_frame_record()
                .then(|| Ledger::new(CAPACITY, DISPLAY_BUDGET)),
            trace: config.asks_for_a_frame_trace().then(KeptTrace::default),
            bursts: Bursts::default(),
            shots: Shots::default(),
            build,
            is_in_a_city: false,
            is_shift_down: false,
            stood: None,
            was_over: false,
            longest_step_ms: 0.0,
            drawn: (0, 0),
        }
    }

    // ------------------------------------------------------------------------------------------- when a walk begins ---

    /// A day is planned and she stands where it begins, a next attempt's too.
    pub fn a_walk_begins(&mut self, play: &Play) {
        self.is_in_a_city = play.day().flow().spec().world_kind() == World::City;
        self.map.day_begins();
        self.was_over = false;
    }

    /// The run is over or thrown away. Its pictures' names are counted anew.
    pub fn a_run_ends(&mut self, now: f64, play: &mut Play, page: &mut dyn Page) {
        self.end_the_burst("run ended", now, play, page);
        self.shots.restart_names();
    }

    // -------------------------------------------------------------------------------------------------------- keys ---

    /// Takes a key of the developer's or a tap that puts the map away: true where nobody else hears of it. `is_heard`
    /// where the game hears presses at all.
    pub fn hears(
        &mut self,
        (input, is_heard): (&ScreenInput, bool),
        (fit, at): (ScreenFit, At),
        play: &mut Play,
        page: &mut dyn Page,
    ) -> bool {
        match *input {
            ScreenInput::Key {
                key: Key::Shift,
                is_down,
                ..
            } => {
                self.is_shift_down = is_down;
                false
            }
            ScreenInput::KeysLost | ScreenInput::Hidden => {
                self.is_shift_down = false;
                false
            }
            ScreenInput::Down(_, place) => {
                let is_on_it =
                    is_heard && self.shows_the_map() && self.map.is_on_the_map(place, fit);
                if is_on_it {
                    self.switches.close_the_map();
                }
                is_on_it
            }
            // With Control, Alt or Command it is a key of the browser's: Command+M puts its window away.
            ScreenInput::Key {
                key,
                is_down: true,
                is_repeat: false,
                has_modifier,
            } if is_heard && (!has_modifier || self.is_shift_down) => {
                self.switches.answers_the_capture_keys() && self.press(key, at, play, page)
            }
            ScreenInput::Key { .. }
            | ScreenInput::Moved(..)
            | ScreenInput::Hovered(..)
            | ScreenInput::Up(..)
            | ScreenInput::CameBack => false,
        }
    }

    fn press(&mut self, key: Key, at: At, play: &mut Play, page: &mut dyn Page) -> bool {
        if let Some(number) = number_of(key) {
            self.switches.press(number, &mut self.graph);
            return true;
        }
        match key {
            MAP_KEY => self.switches.press_the_map(),
            Key::Sign('P') | Key::Function(9) => {
                let context = self.context_of(play);
                let log = play.log_mut();
                let name = self.shots.next_name("asked", &log.attempt_in_a_name());
                log.picture_asked(&context, &file_name(&name), page);
            }
            Key::Sign('B') => {
                let context = format!("asked for an animation burst at {}", self.context_of(play));
                let mut trace = RunTrace::new();
                self.bursts
                    .start(microseconds(at.now), at.can_draw, &context, &mut trace);
                play.log_mut().take(&mut trace);
            }
            _ => return false,
        }
        true
    }

    /// What a picture cannot say itself: her tile, her meters and which screen stands.
    fn context_of(&self, play: &Play) -> String {
        let (her, baby) = (play.day().her().now(), play.day().baby().now());
        let tile = if self.is_in_a_city {
            play.city().now().world_to_tile(her.place)
        } else {
            Cell::ZERO
        };
        let screen = if self.switches.is_in_the_title() {
            "title"
        } else if self
            .stood
            .is_some_and(|(stands, _)| stands == Stands::Pause)
        {
            "paused"
        } else {
            ""
        };
        capture_context(tile, Some((baby.excitement, baby.sleepiness)), screen)
    }

    /// Which screen stands over the walk now: the readout, the graph and the map come and go with it. Asked in each picture,
    /// and only a change does anything, so that a key pressed behind a screen holds.
    pub fn follow_the_screens(&mut self, stands: Stands, play: &Play) {
        if let Some(trace) = &mut self.trace {
            trace.cover(stands != Stands::Nothing);
        }
        let is_walked = matches!(play.day().flow().moment(), Moment::Walking(_))
            && play.flow().mode() == Mode::Walking;
        if self.stood.replace((stands, is_walked)) == Some((stands, is_walked)) {
            return;
        }
        if stands == Stands::Title {
            self.switches.open_the_title();
            return;
        }
        self.switches.close_the_title();
        match stands {
            Stands::Pause | Stands::Summary => self.switches.hide_for_a_screen(),
            // In the morning nobody walks yet, and in the beat on a loss they stay as they are.
            Stands::Nothing if is_walked => self.switches.show_for_the_walk(),
            Stands::Nothing | Stands::Title => {}
        }
    }

    // ------------------------------------------------------------------------------------------- the steps of a picture ---

    /// A step is through, which took so long, at this time of the page's clock.
    pub fn a_step_was_taken(
        &mut self,
        (took_ms, now): (f64, f64),
        play: &mut Play,
        page: &mut dyn Page,
    ) {
        self.longest_step_ms = self.longest_step_ms.max(took_ms);
        if self.is_in_a_city && self.switches.keeps_her_way() && play.is_she_walked() {
            self.map.walked(play.day().her().now());
        }
        let is_over = play.end().is_some();
        if is_over && !self.was_over {
            self.end_the_burst("day ended", now, play, page);
        }
        self.was_over = is_over;
    }

    /// The readout's lines and the graph's next bar, before the picture is laid: `seconds` after the last.
    pub fn see_the_picture(&mut self, seconds: f64, play: &Play, drawn: ScreenFit) {
        self.drawn = (drawn.window.x() as i64, drawn.window.y() as i64);
        self.graph.push(seconds, &self.switches);
        if self.readout.is_due(seconds, &self.switches) {
            self.write_the_readout(play);
        }
    }

    fn write_the_readout(&mut self, play: &Play) {
        let (day, run, events) = (play.day(), play.run(), play.events());
        let (her, baby) = (day.her().now(), day.baby().now());
        let city = play.city().now();
        let made = play.made();
        let paper = paper(&made);
        let fits = |line: &str| paper.width(line, READOUT_LETTERS) <= READOUT_WIDTH;
        let [out, _] = play.counted();
        let live = events.living().ids().len();
        self.says = self.readout.text(&ReadoutNow {
            seed: run.header().run_seed(),
            day: run.day(),
            title: day.flow().spec().title(),
            phase: day.phase(),
            seconds_left: day.seconds_left(),
            ground: if self.is_in_a_city {
                Ground::of_city(city, her.place)
            } else {
                Ground::Building {
                    tile: city.world_to_tile(her.place),
                }
            },
            her_place: her.place,
            speed: play.config().ground_rule().travel().length(her.velocity),
            run_excess: her.run_excess,
            abroad: if self.is_in_a_city {
                Abroad::City {
                    live,
                    planned: events.plans().plans().len(),
                    owed: i64::from(events.owed()),
                    crowd: out.walkers + out.cars,
                }
            } else {
                Abroad::Building { live }
            },
            events: events.living(),
            costs: self.watch.costs(),
            // The page hands over the picture's own px alone.
            window: None,
            drawn: self.drawn,
            record: self
                .record
                .as_mut()
                .map(|record| record.readout_line(&fits)),
            incoming: baby.incoming,
            decay: baby.decay,
        });
    }

    /// The picture is on the card: the next of a running burst is kept, and what it took is counted for the readout.
    pub fn a_picture_is_drawn(&mut self, took: Took, play: &mut Play, page: &mut dyn Page) {
        if self.bursts.is_active() {
            let mut trace = RunTrace::new();
            let (name, manifest) = self.bursts.picture(microseconds(took.now), &mut trace);
            if let Some(name) = name {
                page.keep_the_picture(&file_name(&name));
            }
            keep_the_manifest(manifest, page);
            play.log_mut().take(&mut trace);
        }
        if let Some(trace) = &mut self.trace {
            let shown = [
                self.switches.writes_the_readout(),
                self.switches.shows(DebugLayer::Graph),
            ];
            trace.presented(microseconds(took.now), took.calls, shown, play);
        }
        let longest_step_ms = std::mem::take(&mut self.longest_step_ms);
        if self.switches.writes_the_readout() {
            let picture = Pictured {
                seconds: took.seconds,
                longest_step_ms,
                work_ms: took.work_ms,
                draws: took.calls as i64,
                objects: took.lines as i64,
                primitives: took.quads as i64 * 2,
            };
            // The log holds none of its lines, by the player's decision.
            self.watch.picture(picture, None, &mut RunTrace::new());
        }
    }

    fn end_the_burst(&mut self, why: &str, now: f64, play: &mut Play, page: &mut dyn Page) {
        if self.bursts.is_active() {
            let mut trace = RunTrace::new();
            let manifest = self.bursts.cancel(microseconds(now), why, &mut trace);
            keep_the_manifest(manifest, page);
            play.log_mut().take(&mut trace);
        }
    }

    // ----------------------------------------------------------------------------------------------------- drawing ---

    fn shows_the_map(&self) -> bool {
        self.is_in_a_city && self.switches.shows(DebugLayer::Map)
    }

    /// Writes what is on over the picture that has just been laid, before it is put in its order: what lies in the city,
    /// then what lies over the screen.
    pub fn draw(&mut self, play: &mut Play) {
        if !play.shows_the_last_picture_of_a_day() && !play.is_indoors() {
            self.draw_in_the_city(play);
        }
        let (list, of, _) = play.under_the_debug_view();
        if self.switches.shows(DebugLayer::Readout) {
            draw_readout(&self.says, list);
        }
        if self.switches.shows(DebugLayer::Graph) {
            self.graph.draw(GRAPH_AT, READOUT_TEXT, list);
        }
        if self.shows_the_map() {
            let streets = &of.day.streets;
            let route_cells = || streets.routes().map(RouteTree::cells).unwrap_or_default();
            let now = MapNow {
                city: of.now,
                closures: streets.closures(),
                route_cells: &route_cells,
                plans: of.events.plans(),
                her: of.day.her().now(),
            };
            self.map.draw(now, list);
        }
        if let Some(note) = &self.note {
            draw_mode_note(note, list);
        }
    }

    fn draw_in_the_city(&self, play: &mut Play) {
        let made = play.made();
        let (list, of, cast) = play.under_the_debug_view();
        let (her, living) = (of.day.her(), of.events.living());
        if self.switches.shows(DebugLayer::Routes)
            && let Some(tree) = of.day.streets.routes()
        {
            view::routes(list, tree, &of.city.map);
        }
        if self.switches.shows(DebugLayer::Fields) {
            let crowd = of.people.crowd().everybody();
            let crowd: Vec<_> = crowd.map(|body| (body.now(), body.burst())).collect();
            view::fields(list, living, &crowd, &of.now);
        }
        if self.switches.shows(DebugLayer::Shadows) {
            let stroller_at = her.now().place + her.stroller_off().unwrap_or_default();
            view::shadows(list, cast, &[], &made.pictures, her.now(), stroller_at);
        }
        if self.switches.shows(DebugLayer::Bodies) {
            let City {
                houses,
                walls,
                things,
                dressing,
                ..
            } = of.city;
            let owners: [&dyn SolidThings; 5] = [houses, walls, things, dressing, living];
            let mut solid = Vec::new();
            for owner in owners {
                owner.solid_within(list.now().view, &mut solid);
            }
            let crowd: Vec<_> = of
                .people
                .crowd()
                .everybody()
                .map(|body| body.now())
                .collect();
            view::bodies(list, &solid, her.now().place, her.stroller_off(), &crowd);
        }
        if self.switches.shows(DebugLayer::EventWays) {
            view::event_ways(list, living);
        }
    }

    // -------------------------------------------------------------------------------------------------- the record ---

    /// The page asks for a picture: the one before is closed, and its time by system goes into the page's own figures.
    pub fn begin_the_picture(&mut self, clock: &dyn Fn() -> f64, figures: &mut Figures) {
        let Some(record) = &mut self.record else {
            return;
        };
        record.begin_picture(microseconds(clock()));
        for (what, took) in record.last_by_system().into_iter().flatten() {
            figures.note(what, took);
        }
    }

    /// What a system of this picture is charged through.
    pub fn timing<'a>(&'a mut self, clock: &'a dyn Fn() -> f64) -> Timing<'a> {
        Timing(self.record.as_mut().map(|ledger| Timed { ledger, clock }))
    }

    /// The record as it goes on with the picture. Nothing where none is kept.
    pub fn on_record(&mut self, call: impl FnOnce(&mut Ledger, i64), clock: &dyn Fn() -> f64) {
        if let Some(record) = &mut self.record {
            call(record, microseconds(clock()));
        }
    }

    /// What was laid before anything of the developer's is on it, `over` what the screens wrote. That lies on `list` too, where
    /// it counts as nothing named.
    pub fn count_what_is_drawn(&mut self, over: &DrawList, list: &DrawList) {
        let Some(record) = &mut self.record else {
            return;
        };
        for (kind, many) in over.counts() {
            record.drew_many(kind, many);
        }
        for (kind, many) in list.counts() {
            let twice = if kind == DrawKind::Other {
                over.drawn().len()
            } else {
                0
            };
            record.drew_many(kind, many - twice);
        }
        let water = |drawn: &&Drawn| matches!(drawn.what, Shape::Harbor { .. });
        let water = list.drawn().iter().filter(water).count();
        record.set(Counter::WaterPictures, water as i64);
    }

    /// Where she is in this picture and who is out; and whether it is kept: not under a screen that stops the game.
    /// `pieces` of the city were laid out ahead in it.
    pub fn note_the_moment(
        &mut self,
        (stands, picture): (Stands, u64),
        pieces: usize,
        play: &Play,
    ) {
        let Some(record) = &mut self.record else {
            return;
        };
        let [out, _] = play.counted();
        let her = play.day().her().now().place;
        for (counter, value) in [
            (Counter::CrowdAgents, (out.walkers + out.cars) as i64),
            (
                Counter::LiveEvents,
                play.events().living().ids().len() as i64,
            ),
            (Counter::SceneryJobs, pieces as i64),
            (Counter::PlayerX, her.x() as i64),
            (Counter::PlayerY, her.y() as i64),
            (Counter::Day, play.run().day()),
            (Counter::Picture, i64::try_from(picture).unwrap_or(0)),
            (
                Counter::OpeningShot,
                i64::from(play.day().flow().shot().is_some()),
            ),
        ] {
            record.set(counter, value);
        }
        record.keep_this_picture(stands == Stands::Nothing);
    }

    pub fn keeps_a_record(&self) -> bool {
        self.record.is_some() || self.trace.is_some()
    }

    /// The record as a file, or the trace where one is kept: the page has one link for the two. The picture in which it is made is not kept: making it is the slowest thing in it.
    pub fn file(&mut self, seed: i64, time_of_day: &str) -> Option<(String, String)> {
        let (width, height) = self.drawn;
        let text = |words: &str| Json::Text(words.to_owned());
        let about = [
            ("build", text(&self.build)),
            ("run_seed", Json::Whole(seed)),
            ("drawn_width", Json::Whole(width)),
            ("drawn_height", Json::Whole(height)),
            ("saved_at", text(time_of_day)),
        ];
        if let Some(trace) = &self.trace {
            let name = format!("nappy-frame-trace-seed{seed}-{time_of_day}.json");
            return Some((name, trace.file(&about)));
        }
        let record = self.record.as_mut()?;
        let file = record.report(&about);
        record.keep_this_picture(false);
        Some((format!("nappy-frames-seed{seed}-{time_of_day}.json"), file))
    }
}

fn keep_the_manifest(manifest: Option<Manifest>, page: &mut dyn Page) {
    if let Some(Manifest { name, text }) = manifest {
        page.keep_the_file(&file_name(&name), &text);
    }
}

/// The record while a system is timed, or nothing where none is kept.
pub(crate) struct Timing<'a>(Option<Timed<'a>>);

impl FrameTiming for Timing<'_> {
    fn is_on(&self) -> bool {
        self.0.is_some()
    }

    fn enter(&mut self, bucket: Bucket) -> Bucket {
        match &mut self.0 {
            Some(timed) => timed.enter(bucket),
            None => NoFrameTiming.enter(bucket),
        }
    }

    fn leave(&mut self, previous: Bucket) {
        if let Some(timed) = &mut self.0 {
            timed.leave(previous);
        }
    }

    fn drew(&mut self, kind: DrawKind) {
        if let Some(timed) = &mut self.0 {
            timed.drew(kind);
        }
    }
}

#[cfg(test)]
mod tests;
