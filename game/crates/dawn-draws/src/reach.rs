//! Where she can get to from home today: the ground the day's plans shut and the flood from home over it.
//!
//! Replaces `src/events/model/day_reach.gd`.
//!
//! **What is shut**: today's closures, the ground of every plan that blocks the way and the soft seals' bands. A
//! region door's bodies shut nothing, since she walks through a door.
//!
//! **What a unit's draw costs a question is kept small**, since the questions are asked in the step she reads a mark.
//! Ground only ever gets shut, so what the flood reached before a draw bounds what it reaches after: a tile the old
//! flood did not reach is not reached, and one it did is searched for from home, a few tiles where a way stands, until
//! the searches have spent what a flood costs, when the flood is made again. The answers are the flood's own whichever
//! way a question is answered. A reach the day's task will ask is flooded ahead.

use base::{Cell, OrderedSet, Vec2};
use facts::map::mover::Mover;
use facts::plan::placing::blocked_by;
use facts::{CityNow, EventPlan, ReachabilityFlood, ReachabilityGrid, Reached, WorldMap as _};
use ports::DayReach;
use std::cell::RefCell;

/// The four steps a walk takes from a tile.
const STEPS: [Cell; 4] = [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN];

/// How many circles' paths are kept before the memory is emptied.
const KEPT_CIRCLES: usize = 4;

/// The flood as it stands against the ground shut.
#[derive(Default)]
struct Flooded {
    reached: Reached,
    /// Ground was shut since `reached` was flooded, which is then a superset of what is reached now.
    is_stale: bool,
    /// The flood begun ahead over the ground as it stands.
    under_way: Option<ReachabilityFlood>,
    /// How many tiles the searches may still take up before the flood is made again: about what the next one costs.
    search_left: i64,
}

impl Flooded {
    fn adopt(&mut self) {
        let flood = self.under_way.take().expect("a flood that is done");
        self.reached = flood.reached().clone();
        self.is_stale = false;
    }
}

/// The circle of one ask of her paths, and what it answered.
struct Circle {
    from: Vec<Cell>,
    center: Vec2,
    radius: f64,
    found: Vec<(Cell, f64)>,
}

/// The reach of one day.
pub(crate) struct Reach {
    grid: ReachabilityGrid,
    home: Cell,
    shut: OrderedSet<Cell>,
    /// The shut tiles in the order they were shut.
    shut_list: Vec<Cell>,
    times_shut_more: u32,
    flooded: RefCell<Flooded>,
    keeps_flooded: bool,
    /// The tile a way from home is kept known to, and the way found over the ground as it stands.
    way_tile: Option<Cell>,
    way: Vec<Cell>,
    is_way_current: bool,
    circles: Vec<Circle>,
}

/// The ground `plans` shut on the city as it stands: today's closures, the ground of every plan that blocks the way and
/// the soft seals' bands, in that order.
fn shut_by(city: CityNow<'_>, plans: &[&EventPlan]) -> OrderedSet<Cell> {
    let blockers: Vec<EventPlan> = plans
        .iter()
        .filter(|plan| plan.obstructs())
        .map(|plan| (*plan).clone())
        .collect();
    let mut shut = blocked_by(city, &blockers);
    for tile in city.tiles_shut_to(Mover::SOFT_SEALS).iter() {
        shut.insert(*tile);
    }
    shut
}

impl Reach {
    /// The reach of `plans` on the city as it stands: its closures and its soft seals.
    pub(crate) fn of(city: CityNow<'_>, plans: &[&EventPlan]) -> Self {
        let shut = shut_by(city, plans);
        let reach = Self {
            grid: ReachabilityGrid::build(city, None),
            home: city.map.home_tile(),
            shut_list: shut.iter().copied().collect(),
            shut,
            times_shut_more: 0,
            flooded: RefCell::new(Flooded::default()),
            keeps_flooded: false,
            way_tile: None,
            way: Vec::new(),
            is_way_current: false,
            circles: Vec::new(),
        };
        reach.flood(&mut reach.flooded.borrow_mut());
        reach
    }

    fn flood(&self, flooded: &mut Flooded) {
        flooded.reached = self.grid.flood(&[self.home], &self.shut);
        flooded.is_stale = false;
    }

    /// Whether `tile` is reached over `reached`, which is current.
    fn is_reached(&self, tile: Cell, reached: &Reached) -> bool {
        self.grid.reaches(tile, reached)
    }

    /// What the flood would answer for `tile` while the flooded ground is from before more was shut; none where only
    /// the flood can say within the searches' allowance.
    fn answer_without_the_flood(&self, tile: Cell, flooded: &mut Flooded) -> Option<bool> {
        let home = self.home;
        if self.shut.has(&tile) || self.shut.has(&home) || !self.is_reached(tile, &flooded.reached)
        {
            return Some(false);
        }
        self.search_from_home(tile, &mut flooded.search_left)
    }

    /// A search from home towards `tile` over the ground the flood walks: the tile with the fewest steps taken plus
    /// steps a straight walk would still take first. None when the allowance runs out before it knows.
    fn search_from_home(&self, tile: Cell, left_over: &mut i64) -> Option<bool> {
        let home = self.home;
        if tile == home {
            return Some(true);
        }
        let mut seen = OrderedSet::new();
        seen.insert(home);
        let mut front = vec![home];
        let mut beyond = Vec::new();
        loop {
            if front.is_empty() {
                std::mem::swap(&mut front, &mut beyond);
            }
            let Some(at) = front.pop() else {
                return Some(false);
            };
            *left_over -= 1;
            if *left_over < 0 {
                return None;
            }
            let left = steps_between(tile, at);
            for step in STEPS {
                let next = at + step;
                if seen.has(&next)
                    || self.shut.has(&next)
                    || self.grid.node_at(next) == ReachabilityGrid::NONE
                {
                    continue;
                }
                if next == tile {
                    return Some(true);
                }
                seen.insert(next);
                if steps_between(tile, next) < left {
                    front.push(next);
                } else {
                    beyond.push(next);
                }
            }
        }
    }

    /// The search `way_from_home()` describes.
    fn search_the_way(&self, tile: Cell) -> Vec<Cell> {
        let home = self.home;
        // A tile no walk reaches is answered by the flood, not by a search that walks all the open ground before it
        // knows. A shut home is the one case the flood does not answer for.
        if !self.shut.has(&home) && !self.reaches(tile) {
            return Vec::new();
        }
        let mut came_from = base::OrderedMap::new();
        came_from.insert(home, (home, 0));
        let mut front = vec![home];
        let mut beyond = Vec::new();
        loop {
            if front.is_empty() {
                std::mem::swap(&mut front, &mut beyond);
            }
            let Some(at) = front.pop() else {
                break;
            };
            if at == tile {
                break;
            }
            let steps = came_from.get(&at).expect("walked to").1 + 1;
            let left = steps_between(tile, at);
            for step in STEPS {
                let next = at + step;
                if came_from
                    .get(&next)
                    .is_some_and(|(_, known)| *known <= steps)
                    || self.shut.has(&next)
                    || self.grid.node_at(next) == ReachabilityGrid::NONE
                {
                    continue;
                }
                came_from.insert(next, (at, steps));
                if steps_between(tile, next) < left {
                    front.push(next);
                } else {
                    beyond.push(next);
                }
            }
        }
        if !came_from.has(&tile) {
            return Vec::new();
        }
        let mut way = Vec::new();
        let mut back = tile;
        while back != home {
            way.push(back);
            back = came_from.get(&back).expect("walked to").0;
        }
        way.push(home);
        way.reverse();
        way
    }

    /// Takes steps of the flood a stale reach owes until `spent`.
    fn flood_ahead(&mut self, spent: &mut dyn FnMut() -> bool) {
        let flooded = self.flooded.get_mut();
        if !flooded.is_stale || !self.keeps_flooded {
            return;
        }
        if flooded.under_way.is_none() {
            if spent() {
                return;
            }
            flooded.under_way = Some(self.grid.begin_flood(&[self.home], &self.shut));
        }
        let flood = flooded.under_way.as_mut().expect("begun above");
        while !flood.is_done() && !spent() {
            flood.advance(&self.grid);
        }
        if flood.is_done() {
            flooded.adopt();
        }
    }

    fn circle(&self, from: &[Cell], center: Vec2, radius: f64) -> Option<usize> {
        self.circles.iter().position(|circle| {
            circle.from == from && circle.center == center && circle.radius == radius
        })
    }
}

fn steps_between(one: Cell, other: Cell) -> i32 {
    (one.x - other.x).abs() + (one.y - other.y).abs()
}

/// The ground her paths reach from `from` without leaving the circle, walked tile by tile over walkable ground that is
/// not shut, going on only from a tile inside the circle: each tile with its distance from `center`, in the order
/// reached.
fn paths_over(
    city: CityNow<'_>,
    shut: &OrderedSet<Cell>,
    from: &[Cell],
    center: Vec2,
    radius: f64,
) -> Vec<(Cell, f64)> {
    let mut seen = OrderedSet::new();
    let mut found = Vec::new();
    for tile in from {
        // A seed is walked from even where the ground is shut: she may stand inside a body's disc.
        if seen.has(tile) || !city.is_walkable(*tile) {
            continue;
        }
        let distance = city.tile_to_world(*tile).distance_to(center);
        if distance >= radius {
            continue;
        }
        seen.insert(*tile);
        found.push((*tile, distance));
    }
    let mut head = 0;
    while let Some((tile, _)) = found.get(head).copied() {
        head += 1;
        for step in STEPS {
            let next = tile + step;
            if seen.has(&next) || !city.is_walkable(next) || shut.has(&next) {
                continue;
            }
            let distance = city.tile_to_world(next).distance_to(center);
            if distance >= radius {
                continue;
            }
            seen.insert(next);
            found.push((next, distance));
        }
    }
    found
}

impl DayReach for Reach {
    fn reaches(&self, tile: Cell) -> bool {
        let mut flooded = self.flooded.borrow_mut();
        if flooded.is_stale {
            // A flood begun ahead is finished rather than searched round: what is left of it costs less than the
            // flood does, and it ends every search after it.
            if let Some(flood) = &mut flooded.under_way {
                flood.finish(&self.grid);
                flooded.adopt();
            } else {
                if let Some(known) = self.answer_without_the_flood(tile, &mut flooded) {
                    return known;
                }
                self.flood(&mut flooded);
            }
        }
        self.is_reached(tile, &flooded.reached)
    }

    fn is_shut(&self, tile: Cell) -> bool {
        self.shut.has(&tile)
    }

    fn shut(&self) -> &[Cell] {
        &self.shut_list
    }

    /// A shortest walk from home to `tile` over the ground left open, home first, a tile a step; empty where none
    /// reaches it. Searched towards the tile, not flooded out from home.
    fn way_from_home(&self, tile: Cell) -> Vec<Cell> {
        if self.way_tile == Some(tile) && self.is_way_current {
            return self.way.clone();
        }
        self.search_the_way(tile)
    }

    fn shut_more(&mut self, city: CityNow<'_>, placed: &[&EventPlan]) {
        let blockers: Vec<EventPlan> = placed
            .iter()
            .filter(|plan| plan.obstructs())
            .map(|plan| (*plan).clone())
            .collect();
        if blockers.is_empty() {
            return;
        }
        let flooded = self.flooded.get_mut();
        flooded.under_way = None;
        self.times_shut_more += 1;
        for tile in blocked_by(city, &blockers).iter() {
            if self.shut.insert(*tile) {
                self.shut_list.push(*tile);
            }
        }
        if !flooded.is_stale {
            flooded.is_stale = true;
            flooded.search_left = flooded.reached.size();
        }
        self.circles.clear();
        self.is_way_current = false;
    }

    fn keep_a_way_to(&mut self, tile: Option<Cell>) {
        self.way_tile = tile;
        self.way.clear();
        self.is_way_current = false;
    }

    fn way_kept(&self) -> Option<&[Cell]> {
        let is_owed = self.flooded.borrow().is_stale;
        (self.way_tile.is_some() && !is_owed && !self.way.is_empty()).then_some(self.way.as_slice())
    }

    fn keep_flooded_ahead(&mut self) {
        self.keeps_flooded = true;
    }

    fn work_ahead(&mut self, _city: CityNow<'_>, spent: &mut dyn FnMut() -> bool) -> bool {
        self.flood_ahead(spent);
        let is_owed = self.flooded.get_mut().is_stale;
        let Some(tile) = self.way_tile else {
            return !(is_owed && self.keeps_flooded);
        };
        // A search over a stale reach would make the flood here.
        if is_owed {
            return false;
        }
        if !self.is_way_current && !spent() {
            self.way = self.search_the_way(tile);
            self.is_way_current = true;
        }
        self.is_way_current
    }

    fn times_shut_more(&self) -> u32 {
        self.times_shut_more
    }

    /// Kept until more ground is shut: the task's place and the door's frontage ask for the same circle one after the
    /// other.
    fn paths_within(
        &mut self,
        city: CityNow<'_>,
        from: &[Cell],
        center: Vec2,
        radius: f64,
    ) -> Vec<(Cell, f64)> {
        if let Some(at) = self.circle(from, center, radius) {
            return self.circles[at].found.clone();
        }
        if self.circles.len() >= KEPT_CIRCLES {
            self.circles.clear();
        }
        let found = paths_over(city, &self.shut, from, center, radius);
        self.circles.push(Circle {
            from: from.to_vec(),
            center,
            radius,
            found: found.clone(),
        });
        found
    }

    /// The tiles are taken up towards `tile`, so a place she can walk straight to is found after a few tiles. A walk
    /// that finds nothing has seen the whole circle, which is then walked as `paths_within()` walks it and kept.
    fn path_reaches_within(
        &mut self,
        city: CityNow<'_>,
        from: &[Cell],
        center: Vec2,
        radius: f64,
        tile: Cell,
    ) -> bool {
        if let Some(at) = self.circle(from, center, radius) {
            return self.circles[at]
                .found
                .iter()
                .any(|(found, _)| *found == tile);
        }
        let outside = |at: Cell| city.tile_to_world(at).distance_to(center) >= radius;
        let mut seen = OrderedSet::new();
        let mut front = Vec::new();
        let mut beyond = Vec::new();
        for seed in from {
            if seen.has(seed) || !city.is_walkable(*seed) || outside(*seed) {
                continue;
            }
            if *seed == tile {
                return true;
            }
            seen.insert(*seed);
            front.push(*seed);
        }
        loop {
            if front.is_empty() {
                std::mem::swap(&mut front, &mut beyond);
            }
            let Some(at) = front.pop() else {
                break;
            };
            let left = steps_between(tile, at);
            for step in STEPS {
                let next = at + step;
                if seen.has(&next)
                    || !city.is_walkable(next)
                    || self.shut.has(&next)
                    || outside(next)
                {
                    continue;
                }
                if next == tile {
                    return true;
                }
                seen.insert(next);
                if steps_between(tile, next) < left {
                    front.push(next);
                } else {
                    beyond.push(next);
                }
            }
        }
        self.paths_within(city, from, center, radius);
        false
    }

    fn would_reach(&self, city: CityNow<'_>, tile: Cell, more: &[&EventPlan]) -> bool {
        let mut shut = self.shut.clone();
        for shut_by_them in shut_by(city, more).iter() {
            shut.insert(*shut_by_them);
        }
        let reached = self.grid.flood(&[self.home], &shut);
        self.grid.reaches(tile, &reached)
    }
}

#[cfg(test)]
mod tests;
