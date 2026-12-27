//! What the rules of what drives or leaves stand on: the game's street lattice drawn as letters, and somebody who says
//! what she means to a vehicle's way and which leg comes next, as the test sets it, and notes what was asked.

use super::make_one_that_drives_or_leaves;
use crate::the_event::testing::{Answers, Street, asked, row_of};
use crate::{Event, MakesTheOthers};
use base::{CitySizes, StreetLattice, Vec2};
use facts::{CrowdLanes, DrivenWay};
use ports::{
    Ability, AbilityAsk, AbilityKind, BerthAsk, Brakes, HerCrossing, HerNow, HerOnTheStreet,
    LaysLegs, LegAsk, LiveEvent, MayGoOn, PastHer, PastHerAnswer, WhatStands,
};
use rows::route_spec::Kind;
use rows::{EventDef, EventDraft, RouteSpec, VehicleSpec};
use std::cell::{Cell, RefCell};
use std::rc::Rc;

pub(super) const STEP: f64 = 1.0 / 60.0;

/// The street up the map that has the lights.
pub(super) const MAIN: i64 = 5;

/// She and the legs, as the test has them.
pub(super) struct Says {
    pub(super) past_her: Cell<PastHerAnswer>,
    pub(super) berth: Cell<f64>,
    pub(super) legs: RefCell<Vec<Vec<Vec2>>>,
    /// The length of every way asked about, and whether it was asked whether it may set off.
    pub(super) ways: RefCell<Vec<(f64, bool)>>,
    pub(super) asked_for_legs: RefCell<Vec<LegAsk>>,
    /// Every berth asked for, and how each way asked about was to be braked for.
    pub(super) berths: RefCell<Vec<BerthAsk>>,
    pub(super) brakes: RefCell<Vec<Brakes>>,
    /// What each question about a way was handed of her, and the crosswalks handed beside it.
    pub(super) handed: RefCell<Vec<(HerOnTheStreet, Option<Vec<HerCrossing>>)>>,
    /// Whether each way asked what she means to it turns onto a street up the map.
    pub(super) turns: RefCell<Vec<bool>>,
    /// How far each question whether it may set off reaches.
    pub(super) horizons: RefCell<Vec<f64>>,
}

impl PastHer for Says {
    fn of(
        &self,
        way: &DrivenWay,
        brakes: Brakes,
        her: &HerOnTheStreet,
        crossings: &[HerCrossing],
    ) -> PastHerAnswer {
        (self.handed.borrow_mut()).push((her.clone(), Some(crossings.to_vec())));
        self.brakes.borrow_mut().push(brakes);
        self.turns.borrow_mut().push(way.is_turning_onto(true));
        self.ways.borrow_mut().push((way.length(), false));
        PastHerAnswer {
            may_set_off: true,
            ..self.past_her.get()
        }
    }
    fn may_set_off(&self, way: &DrivenWay, her: &HerOnTheStreet, horizon: f64) -> bool {
        self.horizons.borrow_mut().push(horizon);
        self.handed.borrow_mut().push((her.clone(), None));
        self.ways.borrow_mut().push((way.length(), true));
        self.past_her.get().may_set_off
    }
    fn berth_beside(&self, asked: &BerthAsk) -> f64 {
        self.berths.borrow_mut().push(asked.clone());
        self.berth.get()
    }
}

impl LaysLegs for Says {
    fn next_leg(&self, _: WhatStands<'_>, _: &dyn MayGoOn, ask: &LegAsk) -> Vec<Vec2> {
        self.asked_for_legs.borrow_mut().push(ask.clone());
        self.legs.borrow_mut().pop().unwrap_or_default()
    }
    fn leg_out_by(&self, _: WhatStands<'_>, _: &dyn MayGoOn, _: &LegAsk, _: Vec2) -> Vec<Vec2> {
        Vec::new()
    }
    fn driven(&self, _: WhatStands<'_>, _: &Rc<EventDef>, _: &[Vec2]) -> Vec<Vec2> {
        Vec::new()
    }
}

/// Those that drive or leave are the real ones; another says what the test has it say.
#[derive(Default)]
pub(super) struct With(pub(super) Vec<AbilityAsk>);

impl MakesTheOthers for With {
    fn make(&self, kind: AbilityKind, row: &Rc<EventDef>) -> Box<dyn Ability> {
        make_one_that_drives_or_leaves(kind, row).unwrap_or_else(|| {
            Box::new(Answers {
                kind: Some(kind),
                says: self.0.clone(),
                ..Answers::default()
            })
        })
    }
}

pub(super) struct Town {
    pub(super) street: Street,
    pub(super) says: Rc<Says>,
    pub(super) lattice: Rc<StreetLattice>,
}

impl Town {
    /// The game's streets, two of them across and all of them up. She is far off.
    pub fn new() -> Self {
        Self::with(|_| {})
    }
    pub fn with(write: impl FnOnce(&mut facts::CityDraft)) -> Self {
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let (up, across) = (lattice.streets(true), lattice.streets(false));
        let letter = |x: i64, y: i64| {
            let (x, y) = (up.offset_at(x), across.offset_at(y));
            let on = [
                x >= 0 && up.is_road(x) && y < 0,
                y >= 0 && across.is_road(y) && x < 0,
            ];
            if x < 0 && y < 0 {
                '#'
            } else if on[0] || on[1] || (x >= 0 && y >= 0 && up.is_road(x) && across.is_road(y)) {
                '='
            } else if x >= 0 && y >= 0 && (up.is_road(x) || across.is_road(y)) {
                'x'
            } else {
                '.'
            }
        };
        let lines: Vec<String> = (0..across.period() * 2 + across.width())
            .map(|y| {
                (0..i64::from(lattice.map_tiles().x))
                    .map(|x| letter(x, y))
                    .collect()
            })
            .collect();
        let lines: Vec<&str> = lines.iter().map(String::as_str).collect();
        let mut street = Street::drawn_and(&lines, |draft| {
            draft.lay_main_road(MAIN);
            write(draft);
        });
        let says = Rc::new(Says {
            past_her: Cell::new(PastHerAnswer::NOTHING),
            berth: Cell::new(0.0),
            legs: RefCell::default(),
            ways: RefCell::default(),
            asked_for_legs: RefCell::default(),
            berths: RefCell::default(),
            brakes: RefCell::default(),
            handed: RefCell::default(),
            turns: RefCell::default(),
            horizons: RefCell::default(),
        });
        street.looks = Some(Rc::clone(&says) as Rc<dyn PastHer>);
        street.lays = Some(Rc::clone(&says) as Rc<dyn LaysLegs>);
        Self {
            street,
            says,
            lattice,
        }
    }
    /// The line of the lane to the right of the second street across.
    pub fn lane(&self) -> f64 {
        let street = self.lattice.streets(false);
        CrowdLanes::lane_center(street, 1, CrowdLanes::road_lane(street, 1.0))
    }
    /// A place in that lane, `on` px past the street up of this number.
    pub fn past(&self, street: i64, on: f64) -> Vec2 {
        Vec2::new(self.lattice.streets(true).end_px(street) + on, self.lane())
    }
    pub fn put_her(&mut self, at: Vec2) {
        self.street.put_her(at);
        self.street.on_the_street.ground = self.street.her.ground;
        self.street.view = ports::SeenGround::around(at);
    }
    pub fn event(&mut self, row: &Rc<EventDef>, route: &[Vec2]) -> Event {
        self.event_with(row, route, &With(vec![AbilityAsk::RunsItsRoute]))
    }
    pub fn event_with(&mut self, row: &Rc<EventDef>, route: &[Vec2], others: &With) -> Event {
        let mut spawn = asked(row);
        spawn.at = route[0];
        spawn.facing = Vec2::RIGHT;
        spawn.route = route.to_vec();
        self.street.make_with(&spawn, others)
    }
    pub fn steps(&mut self, event: &mut Event, count: u32) {
        for _ in 0..count {
            self.street.step(event, STEP);
        }
    }
    pub fn strikes(&self, event: &Event) -> bool {
        event.ends_her_day_at(&self.street.ground, &self.street.ways, &self.street.her)
    }
    pub fn warns(&self, event: &Event, her: Vec2) -> bool {
        event.closes_on(
            &self.street.ground,
            &HerNow::standing(her, Vec2::new(1.0, 0.0)),
        )
    }
    pub fn will_strike(&self, event: &Event, her: Vec2) -> bool {
        event.will_strike(
            &self.street.ground,
            &HerNow::standing(her, Vec2::new(1.0, 0.0)),
        )
    }
}

/// A car of the police's size at 60 px a second, set further by the test.
pub(super) fn car(set: impl FnOnce(&mut EventDraft)) -> Rc<EventDef> {
    vehicle("police_car", set)
}
pub(super) fn vehicle(kind: &'static str, set: impl FnOnce(&mut EventDraft)) -> Rc<EventDef> {
    row_of(|d| {
        let ground = base::VehicleFootprint::of(kind).shape(false);
        d.warning = rows::WarningSpec::lasting(0.0);
        d.body = rows::BodySpec::footprint(ground).walked_round().going_on();
        d.vehicle = Some(VehicleSpec::driving().on_the_ground_of(kind));
        d.route = RouteSpec::at(60.0, Kind::AlongStreet);
        set(d);
    })
}
/// Somebody on foot at 60 px a second.
pub(super) fn walker(set: impl FnOnce(&mut EventDraft)) -> Rc<EventDef> {
    row_of(|d| {
        d.warning = rows::WarningSpec::lasting(0.0);
        d.route = RouteSpec::at(60.0, Kind::AlongStreet);
        set(d);
    })
}
