//! Where she can get to from home today: the ground the day's plans shut ([`crate::paths`]) and the flood from home
//! over it.
//!
//! Replaces `src/events/model/day_reach.gd`, but for its two static functions.
//!
//! **What a unit's draw costs a question is kept small**, since the questions are asked in the step she reads a mark.
//! Ground only ever gets shut, so what the flood reached before a draw bounds what it reaches after: a tile the old
//! flood did not reach is not reached, and one it did is searched for from home, a few tiles where a way stands, until
//! the searches have spent what a flood costs, when the flood is made again. The answers are the flood's own whichever
//! way a question is answered. A reach the day's task will ask is flooded ahead.
//!
//! **There are two floods**, one of each [`WayOnFoot`]: over all she may walk, and over the ground of the open ways, which
//! has every road crossed and not walked along and a park that was taken shut as well.

use base::{Cell, OrderedSet, TileType, Vec2};
use facts::{CityNow, EventPlan, ReachabilityFlood, ReachabilityGrid, Reached, WorldMap as _};
use ports::{DayPaths as _, DayReach, WayOnFoot};
use std::cell::RefCell;
use std::rc::Rc;

use crate::paths::{Paths, STEPS, blockers, paths_over};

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
    by: WayOnFoot,
    from: Vec<Cell>,
    center: Vec2,
    radius: f64,
    found: Vec<(Cell, f64)>,
}

/// The ground of one kind of way, and the flood from home over it.
struct Ground {
    grid: Rc<ReachabilityGrid>,
    home: Cell,
    shut: Paths,
    flooded: RefCell<Flooded>,
}

impl Ground {
    fn of(grid: Rc<ReachabilityGrid>, home: Cell, shut: Paths) -> Self {
        let ground = Self {
            grid,
            home,
            shut,
            flooded: RefCell::new(Flooded::default()),
        };
        ground.flood(&mut ground.flooded.borrow_mut());
        ground
    }

    fn flood(&self, flooded: &mut Flooded) {
        flooded.reached = self.grid.flood(&[self.home], self.shut.shut());
        flooded.is_stale = false;
    }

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
        self.grid.reaches(tile, &flooded.reached)
    }

    /// What the flood would answer for `tile` while the flooded ground is from before more was shut; none where only
    /// the flood can say within the searches' allowance.
    fn answer_without_the_flood(
        &self,
        tile: Cell,
        flooded: &mut Flooded,
    ) -> Option<bool> {
        let is_shut = |tile| self.shut.is_shut(tile);
        if is_shut(tile) || is_shut(self.home) || !self.grid.reaches(tile, &flooded.reached) {
            return Some(false);
        }
        self.search_from_home(tile, &mut flooded.search_left)
    }

    /// Whether the ground leads from `at` to `next`, the tile beside it.
    fn leads_on(&self, at: Cell, next: Cell) -> bool {
        !self.shut.is_shut(next) && self.grid.joins(at, next)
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
                if seen.has(&next) || !self.leads_on(at, next) {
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
        if !self.shut.is_shut(home) && !self.reaches(tile) {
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
                    || !self.leads_on(at, next)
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

    /// Takes steps of the flood a stale ground owes until `spent`.
    fn flood_ahead(&mut self, spent: &mut dyn FnMut() -> bool) {
        let flooded = self.flooded.get_mut();
        if !flooded.is_stale {
            return;
        }
        if flooded.under_way.is_none() {
            if spent() {
                return;
            }
            flooded.under_way = Some(self.grid.begin_flood(&[self.home], self.shut.shut()));
        }
        let flood = flooded.under_way.as_mut().expect("begun above");
        while !flood.is_done() && !spent() {
            flood.advance(&self.grid);
        }
        if flood.is_done() {
            flooded.adopt();
        }
    }

    /// Shuts what `blockers` stand on as well and answers the tiles that were open before.
    fn close(&mut self, city: CityNow<'_>, blockers: &[EventPlan]) -> Vec<Cell> {
        let flooded = self.flooded.get_mut();
        flooded.under_way = None;
        if !flooded.is_stale {
            flooded.is_stale = true;
            flooded.search_left = flooded.reached.size();
        }
        self.shut.close(city, blockers)
    }

    fn is_stale(&self) -> bool {
        self.flooded.borrow().is_stale
    }
}

/// The reach of one day.
pub(crate) struct Reach {
    /// All she may walk, and the ground of the open ways.
    all: Ground,
    open: Ground,
    /// The shut tiles in the order they were shut.
    shut_list: Vec<Cell>,
    times_shut_more: u32,
    keeps_flooded: bool,
    /// The tile a way from home is kept known to, and the way found over the ground as it stands.
    way_tile: Option<Cell>,
    way: Vec<Cell>,
    way_is: WayOnFoot,
    is_way_current: bool,
    circles: Vec<Circle>,
}

impl Reach {
    /// The reach of `plans` on the city as it stands: its closures and its soft seals.
    pub(crate) fn of(city: CityNow<'_>, plans: &[&EventPlan]) -> Self {
        let shut = Paths::of(city, plans);
        let home = city.map.home_tile();
        let taken = city.tiles_of_type(TileType::Spoiled);
        let shut_to_the_open = shut.clone().with_shut(taken);
        Self {
            shut_list: shut.shut().iter().copied().collect(),
            all: Ground::of(city.lattice_grid(), home, shut),
            open: Ground::of(city.open_ways_grid(), home, shut_to_the_open),
            times_shut_more: 0,
            keeps_flooded: false,
            way_tile: None,
            way: Vec::new(),
            way_is: WayOnFoot::AlongARoad,
            is_way_current: false,
            circles: Vec::new(),
        }
    }

    fn ground(&self, by: WayOnFoot) -> &Ground {
        match by {
            WayOnFoot::Open => &self.open,
            WayOnFoot::AlongARoad => &self.all,
        }
    }

    fn is_stale(&self) -> bool {
        self.all.is_stale() || self.open.is_stale()
    }

    fn circle(&self, by: WayOnFoot, from: &[Cell], center: Vec2, radius: f64) -> Option<usize> {
        self.circles.iter().position(|circle| {
            circle.by == by
                && circle.from == from
                && circle.center == center
                && circle.radius == radius
        })
    }

    /// The paths of one kind within a circle, walked where they are not kept.
    fn paths_by(
        &mut self,
        by: WayOnFoot,
        city: CityNow<'_>,
        from: &[Cell],
        center: Vec2,
        radius: f64,
    ) -> &[(Cell, f64)] {
        let kept = self.circle(by, from, center, radius);
        let at = kept.unwrap_or_else(|| {
            if self.circles.len() >= KEPT_CIRCLES {
                self.circles.clear();
            }
            let ground = self.ground(by);
            let leads_on = |at, next| by == WayOnFoot::AlongARoad || ground.grid.joins(at, next);
            let found = paths_over(city, &ground.shut, from, center, radius, leads_on);
            self.circles.push(Circle {
                by,
                from: from.to_vec(),
                center,
                radius,
                found,
            });
            self.circles.len() - 1
        });
        &self.circles[at].found
    }
}

fn steps_between(one: Cell, other: Cell) -> i32 {
    (one.x - other.x).abs() + (one.y - other.y).abs()
}

impl DayReach for Reach {
    fn reaches(&self, tile: Cell, by: WayOnFoot) -> bool {
        self.ground(by).reaches(tile)
    }

    fn is_shut(&self, tile: Cell) -> bool {
        self.all.shut.is_shut(tile)
    }

    fn shut(&self) -> &[Cell] {
        &self.shut_list
    }

    /// A shortest walk from home to `tile` over the ground left open, home first, a tile a step; empty where none
    /// reaches it. Searched towards the tile, not flooded out from home.
    fn way_from_home(&self, tile: Cell, by: WayOnFoot) -> Vec<Cell> {
        if self.way_tile == Some(tile) && self.is_way_current && self.way_is == by {
            return self.way.clone();
        }
        self.ground(by).search_the_way(tile)
    }

    fn shut_more(&mut self, city: CityNow<'_>, placed: &[&EventPlan]) {
        let blockers = blockers(placed);
        if blockers.is_empty() {
            return;
        }
        self.times_shut_more += 1;
        self.shut_list.extend(self.all.close(city, &blockers));
        self.open.close(city, &blockers);
        self.circles.clear();
        self.is_way_current = false;
    }

    fn keep_a_way_to(&mut self, tile: Option<Cell>) {
        self.way_tile = tile;
        self.way.clear();
        self.is_way_current = false;
    }

    fn way_kept(&self) -> Option<&[Cell]> {
        (self.way_tile.is_some() && !self.is_stale() && !self.way.is_empty()).then_some(self.way.as_slice())
    }

    fn keep_flooded_ahead(&mut self) {
        self.keeps_flooded = true;
    }

    fn work_ahead(&mut self, _city: CityNow<'_>, spent: &mut dyn FnMut() -> bool) -> bool {
        if self.keeps_flooded {
            self.all.flood_ahead(spent);
            self.open.flood_ahead(spent);
        }
        let is_owed = self.is_stale();
        let Some(tile) = self.way_tile else {
            return !(is_owed && self.keeps_flooded);
        };
        // A search over a stale reach would make the flood here.
        if is_owed {
            return false;
        }
        if !self.is_way_current && !spent() {
            let is_open = self.reaches(tile, WayOnFoot::Open);
            self.way_is = if is_open {
                WayOnFoot::Open
            } else {
                WayOnFoot::AlongARoad
            };
            self.way = self.ground(self.way_is).search_the_way(tile);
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
        self.paths_by(WayOnFoot::AlongARoad, city, from, center, radius)
            .to_vec()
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
        by: WayOnFoot,
    ) -> bool {
        if let Some(at) = self.circle(by, from, center, radius) {
            return self.circles[at]
                .found
                .iter()
                .any(|(found, _)| *found == tile);
        }
        let ground = self.ground(by);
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
                    || ground.shut.is_shut(next)
                    || outside(next)
                    || (by == WayOnFoot::Open && !ground.grid.joins(at, next))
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
        self.paths_by(by, city, from, center, radius);
        false
    }

    fn would_reach(&self, city: CityNow<'_>, tile: Cell, more: &[&EventPlan]) -> bool {
        let Ground { grid, home, .. } = &self.all;
        let mut shut = self.all.shut.clone();
        shut.close(city, &blockers(more));
        grid.reaches(tile, &grid.flood(&[*home], shut.shut()))
    }
}

#[cfg(test)]
mod tests;
