//! The game as it is played: a run, its city, the day, and **the order of a step**.

use crate::people::{Streets, seen_from};
use crate::{City, Counted, Day, Made, People, words};
use atlas_and_ground::GroundAsk;
use base::{Cell, DrawKind, Rect, RunTrace, Vec2, tuning};
use facts::{CityNow, RunState};
use paint::{DrawList, Harbor, Look, PictureNow, SheetId, light_of_the_day, street_lamps_strength};
use ports::{
    AllThatLands, CITY_STEP, CrowdView, GroundForTheBaby, HerKeys, HerOrders, SolidNearHer,
    SolidThings, StepPart, TakesOrders, Told, all_that_lands,
};
use rows::RunConfig;
use slide::BodySlide;
use std::rc::Rc;

/// How far round her solid things are listed: farther than she comes in a step, with her body, the stroller and a shove.
const REACH: f64 = 96.0;
/// How far round the picture what comes into it soon is worked out ahead, in px, and how many pieces a picture.
const AHEAD: f64 = 256.0;
const PIECES_AHEAD: usize = 1;

/// The one owner of everything that changes.
pub struct Play {
    config: RunConfig,
    pub(crate) made: Rc<Made>,
    run: RunState,
    city: City,
    people: People,
    day: Day,
    /// What the last picture found of all that excites the baby, `None` before the first of the day.
    pub(crate) lands: Option<AllThatLands>,
    /// How often a car has struck her.
    strikes: u32,
    /// The scenery's clock.
    seconds: f64,
    solid: SolidNearHer,
    told: Vec<Told>,
    orders: HerOrders,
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
        mut run: RunState,
        mut city: City,
        query: &str,
    ) -> Self {
        let mut trace = RunTrace::new();
        let tile = words::place(query, "tile").map(|tile| Cell::new(tile.x as i32, tile.y as i32));
        let at = words::place(query, "at").or(tile.map(|tile| city.map.grid().middle_of(tile)));
        let mut people = People::of(&city.map, &made);
        let (made_of, days) = ((&config, &*made), (&mut run, &mut trace));
        let day = dawn(&mut city, &mut people, made_of, days, at);
        let mut list = DrawList::default();
        list.lie_under(&city.overhangs);
        Self {
            config,
            made,
            run,
            city,
            people,
            day,
            lands: None,
            strikes: 0,
            seconds: 0.0,
            solid: Vec::new(),
            told: Vec::new(),
            orders: Vec::new(),
            trace,
            list,
        }
    }

    /// One step of a day: one walk over the order of `ports`, and the only one.
    pub fn step(&mut self, delta: f64, keys: HerKeys) {
        for part in CITY_STEP {
            let view = self.crowd_view();
            let city = &mut self.city;
            let now = CityNow {
                map: &city.map,
                today: &city.today,
            };
            match part {
                StepPart::Header => self.day.watch_the_doorstep(city),
                StepPart::Day => self.day.pass(delta),
                StepPart::SolidNearHer => {
                    self.solid.clear();
                    let near = Rect::at(self.day.her.now().place, Vec2::ZERO).grow(REACH);
                    let owners: [&dyn SolidThings; 3] = [&city.houses, &city.walls, &city.things];
                    for owner in owners {
                        owner.solid_within(near, &mut self.solid);
                    }
                }
                StepPart::Her => {
                    self.day
                        .her
                        .step(delta, &keys, &now, &BodySlide, &self.solid);
                }
                StepPart::Baby => {
                    let her = self.day.her.now();
                    let ground = GroundForTheBaby::of_the_city(now, her.place, false);
                    let baby = &mut self.day.baby;
                    baby.step(
                        delta,
                        her,
                        &now,
                        &ground,
                        &mut [self.people.sources_mut()],
                        &mut self.told,
                    );
                    if baby.now().state == base::BabyState::Crying {
                        // The day is not lost for it yet: `day-flow` decides that.
                        baby.reset(&mut self.told);
                    }
                    let is_awake = baby.now().state == base::BabyState::Awake;
                    self.day.her.hear_of_the_baby(is_awake, baby.cue());
                }
                StepPart::CameraPlace => self.day.her.note_the_camera(),
                StepPart::HerOrders | StepPart::CrowdsOrders => {
                    self.day.her.carry_out(&self.orders);
                    self.orders.clear();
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
                StepPart::ToldIsRead => self.read_what_was_told(),
                // Nobody is there yet who steps in these.
                StepPart::Resistance
                | StepPart::CarsMakeWay
                | StepPart::LedByAScene
                | StepPart::BuildingClock
                | StepPart::Contact
                | StepPart::TaskDone
                | StepPart::FrontOrders
                | StepPart::Posters
                | StepPart::Events
                | StepPart::CarFreeStart
                | StepPart::Blackout
                | StepPart::Hints
                | StepPart::Scenes
                | StepPart::Observers => {}
            }
        }
        // The old game runs them once a frame, behind every part of the step, on the picture the camera has come to.
        let view = self.crowd_view();
        self.city.park_people.step(delta, Some(view.drawn));
        self.seconds += delta;
    }

    /// What happened in the step. A car that struck her ends the day in the old game; the end of a day is not there yet, so the
    /// day begins anew at her door.
    fn read_what_was_told(&mut self) {
        let is_struck = self
            .told
            .iter()
            .any(|told| matches!(told, Told::HardFail(_)));
        self.told.clear();
        if !is_struck {
            return;
        }
        self.strikes += 1;
        let (made_of, days) = (
            (&self.config, &*self.made),
            (&mut self.run, &mut self.trace),
        );
        self.day = dawn(&mut self.city, &mut self.people, made_of, days, None);
        self.lands = None;
        self.orders.clear();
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
        let list = &mut self.list;
        let (city, day, made) = (&mut self.city, &self.day, &*self.made);
        let (her, baby) = (day.her.now(), day.baby.now());
        self.lands = Some(all_that_lands(
            &[self.people.sources()],
            &city.now(),
            her,
            baby,
        ));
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

/// The run's day dawns: the streets and she, then who else is out, then the ground before her door is kept free of them.
fn dawn(
    city: &mut City,
    people: &mut People,
    (config, made): (&RunConfig, &Made),
    (run, trace): (&mut RunState, &mut RunTrace),
    at: Option<Vec2>,
) -> Day {
    let mut day = Day::dawn(city, run, config, made, at, trace);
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
    day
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
mod tests;
