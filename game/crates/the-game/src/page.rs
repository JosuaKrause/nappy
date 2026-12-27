//! What the browser's page calls once a picture: the city is made while the page says so, then she walks.

use crate::{City, Made, Play, comers, run_config, run_of};
use base::screen::DESIGN_SIZE;
use base::{Rect, RunTrace, Vec2, tuning};
use controls::{Controls, Glass, Now, ReturnWindow, SoftArrival};
use facts::RunState;
use paint::card::CardWork;
use paint::{Letter, Letters, SheetId};
use painter::Painter;
use ports::{ScreenFit, ScreenInput, StartMoment};
use rows::{EventCatalogue, RunConfig};
use shell::{Asks, Lent, STEPS_A_SECOND, Setup, SheetFile, Start};
use std::rc::Rc;

/// What the page fetches before there is a game: the table of the pictures. `index.html` asks for it ahead.
pub const FILES: [&str; 1] = ["pictures.txt"];
/// The seed of a run whose address names none (`?seed=`): always the same, so that the old game can be laid beside it.
const SEED: i64 = 4242;
/// The sheets that are on nearly every picture of a street, asked for before there is a city to say which it needs, so that they
/// come while it is made. The parent's own is asked for with them. The page asks for these before anything else it
/// does ([`Page::ahead`]).
const FIRST_SHEETS: [&str; 9] = [
    "ground",
    "house_fronts",
    "street_kit",
    "shadows",
    "crowd",
    "stroller",
    "moving_rooms",
    "ui",
    // Who any day's streets have on foot: the old man who shouts, the man with the leaf blower and whoever walks a dog.
    "men",
];

/// The rest of what a city is drawn from, fetched once she walks and before she comes to a park or to the city's edge.
const LATER_SHEETS: [&str; 5] = ["buildings", "park", "decoration", "garbage", "city_edge"];

/// How many px of the layout one px of the ground is.
const ZOOM: f64 = DESIGN_SIZE.x as f64 / (tuning::VIEW_HALF_EXTENT.x as f64 * 2.0);
/// How many pieces round her are worked out before the first picture, at most this many in one call of the browser's, so that
/// the page goes on telling what it does.
const PIECES_A_CALL: usize = 24;

/// What the page says once a car has struck her, and for how long, in milliseconds.
const STRUCK_SENTENCE: &str = "A car hit her. The day begins again at her door.";
const STRUCK_STANDS_MS: f64 = 5000.0;

/// No sheet of letters is made yet, and nothing is written on the picture.
struct NoLetters;

impl Letters for NoLetters {
    fn letter(&self, _letter: char, _size: f64, _outline: Option<f64>) -> Option<Letter> {
        None
    }
}

/// How far the start is.
enum Stage {
    /// The page has said that the city is made.
    Told,
    /// The city stands, and what lies round her is worked out.
    Laying(Box<Play>),
    /// It is drawn, and the world stands until everything of its first picture is there.
    Waiting(Box<Play>),
    /// She walks. From here on nothing waits for a sheet: what stands on one that is still to come is not drawn yet.
    Walked(Box<Play>),
}

/// The game as the page holds it.
pub struct Page {
    config: RunConfig,
    made: Rc<Made>,
    seed: i64,
    run: Option<RunState>,
    /// The sheet of who walks.
    parent: &'static str,
    /// The day she walks, by its number, and the sheets of whom it can bring (`comers.rs`).
    comers: Option<(i64, Vec<SheetId>)>,
    stage: Option<Stage>,
    controls: Controls,
    returned: ReturnWindow,
    arrival: SoftArrival,
    painter: Painter,
    work: CardWork,
    /// How often a car has struck her, as it was said last, and until when that stands on the page.
    strikes: u32,
    says_until: f64,
    /// How far the page's start is, as it was said last.
    start: Option<StartMoment>,
}

/// Where a sheet is, relative to the page.
fn address_of(sheet: &str) -> String {
    format!("sheets/{sheet}.webp")
}

impl Page {
    /// The files the browser begins to fetch before there is a table to say where they are.
    pub fn ahead() -> Vec<String> {
        FIRST_SHEETS.map(address_of).to_vec()
    }

    /// The game and what it asks of the browser's page.
    pub fn setup(start: &Start) -> Setup {
        let (page, asks) = Self::of(start);
        Setup::new(Box::new(page), asks)
    }

    /// Reads the table and the words of the address.
    fn of(start: &Start) -> (Self, Asks) {
        let [table] = &start.texts[..] else {
            panic!("the page hands over the file it was asked for");
        };
        let made = Made::of(table).unwrap_or_else(|why| panic!("{why}"));
        let config = run_config(&start.query);
        let sheets = (0..).map_while(|line| made.sheet(SheetId(line)));
        let files = sheets
            .map(|name| SheetFile {
                address: address_of(name),
            })
            .collect();
        let has_touch = controls::has_touch(&config, start.has_touch);
        let mut controls = Controls::new(has_touch, made.pictures());
        let word = config.controls_word();
        controls.set_mode(controls::from_word(word), controls::side_from_word(word));
        let most_px = controls::dpr_cap(&config);
        let seed = match config.seed_override() {
            0 => SEED,
            asked => asked,
        };
        let run = run_of(seed, &config);
        let page = Self {
            seed,
            parent: if run.header().parent_is_father() {
                "father"
            } else {
                "mother"
            },
            comers: None,
            run: Some(run),
            config,
            made: Rc::new(made),
            stage: Some(Stage::Told),
            controls,
            returned: ReturnWindow::new(false),
            arrival: SoftArrival::default(),
            painter: Painter::default(),
            work: CardWork::default(),
            strikes: 0,
            says_until: 0.0,
            start: None,
        };
        let build = option_env!("NAPPY_BUILD").unwrap_or("a build of its own");
        let asks = Asks {
            files,
            build: build.to_owned(),
            has_touch,
            most_px,
            shows_figures: true,
            shows_start_times: page.config.asks_for_start_times(),
        };
        (page, asks)
    }

    /// Whether a street needs this sheet, whoever walks it.
    fn is_first(&self, name: &str) -> bool {
        name == self.parent || FIRST_SHEETS.contains(&name)
    }

    fn sheets_named(&self, is_asked: impl Fn(&str) -> bool) -> Vec<SheetId> {
        let all = (0..).map_while(|line| Some((SheetId(line), self.made.sheet(SheetId(line))?)));
        all.filter(|(_, name)| is_asked(name))
            .map(|(sheet, _)| sheet)
            .collect()
    }

    /// From her first step on, at every picture: whom the day can bring is named, so that their sheets come and stay.
    fn name_the_comers(&mut self, lent: &mut Lent<'_>) {
        let Some(Stage::Walked(play)) = &self.stage else {
            return;
        };
        let spec = &play.day().spec;
        let day = spec.day_number();
        if self.comers.as_ref().is_none_or(|(of, _)| *of != day) {
            let lattice = Rc::new(play.city().map.lattice().clone());
            let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
            let sheets = comers::sheets_of(&rows, spec, self.made.pictures.pictures());
            self.comers = Some((day, sheets));
        }
        if let Some((_, sheets)) = &self.comers {
            lent.sheets.name(sheets, *lent.now);
        }
    }

    /// One piece of the start.
    fn go_on(&mut self, stage: Stage, lent: &mut Lent<'_>) -> Stage {
        match stage {
            Stage::Told if *lent.picture == 0 => {
                lent.loading.say("the city", 0, 1);
                let sheets = self.sheets_named(|name| self.is_first(name));
                lent.sheets.need(&sheets, *lent.now);
                Stage::Told
            }
            Stage::Told => {
                let mut trace = RunTrace::new();
                let city = City::of_a_seed(self.seed, &self.config, &self.made, &mut trace)
                    .unwrap_or_else(|why| panic!("{why}"));
                for note in trace.take() {
                    lent.page.log(&format!("{} {}", note.kind, note.text));
                }
                let run = self.run.take().expect("a city is made once");
                let made = Rc::clone(&self.made);
                let play = Play::begin(self.config.clone(), made, run, city, lent.query);
                self.painter.enter(Some(play.harbor()));
                Stage::Laying(Box::new(play))
            }
            Stage::Laying(mut play) => {
                let left = (0..PIECES_A_CALL).any(|_| play.work_ahead() == 0);
                if !left {
                    return Stage::Laying(play);
                }
                for line in self.made.problems().iter().chain(&play.take_notes()) {
                    lent.page.log(line);
                }
                lent.loading.say("the city", 1, 1);
                lent.figures.reach("the_city_is_made", *lent.now);
                let sheets = play.sheets_in_view();
                lent.sheets.need(&sheets, *lent.now);
                let names = sheets.iter().filter_map(|sheet| self.made.sheet(*sheet));
                let names: Vec<&str> = names.collect();
                lent.page
                    .log(&format!("the first picture needs {}", names.join(", ")));
                let (here, of) = lent.sheets.ready();
                lent.loading.say("the pictures", here, of);
                self.controls.match_the_pause(false);
                Stage::Waiting(play)
            }
            Stage::Waiting(mut play) => {
                let (here, of) = lent.sheets.ready();
                lent.loading.say("the pictures", here, of);
                let is_all_here = here + lent.sheets.missing() >= of;
                if is_all_here && self.start.is_none() {
                    // It was made long ago, and whoever looks at the page sees it only now.
                    self.come_to(StartMoment::CityStands, lent);
                }
                let can_she_walk = is_all_here && lent.surface.is_ready();
                if can_she_walk {
                    self.come_to(StartMoment::SheCanWalkFromTheNextPicture, lent);
                }
                self.play_on(&mut play, false, lent);
                if !can_she_walk {
                    return Stage::Waiting(play);
                }
                lent.loading.say("the pictures", of, of);
                lent.figures.reach("she_can_walk", *lent.now);
                let sheets =
                    self.sheets_named(|name| self.is_first(name) || LATER_SHEETS.contains(&name));
                lent.sheets.need(&sheets, *lent.now);
                Stage::Walked(play)
            }
            Stage::Walked(mut play) => {
                self.play_on(&mut play, true, lent);
                Stage::Walked(play)
            }
        }
    }

    fn come_to(&mut self, moment: StartMoment, lent: &mut Lent<'_>) {
        self.start = Some(moment);
        lent.page.start_comes_to(moment);
    }

    /// The input, the steps that are due, and the picture.
    fn play_on(&mut self, play: &mut Play, may_step: bool, lent: &mut Lent<'_>) {
        self.controls.turn(lent.fit.is_turned);
        self.hear(play, lent);
        if may_step {
            for _ in 0..lent.turn.steps {
                let keys = self.controls.her_keys(play.config().ground_rule());
                // Nothing stands before her walk yet that is left by a press, so her first step is what ends the start.
                if keys.way != Vec2::ZERO && self.start != Some(StartMoment::IsOver) {
                    self.come_to(StartMoment::IsOver, lent);
                }
                let from = (lent.clock)();
                play.step(1.0 / STEPS_A_SECOND, keys);
                lent.figures.note("a_step_ms", (lent.clock)() - from);
            }
            self.say_what_struck_her(play, lent);
            let [out, seen] = play.counted();
            let [in_the_parks, seen_in_the_parks] = play.counted_in_the_parks();
            for (what, many) in [
                ("people_in_the_streets", out.walkers),
                ("cars_in_the_streets", out.cars),
                ("people_in_the_picture", seen.walkers),
                ("cars_in_the_picture", seen.cars),
                ("people_in_the_parks", in_the_parks),
                ("park_people_in_the_picture", seen_in_the_parks),
            ] {
                lent.figures.note(what, many as f64);
            }
            self.arrival.pass(lent.turn.seconds);
        }
        play.work_ahead();
        let from = (lent.clock)();
        let (her, share) = (play.day().her().now().clone(), self.arrival.share());
        let rule = play.config().ground_rule().clone();
        let list = play.draw(lent.turn.into);
        self.controls.draw(Some(&her), &rule, share, list);
        list.sort();
        let sheets = list.sheets(self.made.pictures());
        lent.sheets.name(&sheets, *lent.now);
        // What is painted while nothing can be drawn is lost, the water's kept picture with it.
        if !lent.surface.is_ready() {
            return;
        }
        lent.figures.reach("the_card_is_ready", *lent.now);
        let glass = glass_of(lent.fit);
        self.painter.paint(
            list,
            &glass,
            self.made.pictures(),
            &NoLetters,
            &mut self.work,
        );
        lent.surface.carry_out(&self.work);
        if may_step {
            lent.figures.note("a_picture_ms", (lent.clock)() - from);
        }
    }

    /// Nothing ends a day yet, so the page says in a sentence why she stands at her door again.
    fn say_what_struck_her(&mut self, play: &Play, lent: &mut Lent<'_>) {
        if play.strikes() != self.strikes {
            self.strikes = play.strikes();
            self.says_until = *lent.now + STRUCK_STANDS_MS;
        }
        let stands = *lent.now < self.says_until;
        *lent.says = stands.then(|| STRUCK_SENTENCE.to_owned());
    }

    fn hear(&mut self, play: &Play, lent: &Lent<'_>) {
        let her = play.day().her();
        let middle = her.camera().drawn_from(lent.turn.into);
        let now = Now {
            is_stopped: false,
            milliseconds: *lent.now,
            picture: *lent.picture,
            her: Some(her.now().place),
            glass: Glass::of_a_camera(middle, ZOOM, lent.fit.is_turned),
        };
        for input in lent.input {
            match input {
                ScreenInput::Hidden | ScreenInput::KeysLost => self.returned.leave(),
                ScreenInput::CameBack => self.returned.come_back(*lent.now),
                ScreenInput::Down(..)
                | ScreenInput::Moved(..)
                | ScreenInput::Up(..)
                | ScreenInput::Key { .. } => {}
            }
            // A pause has no screen yet, so what a press asks for beside her way is let go.
            self.controls.take(
                *input,
                self.returned.hears(*lent.now),
                &now,
                play.config().ground_rule(),
            );
        }
    }
}

/// The canvas as the painter wants it.
fn glass_of(fit: &ScreenFit) -> painter::Glass {
    let area: Rect = fit.on_the_window();
    painter::Glass {
        width: fit.window.x() as i32,
        height: fit.window.y() as i32,
        area,
        is_turned: fit.is_turned,
    }
}

impl shell::Game for Page {
    fn picture(&mut self, lent: &mut Lent<'_>) {
        // The shell lends it in the first picture alone.
        if let Some(fault) = lent.fault {
            lent.page.log(&fault.line());
        }
        for problem in lent.sheets.take_problems() {
            lent.page.log(&problem);
        }
        // Before the picture's own sheets are named, which stay the last that are.
        self.name_the_comers(lent);
        let stage = self
            .stage
            .take()
            .expect("put back at the end of each picture");
        let stage = self.go_on(stage, lent);
        self.stage = Some(stage);
    }

    fn surface_is_new(&mut self) {
        self.painter.lost_the_surface();
    }
}

#[cfg(test)]
mod tests;
