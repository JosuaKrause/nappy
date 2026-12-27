//! The game as it is played: a run, its city, the day, and **the order of a step**.

use crate::events::AmongTheOthers;
use crate::people::{Streets, seen_from};
use crate::stands_in::{Sent, StandsIn};
use crate::{City, Counted, Day, DayEnd, Events, Made, People, words};
use atlas_and_ground::GroundAsk;
use base::{Cell, DrawKind, Rect, RunTrace, Vec2, tuning};
use facts::{CityNow, RunState};
use paint::{
    DrawList, Harbor, Look, PictureNow, Pictures, SheetId, light_of_the_day, street_lamps_strength,
};
use ports::{
    AllThatLands, CITY_STEP, CrowdView, Dressing as _, ExcitementSources, GroundForTheBaby,
    HerKeys, HerOrder, HerOrders, HerPlaced, Pause, SolidNearHer, SolidThings, StepPart,
    TakesHerPlace, TakesOrders, Told, WorkClock, all_that_lands,
};
use rows::RunConfig;
use slide::BodySlide;
use std::rc::Rc;

/// How far round her solid things are listed: farther than she comes in a step, with her body, the stroller and a shove.
const REACH: f64 = 96.0;
/// How far round the picture what comes into it soon is worked out ahead, in px, and how many pieces a picture.
const AHEAD: f64 = 256.0;
const PIECES_AHEAD: usize = 1;

/// How a day is played.
#[derive(Clone)]
pub struct Plays {
    /// What work done ahead is timed by.
    pub clock: Rc<dyn WorkClock>,
    /// How many steps the city stood there before the day was put down in it, with nobody out.
    pub steps_before: u32,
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
    clock: Rc<dyn WorkClock>,
    events: Events,
    /// What the last picture found of all that excites the baby, `None` before the first of the day.
    pub(crate) lands: Option<AllThatLands>,
    /// What the resistance sent, where a recorded walk brings it along.
    stands_in: StandsIn,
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
    /// Everything live, wherever it is, for the sheets it will need.
    ahead: DrawList,
}

impl Play {
    /// The day of `run` it stands on, in its city. The word `at` puts her down at another place than her door for a
    /// look at it, and `tile` in the middle of a tile, which is how the old game's log names a place.
    pub fn begin(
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
        people.nobody_was_out_for(plays.steps_before);
        let (made_of, days) = ((&config, &*made), (&mut run, &mut trace));
        let (day, events) = dawn(&mut city, &mut people, made_of, days, (at, &plays.clock));
        let mut list = DrawList::default();
        list.lie_under(&city.overhangs);
        Self {
            config,
            made,
            run,
            city,
            people,
            day,
            clock: plays.clock,
            events,
            lands: None,
            stands_in: StandsIn::default(),
            seconds: 0.0,
            solid: Vec::new(),
            told: Vec::new(),
            orders: Vec::new(),
            carried_out: Vec::new(),
            trace,
            list,
            ahead: DrawList::default(),
        }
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
            if part.may_end_the_day() {
                let told = &self.told[told_before..];
                let city = self.city.now();
                self.day.hear(told, city, &mut self.run, &mut self.trace);
                if !is_over && self.end().is_some() {
                    // Ahead of whatever else the step still does.
                    self.events.end_the_day(&mut self.told);
                }
            }
        }
        // The old game runs them once a frame, behind every part of the step, on the picture the camera has come to.
        let view = self.crowd_view();
        self.city.park_people.step(delta, Some(view.drawn));
        self.seconds += delta;
    }

    fn take_the_part(
        &mut self,
        part: StepPart,
        delta: f64,
        (keys, at): (HerKeys, Option<&Placed>),
    ) {
        let view = self.crowd_view();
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
                let owners: [&dyn SolidThings; 3] = [&city.houses, &city.walls, &city.things];
                for owner in owners {
                    owner.solid_within(near, &mut self.solid);
                }
                let events = self.events.living();
                events.solid_within(near, &mut self.solid);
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
            }
            // The crowd steps it itself, within its own part.
            StepPart::CarFreeStart
            // Nobody is there yet who steps in these.
            | StepPart::LedByAScene
            | StepPart::BuildingClock
            | StepPart::Contact
            | StepPart::TaskDone
            | StepPart::Posters
            | StepPart::Hints
            | StepPart::ToldIsRead
            | StepPart::Observers => {}
        }
    }

    fn step_the_baby(&mut self, delta: f64) {
        let city = self.city.now();
        let her = self.day.her.now();
        let ground = GroundForTheBaby::of_the_city(city, her.place, false);
        let baby = &mut self.day.baby;
        let mut sources: [&mut dyn ExcitementSources; 2] =
            [self.events.living_mut(), self.people.sources_mut()];
        baby.step(delta, her, &city, &ground, &mut sources, &mut self.told);
        let is_awake = baby.now().state == base::BabyState::Awake;
        self.day.her.hear_of_the_baby(is_awake, baby.cue());
    }

    /// Lends the live events everything they ask of the rest.
    fn with_the_events(&mut self, call: impl FnOnce(&mut Events, &mut AmongTheOthers<'_>)) {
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
        call(&mut self.events, &mut among);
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

    /// The same day of the run once more, from its dawn. What a day that ended leaves for the next is not written on the
    /// run yet, so this is what follows every end.
    pub fn begin_the_day_anew(&mut self) {
        let made_of = (&self.config, &*self.made);
        let days = (&mut self.run, &mut self.trace);
        let begins = (None, &self.clock);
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

    pub fn events(&self) -> &Events {
        &self.events
    }

    pub fn run(&self) -> &RunState {
        &self.run
    }

    /// What of everything lands on her now, for the carets and the halos of the steps that come: done once a picture, before
    /// anything is drawn ([`ports::PicturePart::Glows`]), and by whoever plays with no picture.
    pub fn see_what_lands(&mut self) {
        let (her, baby) = (self.day.her.now(), self.day.baby.now());
        let sources: [&dyn ExcitementSources; 2] = [self.events.living(), self.people.sources()];
        self.lands = Some(all_that_lands(&sources, &self.city.now(), her, baby));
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
            lamps: street_lamps_strength(left, true),
            is_powered: true,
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
        // She, what happens, then the crowd: so they stand in the old game's tree, which is who is behind whom where their
        // feet are level.
        list.count_as(DrawKind::Player);
        made.her.draw(day.her.seen(), between, &made.pictures, list);
        list.count_as(DrawKind::Events);
        if !self.config.leaves_out_the_events() {
            self.events.draw(between, &made.pictures, list);
        }
        list.count_as(DrawKind::Crowd);
        if !self.config.leaves_out_the_crowd() {
            self.people.draw(between, made, list);
        }
        list
    }

    /// The list of the last picture, as [`Play::draw`] and whoever sorted it left it.
    pub fn last_drawn(&self) -> &DrawList {
        &self.list
    }

    pub fn pictures(&self) -> &dyn Pictures {
        self.made.pictures()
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

    /// The sheets everything that is live is drawn from as it is now, in the picture or not. It comes into the world long
    /// before she can see it, so whoever fetches these has them when it comes into the picture.
    pub fn sheets_of_the_events(&mut self) -> Vec<SheetId> {
        let half = f64::from(u16::MAX);
        self.ahead.begin(PictureNow {
            view: Rect::new(-half, -half, half * 2.0, half * 2.0),
            ..self.list.now()
        });
        let pictures = &self.made.pictures;
        self.events.draw(1.0, pictures, &mut self.ahead);
        self.ahead.sheets(pictures)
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
    (at, clock): (Option<Vec2>, &Rc<dyn WorkClock>),
) -> (Day, Events) {
    let mut day = Day::plan(city, run, config, made, at, trace);
    people.clear_for_the_day(day.planned.plan().gates().clone());
    // Nothing of a dawn is told to anybody: her day has not begun.
    let (mut orders, mut told) = (HerOrders::new(), Vec::new());
    let parts = day.planned.parts.take();
    let parts = parts.expect("a dawn makes them, and nobody has taken them");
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
    let mut events = Events::begin(parts, Rc::clone(clock), &mut among);
    day.lay(city, run, made, events.plans().plans());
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
    events.draw_round_her_start(&mut among);
    if events.has_moved_a_heap() {
        city.things
            .lay(&city.map, city.dressing.laid(), &made.pictures);
    }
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

/// A run at its beginning, or on the day the address asks for: who walks is known before there is a city.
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
    run
}

#[cfg(test)]
pub(crate) mod tests;
