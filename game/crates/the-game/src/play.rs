//! The game as it is played: a run, its city, the day, and **the order of a step**.

use crate::events::AmongTheOthers;
use crate::people::{Streets, seen_from};
use crate::stands_in::{Sent, StandsIn};
use crate::{City, Counted, Day, DayEnd, Events, Made, People, words};
use atlas_and_ground::GroundAsk;
use base::{Cell, DrawKind, Rect, RunTrace, Vec2, tuning};
use facts::{CityNow, RunState};
use paint::{DrawList, Harbor, Look, PictureNow, SheetId, light_of_the_day, street_lamps_strength};
use ports::{
    AllThatLands, CITY_STEP, CrowdView, Dressing as _, ExcitementSources, GroundForTheBaby,
    HerKeys, HerOrder, HerOrders, HerPlaced, InView, LiveEvents, Pause, SolidNearHer, SolidThings,
    StepPart, TakesHerPlace, TakesOrders, Told, WorkClock, all_that_lands,
};
use rows::RunConfig;
use slide::BodySlide;
use std::rc::Rc;

/// How far round her solid things are listed: farther than she comes in a step, with her body, the stroller and a shove.
const REACH: f64 = 96.0;
/// How far round the picture what comes into it soon is worked out ahead, in px, and how many pieces a picture.
const AHEAD: f64 = 256.0;
const PIECES_AHEAD: usize = 1;

/// How far the root goes with a day.
#[derive(Clone)]
pub enum Plays {
    /// As the page shows it: **no live event, since nothing draws them yet** and what nobody sees may not stop her; a day has
    /// no end of its own, and one in which a car struck her begins anew at her door.
    AsThePageShows,
    /// The whole day with its events, to its end.
    TheWholeDay {
        /// What work done ahead is timed by.
        clock: Rc<dyn WorkClock>,
        /// How many steps the city stood there before the day was put down in it, with nobody out.
        steps_before: u32,
    },
}

/// She and the camera as a recorded walk had them, handed in in place of her own step and of the camera's.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Placed {
    pub her: HerPlaced,
    pub camera: Vec2,
    pub camera_margin: f64,
}

/// How long a step of the city is, in seconds, for what is said before the first one.
const A_STEP: f64 = 1.0 / 30.0;

/// The one owner of everything that changes.
pub struct Play {
    config: RunConfig,
    pub(crate) made: Rc<Made>,
    run: RunState,
    city: City,
    people: People,
    day: Day,
    plays: Plays,
    /// `None` where the page has none.
    events: Option<Events>,
    /// What the last picture found of all that excites the baby, `None` before the first of the day.
    pub(crate) lands: Option<AllThatLands>,
    /// What the resistance sent, where a recorded walk brings it along.
    stands_in: StandsIn,
    /// How often a car has struck her.
    strikes: u32,
    /// The scenery's clock.
    seconds: f64,
    solid: SolidNearHer,
    /// Everything told in the last step, in order.
    told: Vec<Told>,
    /// What is yet to be carried out, and what was in the last step.
    orders: HerOrders,
    carried_out: HerOrders,
    trace: RunTrace,
    /// Filled anew for each picture.
    list: DrawList,
}

impl Play {
    /// The day of `run` it stands on, in its city. The word `at` puts her down at another place than her door for a
    /// look at it, and `tile` in the middle of a tile, which is how the old game's log names a place.
    pub fn begin(
        config: RunConfig,
        made: Rc<Made>,
        run: RunState,
        city: City,
        query: &str,
    ) -> Self {
        Self::begin_as(Plays::AsThePageShows, config, made, run, city, query)
    }

    /// As [`Play::begin`], as far with the day as `plays` says.
    pub fn begin_as(
        plays: Plays,
        config: RunConfig,
        made: Rc<Made>,
        mut run: RunState,
        mut city: City,
        query: &str,
    ) -> Self {
        let mut trace = RunTrace::new();
        let tile = words::place(query, "tile").map(|tile| Cell::new(tile.x as i32, tile.y as i32));
        let at = words::place(query, "at").or(tile.map(|tile| city.map.grid().middle_of(tile)));
        let mut people = People::of(&city.map, &made);
        if let Plays::TheWholeDay { steps_before, .. } = plays {
            people.nobody_was_out_for(steps_before);
        }
        let (made_of, days) = ((&config, &*made), (&mut run, &mut trace));
        let (day, events) = dawn(&mut city, &mut people, made_of, days, (at, &plays));
        let mut list = DrawList::default();
        list.lie_under(&city.overhangs);
        let mut play = Self {
            config,
            made,
            run,
            city,
            people,
            day,
            plays,
            events,
            lands: None,
            stands_in: StandsIn::default(),
            strikes: 0,
            seconds: 0.0,
            solid: Vec::new(),
            told: Vec::new(),
            orders: Vec::new(),
            carried_out: Vec::new(),
            trace,
            list,
        };
        play.set_the_meters_asked_for();
        play
    }

    /// The word `meters` in the address, the baby's sleep and its excitement, from which a day is tried without being walked
    /// up to there. A full sleep is a baby that sleeps, since one left to settle by itself never would.
    fn set_the_meters_asked_for(&mut self) {
        let asked = self.config.meters_override();
        if asked.x() < 0.0 {
            return;
        }
        self.day.baby.set_meters(asked.x(), asked.y());
        if asked.x() < tuning::METER_MAX {
            return;
        }
        let mut told = Vec::new();
        self.day.baby.fall_asleep(&mut told);
        let city = self.city.now();
        self.day.hear(&told, city, &mut self.run, &mut self.trace);
        self.with_the_events(Events::owe_the_return);
    }

    /// Has `sent` stand in for the resistance, which is not written yet: what it sent at dawn is sent now, the rest in its
    /// steps. Asked once, before the first step.
    pub fn stand_in_for_the_resistance(&mut self, sent: Vec<(u32, Sent)>) {
        self.stands_in = StandsIn::of(sent);
        self.send_what_was_sent();
    }

    fn send_what_was_sent(&mut self) {
        let mut stands_in = std::mem::take(&mut self.stands_in);
        self.with_the_events(|events, among| stands_in.step(events, among));
        self.stands_in = stands_in;
    }

    /// One step of a day: one walk over the order of `ports`, and the only one. **Once the day is over the parts of the same
    /// step that the end leaves going still run** ([`StepPart::still_runs_once_the_day_is_over`]), and no step after it does
    /// anything.
    pub fn step(&mut self, delta: f64, keys: HerKeys) {
        self.step_to(delta, keys, None);
    }

    /// As [`Play::step`], with her and the camera put where `at` says if it says so.
    pub fn step_to(&mut self, delta: f64, keys: HerKeys, at: Option<&Placed>) {
        self.told.clear();
        self.carried_out.clear();
        if self.end().is_some() {
            return;
        }
        for part in CITY_STEP {
            let is_over = self.end().is_some();
            if is_over && !part.still_runs_once_the_day_is_over(Pause::Still) {
                continue;
            }
            let told_before = self.told.len();
            self.take_the_part(part, delta, (keys, at));
            if part.may_end_the_day() && !self.is_the_page() {
                let told = &self.told[told_before..];
                let city = self.city.now();
                self.day.hear(told, city, &mut self.run, &mut self.trace);
                if !is_over && self.end().is_some() {
                    self.close_the_day();
                }
                let turned_home = self.told[told_before..].contains(&Told::ReturnBegan);
                if turned_home && self.end().is_none() {
                    self.with_the_events(Events::owe_the_return);
                }
            }
        }
        // The old game runs them once a frame, behind every part of the step, on the picture the camera has come to.
        let view = self.crowd_view();
        self.city.park_people.step(delta, Some(view.drawn));
        self.seconds += delta;
    }

    fn is_the_page(&self) -> bool {
        matches!(self.plays, Plays::AsThePageShows)
    }

    fn take_the_part(
        &mut self,
        part: StepPart,
        delta: f64,
        (keys, at): (HerKeys, Option<&Placed>),
    ) {
        let view = self.crowd_view();
        let is_the_page = self.is_the_page();
        let city = &mut self.city;
        let now = CityNow {
            map: &city.map,
            today: &city.today,
        };
        match part {
            StepPart::Header => self.day.watch_the_doorstep(city),
            StepPart::Day if is_the_page => self.day.pass(delta),
            StepPart::Day => self.day.tick(delta, now, &mut self.told),
            StepPart::SolidNearHer => {
                self.solid.clear();
                let near = Rect::at(self.day.her.now().place, Vec2::ZERO).grow(REACH);
                let owners: [&dyn SolidThings; 4] =
                    [&city.houses, &city.walls, &city.things, &city.dressing];
                for owner in owners {
                    owner.solid_within(near, &mut self.solid);
                }
                if let Some(events) = &self.events {
                    events.living().solid_within(near, &mut self.solid);
                }
            }
            StepPart::Her => {
                let her = &mut self.day.her;
                match at {
                    Some(at) => her.step_to(delta, &keys, &now, &at.her),
                    None => her.step(delta, &keys, &now, &BodySlide, &self.solid),
                };
            }
            StepPart::Baby => self.step_the_baby(delta),
            StepPart::CameraPlace => match at {
                Some(at) => self
                    .day
                    .her
                    .note_the_camera_at(at.camera, at.camera_margin),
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
                self.people
                    .step(streets, self.day.her.now(), seen, delta, says);
            }
            StepPart::Resistance => self.send_what_was_sent(),
            StepPart::Events => {
                self.with_the_events(|events, among| events.step(delta, among));
                self.stand_the_heaps_anew();
            }
            StepPart::Blackout => self.with_the_events(Events::darken),
            StepPart::Posters => self.step_the_posters(delta),
            StepPart::CarsMakeWay => {
                let Some(events) = &mut self.events else {
                    return;
                };
                let tiles = events.take_the_ground_cars_leave();
                let streets = Streets {
                    city: now,
                    lights: &mut city.signals,
                };
                let at = self.day.her.now().place;
                self.people.clear_of_cars(streets, (&view, at), &tiles);
            }
            StepPart::FrontOrders => {
                let Some(events) = &mut self.events else {
                    return;
                };
                let orders = events.take_what_the_fronts_do();
                if !orders.is_empty() {
                    city.houses
                        .carry_out(&orders, &city.map, &self.run, &mut self.trace);
                }
            }
            StepPart::Scenes => {
                if let Some(walk) = &mut self.day.step_out {
                    let is_down_at = walk.step(delta, self.day.her.now(), &mut self.orders);
                    if let Some(place) = is_down_at {
                        self.day.her.stand_level_with(place);
                    }
                    self.day.her.carry_out(&self.orders);
                    self.carried_out.append(&mut self.orders);
                }
            }
            StepPart::ToldIsRead => self.read_what_was_told(),
            // The crowd steps it itself, within its own part.
            StepPart::CarFreeStart
            // Nobody is there yet who steps in these.
            | StepPart::LedByAScene
            | StepPart::BuildingClock
            | StepPart::Contact
            | StepPart::TaskDone
            | StepPart::Hints
            | StepPart::Observers => {}
        }
    }

    /// The crews and the sheets she tears. Nothing where no crew can be there.
    fn step_the_posters(&mut self, delta: f64) {
        let Some(events) = &self.events else {
            return;
        };
        let her = self.day.her.now();
        let view = self.day.her.camera().view(None);
        let seen = (&view as &dyn InView, events.living() as &dyn LiveEvents);
        let says = (&mut self.told, &mut self.trace);
        let brings_somebody = self
            .city
            .step_the_posters(delta, her, seen, &mut self.run, says);
        if brings_somebody {
            self.with_the_events(Events::send_a_pursuer);
        }
    }

    fn step_the_baby(&mut self, delta: f64) {
        let city = self.city.now();
        let her = self.day.her.now();
        let ground = GroundForTheBaby::of_the_city(city, her.place, false);
        let baby = &mut self.day.baby;
        let events = self.events.as_mut();
        let events = events.map(|events| events.living_mut() as &mut dyn ExcitementSources);
        let crowd = self.people.sources_mut();
        let mut sources: Vec<&mut dyn ExcitementSources> =
            events.into_iter().chain([crowd]).collect();
        baby.step(delta, her, &city, &ground, &mut sources, &mut self.told);
        if self.events.is_none() && baby.now().state == base::BabyState::Crying {
            // The page's day is not lost for it yet.
            baby.reset(&mut self.told);
        }
        let is_awake = baby.now().state == base::BabyState::Awake;
        self.day.her.hear_of_the_baby(is_awake, baby.cue());
    }

    /// Lends the live events everything they ask of the rest. Nothing where there are none.
    fn with_the_events(&mut self, call: impl FnOnce(&mut Events, &mut AmongTheOthers<'_>)) {
        if let Some(events) = &mut self.events {
            let mut among = AmongTheOthers {
                city: &mut self.city,
                day: &mut self.day,
                run: &mut self.run,
                people: &mut self.people,
                made: &self.made,
                lands: self.lands.as_ref(),
                orders: &mut self.orders,
                told: &mut self.told,
                trace: &mut self.trace,
            };
            call(events, &mut among);
        }
    }

    fn stand_the_heaps_anew(&mut self) {
        if self.events.as_mut().is_some_and(Events::has_moved_a_heap) {
            let City {
                map,
                things,
                dressing,
                ..
            } = &mut self.city;
            things.lay(map, dressing.laid(), &self.made.pictures);
        }
    }

    /// In the call that ends the day, ahead of whatever else the step still does.
    fn close_the_day(&mut self) {
        if let Some(events) = &mut self.events {
            events.end_the_day(&mut self.told);
        }
    }

    /// What happened in the step. On the page a car that struck her begins the day anew at her door.
    fn read_what_was_told(&mut self) {
        keep_for_the_days_to_come(&mut self.run, &self.told);
        if !self.is_the_page() {
            return;
        }
        let is_struck = self
            .told
            .iter()
            .any(|told| matches!(told, Told::HardFail(_)));
        if !is_struck {
            return;
        }
        self.strikes += 1;
        let (made_of, days) = (
            (&self.config, &*self.made),
            (&mut self.run, &mut self.trace),
        );
        let begins = (None, &self.plays);
        (self.day, self.events) = dawn(&mut self.city, &mut self.people, made_of, days, begins);
        self.lands = None;
        self.orders.clear();
    }

    /// How the day ended, `None` while it runs.
    pub fn end(&self) -> Option<&DayEnd> {
        self.day.end()
    }

    /// Everything told in the last step, in order.
    pub fn told(&self) -> &[Told] {
        &self.told
    }

    /// Everything she was ordered in the last step, whoever ordered it, in order.
    pub fn carried_out(&self) -> &[HerOrder] {
        &self.carried_out
    }

    pub fn events(&self) -> Option<&Events> {
        self.events.as_ref()
    }

    pub fn run(&self) -> &RunState {
        &self.run
    }

    /// What of everything lands on her now, for the carets and the halos of the steps that come: done once a picture, before
    /// anything is drawn ([`ports::PicturePart::Glows`]), and by whoever plays with no picture.
    pub fn see_what_lands(&mut self) {
        let (her, baby) = (self.day.her.now(), self.day.baby.now());
        let mut sources: Vec<&dyn ExcitementSources> = Vec::with_capacity(2);
        if let Some(events) = &self.events {
            sources.push(events.living());
        }
        sources.push(self.people.sources());
        self.lands = Some(all_that_lands(&sources, &self.city.now(), her, baby));
    }

    /// How often a car has struck her since the page was opened.
    pub fn strikes(&self) -> u32 {
        self.strikes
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
    fn crowd_view(&self) -> CrowdView {
        seen_from(self.day.her.camera().place())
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
    /// something to add, the controls, adds it before [`DrawList::sort`]. **She and the camera are both drawn there**, so that neither jumps from step to step.
    pub fn draw(&mut self, between: f64) -> &mut DrawList {
        self.see_what_lands();
        let list = &mut self.list;
        let (city, day, made) = (&mut self.city, &self.day, &*self.made);
        let half = tuning::VIEW_HALF_EXTENT;
        let view = Rect::at(day.her.camera().drawn_from(between) - half, half * 2.0);
        let left = day.left();
        list.begin(PictureNow {
            view,
            seconds: self.seconds,
            light: light_of_the_day(left, self.run.current_act()),
            daylight: left,
            lamps: street_lamps_strength(left, city.has_power()),
            is_powered: city.has_power(),
        });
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
        city.shades.draw_on_the_ground(list);
        made.edge.draw(&city.edge, between, &made.pictures, list);
        city.houses
            .draw(&city.windows, &city.shades, &made.pictures, list);
        city.things
            .draw(&city.signals, between, &made.pictures, list);
        // The water lies on the fountain's stone, so it is written after it.
        for fountain in &day.fountains {
            made.fountain.draw(fountain, between, &made.pictures, list);
        }
        // Behind the things of the street, as the old game stood them: who sits lies over their bench where feet are level.
        Look::<()>::draw(&city.park_people, &(), between, &made.pictures, list);
        list.count_as(DrawKind::Crowd);
        if !self.config.leaves_out_the_crowd() {
            self.people.draw(between, made, list);
        }
        list.count_as(DrawKind::Player);
        made.her.draw(day.her.seen(), between, &made.pictures, list);
        list
    }

    /// Works out a little of what lies round the picture, so that none has to wait for it. How many pieces it did.
    pub fn work_ahead(&mut self) -> usize {
        let around = self.day.her.camera().view(None).picture.grow(AHEAD);
        let (city, made) = (&mut self.city, &*self.made);
        let done = city.shades.work_ahead(around, PIECES_AHEAD);
        if done > 0 {
            return done;
        }
        city.houses
            .work_ahead(around, PIECES_AHEAD, &city.shades, &made.pictures)
    }

    /// The sheets the picture at this place is drawn from, for the start, which waits for them.
    pub fn sheets_in_view(&mut self) -> Vec<SheetId> {
        let made = Rc::clone(&self.made);
        self.draw(1.0).sheets(&made.pictures)
    }

    pub fn city(&self) -> &City {
        &self.city
    }

    pub fn people(&self) -> &People {
        &self.people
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

    /// What was noted since the last call, a line each, for the log.
    pub fn take_notes(&mut self) -> Vec<String> {
        let notes = self.trace.take().into_iter();
        let mut lines: Vec<String> = notes
            .map(|note| format!("{} {}", note.kind, note.text))
            .collect();
        let missing = self.city.things.missing_pictures().iter();
        let missing = missing.chain(self.city.park_people.missing_pictures());
        lines.extend(missing.map(|name| format!("no sheet has the picture {name}")));
        lines
    }
}

/// The run's day dawns: the streets and she, the live events round her, what lies on the ground and gives way to them, then
/// who else is out, then the ground before her door is kept free of those.
fn dawn(
    city: &mut City,
    people: &mut People,
    (config, made): (&RunConfig, &Made),
    (run, trace): (&mut RunState, &mut RunTrace),
    (at, plays): (Option<Vec2>, &Plays),
) -> (Day, Option<Events>) {
    let mut day = Day::plan(city, run, config, made, at, trace);
    people.clear_for_the_day(day.planned.plan().gates().clone());
    // Nothing of a dawn is told to anybody but the run: her day has not begun.
    let (mut orders, mut told) = (HerOrders::new(), Vec::new());
    let mut events = None;
    if let (Plays::TheWholeDay { clock, .. }, Some(parts)) = (plays, day.planned.parts.take()) {
        if at.is_none() {
            day.begin_at_her_door(city, A_STEP);
        }
        let mut among = AmongTheOthers {
            city: &mut *city,
            day: &mut day,
            run: &mut *run,
            people: &mut *people,
            made,
            lands: None,
            orders: &mut orders,
            told: &mut told,
            trace: &mut *trace,
        };
        let mut live = Events::begin(parts, Rc::clone(clock), &mut among);
        day.lay(city, run, made, live.plans().plans());
        let mut among = AmongTheOthers {
            city: &mut *city,
            day: &mut day,
            run: &mut *run,
            people: &mut *people,
            made,
            lands: None,
            orders: &mut orders,
            told: &mut told,
            trace: &mut *trace,
        };
        live.draw_round_her_start(&mut among);
        if live.has_moved_a_heap() {
            city.things
                .lay(&city.map, city.dressing.laid(), &made.pictures);
        }
        events = Some(live);
    } else {
        day.lay(city, run, made, day.planned.plan().plans());
    }
    keep_for_the_days_to_come(run, &told);
    let mut draws = run.day_rng(run.day(), "crowd");
    let streets = Streets {
        city: CityNow {
            map: &city.map,
            today: &city.today,
        },
        lights: &mut city.signals,
    };
    let view = seen_from(day.her.camera().place());
    let begins = (day.her.now().place, &view);
    people.begin_the_day(streets, (&day.streets, &day.spec), begins, &mut draws);
    day.hold_the_doorstep(city);
    (day, events)
}

/// Writes what the events left behind on the run, which the dawns to come are planned by: the marks on the city, the rows
/// that come once in a run, and how many riders were drawn from the pelican's bag.
fn keep_for_the_days_to_come(run: &mut RunState, told: &[Told]) {
    for told in told {
        match told {
            Told::ScarLeft(kind, place) => run.add_scar(kind, *place),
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
    if config.day_override() > 0 {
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

#[cfg(test)]
mod tests;
