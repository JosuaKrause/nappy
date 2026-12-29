//! Where a place her walk lays stands: a free location of the row's own ground on the day's routes ahead of her that the
//! judge takes, the nearest one first; just ahead of her for a row a mark put on her way; and, for a fire she never met,
//! away from where she is.
//!
//! Replaces `src/events/simulation/walk_siting.gd` and `src/events/simulation/sited_ground.gd`. What
//! `src/events/simulation/siting_maker.gd` put together is lent in [`AroundHer`]: the judge, the book of locations and
//! the ground of the rows.

use base::{Cell, OrderedMap, OrderedSet, Rect, StreetSection, Vec2, her_numbers, sort, tuning};
use facts::{CityNow, EventPlan, Location, PlanId};
use ports::{AroundHer, LocationId};
use rows::EventDef;
use std::rc::Rc;

#[cfg(test)]
mod tests;

/// Nothing is laid nearer than this: a plan that could be in the world already would be seen to appear.
const NOT_YET_REAL: f64 = tuning::EVENT_STREAM_RADIUS + tuning::EVENT_STREAM_HYSTERESIS;
/// How far from her the fire she never met is lit.
const DUSK_CLEAR_OF_HER: f64 = tuning::EVENT_STREAM_RADIUS;
/// How far down her way a row laid just ahead of her may stand.
const JUST_AHEAD: f64 = tuning::EVENT_STREAM_RADIUS;
/// How many locations one look offers of each kind, drawn and not drawn yet: an offer is the dear part of a look.
const LOCATIONS_A_LOOK: usize = 8;
/// How many blocks farther than the nearest front a front on a street kept open for its engine may be and still be the one
/// a fire is laid on.
const A_KEPT_STREET_WITHIN: f64 = 10.0;
/// How many locations are offered for the fire at dusk, of each of its two choices.
const DUSK_LOCATIONS: usize = 24;

/// Why a look laid nothing, as the line of the log at dusk says it.
const BROKE_A_RULE: &str = "every location offered broke a placement rule";
const OFF_THE_ROUTES: &str = "she is off the day's routes";
const NO_GROUND_ON_THE_BRANCH: &str = "no free ground of its own on the branch ahead of her";
const NO_GROUND_JUST_AHEAD: &str =
    "no free ground of its own on her path just ahead of her, out of her view";

/// The locations that may be offered, in the order they are, each with those of its tiles that may be stood on.
type Offers = OrderedMap<LocationId, Vec<Cell>>;

/// The tiles one row may stand on, read once: a scan of the whole city.
#[derive(Clone, Debug)]
struct RowTiles {
    row: Rc<EventDef>,
    /// The row's own ground, in the order the ground offers it.
    first_choice: OrderedSet<Cell>,
    /// Fronts refused only for their short road. An engine that comes near them is good enough where nothing better is.
    short_of_road: OrderedSet<Cell>,
    /// Both together by the cell of the routes they lie in, each from the top left on.
    by_cell: OrderedMap<Cell, Vec<Cell>>,
}

/// One look: where she is, and the way ahead of her as every row of the look is offered it.
#[derive(Clone, Debug, Default)]
struct Look {
    at: Vec2,
    heading: Vec2,
    /// The cells of the routes ahead of her, the nearest first, with how far she walks to each. `None` until a row asks.
    ahead: Option<Vec<(Cell, f64)>>,
    /// Rows nothing took on this look. Another copy of one is not offered the same ground again.
    nowhere: Vec<Rc<EventDef>>,
    /// Plans that came onto the day's list in this look. What is laid beside them is judged without them, since they take
    /// their ground only once the look is over.
    added: Vec<PlanId>,
}

/// What a day's walk has laid so far.
#[derive(Clone, Debug, Default)]
pub(super) struct Siting {
    rows: Vec<RowTiles>,
    engine_comes_near: OrderedMap<Cell, bool>,
    may_hold_a_mast: OrderedMap<Cell, bool>,
    look: Look,
    laid: OrderedMap<PlanId, LocationId>,
    waits: OrderedMap<&'static str, u32>,
}

/// What stands somewhere now: a plan of the day's list, or one that comes onto it here.
#[derive(Clone, Debug)]
pub(super) enum ToLay {
    Listed(PlanId),
    New(Box<EventPlan>),
}

impl ToLay {
    fn row(&self, around: &AroundHer<'_>) -> Rc<EventDef> {
        match self {
            Self::Listed(id) => around.on.plans.plan(*id).row().clone(),
            Self::New(plan) => plan.row().clone(),
        }
    }

    fn id(&self) -> Option<PlanId> {
        match self {
            Self::Listed(id) => Some(*id),
            Self::New(_) => None,
        }
    }

    fn is_placed(&self, around: &AroundHer<'_>) -> bool {
        self.id()
            .is_some_and(|id| around.on.plans.plan(id).is_placed())
    }
}

impl Siting {
    /// Reads the row's ground at the day's beginning, which would be a scan in the middle of her walk. **One place of it is
    /// judged as well and the answer dropped**: the book makes its index of the tiles, and the judge its lists of the
    /// street, at the first question, and that one would else be the dearest step of the walk. No answer depends on what
    /// was asked before it.
    pub(super) fn prepare(&mut self, row: &Rc<EventDef>, around: &mut AroundHer<'_>) {
        around.judge.prepare();
        let known = self.rows.len();
        let line = self.tiles_of(row, around);
        if line < known {
            return;
        }
        let tiles = self.rows.get(line).into_iter();
        let first = tiles
            .flat_map(|ground| ground.first_choice.iter())
            .find_map(|tile| Some((*tile, free_location_at(*tile, around)?)));
        if let Some((tile, place)) = first {
            self.offer(row, None, place, &[tile], around);
        }
    }

    /// Every ask up to [`Siting::end_look`] is about the way ahead of her as she walks `heading` from `at`.
    pub(super) fn begin_look(&mut self, at: Vec2, heading: Vec2) {
        self.look = Look {
            at,
            heading,
            ..Look::default()
        };
    }

    pub(super) fn end_look(&mut self) {
        self.look = Look::default();
    }

    /// Why nothing was laid, and how often.
    pub(super) fn waits(&self) -> &OrderedMap<&'static str, u32> {
        &self.waits
    }

    /// Lays it on her way ahead, off her picture. The plan it stands as, `None` where nothing took it.
    pub(super) fn lay_ahead(&mut self, it: &ToLay, around: &mut AroundHer<'_>) -> Option<PlanId> {
        let row = it.row(around);
        if self.found_nowhere(it, &row, around) {
            return None;
        }
        let offers = self.on_her_branch(&row, false, around);
        if row.burns_its_front() && !around.fires.is_empty() {
            let on_a_kept_street = self.on_her_branch(&row, true, around);
            if self.is_about_as_near(&on_a_kept_street, &offers, around) {
                return self.lay_on_the_first(it, &row, &on_a_kept_street, around);
            }
        }
        let in_order = self.first_choices_first(&row, offers, around);
        self.lay_on_the_first(it, &row, &in_order, around)
    }

    /// Lays it on her path straight ahead of her, where her view does not reach yet and will as she walks past.
    pub(super) fn lay_just_ahead(
        &mut self,
        it: &ToLay,
        around: &mut AroundHer<'_>,
    ) -> Option<PlanId> {
        let row = it.row(around);
        if self.found_nowhere(it, &row, around) {
            return None;
        }
        let offers = self.just_ahead_on_her_path(&row, around);
        self.lay_on_the_first(it, &row, &offers, around)
    }

    /// Lays it on one of the tiles handed in: a mast the resistance asks for.
    pub(super) fn lay_among(
        &mut self,
        it: &ToLay,
        tiles: &[Cell],
        around: &mut AroundHer<'_>,
    ) -> Option<PlanId> {
        let row = it.row(around);
        let mut offers = Offers::new();
        for tile in tiles {
            if let Some(place) = free_location_at(*tile, around) {
                group(&mut offers, place, *tile);
            }
        }
        let (place, sited) = self.first_that_takes(it, &row, &offers, around)?;
        Some(self.stand(it, sited, place, around))
    }

    /// Lays a plan of the day's list away from `away_from`: off the day's routes if it can, in an order drawn from
    /// `draw(low, high)`, both ends counted.
    pub(super) fn lay_off_her_path(
        &mut self,
        id: PlanId,
        away_from: Vec2,
        draw: &mut dyn FnMut(i64, i64) -> i64,
        around: &mut AroundHer<'_>,
    ) -> bool {
        let row = around.on.plans.plan(id).row().clone();
        let (mut clear_of_the_routes, mut merely_away) = (Offers::new(), Offers::new());
        let line = self.tiles_of(&row, around);
        let tiles: Vec<Cell> = self.rows.get(line).map_or_else(Vec::new, |it| {
            it.first_choice.iter().copied().collect::<Vec<Cell>>()
        });
        for tile in tiles {
            let feet = around.on.ground.tile_to_world(tile);
            if feet.distance_to(away_from) < DUSK_CLEAR_OF_HER {
                continue;
            }
            let Some(place) = free_location_at(tile, around) else {
                continue;
            };
            group(&mut merely_away, place, tile);
            if around
                .routes
                .is_none_or(|routes| !routes.carries_a_route(tile))
            {
                group(&mut clear_of_the_routes, place, tile);
            }
        }
        for offers in [clear_of_the_routes, merely_away] {
            let mut in_order: Vec<LocationId> = offers.keys().copied().collect();
            for last in (1..in_order.len()).rev() {
                let with = usize::try_from(draw(0, last as i64)).unwrap_or(0);
                in_order.swap(last, with.min(last));
            }
            for place in in_order.into_iter().take(DUSK_LOCATIONS) {
                let tiles = offers.get(&place).map_or(&[][..], Vec::as_slice);
                if let Some(sited) = self.offer(&row, Some(id), place, tiles, around) {
                    around.on.plans.stand_where(id, &sited);
                    return true;
                }
            }
        }
        false
    }

    /// Nothing took the row on this look already. One that stands somewhere is asked about all the same, since only its
    /// own ground may be free for it.
    fn found_nowhere(&mut self, it: &ToLay, row: &Rc<EventDef>, around: &AroundHer<'_>) -> bool {
        let is_known = self.look.nowhere.iter().any(|known| Rc::ptr_eq(known, row));
        let is_so = is_known && !it.is_placed(around);
        if is_so {
            self.waited(BROKE_A_RULE);
        }
        is_so
    }

    fn lay_on_the_first(
        &mut self,
        it: &ToLay,
        row: &Rc<EventDef>,
        offers: &Offers,
        around: &mut AroundHer<'_>,
    ) -> Option<PlanId> {
        if offers.is_empty() {
            return None;
        }
        if let Some((place, sited)) = self.first_that_takes(it, row, offers, around) {
            return Some(self.stand(it, sited, place, around));
        }
        if !it.is_placed(around) {
            self.look.nowhere.push(row.clone());
        }
        self.waited(BROKE_A_RULE);
        None
    }

    fn first_that_takes(
        &self,
        it: &ToLay,
        row: &Rc<EventDef>,
        offers: &Offers,
        around: &mut AroundHer<'_>,
    ) -> Option<(LocationId, EventPlan)> {
        offers.iter().find_map(|(place, tiles)| {
            let sited = self.offer(row, it.id(), *place, tiles, around)?;
            Some((*place, sited))
        })
    }

    /// Asks the judge about one location, among everything the day has laid but the plan itself.
    fn offer(
        &self,
        row: &Rc<EventDef>,
        itself: Option<PlanId>,
        place: LocationId,
        tiles: &[Cell],
        around: &mut AroundHer<'_>,
    ) -> Option<EventPlan> {
        let plans = &*around.on.plans;
        let among: Vec<&EventPlan> = plans
            .ids()
            .iter()
            .filter(|id| Some(**id) != itself && !self.look.added.contains(id))
            .map(|id| plans.plan(*id))
            .collect();
        let city = around.on.ground.city()?;
        let location = around.book.get(place)?;
        around.judge.offer_on(city, row, location, tiles, &among)
    }

    /// The plan stands there and holds the location. **Its body moves only once the look is over**, and whoever began the
    /// look moves it: the rows of one look are all offered the ground as it was when the look began.
    fn stand(
        &mut self,
        it: &ToLay,
        sited: EventPlan,
        place: LocationId,
        around: &mut AroundHer<'_>,
    ) -> PlanId {
        let id = match it {
            ToLay::Listed(id) => {
                if let Some(before) = self.laid.erase(id) {
                    around.book.give_back(before, *id);
                }
                around.on.plans.stand_where(*id, &sited);
                *id
            }
            ToLay::New(plan) => {
                let mut plan = EventPlan::clone(plan);
                plan.stand_where(&sited);
                let id = around.on.plans.add(plan);
                self.look.added.push(id);
                id
            }
        };
        if around.on.plans.plan(id).row().stands_at_a_front() {
            around.on.plans.plan_mut(id).face(Vec2::UP);
        }
        around.book.take_for_her_walk(place, id);
        self.laid.insert(id, place);
        self.look.nowhere.clear();
        id
    }

    fn waited(&mut self, why: &'static str) {
        *self.waits.get_or_insert_with(why, || 0) += 1;
    }

    // What may be offered.

    /// Free locations of the row's ground on the branch ahead of her, farther than anything is in the world: those of units
    /// not drawn yet first, since what is laid there is drawn round, and those a draw left empty after them.
    fn on_her_branch(
        &mut self,
        row: &Rc<EventDef>,
        on_kept_streets_alone: bool,
        around: &AroundHer<'_>,
    ) -> Offers {
        let (mut undrawn, mut left_empty) = (Offers::new(), Offers::new());
        self.look_ahead(around);
        let cells = self.look.ahead.clone().unwrap_or_default();
        if cells.is_empty() {
            self.waited(OFF_THE_ROUTES);
            return undrawn;
        }
        let line = self.tiles_of(row, around);
        for (cell, _) in &cells {
            for tile in self.tiles_in(line, *cell) {
                if on_kept_streets_alone && !is_on_a_kept_street(tile, around)
                    || !self.takes(line, tile, around)
                {
                    continue;
                }
                let feet = around.on.ground.tile_to_world(tile);
                if feet.distance_to(self.look.at) < NOT_YET_REAL {
                    continue;
                }
                let Some(place) = free_location_at(tile, around) else {
                    continue;
                };
                let tier = if around.book.get(place).is_some_and(Location::is_open) {
                    &mut undrawn
                } else {
                    &mut left_empty
                };
                if !tier.has(&place) && tier.len() >= LOCATIONS_A_LOOK
                    || around
                        .routes
                        .is_none_or(|routes| routes.branches_on(tile).is_empty())
                {
                    continue;
                }
                group(tier, place, tile);
            }
            if undrawn.len() >= LOCATIONS_A_LOOK {
                break;
            }
        }
        for (place, tiles) in left_empty.iter() {
            if undrawn.len() >= LOCATIONS_A_LOOK {
                break;
            }
            undrawn.insert(*place, tiles.clone());
        }
        if undrawn.is_empty() {
            self.waited(NO_GROUND_ON_THE_BRANCH);
        }
        undrawn
    }

    /// The same for a row laid just ahead: tiles beside the middle of her way, before her, that she will pass in her view
    /// and that nothing of the row's picture would show on yet.
    fn just_ahead_on_her_path(&mut self, row: &Rc<EventDef>, around: &AroundHer<'_>) -> Offers {
        let mut offers = Offers::new();
        self.look_ahead(around);
        let cells = self.look.ahead.clone().unwrap_or_default();
        let Some(city) = around.on.ground.city().filter(|_| !cells.is_empty()) else {
            self.waited(OFF_THE_ROUTES);
            return offers;
        };
        let half_width = path_half_width(city);
        let line = self.tiles_of(row, around);
        let reach = i32::try_from(city.map.grid().most_tiles_in(half_width)).unwrap_or(0);
        let (at, heading) = (self.look.at, self.look.heading);
        let mut found: OrderedSet<Cell> = OrderedSet::new();
        let Some(routes) = around.routes else {
            return offers;
        };
        for (cell, walked) in cells {
            if walked > JUST_AHEAD {
                break;
            }
            let center = routes.cell_center(cell);
            let middle = around.on.ground.world_to_tile(center);
            for down in -reach..=reach {
                for across in -reach..=reach {
                    let tile = Cell::new(middle.x + across, middle.y + down);
                    if found.has(&tile) {
                        continue;
                    }
                    let feet = around.on.ground.tile_to_world(tile);
                    let offset = feet - at;
                    if feet.distance_to(center) > half_width
                        || feet.distance_to(at) > JUST_AHEAD
                        || !self.takes(line, tile, around)
                        || offset.dot(heading) <= 0.0
                        || offset.cross(heading).abs() > half_width
                        || !is_passed_in_her_view(offset, heading)
                    {
                        continue;
                    }
                    found.insert(tile);
                }
            }
        }
        for tile in found.iter() {
            let Some(place) = free_location_at(*tile, around) else {
                continue;
            };
            if !offers.has(&place) && offers.len() >= LOCATIONS_A_LOOK
                || could_be_in_her_view(row, around.on.ground.tile_to_world(*tile), at, around)
            {
                continue;
            }
            group(&mut offers, place, *tile);
        }
        if offers.is_empty() {
            self.waited(NO_GROUND_JUST_AHEAD);
        }
        offers
    }

    /// Fronts with a road long enough before those without, but only as far as one block past the nearest of all: farther
    /// on, near beats good.
    fn first_choices_first(
        &self,
        row: &Rc<EventDef>,
        offers: Offers,
        around: &AroundHer<'_>,
    ) -> Offers {
        let known = self.rows.iter().find(|known| Rc::ptr_eq(&known.row, row));
        let (Some(known), Some(nearest), Some(city)) = (
            known.filter(|known| !known.short_of_road.is_empty()),
            offers.keys().next().copied(),
            around.on.ground.city(),
        ) else {
            return offers;
        };
        let is_open = |place: LocationId| around.book.get(place).is_some_and(Location::is_open);
        let as_far_as =
            self.walk_to(&offers, nearest, city) + city.map.lattice().longest_period_px();
        let (mut in_order, mut after) = (Offers::new(), Offers::new());
        for (place, tiles) in offers.iter() {
            let good: Vec<Cell> = tiles
                .iter()
                .filter(|tile| known.first_choice.has(tile))
                .copied()
                .collect();
            if good.is_empty() {
                after.insert(*place, tiles.clone());
            } else if is_open(*place) == is_open(nearest)
                && self.walk_to(&offers, *place, city) <= as_far_as
            {
                in_order.insert(*place, good);
            } else {
                after.insert(*place, good);
            }
        }
        for (place, tiles) in after.iter() {
            in_order.insert(*place, tiles.clone());
        }
        in_order
    }

    fn is_about_as_near(
        &self,
        preferred: &Offers,
        offers: &Offers,
        around: &AroundHer<'_>,
    ) -> bool {
        let (Some(kept), Some(any), Some(city)) = (
            preferred.keys().next(),
            offers.keys().next(),
            around.on.ground.city(),
        ) else {
            return false;
        };
        self.walk_to(preferred, *kept, city)
            <= self.walk_to(offers, *any, city)
                + A_KEPT_STREET_WITHIN * city.map.lattice().longest_period_px()
    }

    /// How far she walks to the location's first tile.
    fn walk_to(&self, offers: &Offers, place: LocationId, city: CityNow<'_>) -> f64 {
        let Some(tile) = offers.get(&place).and_then(|tiles| tiles.first()) else {
            return 0.0;
        };
        let cell = city.map.route_cells().cell_of(*tile);
        let ahead = self.look.ahead.iter().flatten();
        ahead
            .filter(|(known, _)| *known == cell)
            .map(|(_, walked)| *walked)
            .next()
            .unwrap_or(0.0)
    }

    fn look_ahead(&mut self, around: &AroundHer<'_>) {
        if self.look.ahead.is_some() {
            return;
        }
        let mut cells: Vec<(Cell, f64)> = Vec::new();
        if let Some(routes) = around.routes {
            let ahead = routes.cells_ahead(self.look.at, self.look.heading, f64::INFINITY);
            cells.extend(ahead.iter().map(|(cell, far)| (*cell, *far)));
        }
        sort::sort_custom(&mut cells, |a, b| a.1 < b.1);
        self.look.ahead = Some(cells);
    }

    // The ground of a row.

    /// Which of the kept rows it is, its ground read where it was not yet.
    fn tiles_of(&mut self, row: &Rc<EventDef>, around: &AroundHer<'_>) -> usize {
        if let Some(line) = self
            .rows
            .iter()
            .position(|known| Rc::ptr_eq(&known.row, row))
        {
            return line;
        }
        let mut first_choice = OrderedSet::new();
        if row.stands_at_a_front() {
            // Both lists are a city long, so the walls are looked up in a set.
            let walls = around.ground.posters_go_up_at();
            let walls: OrderedSet<Cell> = walls.iter().copied().collect();
            for (tile, _) in around.ground.fronts_for(row) {
                if walls.has(tile) {
                    first_choice.insert(*tile);
                }
            }
        } else {
            for (tile, _) in around.ground.offers_for(row, None) {
                first_choice.insert(*tile);
            }
        }
        let mut short_of_road = OrderedSet::new();
        if row.burns_its_front() {
            for tile in around.ground.fronts_short_of_road(row) {
                short_of_road.insert(*tile);
            }
        }
        let mut by_cell: OrderedMap<Cell, Vec<Cell>> = OrderedMap::new();
        if let Some(city) = around.on.ground.city() {
            for tile in first_choice.iter().chain(short_of_road.iter()) {
                let cell = city.map.route_cells().cell_of(*tile);
                by_cell.get_or_insert_with(cell, Vec::new).push(*tile);
            }
        }
        for (_, tiles) in by_cell.iter_mut() {
            sort::sort_custom(tiles, |a, b| a.y < b.y || (a.y == b.y && a.x < b.x));
        }
        self.rows.push(RowTiles {
            row: row.clone(),
            first_choice,
            short_of_road,
            by_cell,
        });
        self.rows.len() - 1
    }

    fn tiles_in(&self, line: usize, cell: Cell) -> Vec<Cell> {
        self.rows
            .get(line)
            .and_then(|known| known.by_cell.get(&cell))
            .cloned()
            .unwrap_or_default()
    }

    /// Whether the row may stand on the tile as the street is now.
    fn takes(&mut self, line: usize, tile: Cell, around: &AroundHer<'_>) -> bool {
        let Some(known) = self.rows.get(line) else {
            return false;
        };
        let row = known.row.clone();
        if !known.first_choice.has(&tile) {
            return known.short_of_road.has(&tile) && self.an_engine_comes_near(&row, tile, around);
        }
        if row.stands_at_a_front() && around.on.ground.is_obstructed(tile) {
            return false;
        }
        !row.is_a_mast() || self.a_mast_may_stand(tile, around)
    }

    fn an_engine_comes_near(&mut self, row: &EventDef, tile: Cell, around: &AroundHer<'_>) -> bool {
        if let Some(known) = self.engine_comes_near.get(&tile) {
            return *known;
        }
        let comes = match (around.rows.by_id(row.calls_in()), around.on.ground.city()) {
            (Some(engine), Some(city)) => {
                let at = around.on.ground.tile_to_world(tile);
                let burning = where_it_burns(at, around);
                let stops = around
                    .ground
                    .stops_for(city, at, engine.heard_within(), burning);
                !stops.is_empty()
            }
            _ => false,
        };
        self.engine_comes_near.insert(tile, comes);
        comes
    }

    fn a_mast_may_stand(&mut self, tile: Cell, around: &AroundHer<'_>) -> bool {
        if let Some(known) = self.may_hold_a_mast.get(&tile) {
            return *known;
        }
        let at = around.on.ground.tile_to_world(tile);
        let may = around
            .on
            .ground
            .city()
            .is_some_and(|city| around.ground.may_hold_a_mast(city, at));
        self.may_hold_a_mast.insert(tile, may);
        may
    }
}

/// The location the tile is in, where nothing holds it and nothing shut it.
fn free_location_at(tile: Cell, around: &AroundHer<'_>) -> Option<LocationId> {
    let place = around
        .book
        .holding(tile, around.on.ground.city()?.tile_at(tile))?;
    around
        .book
        .get(place)
        .is_some_and(|it| it.is_available() && !it.is_taken())
        .then_some(place)
}

fn group(offers: &mut Offers, place: LocationId, tile: Cell) {
    offers.get_or_insert_with(place, Vec::new).push(tile);
}

/// The middle of what would burn of the house at this front, the front itself where no house stands behind it.
fn where_it_burns(front: Vec2, around: &AroundHer<'_>) -> Vec2 {
    let house = around.fronts.front_behind(front, f64::INFINITY);
    house
        .and_then(|house| {
            let parts = around.fronts.parts(&house);
            let middle = ports::middle_of_the_fire(&parts, around.sizes)?;
            Some(Vec2::new(parts.foot.x() + middle, front.y()))
        })
        .unwrap_or(front)
}

/// Whether a house on this street may burn today: one the day keeps open for its engine.
fn is_on_a_kept_street(tile: Cell, around: &AroundHer<'_>) -> bool {
    around.on.ground.city().is_some_and(|city| {
        let street = city.map.street_network().segment_containing(tile);
        street.is_some_and(|street| around.fires.may_burn_on(street.key()))
    })
}

/// From the middle of one sidewalk's outer lane to that of the other, on the wider of the two kinds of street.
fn path_half_width(city: CityNow<'_>) -> f64 {
    let between_the_outer_lanes =
        |street: &StreetSection| street.width_px() - street.frontage_tile_px();
    let lattice = city.map.lattice();
    between_the_outer_lanes(lattice.up()).max(between_the_outer_lanes(lattice.across()))
}

/// Whether her picture reaches a thing `offset` from her once she has walked up to it.
fn is_passed_in_her_view(offset: Vec2, heading: Vec2) -> bool {
    let beside = (offset - heading * offset.dot(heading)).abs();
    beside.x() <= tuning::VIEW_HALF_EXTENT.x() && beside.y() <= tuning::VIEW_HALF_EXTENT.y()
}

/// Whether any of the row's picture could be seen with it at `feet`, wherever the camera leads her.
fn could_be_in_her_view(row: &EventDef, feet: Vec2, her: Vec2, around: &AroundHer<'_>) -> bool {
    let drawing = rows::event_boxes::footprint_of(around.sizes, row);
    let drawn = if drawing.has_area() {
        Rect::at(feet + drawing.position, drawing.size)
    } else {
        Rect::at(feet, Vec2::ZERO)
    };
    let half = tuning::VIEW_HALF_EXTENT;
    let across = her_numbers::longest_lead_for(Vec2::RIGHT).x();
    let view = Rect::at(her - half, half * 2.0)
        .grow_individual(
            across,
            -her_numbers::longest_lead_for(Vec2::UP).y(),
            across,
            her_numbers::longest_lead_for(Vec2::DOWN).y(),
        )
        .grow(tuning::TILE_SIZE as f64);
    view.touches(drawn)
}
