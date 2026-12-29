//! What the browser's page calls once a picture: the city is made, its title comes over it, then she walks.

use crate::debug_view::{self, At, DebugView, Took};
use crate::front::{Front, Laid, Over, Stands, lay_the_picture, paper};
use crate::kept_run::{KeptRun, counted};
use crate::play::STEPS_BEFORE_THE_FIRST_DAY;
use crate::run_log::RunLog;
use crate::words::{names_the_readout, run_config_of_the_page};
use crate::{City, Made, Opens, Play, Plays};
use base::screen::DESIGN_SIZE;
use base::{Bucket, BuildInfo, FrameTiming, Rect, RunTrace, THE_NEW_GAME_HAS_TAKEN_OVER, tuning};
use controls::{Asked, Controls, Glass, Now, ReturnWindow, Side, SoftArrival};
use facts::RunState;
use frame_figures::{Counter, Ledger};
use paint::card::CardWork;
use paint::{DrawList, SheetId};
use painter::Painter;
use ports::{Key, ScreenFit, ScreenInput, StartMoment, Store, Told, WorkClock};
use rows::RunConfig;
use rows::controls_mode::Mode;
use rows::day_spec::Section;
use rows::texts::PICTURE_MISSING;
use saves_and_counts::{Gate, TakenUp};
use screens::Pressed;
use shell::{Asks, Clock, Lent, OldFile, STEPS_A_SECOND, Setup, SheetFile, Start};
use std::rc::Rc;
use the_run_log::{Keeping, keeps_a_log};
use wait::Wait;

/// What the page fetches before there is a game: the table of the pictures. `index.html` asks for it ahead.
pub const FILES: [&str; 1] = ["pictures.txt"];
/// The sheets every title's street is drawn from, asked for before there is a city to say what it needs, so that they come
/// while it is made. The page asks for these before anything else it does ([`Page::ahead`]). Nothing waits for one because
/// it stands here: the title waits for what is in its picture.
const FIRST_SHEETS: [&str; 9] = [
    "ground",
    "house_fronts",
    "shadows",
    "crowd",
    "moving_rooms",
    "ui",
    "letters",
    "buildings",
    "events",
];
/// The same of what lies on a further sheet of a page that is over the limit (`tools/bake-without-godot/src/page_limit.rs`):
/// a picture of each, since only the table says on which. They are asked for as soon as it is read.
const FIRST_PICTURES: [&str; 6] = [
    "illustrated/house-fronts/her_door_shut",
    "illustrated/house-fronts/pipe",
    "illustrated/house-fronts/window_dark_bathroom_towels",
    "illustrated/crowd-walkers/walker_side_body_by_hand_16",
    "illustrated/long-shadows/walker_east_by_hand_0",
    "illustrated/street-fixtures/street_lamp_west",
];

/// How many pictures lie between two looks at what the live events will need.
const PICTURES_BETWEEN_LOOKS: u64 = 15;

/// How many px of the layout one px of the ground is.
const ZOOM: f64 = DESIGN_SIZE.x as f64 / (tuning::VIEW_HALF_EXTENT.x as f64 * 2.0);
/// How many pieces round her are worked out before the first picture, at most this many in one call of the browser's, so that
/// the page goes on telling what it does.
const PIECES_A_CALL: usize = 24;

/// How many pictures the evening's screen has stood before the next day dawns behind it, so that it is seen first.
const PICTURES_BEFORE_THE_DAWN: u32 = 3;

/// The device's clock for work done ahead of her, in microseconds.
struct DevicesClock(Clock);

impl WorkClock for DevicesClock {
    fn now(&self) -> i64 {
        ((self.0)() * 1000.0) as i64
    }
}

/// How many seconds the start waits for the old game's file. A browser answers in a fraction of one; one whose disk is
/// busy, or whose database is stuck, answers much later or never, and then the page begins a new run.
const WAITS_FOR_THE_OLD_FILE: f64 = 5.0;
/// The most one picture adds to that wait, so that a page held up by its own start does not give up on an answer the
/// browser had no chance to hand over.
const A_PICTURE_WAITS_AT_MOST: f64 = 1.0;

/// How far the start is.
enum Stage {
    /// The old game's file of this name is asked for, and the run waits for it, for so many seconds by now.
    Asking(&'static str, f64),
    /// The page has said that the city is made.
    Told,
    /// The city stands, and what lies round her is worked out.
    Laying(Box<Play>),
    /// It is drawn, and nobody presses anything until everything of its first picture is there: behind a title the street
    /// lives and fills up as its pictures come, and before a walk with no screen it is dark.
    Waiting(Box<Play>),
    /// It is played. Nothing here waits for a sheet but a day that begins, in the dark, and day 1's opening shot at the park.
    Walked(Box<Play>),
}

/// How far a picture is the player's.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Goes {
    /// The world stands in the dark, before a walk with no screen.
    InTheDark,
    /// The city lives and nobody presses anything: its title is still to come.
    ByItself,
    /// Everything is there. The first picture that shows it takes no step and hears no press yet.
    NotYet,
    /// The game is played.
    WithThePlayer,
}

/// What a city is made anew for.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Anew {
    /// The run is thrown away and another begins at its title.
    ARun,
    /// The run is back at its checkpoint, and nothing that happened to the city after it may stand there.
    ItsCheckpoint,
    /// The last day was won with every task done, and the run goes on in the escape.
    TheEscape,
}

/// The game as the page holds it.
pub struct Page {
    config: RunConfig,
    made: Rc<Made>,
    /// What is there again after the page was closed.
    kept: KeptRun,
    /// The run, from its beginning until there is a city to play it in, and its log.
    run: Option<RunState>,
    log: RunLog,
    /// Where the browser keeps the log of the open run, `None` where this page keeps none.
    keeping: Option<Keeping>,
    /// What the page alone knows, a line each, until the log takes it.
    page_notes: Vec<String>,
    /// What this page is built from: its version at the head of a log and, where the page is published, on the title.
    build: BuildInfo,
    /// What became of the saved run this city was made for, `None` for a run that is new or goes on.
    taken_up: Option<TakenUp>,
    /// A fault of ours stopped the page before this start. The shell says so in the first picture alone, and the run may
    /// begin in a later one.
    has_broken: bool,
    /// The sheet of who walks.
    parent: &'static str,
    /// The walk that is under way or comes next, once its day's sheets are asked for ([`Play::which_walk`]).
    day_asked: Option<(u32, Section)>,
    /// What the picture of the park needs is asked for, which day 1's opening shot begins on, and the rest of the day not
    /// yet.
    park_is_asked: bool,
    /// How long the day has waited for them.
    wait: Wait,
    /// The day was walked without a picture that did not come in time, and not all are here yet.
    goes_without: bool,
    /// The walk begins with no screen before it, so its first picture waits for the whole day.
    has_no_screen: bool,
    /// A press that begins a walk, kept while the day's pictures are still coming. It is dark for as long.
    held: Option<Pressed>,
    /// The same of a press that cuts the opening shot to her door.
    cuts: bool,
    /// The opening shot rests on the park for as long as they are.
    rests: bool,
    stage: Option<Stage>,
    controls: Controls,
    returned: ReturnWindow,
    arrival: SoftArrival,
    painter: Painter,
    work: CardWork,
    clock: Rc<dyn WorkClock>,
    front: Front,
    debug: DebugView,
    /// What the screens lay over the world, filled anew for each picture.
    over: DrawList,
    /// For how many pictures the evening's screen has stood.
    evening_for: u32,
    /// When the last picture was, for how far two of them are apart.
    last_picture: Option<f64>,
    /// The city she walks in is given up, for this.
    leads_to: Option<Anew>,
    /// When the last run was thrown away, in the page's milliseconds.
    restarted_at: Option<f64>,
    /// How far the page's start is, as it was said last.
    start: Option<StartMoment>,
}

/// The build, as the one who builds the page hands it to the compiler: the version (`NAPPY_BUILD`), the short commit
/// (`NAPPY_COMMIT`) and where the page is published (`NAPPY_CHANNEL`, `release` or `rc`; `tools/page-files.py` reads it
/// too). A channel of another name stops the build ([`BuildInfo::handed_in()`]).
const BUILD: BuildInfo = BuildInfo::handed_in(
    option_env!("NAPPY_BUILD"),
    option_env!("NAPPY_COMMIT"),
    option_env!("NAPPY_CHANNEL"),
);

/// Whether the program may be built for this channel. **A published page waits for the switch**
/// ([`THE_NEW_GAME_HAS_TAKEN_OVER`]): it goes on with a run of the old game's, and before the switch it would keep that run
/// under the trial's names, which the switched page never reads. What was played there would be gone, and the old run would
/// be back where the old game left it.
const fn may_be_built(channel: Option<&str>, has_taken_over: bool) -> bool {
    has_taken_over || channel.is_none()
}

const _: () = assert!(
    may_be_built(option_env!("NAPPY_CHANNEL"), THE_NEW_GAME_HAS_TAKEN_OVER),
    "NAPPY_CHANNEL names a published page, and the new game has not taken the old one's place: set THE_NEW_GAME_HAS_TAKEN_OVER in game/crates/base/src/build_info.rs, or build with no channel"
);

/// Where a sheet is, relative to the page.
fn address_of(sheet: &str) -> String {
    format!("sheets/{sheet}.webp")
}

impl Page {
    /// Whether this page is a trial of the new game, which chooses the names it keeps things under ([`shell::run`]).
    pub const IS_A_TRIAL: bool = !THE_NEW_GAME_HAS_TAKEN_OVER;

    /// The build this page is, whose channel chooses the name its fault is kept under ([`shell::run`]).
    pub const BUILD: BuildInfo = BUILD;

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
        Self::standing(start, THE_NEW_GAME_HAS_TAKEN_OVER, BUILD)
    }

    /// The same with the switch as `has_taken_over` has it and built as `build` says, so that the page as it will stand
    /// is played before it does.
    fn standing(start: &Start, has_taken_over: bool, build: BuildInfo) -> (Self, Asks) {
        let [table] = &start.texts[..] else {
            panic!("the page hands over the file it was asked for");
        };
        let made = Made::of(table).unwrap_or_else(|why| panic!("{why}"));
        let config = run_config_of_the_page(&start.query, &build, has_taken_over);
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
        let named = build.text();
        let gate = Gate::of(has_taken_over, &config, &build, true);
        let page = Self {
            front: front_of(&config, &controls, &build),
            debug: DebugView::new(&config, &build, names_the_readout(&start.query)),
            // Who it is comes with the run, in the first picture.
            parent: "mother",
            day_asked: None,
            park_is_asked: false,
            wait: Wait::default(),
            goes_without: false,
            has_no_screen: false,
            held: None,
            cuts: false,
            rests: false,
            kept: KeptRun::new(&build, named.clone(), &config, gate),
            has_broken: false,
            run: None,
            log: RunLog::default(),
            keeping: None,
            page_notes: Vec::new(),
            build,
            taken_up: None,
            config,
            made: Rc::new(made),
            stage: Some(Stage::Told),
            controls,
            returned: ReturnWindow::new(false),
            arrival: SoftArrival::default(),
            painter: Painter::default(),
            work: CardWork::default(),
            clock: Rc::new(DevicesClock(start.clock)),
            over: DrawList::default(),
            evening_for: 0,
            last_picture: None,
            leads_to: None,
            restarted_at: None,
            start: None,
        };
        let asks = Asks {
            files,
            build: named,
            has_touch,
            most_px,
            is_a_first_look: !build.is_published(),
            shows_figures: !build.is_the_release() || page.config.asks_for_the_readout(),
            shows_start_times: page.config.asks_for_start_times(),
        };
        (page, asks)
    }

    /// The run this start plays: the one that was saved, the one `old_save` holds, or a new one.
    fn begin_a_run(&mut self, old_save: Option<&OldFile>, lent: &mut Lent<'_>) {
        // Each new run has a city of its own, but where the address names one (`?seed=`). A run that is there again has
        // its own seed in its save, and this one goes unused.
        let seed = match self.config.seed_override() {
            0 => i64::from(lent.chance.draw()),
            named => named,
        };
        let begins = (seed, &self.config);
        let has_broken = std::mem::take(&mut self.has_broken);
        let (run, taken_up) = self.kept.begin(
            begins,
            has_broken,
            old_save,
            (&mut *lent.store, &mut *lent.page),
        );
        self.parent = if run.header().parent_is_father() {
            "father"
        } else {
            "mother"
        };
        self.run = Some(run);
        self.taken_up = taken_up;
        self.log = RunLog::default();
        self.keeping = None;
        if keeps_a_log(&self.config, &self.build, true) {
            // The shell's time is a file's name; the log's is the old game's.
            let mut stamp = (lent.time_of_day)();
            if let Some(at) = stamp.find('T') {
                let time = stamp.split_off(at).replace('-', ":");
                stamp += &time;
            }
            self.log
                .open(true, &stamp, self.build.version, &self.config);
            self.keeping = Some(Keeping::open(&*lent.store));
        }
        self.write_the_log(None, lent);
    }

    /// What was noted since goes into the log of the run that is open, and from there to the page and the browser's store.
    fn write_the_log(&mut self, play: Option<&mut Play>, lent: &mut Lent<'_>) {
        let mut lines = match play {
            Some(play) => {
                let mut lines = play.take_lines();
                note(play.log_mut(), &mut self.page_notes, self.kept.notes());
                lines.append(&mut play.log_mut().take_lines());
                lines
            }
            None => {
                note(&mut self.log, &mut self.page_notes, self.kept.notes());
                self.log.take_lines()
            }
        };
        if self.keeping.is_none() {
            // With no log the page's own list is all there is to save.
            lines.append(&mut self.page_notes);
        }
        for line in &lines {
            lent.page.log(line);
        }
        if let Some(keeping) = &mut self.keeping {
            keeping.keep(lent.store, &lines);
        }
    }

    /// What the play told and owes since this was asked last goes to whoever keeps it.
    fn keep(&mut self, play: &mut Play, lent: &mut Lent<'_>) {
        let at = counted(play.run(), play.day().flow().spec().day_number());
        self.kept.hear(&play.take_what_was_told(), at, lent.page);
        let dues = play.take_what_is_due();
        self.kept
            .carry_out(dues, (&mut *lent.store, &mut *lent.page));
    }

    /// What every title's street is drawn from.
    fn first_sheets(&self) -> Vec<SheetId> {
        let all = (0..).map_while(|line| Some((SheetId(line), self.made.sheet(SheetId(line))?)));
        let named = all.filter(|(_, name)| FIRST_SHEETS.contains(name));
        let mut first: Vec<SheetId> = named.map(|(sheet, _)| sheet).collect();
        let pictures = self.made.pictures();
        for picture in FIRST_PICTURES.iter().filter_map(|name| pictures.find(name)) {
            let sheet = pictures.region(picture).sheet;
            if !first.contains(&sheet) {
                first.push(sheet);
            }
        }
        first
    }

    /// The day's sheets are asked for as soon as its streets stand, behind a day's screen the next one's. They are held
    /// until the day after asks for its own, so that none it needs again is let go of between them.
    ///
    /// Behind a title whose press shows the park first, the park's own go before all others.
    fn ask_for_the_day(&mut self, play: &mut Play, lent: &mut Lent<'_>) {
        let day = play.which_walk();
        if self.day_asked == Some(day) {
            return;
        }
        if self.park_is_asked {
            if !self.has_waited(lent) {
                return;
            }
        } else {
            self.wait = Wait::default();
            if self.front.stands() == Stands::Title && play.opens_on_a_shot() {
                lent.sheets.need(&play.sheets_at_the_park(), *lent.now);
                self.park_is_asked = true;
                return;
            }
        }
        lent.sheets
            .need(&play.sheets_of_the_day(self.parent), *lent.now);
        lent.sheets.let_go_of_the_rest();
        self.park_is_asked = false;
        self.day_asked = Some(day);
    }

    /// Whether everything asked for last is here, or was waited for long enough.
    fn has_waited(&mut self, lent: &Lent<'_>) -> bool {
        let stands = self.waits_now();
        self.wait.is_over(lent.sheets, stands, *lent.now)
    }

    /// Whether the player stands waiting for pictures. Not under the pause.
    fn waits_now(&self) -> bool {
        self.front.stands() != Stands::Pause && (self.held.is_some() || self.cuts || self.rests)
    }

    /// Whether a press has to wait that begins a walk: the old game never began a day whose pictures were not all there.
    fn has_to_wait(&mut self, play: &mut Play, lent: &mut Lent<'_>) -> bool {
        // Pressed before the next day has dawned, it is dawned now, and its pictures are known.
        while play.dawn_behind_the_evening() {}
        self.ask_for_the_day(play, lent);
        self.day_asked.is_none() || !self.has_waited(lent)
    }

    /// What lies over the world in the picture that is drawn now, `goes` as it does.
    fn over(&self, goes: Goes) -> Over {
        let is_dark = self.held.is_some() || goes == Goes::InTheDark;
        match goes {
            _ if self.leads_to.is_some() => Over::OnlyTheDark,
            _ if is_dark => Over::TheDark,
            Goes::ByItself => Over::Nothing,
            Goes::InTheDark | Goes::NotYet | Goes::WithThePlayer => Over::TheScreens,
        }
    }

    /// What the page knows of the pictures: how many are here while the player waits, which it shows a developer alone; and
    /// what it says to everybody, that one is missing where the title or the day came without it once it was waited for. That
    /// stands until all are here: another that comes in meanwhile begins the wait anew and brings nothing of the missing one.
    fn say_what_is_waited_for(&mut self, lent: &mut Lent<'_>) {
        let (here, of) = lent.sheets.ready();
        let waits = self.waits_now();
        lent.loading
            .say("the pictures", if waits { here } else { of }, of);
        let stands = self.front.stands();
        lent.loading.behind_a_screen(stands != Stands::Nothing);
        let is_walked = stands == Stands::Nothing;
        self.goes_without = here < of && (self.goes_without || is_walked && self.has_waited(lent));
        let says_so = self.goes_without && matches!(stands, Stands::Nothing | Stands::Title);
        *lent.says = says_so.then(|| PICTURE_MISSING.to_owned());
    }

    /// From now on a press starts her walk and nothing is waited for any more (docs/TELEMETRY.md, "The page's start, in
    /// seconds").
    fn she_can_walk(&mut self, lent: &mut Lent<'_>) {
        lent.figures.reach("she_can_walk", *lent.now);
        if self.start == Some(StartMoment::CityStands) {
            self.come_to(StartMoment::SheCanWalkFromTheNextPicture, lent);
        }
    }

    /// One piece of the start.
    fn go_on(&mut self, stage: Stage, lent: &mut Lent<'_>) -> Stage {
        match stage {
            Stage::Told if *lent.picture == 0 => {
                lent.loading.say("the city", 0, 1);
                match self.kept.old_file_to_ask_for(lent.store) {
                    Some(name) => {
                        lent.old_files.ask(name);
                        Stage::Asking(name, 0.0)
                    }
                    None => self.begin_the_first_run(None, lent),
                }
            }
            // The browser takes a moment for the file, and says so too where there is none.
            Stage::Asking(name, waited) => {
                // The seconds the world leaves out as well: without them a slow device would make a minute of the wait.
                let gone = lent.turn.seconds + lent.turn.lost;
                let waited = waited + gone.min(A_PICTURE_WAITS_AT_MOST);
                let came = lent.old_files.take().into_iter().find(|(of, _)| of == name);
                let given_up = || OldFile::DidNotCome("no answer".to_owned());
                let file = came
                    .map(|(_, file)| file)
                    .or_else(|| (waited > WAITS_FOR_THE_OLD_FILE).then(given_up));
                match file {
                    Some(file) => self.begin_the_first_run(Some(&file), lent),
                    None => Stage::Asking(name, waited),
                }
            }
            Stage::Told => {
                let mut trace = RunTrace::new();
                let run = self.run.take().expect("a city is made once for each run");
                let seed = run.header().run_seed();
                let city = City::of_a_seed(seed, &self.config, &self.made, &mut trace)
                    .unwrap_or_else(|why| panic!("{why}"));
                self.log.take(&mut trace);
                let made = Rc::clone(&self.made);
                let again = self.leads_to.take();
                let opens = if again == Some(Anew::ItsCheckpoint) {
                    Opens::AtHerDoor
                } else if again == Some(Anew::TheEscape)
                    || self.config.starts_in_the_escape() && !self.config.skips_the_title()
                {
                    Opens::AtItsBrief
                } else if self.config.skips_the_title() {
                    Opens::OnHerWalk
                } else {
                    Opens::AtTheTitle
                };
                let plays = Plays {
                    opens,
                    clock: Rc::clone(&self.clock),
                    steps_before: STEPS_BEFORE_THE_FIRST_DAY,
                    log: std::mem::take(&mut self.log),
                };
                let mut play = Play::begin(plays, self.config.clone(), made, run, city, lent.query);
                if self.taken_up.is_some_and(|run| run.writes_the_dawn) {
                    play.owe_the_dawn();
                }
                self.keep(&mut play, lent);
                self.debug.a_walk_begins(&play);
                match opens {
                    Opens::AtTheTitle => {
                        let since = self.restarted_at.map(|at| (*lent.now - at) / 1000.0);
                        let is_saved = self.taken_up.is_some();
                        self.front.open_the_title(since, play.run(), is_saved);
                        self.arrival.hold_back();
                    }
                    Opens::AtHerDoor => self.wait_at_her_door(),
                    Opens::AtItsBrief => self.arrival.hold_back(),
                    Opens::OnHerWalk => {}
                }
                self.has_no_screen = matches!(opens, Opens::AtHerDoor | Opens::OnHerWalk);
                self.controls.match_the_pause(opens != Opens::OnHerWalk);
                self.painter.enter(Some(play.harbor()));
                // On their way while the rest of the first picture is worked out: the line to the page stands idle then.
                let sheets = play.sheets_of_the_events_in_view();
                lent.sheets.name(&sheets, *lent.now);
                Stage::Laying(Box::new(play))
            }
            Stage::Laying(mut play) => {
                let left = (0..PIECES_A_CALL).any(|_| play.work_ahead() == 0);
                if !left {
                    return Stage::Laying(play);
                }
                self.page_notes.extend_from_slice(self.made.problems());
                lent.loading.say("the city", 1, 1);
                lent.figures.reach("the_city_is_made", *lent.now);
                let mut sheets = play.sheets_in_view();
                (self.day_asked, self.held) = (None, None);
                (self.park_is_asked, self.cuts, self.rests) = (false, false, false);
                (self.wait, self.goes_without) = (Wait::default(), false);
                let names = sheets.iter().filter_map(|sheet| self.made.sheet(*sheet));
                let names: Vec<&str> = names.collect();
                self.page_notes
                    .push(format!("the first picture needs {}", names.join(", ")));
                // All at once: the picture waits for them.
                lent.sheets.name(&sheets, *lent.now);
                // The picture behind a screen waits for what it shows alone, so that the screen is there soon.
                if self.has_no_screen {
                    let of_the_day = play.sheets_of_the_day(self.parent);
                    let others = of_the_day.iter().filter(|sheet| !sheets.contains(sheet));
                    let others: Vec<SheetId> = others.copied().collect();
                    sheets.extend(others);
                    self.day_asked = Some(play.which_walk());
                }
                lent.sheets.need(&sheets, *lent.now);
                if self.has_no_screen {
                    lent.sheets.let_go_of_the_rest();
                }
                self.write_the_log(Some(&mut play), lent);
                let (here, of) = lent.sheets.ready();
                lent.loading.say("the pictures", here, of);
                Stage::Waiting(play)
            }
            Stage::Waiting(mut play) => {
                let (here, of) = lent.sheets.ready();
                lent.loading.say("the pictures", here, of);
                // A screen comes without a sheet that failed; a walk with none before it gives it time to be asked again.
                let is_all_here = self.wait.is_over(lent.sheets, true, *lent.now)
                    || !self.has_no_screen && here + lent.sheets.missing() >= of;
                if is_all_here && self.start.is_none() {
                    // It was made long ago, and whoever looks at the page sees it only now.
                    self.come_to(StartMoment::CityStands, lent);
                }
                let can_draw = lent.surface.is_ready();
                lent.loading.say("the card", usize::from(can_draw), 1);
                let is_ready = is_all_here && can_draw;
                if is_ready && self.has_no_screen {
                    self.she_can_walk(lent);
                }
                let goes = match self.front.stands() {
                    _ if is_ready => Goes::NotYet,
                    Stands::Title => Goes::ByItself,
                    Stands::Pause | Stands::Summary | Stands::Nothing => Goes::InTheDark,
                };
                self.play_on(&mut play, goes, lent);
                if !is_ready {
                    return Stage::Waiting(play);
                }
                // One that failed the page tells of by itself; of one of which nothing came nobody has.
                self.goes_without = here + lent.sheets.missing() < of;
                lent.loading.say("the pictures", of, of);
                lent.figures.reach("the_first_picture_is_whole", *lent.now);
                self.ask_for_the_day(&mut play, lent);
                Stage::Walked(play)
            }
            Stage::Walked(mut play) => {
                self.ask_for_the_day(&mut play, lent);
                let has_waited = self.has_waited(lent) && self.day_asked.is_some();
                if has_waited {
                    self.she_can_walk(lent);
                    if std::mem::take(&mut self.cuts) {
                        play.press();
                    }
                }
                if self.day_asked.is_some() && lent.picture.is_multiple_of(PICTURES_BETWEEN_LOOKS) {
                    let sheets = play.sheets_of_the_events();
                    lent.sheets.name(&sheets, *lent.now);
                }
                self.play_on(&mut play, Goes::WithThePlayer, lent);
                self.say_what_is_waited_for(lent);
                if let Some(leads_to) = self.leads_to {
                    self.debug.a_run_ends((lent.clock)(), &mut play, lent.page);
                    self.front = front_of(&self.config, &self.controls, &self.build);
                    let (run, log) = play.into_run();
                    self.log = log;
                    match leads_to {
                        Anew::ARun => {
                            self.restarted_at = Some(*lent.now);
                            self.kept
                                .throw_away(&run, (&mut *lent.store, &mut *lent.page));
                            self.write_the_log(None, lent);
                            self.begin_a_run(None, lent);
                        }
                        Anew::ItsCheckpoint => {
                            let mut run = run;
                            self.kept.carry_over(&mut run);
                            self.run = Some(run);
                            self.taken_up = None;
                        }
                        Anew::TheEscape => {
                            self.run = Some(run);
                            self.taken_up = None;
                        }
                    }
                    lent.loading.say("the city", 0, 1);
                    return Stage::Told;
                }
                Stage::Walked(play)
            }
        }
    }

    /// The run of a page that has just been opened, and the sheets every title has in its picture.
    fn begin_the_first_run(&mut self, old_save: Option<&OldFile>, lent: &mut Lent<'_>) -> Stage {
        self.begin_a_run(old_save, lent);
        let sheets = self.first_sheets();
        lent.sheets.name(&sheets, *lent.now);
        lent.sheets.need(&sheets, *lent.now);
        Stage::Told
    }

    fn come_to(&mut self, moment: StartMoment, lent: &mut Lent<'_>) {
        self.start = Some(moment);
        lent.page.start_comes_to(moment);
    }

    /// The input, the steps that are due, and the picture.
    fn play_on(&mut self, play: &mut Play, goes: Goes, lent: &mut Lent<'_>) {
        let is_played = goes == Goes::WithThePlayer;
        self.controls.turn(lent.fit.is_turned);
        let from_the_first = (lent.clock)();
        let mut steps_ms = 0.0;
        if is_played {
            self.note_how_far_apart(play, lent);
        }
        self.hear(play, is_played, lent);
        play.cover(&self.controls.now().covered);
        if is_played || goes == Goes::ByItself {
            for _ in 0..lent.turn.steps {
                // The opening shot rests on the park until all that its way back shows is here, and the city lives on.
                self.rests = play.leaves_the_park_in(1.0 / STEPS_A_SECOND)
                    && (self.day_asked.is_none() || !self.has_waited(lent));
                if self.front.stands() == Stands::Pause {
                    play.stand_still();
                    break;
                }
                if self.rests {
                    play.rest_at_the_park_for_a_step();
                }
                let keys = self.controls.her_keys(play.config().ground_rule());
                // Before the title nobody can ask for play yet.
                let is_asked_for = is_played && keys.way != base::Vec2::ZERO;
                if is_asked_for && self.start != Some(StartMoment::IsOver) {
                    self.come_to(StartMoment::IsOver, lent);
                }
                let from = (lent.clock)();
                self.debug.on_record(Ledger::physics_step, lent.clock);
                let timing = &mut self.debug.timing(lent.clock);
                play.step_timed(1.0 / STEPS_A_SECOND, keys, timing);
                let took = (lent.clock)() - from;
                steps_ms += took;
                lent.figures.note("a_step_ms", took);
                self.debug
                    .a_step_was_taken((took, from + took), play, lent.page);
                self.front.hear(play);
                if play.told().contains(&Told::LetOutOfTheHold) {
                    self.controls.stand_still_after_the_hold();
                }
            }
            self.debug.on_record(Ledger::steps_done, lent.clock);
            if self.front.stands() != Stands::Pause && play.go_through_the_doors(lent.turn.seconds)
            {
                self.debug.a_walk_begins(play);
            }
            play.stock_the_street();
            self.greet_the_day(play, lent);
            self.front.show_the_evening(play);
            let timing = &mut self.debug.timing(lent.clock);
            if let Some(asked) = self.front.step(lent.turn.seconds, play, timing) {
                self.carry_out(asked, play, lent);
            }
            if self.front.stands() != Stands::Pause
                && let Some(mut asked) = self.held.take()
            {
                // The title's box is read as the run begins.
                if let Pressed::Begin { is_hard, .. } = &mut asked {
                    *is_hard = self.front.asks_for_hard_mode();
                }
                self.carry_out(asked, play, lent);
            }
            // Behind the screens, so that the picture in which the title is left is the fade's first.
            if play.advance_the_fade(lent.turn.seconds) {
                self.front.close_the_title();
                self.wait_at_her_door();
            }
            self.dawn_behind_the_evening(play, lent);
            let is_stopped = self.front.stands() != Stands::Nothing || !play.is_she_walked();
            self.controls.match_the_pause(is_stopped);
            // They are the game's, which the pause stops.
            if self.front.stands() != Stands::Pause {
                let mut timing = self.debug.timing(lent.clock);
                let before = timing.enter(Bucket::Cues);
                play.light_the_rims(lent.turn.seconds);
                timing.leave(before);
            }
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
            self.keep(play, lent);
            self.write_the_log(Some(play), lent);
        }
        let mut timing = self.debug.timing(lent.clock);
        let before = timing.enter(Bucket::Scenery);
        let pieces = play.work_ahead();
        timing.leave(before);
        let stands = self.front.stands();
        self.debug.follow_the_screens(stands, play);
        if is_played {
            self.debug
                .see_the_picture(lent.turn.seconds, play, *lent.fit);
            self.debug
                .note_the_moment((stands, *lent.picture), pieces, play);
        }
        let from = (lent.clock)();
        self.debug.on_record(Ledger::draw, lent.clock);
        let laid = Laid {
            between: lent.turn.into,
            share: self.arrival.share(),
            fit: *lent.fit,
            over: self.over(goes),
        };
        let screens = (&mut self.front, &self.controls, Some(&mut self.debug));
        let list = lay_the_picture(play, screens, laid, &self.made, &mut self.over);
        self.kept.draw(&paper(&self.made), list);
        let sheets = self.made.sheets_of(list);
        lent.sheets.name(&sheets, *lent.now);
        // What is painted while nothing can be drawn is lost, the water's kept picture with it.
        if !lent.surface.is_ready() {
            return;
        }
        lent.figures.reach("the_card_is_ready", *lent.now);
        let glass = glass_of(lent.fit);
        let lines = list.drawn().len();
        self.debug.on_record(Ledger::render, lent.clock);
        self.painter.paint(
            list,
            &glass,
            self.made.pictures(),
            self.made.letters(),
            &mut self.work,
        );
        lent.surface.carry_out(&self.work);
        let calls = self.work.calls.len();
        self.debug.on_record(
            |record, now| {
                record.drawn(now);
                record.set(Counter::DrawCalls, calls as i64);
            },
            lent.clock,
        );
        if is_played {
            let now = (lent.clock)();
            lent.figures.note("a_picture_ms", now - from);
            let took = Took {
                now,
                seconds: lent.turn.seconds,
                work_ms: now - from_the_first - steps_ms,
                calls,
                lines,
                quads: self.work.count(),
            };
            self.debug.a_picture_is_drawn(took, play, lent.page);
        }
    }

    /// The figures say how far two pictures were apart in each moment of a day, the longest among them.
    fn note_how_far_apart(&mut self, play: &Play, lent: &mut Lent<'_>) {
        if let Some(last) = self.last_picture.replace(*lent.now) {
            lent.figures.note(play.moment_named(), *lent.now - last);
        }
    }

    /// Her door holds the start of a day: a finger that is down is the press that closed the screen before it.
    fn wait_at_her_door(&mut self) {
        self.controls.wait_at_her_door();
        self.arrival.hold_back();
    }

    /// She became the player's in one of the steps: the controls come in, and a finger that waited walks her.
    fn greet_the_day(&mut self, play: &mut Play, lent: &Lent<'_>) {
        if !play.take_the_beginning() {
            return;
        }
        self.arrival.come_in();
        self.controls.match_the_pause(false);
        let now = self.now_of(play, lent);
        self.controls
            .walk_with_the_held_finger(&now, play.config().ground_rule());
        if play.take_the_owed_pause() {
            self.pause(play);
        }
    }

    /// The next day is made while the evening's screen stands over a world that is still, one piece a picture.
    fn dawn_behind_the_evening(&mut self, play: &mut Play, lent: &mut Lent<'_>) {
        if self.front.stands() != Stands::Summary {
            self.evening_for = 0;
            return;
        }
        self.evening_for = self.evening_for.saturating_add(1);
        if self.evening_for <= PICTURES_BEFORE_THE_DAWN {
            return;
        }
        let from = (lent.clock)();
        if play.dawn_behind_the_evening() {
            lent.figures
                .note("a_piece_of_a_dawn_ms", (lent.clock)() - from);
        }
    }

    fn now_of(&self, play: &Play, lent: &Lent<'_>) -> Now {
        let middle = play.her_view(lent.turn.into);
        Now {
            is_stopped: self.front.stands() != Stands::Nothing || !play.is_she_walked(),
            milliseconds: *lent.now,
            picture: *lent.picture,
            her: Some(play.day().her().now().place),
            glass: Glass::of_a_camera(middle, ZOOM, lent.fit.is_turned),
        }
    }

    /// Hands each input to the screen that stands, and else to the morning and the controls.
    fn hear(&mut self, play: &mut Play, may_press: bool, lent: &mut Lent<'_>) {
        for input in lent.input {
            match input {
                ScreenInput::Hidden | ScreenInput::KeysLost => {
                    self.returned.leave();
                    if may_press && play.leave_the_window() {
                        self.pause(play);
                    }
                }
                ScreenInput::CameBack => self.returned.come_back(*lent.now),
                ScreenInput::Down(..)
                | ScreenInput::Moved(..)
                | ScreenInput::Hovered(..)
                | ScreenInput::Up(..)
                | ScreenInput::Key { .. } => {}
            }
            let is_heard = self.returned.hears(*lent.now);
            let now = self.now_of(play, lent);
            let at = At {
                now: (lent.clock)(),
                can_draw: lent.surface.is_ready(),
            };
            let of_the_debug_view = self.debug.hears(
                (input, is_heard && may_press),
                (*lent.fit, at),
                play,
                lent.page,
            );
            if of_the_debug_view {
                continue;
            }
            let ground = play.config().ground_rule();
            let asked = self.controls.take(*input, is_heard, &now, ground);
            if !may_press || !is_heard {
                continue;
            }
            if asked == Some(Asked::Pause) {
                self.pause(play);
                continue;
            }
            let is_down = matches!(
                input,
                ScreenInput::Down(..)
                    | ScreenInput::Key {
                        is_down: true,
                        is_repeat: false,
                        ..
                    }
            );
            let is_escape = is_down
                && matches!(
                    input,
                    ScreenInput::Key {
                        key: Key::Escape,
                        ..
                    }
                );
            // The opening shot takes Escape as it takes every key, and no pause opens over it.
            let is_a_pause = is_escape && !play.is_on_the_opening_shot();
            if is_a_pause && self.front.stands() != Stands::Pause {
                self.pause(play);
            } else if self.front.stands() == Stands::Nothing {
                if is_down && play.is_on_the_opening_shot() && !self.has_waited(lent) {
                    self.cuts = true;
                } else if is_down {
                    play.press();
                }
            } else if self.held.is_none() || self.front.stands() == Stands::Pause {
                // In the dark no screen is there to be pressed.
                if let Some(asked) = self.front.input(input, *lent.fit, &self.made) {
                    self.carry_out(asked, play, lent);
                }
            }
        }
    }

    /// What she walks on with is remembered as the pause opens, before the controls let go: asked again while it stands, or
    /// where none opens, they have let go already.
    fn pause(&mut self, play: &Play) {
        if self.front.open_the_pause(play) {
            self.controls.remember_before_the_pause();
        }
    }

    /// What a press on a screen asks for.
    fn carry_out(&mut self, asked: Pressed, play: &mut Play, lent: &mut Lent<'_>) {
        // A saved run's title opens its brief, which is left in turn.
        let begins_a_run = matches!(asked, Pressed::Begin { .. }) && self.taken_up.is_none();
        let begins_a_walk = begins_a_run || matches!(asked, Pressed::GoOn { .. });
        // Day 1's shot of the park, behind a title or a saved run's brief, waits by itself, at the park.
        let is_before_the_first_walk = begins_a_run || play.flow().mode() == day_flow::Mode::Brief;
        let shows_the_park = is_before_the_first_walk && play.opens_on_a_shot();
        if begins_a_walk && !shows_the_park && self.has_to_wait(play, lent) {
            self.held = Some(asked);
            return;
        }
        match asked {
            Pressed::Begin {
                mode,
                is_right,
                is_hard,
                by_key,
            } => {
                if play.flow().mode() != day_flow::Mode::Title || play.day().flow().fade().is_some()
                {
                    return;
                }
                let side = if is_right { Side::Right } else { Side::Left };
                self.controls.set_mode(mode, side);
                self.front.steers_by(mode == Mode::Joystick);
                play.tell(Told::ControlsChosen {
                    joystick: mode == Mode::Joystick,
                    by_key,
                });
                if let Some(taken_up) = self.taken_up {
                    self.front.close_the_title();
                    play.open_the_brief(taken_up);
                    self.front.show_the_evening(play);
                    return;
                }
                play.choose_the_mode(is_hard);
                if self.start != Some(StartMoment::IsOver) {
                    self.come_to(StartMoment::IsOver, lent);
                }
                if !play.leave_the_title() {
                    self.front.close_the_title();
                    self.wait_at_her_door();
                }
            }
            Pressed::GoOn { raised_in } => match play.go_on_from(raised_in) {
                day_flow::Step::CarryToCheckpoint => self.leads_to = Some(Anew::ItsCheckpoint),
                day_flow::Step::NextDay => {
                    self.debug.a_walk_begins(play);
                    self.front.put_the_summary_down();
                    self.wait_at_her_door();
                }
                day_flow::Step::RestartRun => self.leads_to = Some(Anew::ARun),
                day_flow::Step::ShowEnding => {
                    self.front.put_the_summary_down();
                    self.front.show_the_evening(play);
                }
                day_flow::Step::Engage => {
                    self.front.put_the_summary_down();
                    if self.start != Some(StartMoment::IsOver) {
                        self.come_to(StartMoment::IsOver, lent);
                    }
                    self.wait_at_her_door();
                }
                day_flow::Step::ReloadScene => self.leads_to = Some(Anew::TheEscape),
                day_flow::Step::RetrySection => {
                    self.debug.a_walk_begins(play);
                    self.front.put_the_summary_down();
                    self.front.show_the_evening(play);
                }
                day_flow::Step::Nothing
                | day_flow::Step::RetryAuthored
                | day_flow::Step::ShowOutcome => {}
            },
            Pressed::Resume => {
                self.front.close_the_pause();
                self.controls.match_the_pause(false);
                self.controls
                    .go_on_after_the_pause(play.config().ground_rule());
            }
            Pressed::Restart => self.leads_to = Some(Anew::ARun),
            Pressed::Quit => {}
        }
    }
}

/// What the page and the save noted goes into an open log.
fn note(log: &mut RunLog, of_the_page: &mut Vec<String>, of_the_save: &mut RunTrace) {
    if log.is_open() {
        for line in of_the_page.drain(..) {
            log.note_of_the_page(&line);
        }
    }
    log.take(of_the_save);
}

/// The screens, whose words say how she is steered and whose title says the version on a published page. A page built
/// with no channel shows none.
fn front_of(config: &RunConfig, controls: &Controls, build: &BuildInfo) -> Front {
    let mut front = Front::new(config);
    if build.is_published() {
        front.shows_the_version(build.version);
    }
    front.steers_by(controls.now().is_a_joystick);
    front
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
            self.page_notes.push(fault.line());
            self.has_broken = true;
        }
        self.debug.begin_the_picture(lent.clock, lent.figures);
        self.page_notes.extend(lent.sheets.take_problems());
        self.kept.step(lent.turn.seconds);
        self.kept.settle(lent.settled, lent.page);
        let stage = self
            .stage
            .take()
            .expect("put back at the end of each picture");
        let stage = self.go_on(stage, lent);
        self.stage = Some(stage);
    }

    fn log_file(&self, store: &dyn Store) -> Option<String> {
        self.keeping.as_ref().map(|keeping| keeping.file(store))
    }

    /// On the title and in the pause, where she does not walk, and not before the title is there or while it is dark.
    fn offers_the_links(&self) -> bool {
        let stands = self.front.stands();
        matches!(self.stage, Some(Stage::Walked(_)))
            && (stands == Stands::Pause || stands == Stands::Title && self.held.is_none())
    }

    fn file_link(&self) -> Option<&'static str> {
        self.debug.keeps_a_record().then_some(debug_view::LINK)
    }

    fn file(&mut self, time_of_day: &str) -> Option<(String, String)> {
        let run = match &self.stage {
            Some(Stage::Laying(play) | Stage::Waiting(play) | Stage::Walked(play)) => {
                Some(play.run())
            }
            Some(Stage::Asking(..) | Stage::Told) | None => self.run.as_ref(),
        };
        let named = self.config.seed_override();
        let seed = run.map_or(named, |run| run.header().run_seed());
        self.debug.file(seed, time_of_day)
    }

    fn surface_is_new(&mut self) {
        self.painter.lost_the_surface();
    }
}

mod wait;

#[cfg(test)]
mod tests;
