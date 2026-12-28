//! The roadblocks beside the day's routes, and how much of the routes is left without one. Replaces
//! `src/events/model/roadblock_phase.gd`, `roadblock_ground.gd` and, of `src/events/model/dawn_phases/`,
//! `dawn_roadblocks.gd`, `ruled_roadblock_ground.gd` and `dawn_roadblock_count.gd`.

use crate::spoilers::nearest_first;
use crate::{Given, Made};
use base::floats::{maxf, minf};
use base::{BlockerRole, Cell, CellRect, OrderedMap, OrderedSet, Random, Vec2, angles, run_trace};
use facts::plan::placing::{is_on_the_main_road, mark_rings, tiles_touching};
use facts::{Corridor, EventPlan, WorldMap};
use ports::{BuildAsk, DayPaths, LocationId, RoomOnTheStreet};
use rows::event_rules::{EVENT_SPACING_ANY, clearance_around_her, role_for};
use rows::{EventDef, PlacementView};
use std::rc::Rc;

/// The phase's stream of draws.
const SALT: i64 = 5;
/// A place twice as far from the roadblocks standing is this power of two times as likely.
const SPREAD_EXPONENT: f64 = 2.0;
/// The most that stand, whatever is left without one.
const MOST: usize = 25;

/// **Stands the day's roadblocks, spread out, until every tile of the routes has one close by**, until no place left could
/// help one more, or until the most stand. Each is drawn among the sections beside the routes that have room for one,
/// likelier the farther it is from those standing.
///
/// It is the longest phase of a late day, so it is taken one roadblock at a time.
pub(crate) struct Roadblocks {
    row: Rc<EventDef>,
    ground: Ground,
    draws: Random,
    uncovered: OrderedSet<Cell>,
    sections: Vec<LocationId>,
    asked: Asked,
    placed: Vec<Vec2>,
}

impl Roadblocks {
    /// None on a day that has no row for them.
    pub(crate) fn begin(given: &Given<'_>, made: &Made) -> Option<Self> {
        let row = given.roadblock_row()?;
        let ground = Ground::new(given, made, &row.for_day(given.day()));
        Some(Self {
            row,
            draws: given.stream(SALT),
            uncovered: ground.route_tiles(given).into_iter().collect(),
            ground,
            sections: made.book().sections_in(PlacementView::RouteAdjacent),
            asked: Asked::default(),
            placed: Vec::new(),
        })
    }

    /// Stands the next one, and answers whether another may follow. The last answer says in a note how many stand.
    pub(crate) fn go_on(&mut self, given: &Given<'_>, made: &mut Made) -> bool {
        let stands = self.stand_the_next(given, made);
        if !stands {
            self.note(given, made);
        }
        stands
    }

    fn stand_the_next(&mut self, given: &Given<'_>, made: &mut Made) -> bool {
        let (asked, ground) = (&mut self.asked, &mut self.ground);
        if self.uncovered.is_empty()
            || self.placed.len() >= MOST
            || !asked.something_could_help(given, made, ground, &self.sections, &self.uncovered)
        {
            return false;
        }
        let mut pool = Vec::new();
        for &section in &self.sections {
            if is_open(made, section) && asked.offer(given, made, ground, section).is_some() {
                pool.push((section, middle_of(made, section)));
            }
        }
        if pool.is_empty() {
            return false;
        }
        let drawn = draw(&pool, &self.placed, &mut self.draws);
        let plan = asked.offers.get(&drawn).cloned().flatten();
        let plan = plan.expect("the pool holds sections with an offer");
        let covered: OrderedSet<Cell> = ground.covers(given, &plan).into_iter().collect();
        self.uncovered = self
            .uncovered
            .iter()
            .filter(|tile| !covered.has(tile))
            .copied()
            .collect();
        let at = plan.placed_at();
        self.placed.push(at);
        ground.stand(given, &plan);
        made.stand_at(plan, drawn);
        asked.forget_round(made, at, ground.reoffer_within(given));
        true
    }

    fn note(&self, given: &Given<'_>, made: &mut Made) {
        let tiles: Vec<String> = self
            .placed
            .iter()
            .map(|at| run_trace::tile(given.tile_of(*at)))
            .collect();
        let at = if tiles.is_empty() {
            "none".to_owned()
        } else {
            tiles.join(" ")
        };
        let text = format!(
            "{} {} placed beside the day's routes, at {at}; {} route tiles left with none close by, the phase done",
            self.placed.len(),
            self.row.id(),
            self.uncovered.len()
        );
        made.note("plan", text);
    }
}

/// Whether a section may still take one: nothing holds it, and none of its sidewalks holds a fixed part.
fn is_open(made: &Made, section: LocationId) -> bool {
    let place = made.book().get(section);
    place.is_some_and(|place| !place.is_taken() && !place.is_drawn())
}

fn middle_of(made: &Made, section: LocationId) -> Vec2 {
    let place = made.book().get(section).expect("the book named it");
    place.center()
}

/// One section of `pool`: the first of the day evenly, every other likelier the farther it is from those `placed`.
fn draw(pool: &[(LocationId, Vec2)], placed: &[Vec2], draws: &mut Random) -> LocationId {
    let mut weights = Vec::with_capacity(pool.len());
    let mut total = 0.0;
    for (_, middle) in pool {
        let mut weight = 1.0;
        if !placed.is_empty() {
            let mut nearest = f64::INFINITY;
            for at in placed {
                nearest = minf(nearest, middle.distance_to(*at));
            }
            weight = angles::pow(nearest, SPREAD_EXPONENT);
        }
        weights.push(weight);
        total += weight;
    }
    let mut roll = draws.randf() * total;
    let chosen = weights.iter().position(|weight| {
        roll -= weight;
        roll <= 0.0
    });
    pool[chosen.unwrap_or(pool.len() - 1)].0
}

/// What the sections answered, kept until one stands so near that the answer may change.
#[derive(Default)]
struct Asked {
    offers: OrderedMap<LocationId, Option<EventPlan>>,
    covers: OrderedMap<LocationId, Vec<Cell>>,
}

impl Asked {
    fn offer(
        &mut self,
        given: &Given<'_>,
        made: &Made,
        ground: &mut Ground,
        section: LocationId,
    ) -> Option<&EventPlan> {
        if !self.offers.has(&section) {
            let offer = ground.offer(given, made, section);
            self.offers.insert(section, offer);
        }
        self.offers.get(&section).and_then(Option::as_ref)
    }

    /// Whether some section would bring a roadblock close by a route tile that has none. What one covered when it was last
    /// asked holds all it covers now, since a roadblock standing only shuts ground: one that reached nothing left is settled.
    fn something_could_help(
        &mut self,
        given: &Given<'_>,
        made: &Made,
        ground: &mut Ground,
        sections: &[LocationId],
        uncovered: &OrderedSet<Cell>,
    ) -> bool {
        let helps = |tiles: &[Cell]| tiles.iter().any(|tile| uncovered.has(tile));
        for &section in sections {
            if !is_open(made, section) {
                continue;
            }
            let Some(plan) = self.offer(given, made, ground, section).cloned() else {
                continue;
            };
            if self.covers.get(&section).is_some_and(|tiles| !helps(tiles)) {
                continue;
            }
            let covers = ground.covers(given, &plan);
            let is_one = helps(&covers);
            self.covers.insert(section, covers);
            if is_one {
                return true;
            }
        }
        false
    }

    fn forget_round(&mut self, made: &Made, at: Vec2, radius: f64) {
        let asked: Vec<LocationId> = self.offers.iter().map(|(section, _)| *section).collect();
        for section in asked {
            if middle_of(made, section).distance_to(at) <= radius {
                self.offers.erase(&section);
                self.covers.erase(&section);
            }
        }
    }
}

/// The day's ground as the roadblocks are asked of it.
struct Ground {
    row: Rc<EventDef>,
    role: BlockerRole,
    rules: Box<dyn RoomOnTheStreet>,
    /// The row's own ground for its role.
    own: OrderedSet<Cell>,
    /// The ground all that stands shuts, and her paths over the rest.
    paths: Box<dyn DayPaths>,
    she_starts_at: Vec2,
    widest: f64,
}

impl Ground {
    fn new(given: &Given<'_>, made: &Made, row: &Rc<EventDef>) -> Self {
        let role = role_for(row, given.day());
        let offers = made.ground().offers_for_role(row, role);
        Self {
            row: Rc::clone(row),
            role,
            rules: made.rules(given),
            own: offers.iter().map(|(tile, _)| *tile).collect(),
            paths: given
                .makes_the_draw
                .paths(given.city, &made.placed_and_standing()),
            she_starts_at: given.she_starts_at(),
            widest: close_by(given),
        }
    }

    /// How far round one just stood an offer can change: the farthest a rule reads two rows together.
    fn reoffer_within(&self, given: &Given<'_>) -> f64 {
        2.0 * maxf(self.row.field_reach(), EVENT_SPACING_ANY)
            + given.city.map.lattice().longest_period_px()
    }

    fn route_tiles(&self, given: &Given<'_>) -> Vec<Cell> {
        let corridor = given
            .corridor()
            .expect("the roadblocks' day has a route tree");
        route_tiles(given, corridor, &*self.paths)
    }

    /// The roadblock a section would take: on its tile nearest the middle that is the row's own ground, clear of where she
    /// is put down, and where the rules leave room all round. None on the main road.
    fn offer(&mut self, given: &Given<'_>, made: &Made, section: LocationId) -> Option<EventPlan> {
        let place = made.book().get(section)?;
        let map = given.city.map;
        if is_on_the_main_road(map, place) {
            return None;
        }
        let clearance = clearance_around_her(&self.row);
        let mut fits = map.rect_tiles(place.tiles());
        fits.retain(|tile| {
            let is_near_her = self.she_starts_at != Vec2::INF
                && given.world_of(*tile).distance_to(self.she_starts_at) <= clearance;
            self.own.has(tile) && !is_near_her
        });
        let among = made.placed_and_standing();
        for tile in nearest_first(&fits, given.tile_of(place.center())) {
            let asked = BuildAsk {
                row: Rc::clone(&self.row),
                tile,
                within: CellRect::default(),
                passes_todays_bodies: false,
            };
            // A roadblock's route is no draw; the old game hands this one a stream nobody seeded.
            let built = given.builds.build(given.city, &asked, &mut Random::new(0));
            let Some(mut plan) = built else {
                continue;
            };
            let left = self
                .rules
                .room(given.city, &plan, self.role, tile, &among)
                .room;
            if left == f64::INFINITY {
                plan.give_role(self.rules.role_it_takes(given.city, &plan, self.role));
                return Some(plan);
            }
        }
        None
    }

    /// The tiles close by `plan`, were it to stand.
    fn covers(&self, given: &Given<'_>, plan: &EventPlan) -> Vec<Cell> {
        let paths = self.paths.with_more(given.city, &[plan]);
        close_by_one(given, &*paths, plan, self.widest)
    }

    /// `plan` stands from now on, beside all that stood before it.
    fn stand(&mut self, given: &Given<'_>, plan: &EventPlan) {
        self.paths = self.paths.with_more(given.city, &[plan]);
    }
}

/// How far along her paths a roadblock is still close by, in px: the widest a task looks for one.
fn close_by(given: &Given<'_>) -> f64 {
    let rings = mark_rings(given.city.map.lattice());
    rings.last().copied().expect("a mark has rings")
}

/// The tiles her paths reach from where she touches `plan`, without leaving the circle round it.
fn close_by_one(
    given: &Given<'_>,
    paths: &dyn DayPaths,
    plan: &EventPlan,
    widest: f64,
) -> Vec<Cell> {
    let mut touched = tiles_touching(given.city.map, plan);
    touched.retain(|tile| given.city.map.is_walkable(*tile) && !paths.is_shut(*tile));
    let reached = paths.paths_over(given.city, &touched, plan.body_at(), widest);
    reached.into_iter().map(|(tile, _)| tile).collect()
}

/// The walkable tiles a route runs along that nothing standing shuts, by row and then by column.
fn route_tiles(given: &Given<'_>, corridor: &Corridor, paths: &dyn DayPaths) -> Vec<Cell> {
    let map = given.city.map;
    let mut tiles = map.rect_tiles(CellRect::at(Cell::ZERO, map.size_in_tiles()));
    tiles.retain(|tile| {
        corridor.carries_a_route(*tile) && given.city.is_walkable(*tile) && !paths.is_shut(*tile)
    });
    tiles
}

/// **How many tiles of the routes have no roadblock close by as the dawn leaves the day**, a line of the run log and nothing
/// more. What the units draw as she walks is not in it.
pub(crate) fn count_the_route_without_one(given: &Given<'_>, made: &mut Made) {
    let (Some(row), Some(corridor)) = (given.roadblock_row(), given.corridor()) else {
        return;
    };
    if !given.is_traced {
        return;
    }
    let down = made.placed_and_standing();
    let paths = given.makes_the_draw.paths(given.city, &down);
    let widest = close_by(given);
    let mut covered = OrderedSet::default();
    let is_one = |plan: &&&EventPlan| {
        plan.row().id() == row.id() && plan.is_placed() && !plan.is_door() && !plan.is_in_the_wall()
    };
    for plan in down.iter().filter(is_one) {
        for tile in close_by_one(given, &*paths, plan, widest) {
            covered.insert(tile);
        }
    }
    let tiles = route_tiles(given, corridor, &*paths);
    let left = tiles.iter().filter(|tile| !covered.has(tile)).count();
    let text = format!(
        "{left} of {} route tiles have no {} within {}px along her paths as the day stands",
        tiles.len(),
        row.id(),
        base::words::fixed(widest, 0)
    );
    made.note("plan", text);
}

#[cfg(test)]
mod tests;
