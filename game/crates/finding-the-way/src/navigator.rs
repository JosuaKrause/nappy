//! **The one way anything that walks or drives moves, bar the crowd's lane step**: a step, a walk down a list of places,
//! a way round, a way out, whether a chase reaches somebody and what of a route can be walked, all asked of the map's
//! one blocked record through the mover's own layers. So whatever stops her stops all of them alike.
//!
//! **Every step is swept**: the tiles the whole step crosses are asked, not only the one it lands on, so a long frame
//! cannot carry a chaser through a wall a tile thick. And it keeps the mover's body clear: the ground its radius
//! reaches past where it would land has to be open too.
//!
//! Replaces `src/world/navigator.gd`.

use base::floats::{floori, minf};
use base::{Cell, CellRect, OrderedMap, OrderedSet, Vec2, tuning};
use facts::{Mover, WorldMap, makes_ground};
use ports::{PathAsk, Walked, WayFinder};

/// How far, at most, past where a step lands the ground has to be open, whatever the mover's own radius: under half a
/// tile, since every way between solids is a tile wide at least and a walk down its middle runs along tile centers.
const REACH_LIMIT: f64 = tuning::TILE_SIZE as f64 * 0.5 - 1.0;
/// How many tiles a search for a way looks at before it gives up: several times the tiles in her view.
const SEARCH_LIMIT: usize = 4096;
/// How finely a chase is walked to see whether it reaches, in px: finer than a chase's own step.
const REACH_STEP: f64 = tuning::TILE_SIZE as f64 / 8.0;
/// The order a search looks round a tile in, which decides which of two ways of one length it gives.
const ROUND: [Cell; 4] = [Cell::UP, Cell::RIGHT, Cell::DOWN, Cell::LEFT];

/// Where a body of a kind may stand and go. It holds nothing: two of them answer every question alike.
#[derive(Clone, Copy, Debug, Default)]
pub struct Navigator;

impl Navigator {
    /// The whole step where it is open; otherwise the larger of its two parts along an axis that is, then the smaller,
    /// so a mover meeting a wall slides along it; otherwise nothing.
    pub fn part_of_the_step(world: &dyn WorldMap, from: Vec2, by: Vec2, mover: Mover) -> Vec2 {
        if !world.has_ground() || by.is_zero_approx() {
            return by;
        }
        if Self::sweep_is_clear(world, from, by, mover) {
            return by;
        }
        let along_x = Vec2::new(by.x(), 0.0);
        let along_y = Vec2::new(0.0, by.y());
        let first = if by.x().abs() >= by.y().abs() {
            along_x
        } else {
            along_y
        };
        let second = if first == along_x { along_y } else { along_x };
        for candidate in [first, second] {
            if !candidate.is_zero_approx() && Self::sweep_is_clear(world, from, candidate, mover) {
                return candidate;
            }
        }
        Vec2::ZERO
    }

    /// Whether the whole step from `from` by `delta` is open to `mover`, its body's reach past the landing point
    /// included. **One standing on blocked ground may walk off it**: it is asked only about the ground's own type
    /// until it stands clear, and one inside the ground itself about nothing.
    fn sweep_is_clear(world: &dyn WorldMap, from: Vec2, delta: Vec2, mover: Mover) -> bool {
        let start = world.world_to_tile(from);
        let mut asked = mover;
        if !world.passable(start, mover) {
            let built = Mover::of(mover.layers_blocked() & !Mover::LEFT_FROM_INSIDE);
            if !world.passable(start, built) {
                return true;
            }
            asked = built;
        }
        let limit = minf(REACH_LIMIT, world.grid().least_tile() * 0.5 - 1.0);
        let reach = minf(mover.body_reach(), limit);
        let mut to = from + delta;
        if reach > 0.0 {
            to += delta.normalized() * reach;
        }
        world.step_is_clear(from, to, asked)
    }

    /// The tile centers from `start` (not included) to the first tile `arrived` answers true for, by a breadth-first
    /// search over the tiles `mover` may stand on outside `avoid`; empty when none is found within [`SEARCH_LIMIT`]
    /// tiles, or when `start` is one. `deepest` is how many steps from `start` a tile may be and still be gone on from.
    fn search(
        world: &dyn WorldMap,
        start: Cell,
        mover: Mover,
        avoid: CellRect,
        arrived: impl Fn(Cell) -> bool,
        deepest: Option<i64>,
    ) -> Vec<Vec2> {
        let mut came_from: OrderedMap<Cell, Cell> = OrderedMap::new();
        came_from.insert(start, start);
        let mut queue = vec![start];
        let (mut head, mut depth, mut ring_end) = (0, 0i64, 1);
        while head < queue.len() && head < SEARCH_LIMIT {
            if head == ring_end {
                depth += 1;
                ring_end = queue.len();
            }
            let mut tile = queue[head];
            head += 1;
            if arrived(tile) {
                let mut way = Vec::new();
                while tile != start {
                    way.push(world.tile_to_world(tile));
                    tile = came_from.get(&tile).copied().unwrap_or(start);
                }
                way.reverse();
                return way;
            }
            if deepest.is_some_and(|most| depth >= most) {
                continue;
            }
            for offset in ROUND {
                let next = tile + offset;
                if !came_from.has(&next) && world.passable(next, mover) && !avoid.has_cell(next) {
                    came_from.insert(next, tile);
                    queue.push(next);
                }
            }
        }
        Vec::new()
    }

    /// The way to `asked.to` outside `avoid`, its last tile's center given as `to` itself; see [`WayFinder::path`] for
    /// `near`.
    fn path_to(
        world: &dyn WorldMap,
        asked: &PathAsk,
        avoid: CellRect,
        near: f64,
        deepest: Option<i64>,
    ) -> Vec<Vec2> {
        let goal = world.world_to_tile(asked.to);
        let arrived = |tile: Cell| {
            tile == goal || (near > 0.0 && world.tile_to_world(tile).distance_to(asked.to) <= near)
        };
        let start = world.world_to_tile(asked.from);
        let mut found = Self::search(world, start, asked.mover, avoid, arrived, deepest);
        if let Some(last) = found.last_mut()
            && world.world_to_tile(*last) == goal
        {
            *last = asked.to;
        }
        found
    }

    /// The index of the first leg of `route` whose swept step is not open to `mover`, the leg ending at that place, or
    /// the route's length where every leg is open.
    fn first_shut_leg(world: &dyn WorldMap, route: &[Vec2], mover: Mover) -> usize {
        (1..route.len())
            .find(|&at| {
                !Self::sweep_is_clear(world, route[at - 1], route[at] - route[at - 1], mover)
            })
            .unwrap_or(route.len())
    }

    /// The largest share of `leg` from `from` whose swept step is open to `mover`, to within a px.
    fn farthest_along(world: &dyn WorldMap, from: Vec2, leg: Vec2, mover: Mover) -> f64 {
        let (mut low, mut high) = (0.0, 1.0);
        let length = leg.length();
        while (high - low) * length > 1.0 {
            let middle = (low + high) * 0.5;
            if Self::sweep_is_clear(world, from, leg * middle, mover) {
                low = middle;
            } else {
                high = middle;
            }
        }
        low
    }

    /// **Whether the chase `mover` takes from `from` reaches somebody at `to`** within `limit` px of ground: straight
    /// at her and sliding along walls, stopped by what stops her, never creeping and never taking a step `may_not`
    /// refuses. The straight chase is the one a start is sited for.
    pub(crate) fn chase_reaches(
        world: &dyn WorldMap,
        from: Vec2,
        to: Vec2,
        mover: Mover,
        limit: f64,
        may_not: impl Fn(Vec2, Vec2) -> bool,
    ) -> bool {
        let mut at = from;
        let mut walked = 0.0;
        while walked <= limit {
            let toward = to - at;
            if toward.length() <= REACH_STEP {
                return true;
            }
            let moved = Self::part_of_the_step(world, at, toward.normalized() * REACH_STEP, mover);
            if !makes_ground(moved, REACH_STEP) || may_not(at, at + moved) {
                return false;
            }
            at += moved;
            walked += moved.length();
        }
        false
    }
}

/// The sum of the legs of `places`, in px.
fn length_of(places: &[Vec2]) -> f64 {
    places
        .windows(2)
        .fold(0.0, |total, leg| total + leg[0].distance_to(leg[1]))
}

/// A walk a solid cut short at `taken`: it slides as far as that, and is over for this step.
fn cut_short(walked: &mut Walked, taken: Vec2) {
    if taken.is_zero_approx() {
        walked.stopped = true;
        return;
    }
    walked.at += taken;
    walked.travelled += taken.length();
    walked.unwalked = 0.0;
}

impl WayFinder for Navigator {
    fn passable_at(&self, world: &dyn WorldMap, at: Vec2, mover: Mover) -> bool {
        world.passable(world.world_to_tile(at), mover)
    }

    fn step(&self, world: &dyn WorldMap, from: Vec2, by: Vec2, mover: Mover) -> Vec2 {
        from + Self::part_of_the_step(world, from, by, mover)
    }

    fn move_to(&self, world: &dyn WorldMap, from: Vec2, to: Vec2, mover: Mover) -> Vec2 {
        let wanted = to - from;
        let taken = Self::part_of_the_step(world, from, wanted, mover);
        if taken == wanted { to } else { from + taken }
    }

    /// Each place is dropped as it is reached. A step a solid shortens slides and ends the walk for this step of the
    /// game; one it refuses whole ends it `stopped`, and the asker decides whether to find another way.
    fn walk(
        &self,
        world: &dyn WorldMap,
        from: Vec2,
        points: &[Vec2],
        distance: f64,
        mover: Mover,
    ) -> Walked {
        let mut walked = Walked {
            at: from,
            left: Vec::new(),
            heading: Vec2::ZERO,
            travelled: 0.0,
            stopped: false,
            toward: Vec2::ZERO,
            unwalked: distance,
        };
        let mut reached = 0;
        while walked.unwalked > 0.0 && reached < points.len() {
            let toward = points[reached] - walked.at;
            let length = toward.length();
            if length > 0.001 {
                walked.toward = toward / length;
            }
            if length > walked.unwalked {
                let heading = toward.normalized();
                let wanted = heading * walked.unwalked;
                let taken = Self::part_of_the_step(world, walked.at, wanted, mover);
                walked.heading = heading;
                if taken == wanted {
                    walked.at += wanted;
                    walked.travelled += walked.unwalked;
                    walked.unwalked = 0.0;
                } else {
                    cut_short(&mut walked, taken);
                }
                break;
            }
            let taken = Self::part_of_the_step(world, walked.at, toward, mover);
            if taken != toward {
                if length > 0.0 {
                    walked.heading = toward.normalized();
                }
                cut_short(&mut walked, taken);
                break;
            }
            walked.at = points[reached];
            walked.unwalked -= length;
            walked.travelled += length;
            reached += 1;
        }
        walked.left = points[reached..].to_vec();
        walked
    }

    fn clear_line(
        &self,
        world: &dyn WorldMap,
        from: Vec2,
        to: Vec2,
        mover: Mover,
        own: &[Cell],
    ) -> bool {
        let own: OrderedSet<Cell> = own.iter().copied().collect();
        world.clear_line(from, to, Some(mover), &own)
    }

    fn is_open_way(&self, world: &dyn WorldMap, from: Vec2, to: Vec2, mover: Mover) -> bool {
        !world.has_ground()
            || self.passable_at(world, from, mover) && world.step_is_clear(from, to, mover)
    }

    /// Tile centers from the tile after `from`'s to the tile before `to`'s, then `to`, square steps only. Empty when
    /// `to`'s tile is not reached, and when the two share a tile. **`near` above 0 ends it beside `to`**, at the first
    /// tile within `near` of it. **With an `inner`** the way outside `avoid` is taken only where it is at most
    /// [`PathAsk::EDGE_ROW_SLACK`] longer than the way outside `inner`, and is searched no further than that.
    fn path(&self, world: &dyn WorldMap, asked: &PathAsk) -> Vec<Vec2> {
        if !world.has_ground() {
            return vec![asked.to];
        }
        if !asked.inner.has_area() || asked.inner == asked.avoid {
            return Self::path_to(world, asked, asked.avoid, asked.near, None);
        }
        let by_the_edge = Self::path_to(world, asked, asked.inner, 0.0, None);
        if by_the_edge.is_empty() {
            return Self::path_to(world, asked, asked.avoid, 0.0, None);
        }
        let longest = length_of(&by_the_edge) + PathAsk::EDGE_ROW_SLACK;
        let deepest = floori(longest / world.grid().least_tile()) + 3;
        let outside = Self::path_to(world, asked, asked.avoid, 0.0, Some(deepest));
        if outside.is_empty() || length_of(&outside) > longest {
            by_the_edge
        } else {
            outside
        }
    }

    fn reaches(
        &self,
        world: &dyn WorldMap,
        from: Vec2,
        to: Vec2,
        mover: Mover,
        limit: f64,
        avoid: &[Cell],
    ) -> bool {
        Self::chase_reaches(world, from, to, mover, limit, |_, next| {
            avoid.contains(&world.world_to_tile(next))
        })
    }

    /// Tile centers, from the tile after `from`'s, to the nearest tile `mover` may stand on more than `beyond` and a
    /// tile from `her`.
    fn way_out(
        &self,
        world: &dyn WorldMap,
        from: Vec2,
        her: Vec2,
        beyond: f64,
        mover: Mover,
        avoid: CellRect,
    ) -> Vec<Vec2> {
        if !world.has_ground() {
            return Vec::new();
        }
        let far = beyond + tuning::TILE_SIZE as f64;
        let arrived = |tile: Cell| world.tile_to_world(tile).distance_to(her) > far;
        let start = world.world_to_tile(from);
        Self::search(world, start, mover, avoid, arrived, None)
    }

    /// Every leg kept whole while the swept step down it is open, the first that is not cut at the farthest place it
    /// reaches and the rest dropped. Empty when the route's first place is not ground the mover may stand on.
    fn trim(&self, world: &dyn WorldMap, route: &[Vec2], mover: Mover) -> Vec<Vec2> {
        let Some(&first) = route.first() else {
            return Vec::new();
        };
        if !world.has_ground() {
            return route.to_vec();
        }
        if !self.passable_at(world, first, mover) {
            return Vec::new();
        }
        let shut = Self::first_shut_leg(world, route, mover);
        let mut kept = route[..shut].to_vec();
        if shut < route.len() {
            let from = route[shut - 1];
            let reach = Self::farthest_along(world, from, route[shut] - from, mover);
            if reach > 0.0 {
                kept.push(from + (route[shut] - from) * reach);
            }
        }
        kept
    }

    /// The answer of `trim()`'s length without the search for where a cut leg ends, but for the last.
    fn keeps_whole(&self, world: &dyn WorldMap, route: &[Vec2], mover: Mover) -> bool {
        let Some(&first) = route.first() else {
            return true;
        };
        if !world.has_ground() {
            return true;
        }
        if !self.passable_at(world, first, mover) {
            return false;
        }
        let shut = Self::first_shut_leg(world, route, mover);
        if shut == route.len() {
            return true;
        }
        if shut < route.len() - 1 {
            return false;
        }
        let from = route[shut - 1];
        let leg = route[shut] - from;
        let reach = Self::farthest_along(world, from, leg, mover);
        reach > 0.0 && (from + leg * reach).is_equal_approx(route[shut])
    }
}

#[cfg(test)]
mod tests;
