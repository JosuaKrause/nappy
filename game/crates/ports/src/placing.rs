//! **The seam "a place judged and taken"**, and the draw of dawn that goes on while she walks.
//!
//! While she walks, who sends things to her asks for a verdict on one place after another until one fits, takes that
//! place, and by taking it changes what the next question answers. So two traits stand here and no finished value: the
//! judge, and the book of who holds which place.

use crate::{LocationId, UnitId};
use base::{Cell, Rect, Vec2};
use facts::{CityNow, EventPlan, Location, PlanId};
use rows::EventDef;
use std::rc::Rc;

/// Judges a place for a row by every rule of the street. Implemented by `dawn-draws` over the rules of `street-judge`;
/// dawn's phases ask it too. Replaces `src/events/model/location_ground.gd` and its one real answerer.
///
/// `&mut`, since the judge keeps what it read of the plans round the last place asked about and answers the next
/// question over the same ground from that. The answer never depends on what was asked before, only the time it takes.
pub trait PlaceJudge {
    /// Forgets what was read, before a round of questions over plans that may have changed.
    fn prepare(&mut self);
    /// Reads these plans once ahead of a round over them all.
    fn read_ahead(&mut self, among: &[&EventPlan]);
    /// The plan the row would have at `location`, on the first of `tiles` every rule allows, `None` where none is. The
    /// tiles are asked in the order given, which decides the place and so belongs to how the game plays.
    fn offer_on(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        tiles: &[Cell],
        among: &[&EventPlan],
    ) -> Option<EventPlan>;
    /// As [`PlaceJudge::offer_on`] over every tile of the location that suits the row.
    fn offer(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        among: &[&EventPlan],
    ) -> Option<EventPlan>;
    /// The tiles of `tiles` her walk may use for this row: none short of a road its vehicle needs, and for a fire only on
    /// a street that may burn.
    fn suited(&mut self, city: CityNow<'_>, row: &Rc<EventDef>, tiles: &[Cell]) -> Vec<Cell>;
    /// Whether some streets of the day may burn, and this tile is on one.
    fn is_on_a_fire_street(&self, tile: Cell) -> Option<bool>;
}

/// The book of the day's places: which plan holds which. Implemented by `dawn-draws`. Replaces what is asked of
/// `src/events/model/day_locations.gd`.
pub trait PlaceBook {
    /// The place of this kind of ground that holds `tile`, `None` where none does.
    fn holding(&self, tile: Cell, kind: base::TileType) -> Option<LocationId>;
    /// Every place nobody holds, in the book's order.
    fn open(&self) -> Vec<LocationId>;
    fn get(&self, id: LocationId) -> Option<&Location>;
    /// The plan that holds the place now.
    fn held_by(&self, id: LocationId) -> Option<PlanId>;
    /// Dawn gives the place to `plan`.
    fn assign(&mut self, id: LocationId, plan: PlanId);
    /// Her walk takes it, so the next question finds it held. A place taken by her walk is given back when the thing is
    /// moved on, one of dawn's never.
    fn take_for_her_walk(&mut self, id: LocationId, plan: PlanId);
    /// Her walk gives it back; it is open again only where the same plan held it.
    fn give_back(&mut self, id: LocationId, plan: PlanId);
}

/// Dawn's draw as it goes on: the units of the city not yet drawn are drawn as she comes near, a little each step,
/// each from its own stream of draws, so a unit comes out the same whenever it is drawn. Implemented by `dawn-draws`.
/// Replaces `src/events/model/unit_draw.gd` and `day_units.gd` as they are asked during the walk.
pub trait DawnsDraw {
    /// The units not drawn yet within `reach` of `at`, nearest first.
    fn undrawn_within(&self, at: Vec2, reach: f64) -> Vec<UnitId>;
    /// Where a unit lies.
    fn ground_of(&self, unit: UnitId) -> base::CellRect;
    /// How far `at` is from the unit's nearest edge.
    fn distance_from(&self, unit: UnitId, at: Vec2) -> f64;
    /// How near she has to be for a unit to be drawn, so that none is empty when she sees it.
    fn draw_ahead(&self) -> f64;
    /// The unit that has to be drawn before `unit`, itself where none has to.
    fn next_towards(&self, unit: UnitId) -> UnitId;
    fn readiness(&self, unit: UnitId) -> Readiness;
    /// Works on toward `unit` until `spent` says that this step's time is over; true once it is worked out.
    fn work_towards(
        &mut self,
        city: CityNow<'_>,
        unit: UnitId,
        among: &[&EventPlan],
        spent: &mut dyn FnMut() -> bool,
    ) -> bool;
    /// Looks again at one worked-out unit whose surroundings may have changed; true where it has to be worked anew.
    fn read_one_again(&mut self, city: CityNow<'_>, among: &[&EventPlan]) -> bool;
    /// Draws the unit, worked out before or not, and gives its plans in their order.
    fn draw(&mut self, city: CityNow<'_>, unit: UnitId, among: &[&EventPlan]) -> Vec<EventPlan>;
}

/// How far a unit is worked out ahead.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Readiness {
    Ready,
    NotBegun,
    UnderWay,
    /// Worked out over plans that have changed since.
    Stale,
}

/// What can be walked to today with the plans' bodies in the way, kept up as more is laid. Implemented by `dawn-draws`.
/// Replaces `src/events/model/day_reach.gd`.
pub trait DayReach {
    fn reaches(&self, tile: Cell) -> bool;
    fn is_shut(&self, tile: Cell) -> bool;
    /// The tiles the day's plans shut, in the order they were shut.
    fn shut(&self) -> &[Cell];
    /// The walk from home, empty for none.
    fn way_from_home(&self, tile: Cell) -> Vec<Cell>;
    /// Shuts more ground.
    fn shut_more(&mut self, city: CityNow<'_>, placed: &[&EventPlan]);
    /// A place whose way from home is kept known from now on.
    fn keep_a_way_to(&mut self, tile: Option<Cell>);
    /// Works on what is kept until `spent`; true once it stands.
    fn work_ahead(&mut self, city: CityNow<'_>, spent: &mut dyn FnMut() -> bool) -> bool;
    /// The day's reach if `more` were shut as well, asked about one tile. For a target that may not lose its way.
    fn would_reach(&self, city: CityNow<'_>, tile: Cell, more: &[&EventPlan]) -> bool;
}

/// The microseconds of one step that work done ahead may take, over all of it together.
pub const WORK_AHEAD_BUDGET: u64 = 2000;

/// How much of a step's time work done ahead may take. The shell's clock stands behind it in the game, a fixed one in
/// a test and in the proof runs, where how far the work came must be the same each run.
pub trait WorkClock {
    /// Microseconds since some fixed moment.
    fn now(&self) -> u64;
}

/// A clock that goes on by the same amount each time it is read.
#[derive(Clone, Debug, Default)]
pub struct FakeClock {
    pub now: std::cell::Cell<u64>,
    pub a_look_takes: u64,
}

impl WorkClock for FakeClock {
    fn now(&self) -> u64 {
        self.now.replace(self.now.get() + self.a_look_takes)
    }
}

/// A judge with a verdict for each row and place, and a book over the places it is given, which it really keeps: a place
/// taken is held until it is given back.
#[derive(Clone, Debug, Default)]
pub struct FakePlaces {
    /// What the judge offers, by the row's id and the place's own tiles; `None` for a refusal.
    pub offers: crate::Answers<(&'static str, base::CellRect), Option<EventPlan>>,
    /// The places by their number, and who holds each.
    pub places: Vec<(Location, Option<PlanId>)>,
    /// The tiles that lie on a street that may burn; `None` on a day without a fire.
    pub fire: Option<Vec<Cell>>,
}

impl PlaceJudge for FakePlaces {
    fn prepare(&mut self) {}
    fn read_ahead(&mut self, _among: &[&EventPlan]) {}
    fn offer_on(
        &mut self,
        _city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        tiles: &[Cell],
        _: &[&EventPlan],
    ) -> Option<EventPlan> {
        if tiles.is_empty() {
            None
        } else {
            self.offers.of((row.id(), location.tiles()))
        }
    }
    fn offer(
        &mut self,
        _city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        _among: &[&EventPlan],
    ) -> Option<EventPlan> {
        self.offers.of((row.id(), location.tiles()))
    }
    fn suited(&mut self, _city: CityNow<'_>, _row: &Rc<EventDef>, tiles: &[Cell]) -> Vec<Cell> {
        tiles.to_vec()
    }
    fn is_on_a_fire_street(&self, tile: Cell) -> Option<bool> {
        self.fire.as_ref().map(|burning| burning.contains(&tile))
    }
}

impl PlaceBook for FakePlaces {
    fn holding(&self, tile: Cell, _kind: base::TileType) -> Option<LocationId> {
        let line = self
            .places
            .iter()
            .position(|(place, _)| place.tiles().has_cell(tile))?;
        u32::try_from(line).ok().map(LocationId)
    }
    fn open(&self) -> Vec<LocationId> {
        let free = (0u32..)
            .zip(&self.places)
            .filter(|(_, (_, plan))| plan.is_none());
        free.map(|(line, _)| LocationId(line)).collect()
    }
    fn get(&self, id: LocationId) -> Option<&Location> {
        self.places.get(id.0 as usize).map(|(place, _)| place)
    }
    fn held_by(&self, id: LocationId) -> Option<PlanId> {
        self.places.get(id.0 as usize)?.1
    }
    fn assign(&mut self, id: LocationId, plan: PlanId) {
        self.places[id.0 as usize].1 = Some(plan);
    }
    fn take_for_her_walk(&mut self, id: LocationId, plan: PlanId) {
        self.assign(id, plan);
    }
    fn give_back(&mut self, id: LocationId, plan: PlanId) {
        let held = &mut self.places[id.0 as usize].1;
        if *held == Some(plan) {
            *held = None;
        }
    }
}

/// Units that need `looks` pieces of work each before they can be drawn, and give the plans they are given.
#[derive(Clone, Debug, Default)]
pub struct FakeDawn {
    /// Its number, its ground in px, the pieces of work left, its plans, and whether it was drawn.
    pub units: Vec<(UnitId, Rect, u32, Vec<EventPlan>, bool)>,
    pub draw_ahead: f64,
}

impl FakeDawn {
    fn line(&self, unit: UnitId) -> &(UnitId, Rect, u32, Vec<EventPlan>, bool) {
        self.units
            .iter()
            .find(|line| line.0 == unit)
            .expect("a unit of this fake")
    }
}

impl DawnsDraw for FakeDawn {
    fn undrawn_within(&self, at: Vec2, reach: f64) -> Vec<UnitId> {
        let mut near: Vec<_> = self
            .units
            .iter()
            .filter(|line| !line.4)
            .map(|line| (self.distance_from(line.0, at), line.0))
            .filter(|(far, _)| *far <= reach)
            .collect();
        near.sort_by(|one, two| one.0.total_cmp(&two.0));
        near.into_iter().map(|(_, unit)| unit).collect()
    }
    fn ground_of(&self, unit: UnitId) -> base::CellRect {
        self.line(unit).1.to_cells()
    }
    fn distance_from(&self, unit: UnitId, at: Vec2) -> f64 {
        let ground = self.line(unit).1;
        at.distance_to(at.clamp(ground.position, ground.end()))
    }
    fn draw_ahead(&self) -> f64 {
        self.draw_ahead
    }
    fn next_towards(&self, unit: UnitId) -> UnitId {
        unit
    }
    fn readiness(&self, unit: UnitId) -> Readiness {
        if self.line(unit).2 == 0 {
            Readiness::Ready
        } else {
            Readiness::UnderWay
        }
    }
    fn work_towards(
        &mut self,
        _city: CityNow<'_>,
        unit: UnitId,
        _among: &[&EventPlan],
        spent: &mut dyn FnMut() -> bool,
    ) -> bool {
        let line = self
            .units
            .iter_mut()
            .find(|line| line.0 == unit)
            .expect("a unit of this fake");
        while line.2 > 0 && !spent() {
            line.2 -= 1;
        }
        line.2 == 0
    }
    fn read_one_again(&mut self, _city: CityNow<'_>, _among: &[&EventPlan]) -> bool {
        false
    }
    fn draw(&mut self, _city: CityNow<'_>, unit: UnitId, _among: &[&EventPlan]) -> Vec<EventPlan> {
        let line = self
            .units
            .iter_mut()
            .find(|line| line.0 == unit)
            .expect("a unit of this fake");
        line.4 = true;
        line.3.clone()
    }
}

/// Everything not named shut is reached, straight from home.
#[derive(Clone, Debug, Default)]
pub struct FakeReach {
    pub shut: Vec<Cell>,
    pub laid: Vec<EventPlan>,
}

impl DayReach for FakeReach {
    fn reaches(&self, tile: Cell) -> bool {
        !self.is_shut(tile)
    }
    fn is_shut(&self, tile: Cell) -> bool {
        self.shut.contains(&tile)
    }
    fn shut(&self) -> &[Cell] {
        &self.shut
    }
    fn way_from_home(&self, tile: Cell) -> Vec<Cell> {
        if self.reaches(tile) {
            vec![tile]
        } else {
            Vec::new()
        }
    }
    fn shut_more(&mut self, _city: CityNow<'_>, placed: &[&EventPlan]) {
        self.laid.extend(placed.iter().map(|plan| (*plan).clone()));
    }
    fn keep_a_way_to(&mut self, _tile: Option<Cell>) {}
    fn work_ahead(&mut self, _city: CityNow<'_>, _spent: &mut dyn FnMut() -> bool) -> bool {
        true
    }
    fn would_reach(&self, _city: CityNow<'_>, tile: Cell, _more: &[&EventPlan]) -> bool {
        self.reaches(tile)
    }
}
