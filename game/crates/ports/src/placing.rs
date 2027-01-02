//! **The seam "a place judged and taken"**, and the draw of dawn that goes on while she walks.
//!
//! While she walks, who sends things to her asks for a verdict on one place after another until one fits, takes that
//! place, and by taking it changes what the next question answers. So two traits stand here and no finished value: the
//! judge, and the book of who holds which place.

use crate::{DaysPlans, GroundAndPlans, LocationId, UnitId};
use base::{Cell, Rect, Vec2};
use facts::WorldMap as _;
use facts::{CityNow, EventPlan, Location, LocationKind, PlanId};
use rows::{EventDef, PlacementView};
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
    /// [`PlaceJudge::offer`] a piece at a time, for work done ahead: the next tile is looked at, or the next rule asked of
    /// it, and the outer answer is given once the last one was. The old job asks after each piece whether its time is
    /// spent, and how far it came is read in the run log. The question under way is kept by the judge by row, place and
    /// `among`, and begun anew where another is asked.
    fn go_on_with_offer(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        among: &[&EventPlan],
    ) -> Option<Option<EventPlan>>;
    /// How likely the row is here against its other places, 1 for ground like any other: more on a street with no cars,
    /// for a row as dear as a wall in a gap between routes, and beside a pile of sacks for a row that is drawn to those. A
    /// unit's draw asks its open places in this order, and a marble's own chance is the best of them. Replaces
    /// `RuledLocationGround.scale()`.
    fn scale(&mut self, city: CityNow<'_>, row: &Rc<EventDef>, location: &Location) -> f64;
    /// The ground for rows the judge was made over: what a unit's bag is filled by, so that the places' scale and the
    /// bags' fill are worked out from the same weights ([`crate::MakesTheDraw::draw`] is handed the judge and no ground).
    fn ground(&self) -> Rc<dyn crate::GroundForRows>;
}

/// The book of the day's places: which plan holds which. Implemented by `dawn-draws`. Replaces what is asked of
/// `src/events/model/day_locations.gd`.
pub trait PlaceBook {
    /// The place of this kind of ground that holds `tile`, `None` where none does.
    fn holding(&self, tile: Cell, kind: base::TileType) -> Option<LocationId>;
    /// Every place of the day, in the book's order: street by street, of each its sections and then its sidewalks, then the
    /// ground beyond the streets.
    fn all(&self) -> Vec<LocationId>;
    /// Every place a phase of dawn may still fill: there today, held by nobody and not drawn, in the book's order but of
    /// each street its sidewalks before its sections.
    fn open(&self) -> Vec<LocationId>;
    /// The sections of streets that lie so to the day's routes and that nobody holds, in the book's order.
    fn sections_in(&self, view: PlacementView) -> Vec<LocationId>;
    fn get(&self, id: LocationId) -> Option<&Location>;
    /// The plan that holds the place now, `None` for a place of nobody and for one a body of the region wall holds.
    fn held_by(&self, id: LocationId) -> Option<PlanId>;
    /// The place is drawn: `plan` stands there, or nothing does.
    ///
    /// **Her walk is offered both kinds of free place, those not drawn yet first**, nearest to walk to, and those drawn and
    /// left empty only where none of the first takes the thing. So what is owed to her walk takes a place of the nearest
    /// unit on her way before that unit draws, and the unit then draws round it; drawn ground is what is left near the end
    /// of a branch and on a walk whose units were all drawn as it began. [`facts::Location::is_open`] says which kind a
    /// place is.
    fn record(&mut self, id: LocationId, plan: Option<PlanId>);
    /// Dawn gives the place to `plan`, and no draw happens there: a section takes its two sidewalks with it, and a sidewalk
    /// closes its section to a draw. A part of a wall or of a door is given the place that holds the tile it stands on.
    fn assign(&mut self, id: LocationId, plan: PlanId);
    /// A body of the region wall holds the place, as [`PlaceBook::assign`] would have a plan of dawn hold it. The wall's
    /// bodies stand beside the day's plans and have no number while the dawn runs, so [`PlaceBook::held_by`] names nobody
    /// for it; [`Location::is_taken`] says that it is held and [`Location::is_the_walls`] by what.
    fn hold_for_the_wall(&mut self, id: LocationId);
    /// Her walk takes it, so the next question finds it held. A place taken by her walk is given back when the thing is
    /// moved on, one of dawn's never.
    fn take_for_her_walk(&mut self, id: LocationId, plan: PlanId);
    /// Her walk gives it back; it is open again only where the same plan held it.
    fn give_back(&mut self, id: LocationId, plan: PlanId);
    /// How often a place was taken, given back or assigned: what a draw worked out ahead asks before it reads its
    /// surroundings again. A draw's own recording does not count, since it leaves what a kept draw read as it was.
    fn standing_writes(&self) -> u64;
}

/// Dawn's draw as it goes on: the units of the city not yet drawn are drawn as she comes near, a little each step,
/// each from its own stream of draws, so a unit comes out the same whenever it is drawn. Implemented by `dawn-draws`.
/// Replaces `src/events/model/unit_draw.gd` and `day_units.gd` as they are asked during the walk.
///
/// **It judges among plans by their numbers**, and which ones is its own choice: dawn's, what the units beside it drew,
/// and the beats her walk laid on its places. So it is handed the day's list and the book and never a selection.
pub trait DawnsDraw {
    /// The units not drawn yet within `reach` of `at`, nearest first.
    fn undrawn_within(&self, at: Vec2, reach: f64) -> Vec<UnitId>;
    /// Where a unit lies, and its name in the log.
    fn ground_of(&self, unit: UnitId) -> base::CellRect;
    fn name_of(&self, unit: UnitId) -> String;
    /// How far `at` is from the unit's nearest edge.
    fn distance_from(&self, unit: UnitId, at: Vec2) -> f64;
    /// How near she has to be for a unit to be drawn, so that none is empty when she sees it.
    fn draw_ahead(&self) -> f64;
    /// The unit that has to be drawn before `unit`, itself where none has to.
    fn next_towards(&self, unit: UnitId) -> UnitId;
    /// How far it is worked out among the plans of now.
    fn readiness(&self, unit: UnitId, street: DrawnStreet<'_>) -> Readiness;
    /// Works on toward `unit` until `spent` says that this step's time is over; true once it is worked out.
    fn work_towards(
        &mut self,
        unit: UnitId,
        street: DrawnStreet<'_>,
        spent: &mut dyn FnMut() -> bool,
    ) -> bool;
    /// The plans a worked-out unit would lay as things stand, to be looked at and never changed, for a picture of ground she
    /// is far from; none for a unit that is not worked out.
    fn rows_worked_out(&self, unit: UnitId) -> Vec<&EventPlan>;
    /// Looks again at one worked-out unit whose surroundings may have changed; true where it has to be worked anew.
    fn read_one_again(&mut self, street: DrawnStreet<'_>) -> bool;
    /// Draws the unit, worked out before or not: lays each of its plans with its ground taken ([`GroundAndPlans::lay`]),
    /// records each of its places in the book as drawn, with its plan or empty, and answers with the plans' numbers in
    /// their order. The next unit is so judged with these bodies on the street, and nobody who calls this writes ground.
    /// A plan handed to her walk has no place yet and takes no ground.
    fn draw(
        &mut self,
        unit: UnitId,
        on: &mut GroundAndPlans<'_>,
        book: &mut dyn PlaceBook,
    ) -> Vec<PlanId>;
    /// Draws every unit in the middle of dawn, for a day that is drawn whole before she sets off: in the city's order,
    /// each judged among `among` and all drawn so far. The day has no list yet, so the plans are the answer, in their
    /// order; the first will have the number `first`, the next the one after, and by those the places are recorded.
    /// It is asked before any unit is drawn: one drawn already is passed over, and its rows are not among the others'.
    fn draw_them_all(
        &mut self,
        city: CityNow<'_>,
        among: &[&EventPlan],
        first: PlanId,
        book: &mut dyn PlaceBook,
    ) -> Vec<EventPlan>;
}

/// The street a unit is judged on.
#[derive(Clone, Copy)]
pub struct DrawnStreet<'a> {
    pub city: CityNow<'a>,
    pub plans: &'a dyn DaysPlans,
    pub book: &'a dyn PlaceBook,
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

/// The ground the day's plans shut and her paths over the rest, with nothing flooded from home. Implemented by
/// `dawn-draws`. Replaces the two static functions of `src/events/model/day_reach.gd`, `shut_by()` and `paths_over()`.
///
/// **Who asks for which.** Dawn's roadblock phase, and its count of the route tiles left without a roadblock, ask this
/// one ([`crate::MakesTheDraw::paths`]): all they want is the shut ground and the paths within a circle, once for every
/// roadblock tried. Whoever asks what can be walked to from home, for a way from home or for a way kept known asks
/// [`DayReach`] ([`crate::MakesTheDraw::reach`]), which is this ground flooded from home over the whole city and many
/// times the work to make.
pub trait DayPaths {
    fn is_shut(&self, tile: Cell) -> bool;
    /// A value of its own with what the bodies of `more` shut as well; this one stays as it is.
    fn with_more(&self, city: CityNow<'_>, more: &[&EventPlan]) -> Box<dyn DayPaths>;
    /// The tiles her paths reach from `from` without leaving the circle round `center`, each with its distance from
    /// there, in the order they are reached. Nothing is kept: each ask walks them.
    fn paths_over(
        &self,
        city: CityNow<'_>,
        from: &[Cell],
        center: base::Vec2,
        radius: f64,
    ) -> Vec<(Cell, f64)>;
}

/// Which ground is a way for her to a place she is sent to. **Nothing that is shut is one of either kind**; a district's
/// door is open, since she walks through it.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum WayOnFoot {
    /// Sidewalks, crossings, alleys, squares and parks, and straight over a road from one sidewalk to the other.
    #[default]
    Open,
    /// Along a road as well, which is how she passes a street with a thing on each of its sidewalks, and over the churned
    /// ground of a park that was taken, round a street that is shut beside it.
    AlongARoad,
}

/// What can be walked to today with the plans' bodies in the way, kept up as more is laid. Implemented by `dawn-draws`.
/// Replaces `src/events/model/day_reach.gd`, whose two static functions are [`DayPaths`]: who asks for which is said
/// there.
pub trait DayReach {
    /// Whether a way of this kind leads from home to `tile`.
    fn reaches(&self, tile: Cell, by: WayOnFoot) -> bool;
    fn is_shut(&self, tile: Cell) -> bool;
    /// The tiles the day's plans shut, in the order they were shut.
    fn shut(&self) -> &[Cell];
    /// The walk from home by such a way, empty for none.
    fn way_from_home(&self, tile: Cell, by: WayOnFoot) -> Vec<Cell>;
    /// Shuts more ground.
    fn shut_more(&mut self, city: CityNow<'_>, placed: &[&EventPlan]);
    /// A place whose way from home is kept known from now on, an open one where there is one: what a task of the
    /// resistance needs.
    fn keep_a_way_to(&mut self, tile: Option<Cell>);
    /// The way that is kept, `None` where none is asked for or it is not worked out yet. The units round it are drawn
    /// ahead ([`crate::ground_round`]).
    fn way_kept(&self) -> Option<&[Cell]>;
    /// Works on what is kept until `spent`; true once it stands.
    fn work_ahead(&mut self, city: CityNow<'_>, spent: &mut dyn FnMut() -> bool) -> bool;
    /// Says that the day's task will ask where she can get to, so what more ground shuts is flooded ahead
    /// ([`DayReach::work_ahead`]) and not in the step that asks. It stays said for the day.
    fn keep_flooded_ahead(&mut self) {}
    /// How often more ground was shut today, for whoever keeps something worked out from the reach.
    fn times_shut_more(&self) -> u32;
    /// The tiles her paths reach from `from` without leaving the circle round `center`, each with its distance from
    /// there, in the order they are reached. It is kept until more ground is shut, so asking again costs nothing.
    fn paths_within(
        &mut self,
        city: CityNow<'_>,
        from: &[Cell],
        center: base::Vec2,
        radius: f64,
    ) -> Vec<(Cell, f64)>;
    /// Whether a path of this kind leads to `tile` without leaving the circle, asked without walking the whole of it.
    fn path_reaches_within(
        &mut self,
        city: CityNow<'_>,
        from: &[Cell],
        center: base::Vec2,
        radius: f64,
        tile: Cell,
        by: WayOnFoot,
    ) -> bool;
    /// The day's reach if `more` were shut as well, asked about one tile. For a target that may not lose its way.
    fn would_reach(&self, city: CityNow<'_>, tile: Cell, more: &[&EventPlan]) -> bool;
}

/// What work done ahead is timed by; how much of a step it may take is in [`base::work_budgets`]. The shell's clock stands behind it in the game, a fixed one in
/// a test and in the proof runs, where how far the work came must be the same each run.
pub trait WorkClock {
    /// Microseconds since some fixed moment, a number as [`base::work_budgets`]' are.
    fn now(&self) -> i64;
}

/// A clock that goes on by the same amount each time it is read.
#[derive(Clone, Debug, Default)]
pub struct FakeClock {
    pub now: std::cell::Cell<i64>,
    pub a_look_takes: i64,
}

impl WorkClock for FakeClock {
    fn now(&self) -> i64 {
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
    /// The places drawn already.
    pub drawn: Vec<LocationId>,
    /// How often a place was taken, given back or assigned.
    pub writes: u64,
    /// How likely each row is on each place, by the same key as `offers`; 1 where it is not named.
    pub scales: Vec<((&'static str, base::CellRect), f64)>,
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
    fn go_on_with_offer(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        among: &[&EventPlan],
    ) -> Option<Option<EventPlan>> {
        Some(self.offer(city, row, location, among))
    }
    fn ground(&self) -> Rc<dyn crate::GroundForRows> {
        Rc::new(crate::FakeStreet::default())
    }
    fn scale(&mut self, _city: CityNow<'_>, row: &Rc<EventDef>, location: &Location) -> f64 {
        let asked = (row.id(), location.tiles());
        let mut scales = self.scales.iter();
        scales
            .find(|(here, _)| *here == asked)
            .map_or(1.0, |(_, times)| *times)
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
    fn all(&self) -> Vec<LocationId> {
        (0u32..)
            .zip(&self.places)
            .map(|(line, _)| LocationId(line))
            .collect()
    }
    fn open(&self) -> Vec<LocationId> {
        let is_walls = |id: &LocationId| self.places[id.0 as usize].0.is_the_walls();
        let is_open = |id: &LocationId| {
            self.held_by(*id).is_none() && !is_walls(id) && !self.drawn.contains(id)
        };
        self.all().into_iter().filter(is_open).collect()
    }
    fn sections_in(&self, view: PlacementView) -> Vec<LocationId> {
        let is_one = |id: &LocationId| {
            let (place, held) = &self.places[id.0 as usize];
            held.is_none()
                && !place.is_the_walls()
                && place.kind() == LocationKind::Section
                && place.view() == view
        };
        self.all().into_iter().filter(is_one).collect()
    }
    fn get(&self, id: LocationId) -> Option<&Location> {
        self.places.get(id.0 as usize).map(|(place, _)| place)
    }
    fn held_by(&self, id: LocationId) -> Option<PlanId> {
        self.places.get(id.0 as usize)?.1
    }
    fn record(&mut self, id: LocationId, plan: Option<PlanId>) {
        self.drawn.push(id);
        self.places[id.0 as usize].1 = plan;
    }
    fn assign(&mut self, id: LocationId, plan: PlanId) {
        self.writes += 1;
        self.places[id.0 as usize].1 = Some(plan);
    }
    fn hold_for_the_wall(&mut self, id: LocationId) {
        self.places[id.0 as usize].0.take_for_the_wall();
    }
    fn take_for_her_walk(&mut self, id: LocationId, plan: PlanId) {
        self.assign(id, plan);
    }
    fn standing_writes(&self) -> u64 {
        self.writes
    }
    fn give_back(&mut self, id: LocationId, plan: PlanId) {
        self.writes += 1;
        let held = &mut self.places[id.0 as usize].1;
        if *held == Some(plan) {
            *held = None;
        }
    }
}

/// A unit of a test.
#[derive(Clone, Debug)]
pub struct FakeUnit {
    pub ground: Rect,
    /// The pieces of work it needs, and how many are done.
    pub work: u32,
    pub done: u32,
    /// What it draws, each on its place.
    pub plans: Vec<(LocationId, EventPlan)>,
    pub is_drawn: bool,
}

/// Units that need so many pieces of work each before they can be drawn, and lay the plans they are given. One is stale
/// when a plan was laid since its work began.
#[derive(Clone, Debug, Default)]
pub struct FakeDawn {
    pub units: Vec<FakeUnit>,
    /// Each pair is a unit and the one it waits for: that one is drawn first, as one of two that touch waits for the lower.
    pub behind: Vec<(UnitId, UnitId)>,
    pub draw_ahead: f64,
    /// How many plans the day had when work was last done.
    pub worked_among: usize,
}

impl FakeDawn {
    /// The one `unit` waits for, while that is not drawn.
    fn waited_for(&self, unit: UnitId) -> Option<UnitId> {
        let mut behind = self.behind.iter().filter(|(of, _)| *of == unit);
        behind
            .find(|(_, before)| !self.units[before.0 as usize].is_drawn)
            .map(|(_, before)| *before)
    }
}

impl DawnsDraw for FakeDawn {
    fn undrawn_within(&self, at: Vec2, reach: f64) -> Vec<UnitId> {
        let mut near: Vec<(f64, UnitId)> = (0u32..)
            .zip(&self.units)
            .filter(|(_, unit)| !unit.is_drawn)
            .map(|(line, _)| (self.distance_from(UnitId(line), at), UnitId(line)))
            .filter(|(far, _)| *far <= reach)
            .collect();
        near.sort_by(|one, two| one.0.total_cmp(&two.0));
        near.into_iter().map(|(_, unit)| unit).collect()
    }
    fn ground_of(&self, unit: UnitId) -> base::CellRect {
        self.units[unit.0 as usize].ground.to_cells()
    }
    fn name_of(&self, unit: UnitId) -> String {
        format!("unit {}", unit.0)
    }
    fn distance_from(&self, unit: UnitId, at: Vec2) -> f64 {
        let ground = self.units[unit.0 as usize].ground;
        at.distance_to(at.clamp(ground.position, ground.end()))
    }
    fn draw_ahead(&self) -> f64 {
        self.draw_ahead
    }
    fn next_towards(&self, unit: UnitId) -> UnitId {
        self.waited_for(unit)
            .map_or(unit, |before| self.next_towards(before))
    }
    fn readiness(&self, unit: UnitId, street: DrawnStreet<'_>) -> Readiness {
        let unit = &self.units[unit.0 as usize];
        match unit.done {
            0 if unit.work > 0 => Readiness::NotBegun,
            _ if street.plans.ids().len() != self.worked_among => Readiness::Stale,
            done if done < unit.work => Readiness::UnderWay,
            _ => Readiness::Ready,
        }
    }
    fn work_towards(
        &mut self,
        unit: UnitId,
        street: DrawnStreet<'_>,
        spent: &mut dyn FnMut() -> bool,
    ) -> bool {
        let is_stale = self.readiness(unit, street) == Readiness::Stale;
        self.worked_among = street.plans.ids().len();
        let unit = &mut self.units[unit.0 as usize];
        if is_stale {
            unit.done = 0;
        }
        while unit.done < unit.work && !spent() {
            unit.done += 1;
        }
        unit.done == unit.work
    }
    fn rows_worked_out(&self, unit: UnitId) -> Vec<&EventPlan> {
        let unit = &self.units[unit.0 as usize];
        let is_worked_out = unit.done == unit.work;
        let plans = unit.plans.iter().map(|(_, plan)| plan);
        plans.filter(|_| is_worked_out).collect()
    }
    fn read_one_again(&mut self, _street: DrawnStreet<'_>) -> bool {
        false
    }
    fn draw(
        &mut self,
        unit: UnitId,
        on: &mut GroundAndPlans<'_>,
        book: &mut dyn PlaceBook,
    ) -> Vec<PlanId> {
        if self.units[unit.0 as usize].is_drawn {
            return Vec::new();
        }
        let mut all = self
            .waited_for(unit)
            .map_or_else(Vec::new, |before| self.draw(before, on, book));
        let unit = &mut self.units[unit.0 as usize];
        unit.is_drawn = true;
        let lay = |(place, plan): &(LocationId, EventPlan)| {
            let id = on.lay(plan.clone());
            book.record(*place, Some(id));
            id
        };
        all.extend(unit.plans.iter().map(lay));
        all
    }
    fn draw_them_all(
        &mut self,
        _city: CityNow<'_>,
        _among: &[&EventPlan],
        first: PlanId,
        book: &mut dyn PlaceBook,
    ) -> Vec<EventPlan> {
        let mut drawn = Vec::new();
        for unit in self.units.iter_mut().filter(|unit| !unit.is_drawn) {
            unit.is_drawn = true;
            for (place, plan) in &unit.plans {
                let line = u32::try_from(drawn.len()).expect("few");
                book.record(*place, Some(PlanId(first.0 + line)));
                drawn.push(plan.clone());
            }
        }
        drawn
    }
}

/// What a test names as shut, and her paths straight to each tile asked from. It answers the same whatever is said to
/// stand, as the maker that hands it out does ([`crate::FakeMakers`]).
#[derive(Clone, Debug, Default)]
pub struct FakePaths {
    pub shut: Vec<Cell>,
}

impl DayPaths for FakePaths {
    fn is_shut(&self, tile: Cell) -> bool {
        self.shut.contains(&tile)
    }
    fn with_more(&self, _city: CityNow<'_>, _more: &[&EventPlan]) -> Box<dyn DayPaths> {
        Box::new(self.clone())
    }
    fn paths_over(
        &self,
        city: CityNow<'_>,
        from: &[Cell],
        center: base::Vec2,
        radius: f64,
    ) -> Vec<(Cell, f64)> {
        straight_from(city, from, center, radius, &self.shut)
    }
}

/// Each of `from` within the circle that is not shut, with its distance from `center`.
fn straight_from(
    city: CityNow<'_>,
    from: &[Cell],
    center: base::Vec2,
    radius: f64,
    shut: &[Cell],
) -> Vec<(Cell, f64)> {
    let with_its_way = from
        .iter()
        .map(|tile| (*tile, city.tile_to_world(*tile).distance_to(center)));
    with_its_way
        .filter(|(tile, far)| *far <= radius && !shut.contains(tile))
        .collect()
}

/// Everything not named shut, nor under a plan laid since, is reached, straight from home.
#[derive(Clone, Debug, Default)]
pub struct FakeReach {
    pub shut: Vec<Cell>,
    pub laid: Vec<EventPlan>,
    pub kept: Vec<Cell>,
    /// The paths answered for a circle of each radius; for one not named, the tiles asked from alone.
    pub paths: Vec<(f64, Vec<(Cell, f64)>)>,
    /// The tiles no open way leads to, only one along a road.
    pub along_a_road: Vec<Cell>,
}

impl DayReach for FakeReach {
    fn reaches(&self, tile: Cell, by: WayOnFoot) -> bool {
        !self.is_shut(tile) && (by == WayOnFoot::AlongARoad || !self.along_a_road.contains(&tile))
    }
    fn is_shut(&self, tile: Cell) -> bool {
        self.shut.contains(&tile)
    }
    fn shut(&self) -> &[Cell] {
        &self.shut
    }
    fn way_from_home(&self, tile: Cell, by: WayOnFoot) -> Vec<Cell> {
        if self.reaches(tile, by) {
            vec![tile]
        } else {
            Vec::new()
        }
    }
    fn shut_more(&mut self, city: CityNow<'_>, placed: &[&EventPlan]) {
        self.shut.extend(under(city, placed));
        self.laid.extend(placed.iter().map(|plan| (*plan).clone()));
    }
    fn keep_a_way_to(&mut self, tile: Option<Cell>) {
        self.kept = tile.into_iter().collect();
    }
    fn way_kept(&self) -> Option<&[Cell]> {
        (!self.kept.is_empty()).then_some(self.kept.as_slice())
    }
    fn work_ahead(&mut self, _city: CityNow<'_>, _spent: &mut dyn FnMut() -> bool) -> bool {
        true
    }
    fn times_shut_more(&self) -> u32 {
        u32::try_from(self.laid.len()).expect("few plans in a test")
    }
    fn paths_within(
        &mut self,
        city: CityNow<'_>,
        from: &[Cell],
        center: base::Vec2,
        radius: f64,
    ) -> Vec<(Cell, f64)> {
        let named = |line: &&(f64, Vec<(Cell, f64)>)| line.0.to_bits() == radius.to_bits();
        self.paths.iter().find(named).map_or_else(
            || straight_from(city, from, center, radius, &self.shut),
            |line| line.1.clone(),
        )
    }
    fn path_reaches_within(
        &mut self,
        city: CityNow<'_>,
        _from: &[Cell],
        center: base::Vec2,
        radius: f64,
        tile: Cell,
        by: WayOnFoot,
    ) -> bool {
        city.tile_to_world(tile).distance_to(center) <= radius && self.reaches(tile, by)
    }
    fn would_reach(&self, city: CityNow<'_>, tile: Cell, more: &[&EventPlan]) -> bool {
        self.reaches(tile, WayOnFoot::AlongARoad) && !under(city, more).contains(&tile)
    }
}

/// The one tile each placed plan with a body shuts here: that it stands on.
fn under(city: CityNow<'_>, plans: &[&EventPlan]) -> Vec<Cell> {
    let solid = plans
        .iter()
        .filter(|plan| plan.is_placed() && plan.row().has_a_body());
    solid
        .map(|plan| facts::WorldMap::world_to_tile(&city, plan.placed_at()))
        .collect()
}
