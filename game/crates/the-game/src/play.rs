//! The game as it is played: a run, its city, the day, and **the order of a step**.

use crate::cordon;
use crate::day::{DayInTheMaking, StreetsInTheMaking};
use crate::evening::day_over;
use crate::events::AmongTheOthers;
use crate::indoors::Indoors;
use crate::kept_run::{Due, told_of};
use crate::people::{Streets, seen_from};
use crate::run_log::{RunLog, Watched};
use crate::{City, Counted, Day, Events, Made, People, words};
use atlas_and_ground::GroundAsk;
use base::screen::DESIGN_SIZE;
use base::{
    BlockCause, Bucket, DrawKind, FrameTiming, NoFrameTiming, Rect, RunTrace, Vec2, run_trace,
    tuning,
};
use day_flow::{
    DayOver, LossFraming, LossView, Mode, Moment, Opening, OpeningShot, RunFlow, SceneNews,
    StepOut, TheLoss, finish_day, what_ended_the_day,
};
use facts::{CityNow, RunState, WorldMap};
use figures::{CloudStand, ThoughtOverHer};
use hints::HintWatch;
use paint::{
    DrawList, Drawn, HaloNow, Harbor, Layer, Look, PictureNow, Pictures, Shape, SheetId, Shine,
    lay_over_the_grey, light_of_the_day, lit_by_a_blast, street_lamps_strength,
};
use ports::{
    AllThatLands, BUILDING_STEP, CITY_STEP, CameraWay, CrowdView, Dressing as _, EndsTheEventsDay,
    ExcitementSources, Fronts as _, GroundForTheBaby, HerKeys, HerNow, HerOrder, HerOrders,
    HerPlaced, InView, LiveEvents, Pause, SolidNearHer, SolidThings, SourceId, StepPart, Summary,
    TakesHerPlace, TakesOrders, Told, WorkClock, all_that_lands,
};
use rows::{EventCatalogue, RunConfig};
use screens::BlastLight;
use slide::BodySlide;
use std::ops::Range;
use std::rc::Rc;

/// How far round her solid things are listed: farther than she comes in a step, with her body, the stroller and a shove.
const REACH: f64 = 96.0;
/// How far round the picture what comes into it soon is worked out ahead, in px, and how many pieces a picture.
const AHEAD: f64 = 256.0;
const PIECES_AHEAD: usize = 1;

use flow::dawn_whole;
use rows::day_spec::Section;
use section::{first_section, opening_of, set_out_in};

/// What stands before the first walk.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Opens {
    /// The title: the city lives behind it with all its traffic, she is not there yet, and no clock of the day runs.
    AtTheTitle,
    /// Her door: a run that went back to its checkpoint goes on in a city that never saw what came after it.
    AtHerDoor,
    /// The brief of the escape's section the run is in, over a world that stands still: the last day was won, and no title
    /// comes between the two.
    AtItsBrief,
    /// Nothing: she is the player's from the first step on.
    OnHerWalk,
}

/// How a day is played.
#[derive(Clone)]
pub struct Plays {
    pub opens: Opens,
    /// What work done ahead is timed by.
    pub clock: Rc<dyn WorkClock>,
    /// How many steps the city stood there before the day was put down in it, with nobody out. The scenery's clock ran.
    pub steps_before: u32,
    /// The log the run writes, open where this run keeps one.
    pub log: RunLog,
}

/// She and the camera as a recorded walk had them, handed in in place of her own step and of the camera's.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Placed {
    pub her: HerPlaced,
    pub camera: Vec2,
    pub camera_margin: f64,
}

/// How many steps a city stands before its first day is put down in it, as the old game's does: the crowd and the scenery
/// count them.
pub const STEPS_BEFORE_THE_FIRST_DAY: u32 = 2;
/// How long a step of the city is, in seconds, for what is said before the first one.
const A_STEP: f64 = 1.0 / 30.0;

/// What took the last step that was due. **Only that is drawn between two steps**: everything else stands where it has come
/// to, as the old engine settled whatever its last tick did not move. Drawn between its last two steps all the same, it would
/// go to and fro there for as long as nothing steps it.
#[derive(Clone, Copy, Debug, Default)]
struct Moved {
    her: bool,
    camera: bool,
    events: bool,
    crowd: bool,
    cordon: bool,
}

impl Moved {
    fn note(&mut self, part: StepPart) {
        match part {
            StepPart::Her => self.her = true,
            StepPart::CameraDrawnTo => self.camera = true,
            StepPart::Events => self.events = true,
            StepPart::Crowd => self.crowd = true,
            StepPart::Resistance => self.cordon = true,
            StepPart::Header
            | StepPart::CarsMakeWay
            | StepPart::Day
            | StepPart::LedByAScene
            | StepPart::BuildingClock
            | StepPart::SolidNearHer
            | StepPart::Baby
            | StepPart::CameraPlace
            | StepPart::Contact
            | StepPart::TaskDone
            | StepPart::FrontOrders
            | StepPart::Posters
            | StepPart::HerOrders
            | StepPart::CarFreeStart
            | StepPart::CrowdsOrders
            | StepPart::Blackout
            | StepPart::Hints
            | StepPart::Scenes
            | StepPart::Observers
            | StepPart::ToldIsRead => {}
        }
    }
}

/// Which system a part of a step is charged to in the frame's record: the ones the old game told apart, and what none of them
/// claims under the step's own rest.
fn bucket_of(part: StepPart) -> Bucket {
    match part {
        StepPart::Crowd
        | StepPart::CarsMakeWay
        | StepPart::CrowdsOrders
        | StepPart::CarFreeStart => Bucket::Crowd,
        StepPart::Baby => Bucket::Influence,
        StepPart::Events => Bucket::Events,
        StepPart::Resistance | StepPart::Contact | StepPart::TaskDone => Bucket::Resistance,
        StepPart::Header
        | StepPart::Her
        | StepPart::Day
        | StepPart::LedByAScene
        | StepPart::BuildingClock
        | StepPart::SolidNearHer
        | StepPart::CameraDrawnTo
        | StepPart::CameraPlace
        | StepPart::FrontOrders
        | StepPart::Posters
        | StepPart::HerOrders
        | StepPart::Blackout
        | StepPart::Hints
        | StepPart::Scenes
        | StepPart::Observers
        | StepPart::ToldIsRead => Bucket::PhysicsRest,
    }
}

/// Where of a step a thing is drawn that has `moved` in the last one or not.
fn drawn_at(moved: bool, between: f64) -> f64 {
    if moved { between } else { 1.0 }
}

/// What of a step a morning leaves out and stands before the scene that hands her over, but for the day's tick; and what the
/// resistance's has the cars and the fronts do.
const OWED_AS_SHE_IS_HANDED_OVER: [StepPart; 4] = [
    StepPart::Header,
    StepPart::Resistance,
    StepPart::CarsMakeWay,
    StepPart::FrontOrders,
];

/// The one owner of everything that changes.
pub struct Play {
    config: RunConfig,
    pub(crate) made: Rc<Made>,
    run: RunState,
    city: City,
    people: People,
    day: Day,
    clock: Rc<dyn WorkClock>,
    events: Events,
    /// What the last picture found of all that excites the baby, `None` before the first of the day.
    pub(crate) lands: Option<AllThatLands>,
    /// The seconds of play in this city, which nothing adds to while the world stands: the scenery's clock.
    seconds: f64,
    solid: SolidNearHer,
    moved: Moved,
    /// Everything told in the last step and since, in order.
    told: Vec<Told>,
    /// How much of it was handed to the page, and what of earlier steps was not yet.
    handed_on: usize,
    told_before: Vec<Told>,
    /// What the dawn behind the evening's screen told, which is said as its day begins.
    told_at_dawn: Vec<Told>,
    /// The changes of the save that have come up since the page asked last.
    dues: Vec<Due>,
    /// What is yet to be carried out, and what was in the last step.
    orders: HerOrders,
    carried_out: HerOrders,
    trace: RunTrace,
    log: RunLog,
    /// The pictures the log has been told that no sheet has.
    named_as_missing: Vec<String>,
    /// Filled anew for each picture.
    list: DrawList,
    /// The lines of it the things of the street, the events and the crowd wrote.
    cast: [Range<usize>; 3],
    /// Everything live, wherever it is, for the sheets it will need.
    ahead: DrawList,
    /// What ended the day, for its colors over the grey of a loss.
    cause: DrawList,
    /// Which screen stands before the walk and what its continue leads to.
    flow: RunFlow,
    /// What the evening's screen says of the day that is over, from its end until the next day begins.
    evening: Option<Summary>,
    /// The day that comes, as far as it has dawned behind the evening's screen.
    dawning: Option<Dawning>,
    /// She is the player's from this step on: told once, for the page.
    has_begun: bool,
    /// The word `meters` was carried out.
    has_set_the_meters: bool,
    /// What ended the day, for the beat that follows in the same step.
    loss_behind: Option<day_flow::Behind>,
    halo: screens::ExcitementHalo,
    /// What she thinks. One for the whole run, since what it has taught her is counted there.
    hints: HintWatch,
    /// Where its cloud stands about her, `None` while none is up.
    cloud: Option<CloudStand>,
    /// The title stands, going to black included: she is not there yet.
    is_at_the_title: bool,
    /// She waits behind the title or her door: nothing of the day sees her yet.
    stands_aside: bool,
    /// She has walked these streets since the title: from then on the crowd knows where she is.
    has_been_met: bool,
    /// How many days have begun in this city after the one it opened on, the same day begun again among them.
    days_begun: u32,
    /// Where she stood as the day dawned. The crowd's streets lie round it until she is met or a shot leads them: she is
    /// taken inside for the morning, and nobody on the street goes with her.
    dawned_at: Vec2,
    /// The last picture of the day that is over, shown while the next one dawns behind the evening's screen.
    still: Option<DrawList>,
    /// The escape's building, once she has been in it; the city is lent nothing while she walks there.
    indoors: Option<Indoors>,
    /// The light of the bombs over the escape's streets.
    blast: BlastLight,
}

/// The ground she walks: the building's while she is in it, else the city's of today.
fn world_of<'a>(indoors: &'a Option<Indoors>, city: &'a CityNow<'_>) -> &'a dyn WorldMap {
    match indoors.as_ref().and_then(Indoors::walked) {
        Some(building) => building,
        None => city,
    }
}

/// How far a dawn is. **It is made in pieces**, so that no picture waits for the whole of it.
enum Dawning {
    /// Its ground is painted, and its streets are being laid.
    Painted(Box<StreetsInTheMaking>),
    /// Its streets stand, and its events are being placed.
    Begun(Box<DayInTheMaking>),
    Planned(Box<Day>),
    /// Her walk's events have begun, and what stands round her is being drawn.
    Draws(Box<(Day, Events)>),
    Happens(Box<(Day, Events)>),
    /// The ground is laid, and what lies there and the parks' people are put up.
    Heaped(Box<(Day, Events)>),
    /// They stand, and the resistance's day begins.
    Peopled(Box<(Day, Events)>),
    /// What she comes to in her first steps is being drawn.
    DrawsAhead(Box<(Day, Events)>),
    Laid(Box<(Day, Events)>),
    Done(Box<(Day, Events)>),
}

/// The charges that end with the day. The fire she never met is lit before the day is settled, where the run is free to be read.
struct EndsWithTheDay<'a>(&'a mut Events);

impl EndsTheEventsDay for EndsWithTheDay<'_> {
    fn light_what_she_never_met(&mut self, _: Vec2) {}
    fn end_the_charges_still_running(&mut self, told: &mut Vec<Told>) {
        self.0.end_the_day(told);
    }
}

impl Play {
    /// The day of `run` it stands on, in its city. For a developer the word `at` puts her down at another place than
    /// her door for a look at it, and `tile` in the middle of a tile, which is how the old game's log names a place
    /// ([`words::put_down()`]).
    pub fn begin(
        plays: Plays,
        config: RunConfig,
        made: Rc<Made>,
        mut run: RunState,
        mut city: City,
        query: &str,
    ) -> Self {
        let mut trace = RunTrace::new();
        let at = words::put_down(query, &config, &city.map);
        let mut people = People::of(&city.map, &made);
        people.nobody_was_out_for(plays.steps_before);
        let mut told = vec![Told::DayStarted];
        let mut indoors = None;
        let section = first_section(&config, &run);
        let (day, events) = if section == Section::None {
            dawn_whole(
                (&mut city, &mut people),
                (&config, &made),
                (&mut run, &mut trace, &mut told),
                at,
                (&plays.clock, plays.opens),
            )
        } else {
            let mut set_out = set_out_in(
                (section, config.start_escape_at()),
                (&mut city, &mut people, &mut indoors),
                (&config, &made),
                (&mut run, &mut trace, &mut told),
                &plays.clock,
            );
            if let Some(at) = at {
                let orders = [HerOrder::ResetAt(at, Vec2::DOWN)];
                set_out.0.her.carry_out(&orders);
            }
            set_out
        };
        let of_the_run = (run, trace, told);
        let there = (city, people, indoors);
        Self::of_a_day(plays, (config, made), of_the_run, there, (day, events))
    }

    /// The game with a walk begun in it, whoever planned that: a dawn, a section of the escape, or the file of a staged scene.
    fn of_a_day(
        plays: Plays,
        (config, made): (RunConfig, Rc<Made>),
        (run, trace, told): (RunState, RunTrace, Vec<Told>),
        (city, people, indoors): (City, People, Option<Indoors>),
        (mut day, events): (Day, Events),
    ) -> Self {
        let section = day.spec.section_kind();
        let dawned_at = day.her.now().place;
        let mut flow = RunFlow::new(false);
        flow.set_opening(opening_of(&config, section, plays.opens));
        match plays.opens {
            Opens::AtTheTitle => {
                flow.open_title();
                day.step_out = None;
            }
            // Its brief is opened below, once there is a game to say it of.
            Opens::AtItsBrief => {}
            // Nothing stands before the walk, and the walk has not begun.
            Opens::AtHerDoor => {}
            Opens::OnHerWalk => {
                flow.engage();
                day.flow.engage(&mut Vec::new());
            }
        }
        let is_on_her_walk = plays.opens == Opens::OnHerWalk;
        let mut list = DrawList::default();
        list.lie_under(&city.overhangs);
        let mut play = Self {
            config,
            made,
            run,
            city,
            people,
            day,
            clock: plays.clock,
            events,
            lands: None,
            seconds: f64::from(plays.steps_before) * A_STEP,
            solid: Vec::new(),
            moved: Moved::default(),
            told,
            handed_on: 0,
            told_before: Vec::new(),
            told_at_dawn: Vec::new(),
            dues: Vec::new(),
            orders: Vec::new(),
            carried_out: Vec::new(),
            trace,
            log: plays.log,
            named_as_missing: Vec::new(),
            list,
            cast: Default::default(),
            ahead: DrawList::default(),
            cause: DrawList::default(),
            flow,
            evening: None,
            dawning: None,
            has_begun: false,
            has_set_the_meters: false,
            loss_behind: None,
            halo: screens::ExcitementHalo::default(),
            hints: HintWatch::new(),
            cloud: None,
            still: None,
            is_at_the_title: plays.opens == Opens::AtTheTitle,
            stands_aside: !is_on_her_walk,
            has_been_met: is_on_her_walk,
            days_begun: 0,
            dawned_at,
            indoors,
            blast: BlastLight::default(),
        };
        if play.flow.opening() == Opening::EscapeHandedOver {
            play.told.push(Told::EscapeBegun);
        }
        play.log_the_walk_that_begins(false);
        play.begin_to_think();
        play.begin_the_night_of_the_bombs();
        match plays.opens {
            Opens::AtTheTitle => {}
            Opens::AtItsBrief => play.open_the_sections_brief(),
            Opens::AtHerDoor => play.begin_the_morning(false),
            Opens::OnHerWalk => play.set_the_meters_asked_for(),
        }
        play
    }

    /// One step of a day: one walk over the order of `ports`, and the only one. **Once the day is over the parts of the same
    /// step that the end leaves going still run** ([`StepPart::still_runs_once_the_day_is_over`]), and no step after it does
    /// anything.
    pub fn step(&mut self, delta: f64, keys: HerKeys) {
        self.step_to(delta, keys, None);
    }

    /// As [`Play::step`], each part charged to its system in `timing`.
    pub fn step_timed(&mut self, delta: f64, keys: HerKeys, timing: &mut dyn FrameTiming) {
        self.take_a_step(delta, (keys, None), timing);
    }

    /// A step was due and a screen over the game kept it from being taken.
    pub fn stand_still(&mut self) {
        self.moved = Moved::default();
    }

    /// As [`Play::step`], with her and the camera put where `at` says if it says so.
    pub fn step_to(&mut self, delta: f64, keys: HerKeys, at: Option<&Placed>) {
        self.take_a_step(delta, (keys, at), &mut NoFrameTiming);
    }

    fn take_a_step(
        &mut self,
        delta: f64,
        (keys, at): (HerKeys, Option<&Placed>),
        timing: &mut dyn FrameTiming,
    ) {
        self.told_before
            .extend(self.told.drain(..).skip(self.handed_on));
        self.handed_on = 0;
        self.with_the_log(|log, watched, _, _, _| log.a_step_begins(watched));
        self.carried_out.clear();
        self.moved = Moved::default();
        let mut pause = self.pause();
        // Before anything of the step, so that a run settled in it has it.
        if pause == Pause::No && self.end().is_none() {
            self.run.header_mut().count_a_play_tick();
        }
        let order: &[StepPart] = if self.is_indoors() {
            &BUILDING_STEP
        } else {
            &CITY_STEP
        };
        for part in order.iter().copied() {
            let ended = self.end().is_some();
            let runs = if ended && pause == Pause::No {
                part.still_runs_once_the_day_is_over(self.what_the_end_leaves_going())
            } else {
                part.steps_under(pause)
            };
            if !runs {
                continue;
            }
            let told_before = self.told.len();
            let was_a_morning = pause == Pause::HerAndTheCity;
            self.moved.note(part);
            let before = timing.enter(bucket_of(part));
            self.take_the_part(part, delta, (keys, at));
            timing.leave(before);
            if part == StepPart::LedByAScene && was_a_morning && self.pause() == Pause::No {
                // She was handed over: the step is one of her walk from here on, and what went by as a morning is made up. The
                // day's own tick is the flow's.
                pause = Pause::No;
                self.run.header_mut().count_a_play_tick();
                for owed in OWED_AS_SHE_IS_HANDED_OVER {
                    self.take_the_part(owed, delta, (keys, at));
                }
            }
            if part.may_end_the_day() || part == StepPart::LedByAScene {
                let told = &self.told[told_before..];
                let city = self.city.now();
                self.day.hear(told, city, &mut self.run, &mut self.trace);
                self.settle_the_day();
                let turned_home = self.told[told_before..].contains(&Told::ReturnBegan);
                let is_owed = self.day.spec.owes_her_a_return();
                if turned_home && is_owed && self.end().is_none() {
                    self.with_the_events(Events::owe_the_return);
                }
            }
            if self.told.len() > told_before {
                self.light_what_went_off(told_before);
                self.with_the_log(|log, watched, _, told, trace| log.hear(watched, told, trace));
            }
        }
        if pause == Pause::No && self.end().is_some() {
            self.hold_the_loss();
        }
        if pause == Pause::Still {
            return;
        }
        // The old game runs them once a frame, behind every part of the step, on the picture the camera has come to.
        if !self.is_indoors() {
            let view = self.crowd_view();
            self.city.park_people.step(delta, Some(view.drawn));
        }
        self.seconds += delta;
    }

    fn take_the_part(
        &mut self,
        part: StepPart,
        delta: f64,
        (keys, at): (HerKeys, Option<&Placed>),
    ) {
        let view = self.crowd_view();
        let has_tasks = self.day.spec.runs_the_resistance();
        let city = &mut self.city;
        let now = CityNow {
            map: &city.map,
            today: &city.today,
        };
        match part {
            StepPart::Header => self.day.watch_the_doorstep(city),
            StepPart::Day => self.day.tick(delta, now, &mut self.told),
            StepPart::SolidNearHer => {
                self.solid.clear();
                let near = Rect::at(self.day.her.now().place, Vec2::ZERO).grow(REACH);
                match self.indoors.as_ref().and_then(Indoors::walked) {
                    Some(building) => building.solid_within(near, &mut self.solid),
                    None => {
                        let owners: [&dyn SolidThings; 5] = [
                            &city.houses,
                            &city.walls,
                            &city.things,
                            &city.dressing,
                            &city.cordon,
                        ];
                        for owner in owners {
                            owner.solid_within(near, &mut self.solid);
                        }
                    }
                }
                let events = self.events.living();
                events.solid_within(near, &mut self.solid);
            }
            StepPart::Her => {
                let her = &mut self.day.her;
                let world = world_of(&self.indoors, &now);
                match at {
                    Some(at) => her.step_to(delta, &keys, world, &at.her),
                    None => her.step(delta, &keys, world, &BodySlide, &self.solid),
                };
            }
            StepPart::Baby => self.step_the_baby(delta),
            StepPart::CameraPlace => match at {
                Some(at) => self.day.her.note_the_camera_at(at.camera, at.camera_margin),
                None => self.day.her.note_the_camera(),
            },
            StepPart::HerOrders | StepPart::CrowdsOrders => {
                self.day.her.carry_out(&self.orders);
                self.carried_out.append(&mut self.orders);
            }
            StepPart::CameraDrawnTo => self.day.her.end_the_step(),
            StepPart::Crowd => {
                let streets = Streets {
                    city: now,
                    lights: &mut city.signals,
                };
                let seen = (&view, self.lands.as_ref());
                let says = (&mut self.orders, &mut self.told);
                let her = self.day.her.now();
                let camera = self.day.flow.way_of_the_shot(her);
                let shot = camera.as_ref().map(|camera| camera as &dyn CameraWay);
                // The crowd goes with what the last picture showed, which is never farther than the step before.
                let shot_now = self.day.flow.shot();
                let stands_at = if self.has_been_met {
                    her.place
                } else {
                    self.dawned_at
                };
                let focus = shot_now.map_or(stands_at, |shot| shot.drawn_from(0.0));
                let her = self.has_been_met.then_some(her);
                self.people
                    .step(streets, (her, focus, shot), seen, delta, says);
            }
            // The escape knows no task: what is asked of the resistance is asked on a day alone.
            StepPart::Resistance | StepPart::Contact | StepPart::TaskDone if !has_tasks => {}
            StepPart::Resistance => {
                self.with_the_events(|events, among| events.happen(delta, among));
            }
            StepPart::Events => {
                self.day.look();
                let told_before = self.told.len();
                self.with_the_events(|events, among| events.step(delta, among));
                self.say_what_the_crowd_gives_her(told_before);
                self.stand_the_heaps_anew();
                self.watch_the_vents(delta);
            }
            StepPart::Contact => self.with_the_events(|events, among| events.touch(delta, among)),
            StepPart::TaskDone => self.with_the_events(Events::carry_out_the_touch),
            StepPart::Blackout => self.with_the_events(Events::darken),
            StepPart::Posters => self.step_the_posters(delta),
            StepPart::CarsMakeWay => {
                let tiles = self.events.take_the_ground_cars_leave();
                let streets = Streets {
                    city: now,
                    lights: &mut city.signals,
                };
                let at = self.day.her.now().place;
                self.people.clear_of_cars(streets, (&view, at), &tiles);
            }
            StepPart::FrontOrders => {
                let orders = self.events.take_what_the_fronts_do();
                if !orders.is_empty() {
                    city.houses
                        .carry_out(&orders, &city.map, &self.run, &mut self.trace);
                }
            }
            StepPart::Scenes => {
                if let Some(walk) = &mut self.day.step_out {
                    let walked = walk.step(delta, self.day.her.now(), &mut self.orders);
                    if let Some(place) = walked.stand_at {
                        self.day.her.stand_level_with(place);
                    }
                    self.day.her.carry_out(&self.orders);
                    self.carried_out.append(&mut self.orders);
                }
                self.run_the_scenes(delta);
                if self.pause() == Pause::No {
                    self.blast.step(delta);
                }
            }
            StepPart::LedByAScene => {
                self.lead_her(delta);
                self.walk_her_out_of_the_city();
            }
            StepPart::BuildingClock => {
                if let Some(indoors) = &mut self.indoors {
                    indoors.step(delta);
                }
            }
            StepPart::Hints => self.think(delta),
            // The crowd steps it itself, within its own part.
            StepPart::CarFreeStart | StepPart::ToldIsRead => {}
            StepPart::Observers => self.see_the_step(delta),
        }
    }

    /// An event that bumps her has told nothing of the crowd, which it cannot ask: what the crowd gives her then is said
    /// before the crowd goes on.
    fn say_what_the_crowd_gives_her(&mut self, told_before: usize) {
        let place = self.day.her.now().place;
        for told in &mut self.told[told_before..] {
            if let Told::CrowdBumped(_, given @ None) = told {
                let each = self.people.sources().sources_at(&self.city.now(), place);
                *given = Some(each.iter().fold(0.0, |sum, (_, rate)| sum + rate));
            }
        }
    }

    /// Lends the log what it watches a walk with.
    fn with_the_log(
        &mut self,
        call: impl FnOnce(&mut RunLog, Watched<'_>, &RunConfig, &[Told], &mut RunTrace),
    ) {
        let watched = Watched {
            city: &self.city,
            now: self.city.now(),
            building: self.indoors.as_ref().and_then(Indoors::walked),
            day: &self.day,
            events: &self.events,
            people: &self.people,
            run: &self.run,
        };
        let (config, told) = (&self.config, &self.told);
        call(&mut self.log, watched, config, told, &mut self.trace);
    }

    /// A day is planned and she stands where it begins.
    fn log_the_walk_that_begins(&mut self, restarted: bool) {
        self.with_the_log(|log, watched, config, _, trace| {
            log.a_walk_begins(watched, restarted, config, trace);
        });
    }

    /// [`StepPart::Observers`]. The log looks round her once she is the player's: a morning's steps are none of her walk, and
    /// what is told in them it hears all the same.
    fn see_the_step(&mut self, delta: f64) {
        if self.pause() != Pause::No {
            return;
        }
        self.with_the_log(|log, watched, _, told, trace| log.see(watched, told, delta, trace));
    }

    /// The crews and the sheets she tears.
    fn step_the_posters(&mut self, delta: f64) {
        let her = self.day.her.now();
        let view = self.day.view();
        let seen = (
            &view as &dyn InView,
            self.events.living() as &dyn LiveEvents,
        );
        let says = (&mut self.told, &mut self.trace);
        let brings_somebody = self
            .city
            .step_the_posters(delta, her, seen, &mut self.run, says);
        if brings_somebody && self.day.spec.sends_a_pursuer_for_a_torn_poster() {
            self.with_the_events(Events::send_a_pursuer);
        }
    }

    fn step_the_baby(&mut self, delta: f64) {
        let city = self.city.now();
        let her = self.day.her.now();
        let ground = match self.indoors.as_ref().filter(|_| self.is_indoors()) {
            Some(indoors) => indoors.ground_for_the_baby(her.place),
            None => GroundForTheBaby::of_the_city(
                city,
                her.place,
                self.run.resistance().is_carrying_package(),
            ),
        };
        let world = world_of(&self.indoors, &city);
        let baby = &mut self.day.baby;
        let mut sources: [&mut dyn ExcitementSources; 2] =
            [self.events.living_mut(), self.people.sources_mut()];
        baby.step(delta, her, world, &ground, &mut sources, &mut self.told);
        let is_awake = baby.now().state == base::BabyState::Awake;
        self.day.her.hear_of_the_baby(is_awake, baby.cue());
    }

    /// Lends her thoughts what they read of the game and what they write on.
    fn with_her_thoughts(
        &mut self,
        call: impl FnOnce(&mut HintWatch, &hints::Around<'_>, &HerNow, &mut hints::Says<'_>),
    ) {
        let around = hints::Around {
            city: self.city.now(),
            events: self.events.living(),
            view: &self.day.view(),
            pictures: &self.made.pictures,
            sizes: &self.made.sizes,
            route: self.day.lesson_walked(),
            mark: self.events.mark_on_offer(),
        };
        let mut says = hints::Says {
            ledger: self.run.hints_mut(),
            trace: &mut self.trace,
            told: &mut self.told,
        };
        call(&mut self.hints, &around, self.day.her.now(), &mut says);
    }

    /// Her thoughts begin a walk, once its day is planned: nothing of the last one stands over her.
    fn begin_to_think(&mut self) {
        self.with_her_thoughts(|hints, around, _, says| {
            hints.begin_walk(around, says);
            hints.get_ready(around);
        });
    }

    /// [`StepPart::Hints`]. **Behind the title and at her door she thinks nothing**, though the order of a step has the part
    /// go on there: nobody walks yet.
    fn think(&mut self, delta: f64) {
        if self.stands_aside {
            return;
        }
        let was_up = self.hints.bubble().is_some();
        self.with_her_thoughts(|hints, around, her, says| hints.step(around, her, delta, says));
        self.stand_the_cloud(was_up, delta);
    }

    /// The cloud goes up over her, stands on or is gone. **What it says may change under it**, which is told as a thought put
    /// up: so a cloud that goes up is one where none was, and not one that is told.
    fn stand_the_cloud(&mut self, was_up: bool, delta: f64) {
        let view = self.shown(1.0);
        let her = self.day.her.seen();
        let stood = self.cloud.take().filter(|_| was_up);
        self.cloud = self.hints.bubble().map(|_| match stood {
            Some(mut cloud) => {
                cloud.stands_on(her, view, delta);
                cloud
            }
            None => CloudStand::goes_up(her, view),
        });
    }

    /// Which corners of the screen the controls cover, in the layout's px.
    pub fn cover(&mut self, corners: &[Rect]) {
        self.day.covered = corners.first_chunk().copied();
    }

    /// Lends the live events everything they ask of the rest.
    fn with_the_events(&mut self, call: impl FnOnce(&mut Events, &mut AmongTheOthers<'_>)) {
        let is_she_here = !self.stands_aside;
        let told_before = self.told.len();
        let mut among = AmongTheOthers {
            city: &mut self.city,
            building: self.indoors.as_mut().and_then(Indoors::walked_mut),
            day: &mut self.day,
            run: &mut self.run,
            people: &mut self.people,
            made: &self.made,
            is_she_here: &is_she_here,
            lands: self.lands.as_ref(),
            orders: &mut self.orders,
            told: &mut self.told,
            trace: &mut self.trace,
        };
        call(&mut self.events, &mut among);
        let days = (&mut self.run, &mut self.trace);
        let told = &self.told[told_before..];
        keep_for_the_days_to_come(days, (self.city.now(), &*self.city.rows), told);
    }

    fn stand_the_heaps_anew(&mut self) {
        if self.events.has_moved_a_heap() {
            let City {
                map,
                things,
                dressing,
                ..
            } = &mut self.city;
            things.lay(map, dressing.laid(), &self.made.pictures);
        }
    }

    /// How the day ended, `None` while it runs.
    pub fn end(&self) -> Option<&DayOver> {
        self.day.end()
    }

    /// The seconds of play in this city so far.
    pub(crate) fn seconds(&self) -> f64 {
        self.seconds
    }

    /// Everything told in the last step, in order.
    pub fn told(&self) -> &[Told] {
        &self.told
    }

    /// Everything told since this was asked last, whoever told it, for the page's own listeners.
    pub fn take_what_was_told(&mut self) -> Vec<Told> {
        let mut told = std::mem::take(&mut self.told_before);
        told.extend_from_slice(self.told.get(self.handed_on..).unwrap_or_default());
        self.handed_on = self.told.len();
        told
    }

    /// Something the page did that the game's listeners hear of.
    pub fn tell(&mut self, told: Told) {
        self.told.push(told);
    }

    /// The changes of the save that have come up since this was asked last, in order.
    pub fn take_what_is_due(&mut self) -> Vec<Due> {
        std::mem::take(&mut self.dues)
    }

    /// Everything she was ordered in the last step, whoever ordered it, in order.
    pub fn carried_out(&self) -> &[HerOrder] {
        &self.carried_out
    }

    pub fn events(&self) -> &Events {
        &self.events
    }

    pub fn run(&self) -> &RunState {
        &self.run
    }

    /// The run and its log, for the city it goes on in.
    pub fn into_run(mut self) -> (RunState, RunLog) {
        self.write_down();
        (self.run, self.log)
    }

    /// Whether this run writes its log.
    pub(crate) fn keeps_a_log(&self) -> bool {
        self.log.is_open()
    }

    /// The log of this run, for what the page alone knows.
    pub fn log_mut(&mut self) -> &mut RunLog {
        &mut self.log
    }

    /// Puts into the log what was noted since. **Not while the next day dawns behind the evening's screen**: its lines stand
    /// under its own header.
    fn write_down(&mut self) {
        if self.dawning.is_none() {
            self.log.take(&mut self.trace);
        }
    }

    /// What of everything lands on her now, for the carets and the halos of the steps that come: done once a picture, before
    /// anything is drawn ([`ports::PicturePart::Glows`]), and by whoever plays with no picture.
    pub fn see_what_lands(&mut self) {
        let (her, baby) = (self.day.her.now(), self.day.baby.now());
        let sources: [&dyn ExcitementSources; 2] = [self.events.living(), self.people.sources()];
        let city = self.city.now();
        let world = world_of(&self.indoors, &city);
        self.lands = Some(all_that_lands(&sources, world, her, baby));
    }

    /// Everybody on the street, and those of them in the picture.
    pub fn counted(&self) -> [Counted; 2] {
        self.people.counted(self.crowd_view().shown)
    }

    /// The people in the parks, and those of them in the picture.
    pub fn counted_in_the_parks(&self) -> [usize; 2] {
        let shown = self.crowd_view().shown;
        let places = self.city.park_people.places();
        places.fold([0, 0], |[all, seen], place| {
            [all + 1, seen + usize::from(shown.has_point(place))]
        })
    }

    /// What the crowd takes for seen: the picture of the camera as it was noted last.
    pub fn crowd_view(&self) -> CrowdView {
        seen_from(self.looks_at())
    }

    /// She stands at `place` and looks as she did.
    #[cfg(test)]
    pub(crate) fn put_her(&mut self, place: Vec2) {
        let facing = self.day.her.now().facing;
        self.day
            .her
            .carry_out(&[ports::HerOrder::ResetAt(place, facing)]);
    }

    /// Writes the picture `between` the last two steps on the list, 0 for the step before and 1 for the last one. Whoever has
    /// something to add, the controls, adds it before [`DrawList::sort`]. **She and the camera are both drawn there**, so that neither jumps from step to step;
    /// what the last step left alone stands ([`Moved`]).
    pub fn draw(&mut self, between: f64) -> &mut DrawList {
        if let Some(still) = &self.still {
            self.list.clone_from(still);
            return &mut self.list;
        }
        self.see_what_lands();
        if self.is_indoors() {
            return self.draw_the_building(between);
        }
        self.shut_the_door_behind_her(drawn_at(self.moved.her, between));
        let (city, left) = (&self.city, self.day.left());
        let view = self.shown(between);
        self.list.begin(PictureNow {
            view,
            seconds: self.seconds,
            light: lit_by_a_blast(
                light_of_the_day(left, self.run.current_act()),
                self.blast.light(),
            ),
            daylight: left,
            lamps: street_lamps_strength(left, city.has_power()),
            is_powered: city.has_power(),
        });
        let mut list = std::mem::take(&mut self.list);
        self.cast = self.write_the_city(between, &mut list);
        self.list = list;
        let of_the_events = drawn_at(self.moved.events, between);
        let of_the_crowd = drawn_at(self.moved.crowd, between);
        self.draw_the_end_of_the_day(view, [of_the_events, of_the_crowd]);
        self.draw_the_black_of_a_door();
        &mut self.list
    }

    /// Everything of the city that shows in the view of `list`, `between` the last two steps, and the lines of it the things
    /// of the street, the events and the crowd wrote.
    fn write_the_city(&mut self, between: f64, list: &mut DrawList) -> [Range<usize>; 3] {
        let hers = drawn_at(self.moved.her, between);
        let of_the_events = drawn_at(self.moved.events, between);
        let of_the_crowd = drawn_at(self.moved.crowd, between);
        let shows_her = !self.is_at_the_title;
        let glows = self.rims_now();
        let (city, day, made) = (&mut self.city, &self.day, &*self.made);
        list.show_carets(day.flow.loss_marks().is_none());
        list.count_as(DrawKind::Scenery);
        city.ground.draw(
            &GroundAsk {
                city: CityNow {
                    map: &city.map,
                    today: &city.today,
                },
                dressing: &city.dressing,
                route: Some(day.streets.walk()),
                pictures: &made.pictures,
            },
            list,
        );
        made.chalk_marks
            .draw(self.events.marks(), &made.pictures, list);
        city.shades.draw_on_the_ground(list);
        made.edge.draw(&city.edge, between, &made.pictures, list);
        city.houses
            .draw(&city.windows, &city.shades, &made.pictures, list);
        let from = list.drawn().len();
        city.things
            .draw(&city.signals, between, &made.pictures, list);
        let of_the_street = from..list.drawn().len();
        // The water lies on the fountain's stone, so it is written after it.
        for fountain in &day.fountains {
            made.fountain.draw(fountain, between, &made.pictures, list);
        }
        // Behind the things of the street, as the old game stood them: who sits lies over their bench where feet are level.
        Look::<()>::draw(&city.park_people, &(), between, &made.pictures, list);
        // She, what happens, then the crowd: so they stand in the old game's tree, which is who is behind whom where their
        // feet are level.
        list.count_as(DrawKind::Player);
        if shows_her {
            let her = day.her.seen();
            made.her.draw(her, hers, &made.pictures, list);
            if let (Some(thought), Some(stands)) = (self.hints.bubble(), self.cloud) {
                let over = ThoughtOverHer {
                    her,
                    thought,
                    view: list.now().view,
                    stands,
                };
                made.thought.draw(&over, hers, &made.pictures, list);
            }
        }
        list.count_as(DrawKind::Events);
        let from = list.drawn().len();
        if !self.config.leaves_out_the_events() {
            self.events
                .draw(of_the_events, &glows, &made.pictures, list);
        }
        let of_the_day = from..list.drawn().len();
        list.count_as(DrawKind::Crowd);
        if !self.config.leaves_out_the_crowd() {
            self.people.draw(of_the_crowd, &glows, made, list);
        }
        cordon::draw(
            &city.cordon,
            drawn_at(self.moved.cordon, between),
            made,
            list,
        );
        let of_the_people = of_the_day.end..list.drawn().len();
        list.count_as(DrawKind::Other);
        [of_the_street, of_the_day, of_the_people]
    }

    /// What the flow lays over the world, `view` of it in the picture: the morning's cover, the beat on a loss with the colors of what caused it,
    /// and the grey behind a loss's screen. The events and the crowd are drawn at these places between two steps.
    fn draw_the_end_of_the_day(&mut self, view: Rect, [of_the_events, of_the_crowd]: [f64; 2]) {
        let screen = Rect::new(0.0, 0.0, DESIGN_SIZE.x(), DESIGN_SIZE.y());
        let (list, day, made) = (&mut self.list, &self.day, &*self.made);
        day.flow.draw(view, screen, list);
        // What ended the day keeps its colors while all round it is grey.
        if let Some(cause) = day.flow.loss_marks().and_then(|marks| marks.cause) {
            let thing = &mut self.cause;
            thing.begin(list.now());
            match cause {
                SourceId::Event(id) => {
                    self.events
                        .draw_one(id, of_the_events, &made.pictures, thing);
                }
                SourceId::Crowd(id) => self.people.draw_one(id, of_the_crowd, made, thing),
                SourceId::Bump(_) => {}
            }
            thing.sort();
            lay_over_the_grey(thing, list);
        }
        // The world stays grey behind the screen of a loss, which comes up in the step the beat ends in. A run whose last
        // nerve its load spent ends in a loss too, before its day began.
        let has_ended_before_its_day = self.flow.mode() == Mode::Ending && day.end().is_none();
        if self
            .evening
            .as_ref()
            .is_some_and(|said| said.tells_of_a_loss)
            && (matches!(day.flow.moment(), Moment::LossShown(_)) || has_ended_before_its_day)
        {
            let grey = Shine::LossDrain {
                drained: 1.0,
                rim: 0.0,
                clear: 0.5,
            };
            list.add(Drawn::new(Layer::Overhead, 0.0, Shape::Filled(view)).shining(grey));
        }
    }

    /// The rims of this picture; in the beat on a loss the cause's alone, full and white.
    pub(crate) fn rims_now(&self) -> Vec<(SourceId, HaloNow)> {
        match self.day.flow.loss_marks() {
            None => self.halo.rims().to_vec(),
            Some(marks) => {
                let full = HaloNow {
                    color: base::Color::WHITE,
                    strength: 1.0,
                };
                marks.cause.map(|cause| (cause, full)).into_iter().collect()
            }
        }
    }

    /// The list of the last picture before it is in its order, what the developer's lines on it are drawn from, and the lines
    /// of it in which the things of the street, the events and the crowd cast their shadows.
    pub(crate) fn under_the_debug_view(
        &mut self,
    ) -> (&mut DrawList, Watched<'_>, &[Range<usize>; 3]) {
        let of = Watched {
            city: &self.city,
            now: self.city.now(),
            building: self.indoors.as_ref().and_then(Indoors::walked),
            day: &self.day,
            events: &self.events,
            people: &self.people,
            run: &self.run,
        };
        (&mut self.list, of, &self.cast)
    }

    /// The last picture of a day that is over stands for the city, where the next one dawns already.
    pub(crate) fn shows_the_last_picture_of_a_day(&self) -> bool {
        self.still.is_some()
    }

    /// Everything is written on the last picture's list: it is put in its order.
    pub(crate) fn finish_the_picture(&mut self) -> &mut DrawList {
        self.list.sort();
        &mut self.list
    }

    /// The list of the last picture, as [`Play::draw`] and whoever sorted it left it.
    pub fn last_drawn(&self) -> &DrawList {
        &self.list
    }

    pub(crate) fn made(&self) -> Rc<Made> {
        Rc::clone(&self.made)
    }

    pub fn pictures(&self) -> &dyn Pictures {
        self.made.pictures()
    }

    /// Works out a little of what lies round the picture, so that none has to wait for it. How many pieces it did.
    pub fn work_ahead(&mut self) -> usize {
        if self.is_indoors() {
            return 0;
        }
        let around = seen_from(self.looks_at()).shown.grow(AHEAD);
        let (city, made) = (&mut self.city, &*self.made);
        let done = city.shades.work_ahead(around, PIECES_AHEAD);
        if done > 0 {
            return done;
        }
        city.houses
            .work_ahead(around, PIECES_AHEAD, &city.shades, &made.pictures)
    }

    /// The sheets the picture at this place is drawn from, for the start, which waits for them. Behind a title it is these
    /// alone: she is not drawn there, and every way from there to her waits for the day's sheets.
    pub fn sheets_in_view(&mut self) -> Vec<SheetId> {
        let made = Rc::clone(&self.made);
        let mut sheets = self.draw(1.0).sheets(&made.pictures);
        if self.is_at_the_title {
            return sheets;
        }
        // Else she is the first thing a player looks for. And a door is a cut: whatever lies behind any of them has to be here
        // before she sets out.
        let hers = self.sheets_of_her();
        for sheet in hers.into_iter().chain(self.sheets_of_the_building()) {
            if !sheets.contains(&sheet) {
                sheets.push(sheet);
            }
        }
        sheets
    }

    /// The sheets she is drawn from as she is made for this walk, with the stroller or with the baby on her arm.
    fn sheets_of_her(&mut self) -> Vec<SheetId> {
        let (made, her) = (&*self.made, self.day.her.seen());
        self.ahead.begin(self.list.now());
        made.her.draw(her, 1.0, &made.pictures, &mut self.ahead);
        self.ahead.sheets(&made.pictures)
    }

    /// The sheets everything that is live is drawn from as it is now, in the picture or not. It comes into the world long
    /// before she can see it, so whoever fetches these has them when it comes into the picture.
    pub fn sheets_of_the_events(&mut self) -> Vec<SheetId> {
        let half = f64::from(u16::MAX);
        self.sheets_of_the_events_in(Rect::new(-half, -half, half * 2.0, half * 2.0))
    }

    /// The same of those in the picture alone, for a start that waits for these: known as soon as the day stands, before
    /// what lies round her is worked out.
    pub fn sheets_of_the_events_in_view(&mut self) -> Vec<SheetId> {
        self.sheets_of_the_events_in(self.shown(1.0))
    }

    fn sheets_of_the_events_in(&mut self, view: Rect) -> Vec<SheetId> {
        self.ahead.begin(PictureNow {
            view,
            ..self.list.now()
        });
        let pictures = &self.made.pictures;
        self.events.draw(1.0, &[], pictures, &mut self.ahead);
        match self.indoors.as_ref().filter(|here| here.walked().is_some()) {
            Some(indoors) => indoors.draw(pictures, &mut self.ahead),
            None => cordon::draw(&self.city.cordon, 1.0, &self.made, &mut self.ahead),
        }
        self.ahead.sheets(pictures)
    }

    pub fn city(&self) -> &City {
        &self.city
    }

    pub fn people(&self) -> &People {
        &self.people
    }

    /// The ground she walks: the building's while she is in it, else the city's of today.
    pub fn read_her_ground<R>(&self, read: impl FnOnce(&dyn WorldMap) -> R) -> R {
        read(world_of(&self.indoors, &self.city.now()))
    }

    pub fn day(&self) -> &Day {
        &self.day
    }

    pub fn config(&self) -> &RunConfig {
        &self.config
    }

    /// Where the city's harbor is, which the painter has to know before its first picture.
    pub fn harbor(&self) -> Harbor {
        self.city.ground.harbor()
    }

    /// The lines of the log since the last call: asked in every picture, in most of which there are none. A picture no sheet
    /// has is named once in a run.
    pub fn take_lines(&mut self) -> Vec<String> {
        self.write_down();
        let missing = self.city.things.missing_pictures().iter();
        let missing = missing.chain(self.city.park_people.missing_pictures());
        for name in missing {
            if !self.named_as_missing.contains(name) {
                self.named_as_missing.push(name.clone());
                self.log
                    .note_of_the_page(&format!("no sheet has the picture {name}"));
            }
        }
        self.log.take_lines()
    }
}

/// The mark a fire leaves, whichever it was. No block waits for what a barricade leaves, which the old game named beside it.
const BURNT: &str = "burnt_shell";

/// Writes what the events left behind on the run, which the dawns to come are planned by: the marks on the city, the rows
/// that come once in a run, and how many riders were drawn from the pelican's bag. Right behind the call that told it, since
/// a day that is lost gives back what it spent. **A fire may be what the block it burnt in waited for**: that street is
/// ashes from the next morning on.
fn keep_for_the_days_to_come(
    (run, trace): (&mut RunState, &mut RunTrace),
    (city, rows): (CityNow<'_>, &EventCatalogue),
    told: &[Told],
) {
    for told in told {
        match told {
            Told::ScarLeft(kind, place) => {
                let mut leaves_it = rows.all().iter().filter(|row| row.scar_id() == *kind);
                let by = leaves_it.next().map_or("", |row| row.id());
                let at = run_trace::tile(city.world_to_tile(*place));
                trace.note("scar", format!("{kind} left at {at} by {by}"));
                run.add_scar(kind, *place);
                if *kind == BURNT {
                    let (day, block) = (run.day(), city.map.block_at(*place));
                    let arcs = run.attempt_spend_mut().block_arcs_mut();
                    arcs.apply_cause(
                        city.map.plans_by_block(),
                        block,
                        BlockCause::Fire,
                        day,
                        trace,
                    );
                }
            }
            Told::OneShotSpent(row) => run.attempt_spend_mut().consume_one_shot(row),
            Told::PelicanDrawn => run.pelican_mut().count_a_draw(),
            _ => {}
        }
    }
}

/// A run at its beginning, or on the day the address asks for, in the mode, with the nerves and with the tasks done that it
/// asks for: who walks is known before there is a city.
pub fn run_of(seed: i64, config: &RunConfig) -> RunState {
    let mut run = RunState::new();
    run.start_run(seed);
    match config.parent_override() {
        "father" => run.header_mut().set_parent_is_father(true),
        "mother" => run.header_mut().set_parent_is_father(false),
        _ => {}
    }
    // The escape on demand is a run of its own on its first day, whatever day is asked for.
    if config.day_override() > 0 && !config.starts_in_the_escape() {
        run.header_mut().set_day(config.day_override());
    }
    if config.asks_for_hard_mode() {
        run.choose_mode(true, &mut RunTrace::new());
    }
    if config.nerves_override() > 0 {
        run.header_mut().set_nerves(config.nerves_override());
    }
    // Before the first dawn, which photographs them, so that a day begun again has as many.
    if config.tasks_override() >= 0 {
        let tasks = config.tasks_override();
        run.resistance_mut().set_progress(tasks);
    }
    run
}

mod days_sheets;
mod flow;
mod section;
mod staged;
pub use staged::{
    Actor, CrowdOfAScene, OnAScene, SceneBegins, SceneDawn, Staged, StagedEvent, Stages,
};
#[cfg(test)]
pub(crate) mod tests;
