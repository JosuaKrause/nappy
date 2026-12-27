//! The parks she has used, spoiled. Replaces `src/events/model/dawn_phases/dawn_spoilers.gd`.
//!
//! A player who found a good park on the first day would have nothing left to decide, so a park she settled in this act is
//! busy the next time: things stand in it that she sees from the street and walks away from. Its ground is not taken, and
//! one area is always left clean.

use crate::{Given, Made};
use base::floats::maxf;
use base::sort::sort_custom;
use base::{Cell, EventKind, Random, Rect, Vec2, run_trace, tuning};
use facts::EventPlan;
use facts::map::park_furniture::ParkFurniture;
use ports::StreetRule;
use rows::EventDef;
use rows::event_def::SpawnMode;
use rows::event_rules::EVENT_SPACING_ANY;
use std::rc::Rc;

/// The phase's stream of draws.
const SALT: i64 = 3;
/// What a source has to put on her meter in a second before the calm ground near it counts as denied. Its own number and
/// not the calm ground's: how fast the baby settles is one thing, what may stand beside a park another.
const DENIAL_RATE: f64 = 7.7;
/// The widest body, in px, that may stand in a park however small: one she walks around.
const BODY_A_PARK_CAN_HOLD: f64 = 16.0;
/// The most that stands in one park: three by three covers the largest of them.
const MOST_IN_A_PARK: i64 = 9;
/// How near, in tiles, one has to stand to the park's nearest tile to be seen from the junction.
const SIGHT_STRIP: f64 = 2.0;

/// **Spoils each calm area she has used this act**, the last first, but always one fewer than there are, and never the one
/// kept clean.
pub(crate) fn spoil_the_used_parks(given: &Given<'_>, made: &mut Made) {
    let mut draws = given.stream(SALT);
    let blocks = given.calm.blocks();
    let mut spoilable = blocks.len().saturating_sub(1);
    for block in given.calm.used() {
        if spoilable == 0 {
            return;
        }
        if block.x >= 0 && blocks.contains(&block) && block != made.kept_clean() {
            spoilable -= 1;
            spoil(given, made, &mut draws, block);
        }
    }
}

/// The park being spoiled: what may stand in it and where.
struct Park {
    pool: Vec<Rc<EventDef>>,
    open: Vec<Cell>,
    /// The points things go at, one a cell of a grid over its ground.
    cells: Vec<Vec2>,
    rule: Box<dyn StreetRule>,
    /// Whether it is a park with things of its own in it, and no court or square.
    has_furniture: bool,
}

fn spoil(given: &Given<'_>, made: &mut Made, draws: &mut Random, block: Cell) {
    let city = given.city;
    let lot = city.map.rect_tiles(given.calm.rect_of(block));
    let open: Vec<Cell> = lot.into_iter().filter(|tile| city.is_open(*tile)).collect();
    let ground = given.calm.ground_of(block);
    let pool = what_a_park_can_hold(given, ground);
    if open.is_empty() || pool.is_empty() {
        return;
    }
    let park = Park {
        cells: grid_over(ground, &pool),
        rule: given.makes_rules.park_ground(city),
        has_furniture: park_of(given, open[0]).is_some(),
        pool,
        open,
    };
    let mut placed = Vec::new();
    let mut standing = Vec::new();
    for &cell in &park.cells {
        let row = pick(&park.pool, draws);
        let Some(plan) = stand_for_a_cell(given, made, &park, &row, cell, &standing) else {
            continue;
        };
        placed.push(row.id());
        standing.push(given.tile_of(plan.placed_at()));
        made.add(plan);
    }
    let seen_from = given.seen_from(block);
    let in_sight = stand_one_in_sight(given, made, draws, &park, &seen_from, &standing);
    if placed.is_empty() && in_sight.is_none() {
        return;
    }
    let mut line = placed.join(", ");
    if !line.is_empty() {
        line.push(' ');
    }
    line += &format!("in the park she used yesterday, {}", run_trace::tile(block));
    if let Some(plan) = in_sight {
        let tile = run_trace::tile(given.tile_of(plan.placed_at()));
        line += &format!(", {} at {tile} in sight of the way on", plan.row_id());
        made.add(plan);
    }
    made.note("roll", line);
}

/// The park whose ground `tile` is, with what stands in it.
fn park_of<'a>(given: &Given<'a>, tile: Cell) -> Option<&'a ParkFurniture> {
    let kind = given.city.tile_at(tile);
    if kind != base::TileType::Park && kind != base::TileType::Playground {
        return None;
    }
    let map = given.city.map;
    map.park_furniture(map.lot_holding(given.world_of(tile)))
}

/// `row` for the grid's point `cell`: in its cell and in sight, else in its cell and more and more hidden; in a park where
/// the cell has a tile for it but only a hidden one, on the nearest of the whole park first.
fn stand_for_a_cell(
    given: &Given<'_>,
    made: &mut Made,
    park: &Park,
    row: &Rc<EventDef>,
    cell: Vec2,
    standing: &[Cell],
) -> Option<EventPlan> {
    let middle = given.tile_of(cell);
    let free = if park.has_furniture {
        apart_from(given, standing, &park.open)
    } else {
        park.open.clone()
    };
    let may_leave_its_cell =
        park.has_furniture && beside_the_routes(given, made, park, row, cell, &park.open).is_some();
    for offered in park.rule.lists_best_first(given.city, row, &free) {
        let mut plan = stand_in_its_cell(given, made, park, row, cell, &offered);
        if plan.is_none() && may_leave_its_cell {
            plan = made.first_that_stands(given, row, nearest_first(&offered, middle));
        }
        if plan.is_some() {
            return plan;
        }
    }
    None
}

/// `row` on the tile of `offered` nearest the cell's middle, else beside the routes in the same cell.
fn stand_in_its_cell(
    given: &Given<'_>,
    made: &mut Made,
    park: &Park,
    row: &Rc<EventDef>,
    cell: Vec2,
    offered: &[Cell],
) -> Option<EventPlan> {
    let nearest = nearest_of(offered, given.tile_of(cell))?;
    if !park.has_furniture || is_nearest_to(cell, given.world_of(nearest), &park.cells) {
        let plan = made.first_that_stands(given, row, [nearest]);
        if plan.is_some() {
            return plan;
        }
    }
    beside_the_routes(given, made, park, row, cell, offered)
}

/// `row` on the tile of its own cell nearest the middle that leaves the routes their ground: a used park is shut by what
/// stands in it, so a cell keeps its thing wherever one of its tiles allows it.
fn beside_the_routes(
    given: &Given<'_>,
    made: &mut Made,
    park: &Park,
    row: &Rc<EventDef>,
    cell: Vec2,
    open: &[Cell],
) -> Option<EventPlan> {
    let is_its_own = |tile: &Cell| is_nearest_to(cell, given.world_of(*tile), &park.cells);
    let order = nearest_first(open, given.tile_of(cell));
    made.first_that_stands(given, row, order.into_iter().filter(is_its_own))
}

/// **One thing more on the park's tile nearest the way she arrives by**, so that the lawn she remembers reads as spoiled from
/// there; none where the park is seen from nowhere, or where one of the grid stands near that tile already. Where the one
/// drawn stands too far in, the narrowest row that has room at the edge and is not hidden stands there instead.
fn stand_one_in_sight(
    given: &Given<'_>,
    made: &mut Made,
    draws: &mut Random,
    park: &Park,
    seen_from: &[Cell],
    standing: &[Cell],
) -> Option<EventPlan> {
    if seen_from.is_empty() {
        return None;
    }
    let apart = |one: Cell, other: Cell| (one - other).to_vec2();
    let nearness = |tile: Cell| {
        let far = seen_from
            .iter()
            .map(|from| apart(tile, *from).length_squared());
        far.fold(f64::INFINITY, f64::min)
    };
    let mut keyed: Vec<(f64, Cell)> = park
        .open
        .iter()
        .map(|&tile| (nearness(tile), tile))
        .collect();
    sort_custom(&mut keyed, |a, b| {
        a.0 < b.0 || a.0 == b.0 && reads_before(a.1, b.1)
    });
    let order: Vec<Cell> = keyed.into_iter().map(|(_, tile)| tile).collect();
    let edge = *order.first()?;
    let is_in_sight = |tile: Cell| apart(tile, edge).length() <= SIGHT_STRIP;
    if standing.iter().any(|&tile| is_in_sight(tile)) {
        return None;
    }
    let row = pick(&park.pool, draws);
    let mut rolled = None;
    for offered in park.rule.lists_best_first(given.city, &row, &order) {
        rolled = made.first_that_stands(given, &row, offered);
        if rolled.is_some() {
            break;
        }
    }
    if let Some(plan) = &rolled
        && is_in_sight(given.tile_of(plan.placed_at()))
    {
        return rolled;
    }
    let strip: Vec<Cell> = order
        .into_iter()
        .filter(|&tile| is_in_sight(tile))
        .collect();
    let mut narrowest_first = park.pool.clone();
    sort_custom(&mut narrowest_first, |a, b| {
        let (one, other) = (a.obstructs_within(), b.obstructs_within());
        one < other || one == other && a.id() < b.id()
    });
    for other in narrowest_first {
        let mut lists = park.rule.lists_best_first(given.city, &other, &strip);
        if lists.is_empty() {
            continue;
        }
        let plan = made.first_that_stands(given, &other, lists.swap_remove(0));
        if plan.is_some() {
            return plan;
        }
    }
    rolled
}

/// Those of `tiles` as far from everything standing as any two rows keep from each other.
fn apart_from(given: &Given<'_>, standing: &[Cell], tiles: &[Cell]) -> Vec<Cell> {
    let is_apart = |tile: &Cell| {
        let at = given.world_of(*tile);
        standing
            .iter()
            .all(|other| at.distance_to(given.world_of(*other)) >= EVENT_SPACING_ANY)
    };
    tiles.iter().copied().filter(is_apart).collect()
}

fn reads_before(one: Cell, other: Cell) -> bool {
    one.y < other.y || one.y == other.y && one.x < other.x
}

/// `tiles`, the nearest to `middle` first, ties by row and then by column.
pub(crate) fn nearest_first(tiles: &[Cell], middle: Cell) -> Vec<Cell> {
    let mut order = tiles.to_vec();
    sort_custom(&mut order, |&a, &b| {
        let (one, other) = ((a - middle).length_squared(), (b - middle).length_squared());
        one < other || one == other && reads_before(a, b)
    });
    order
}

/// The first of `tiles` nearest `to`.
fn nearest_of(tiles: &[Cell], to: Cell) -> Option<Cell> {
    let mut best = None;
    let mut best_far = f64::INFINITY;
    for &tile in tiles {
        let far = (tile - to).to_vec2().length_squared();
        if far < best_far {
            best_far = far;
            best = Some(tile);
        }
    }
    best
}

/// Whether no point of `cells` is nearer `at` than `cell`.
fn is_nearest_to(cell: Vec2, at: Vec2, cells: &[Vec2]) -> bool {
    let own = at.distance_squared_to(cell);
    cells
        .iter()
        .all(|other| at.distance_squared_to(*other) >= own)
}

/// How far from a source calm ground stops being usable. Not where it stops being heard: below the rate she still settles.
/// Its own core counts whatever the rate does farther out.
fn denial_radius(row: &EventDef) -> f64 {
    maxf(row.core_within(), row.reach_above(DENIAL_RATE))
}

/// One of the pool, by its weight and the ground it denies, which grows as the square of its reach.
fn pick(pool: &[Rc<EventDef>], draws: &mut Random) -> Rc<EventDef> {
    let mut weights = Vec::with_capacity(pool.len());
    let mut total = 0.0;
    for row in pool {
        let reach = denial_radius(row);
        let weight = row.drawn_as_often() * reach * reach;
        weights.push(weight);
        total += weight;
    }
    let mut roll = draws.randf() * total;
    let chosen = weights.iter().position(|weight| {
        roll -= weight;
        roll <= 0.0
    });
    Rc::clone(&pool[chosen.unwrap_or(pool.len() - 1)])
}

/// The points the things go at: a grid over the ground, as wide as an average one of the pool denies, thinned evenly to the
/// most a park gets.
fn grid_over(ground: Rect, pool: &[Rc<EventDef>]) -> Vec<Vec2> {
    let mut reach = 0.0;
    for row in pool {
        reach += denial_radius(row);
    }
    let reach = maxf(reach / pool.len() as f64, tuning::TILE_SIZE as f64);
    let (wide, high) = (ground.size.x(), ground.size.y());
    let needed = |length: f64| ((length / (reach * 2.0)).ceil() as i64).max(1);
    let (mut columns, mut rows) = (needed(wide), needed(high));
    while columns * rows > MOST_IN_A_PARK {
        if columns >= rows {
            columns -= 1;
        } else {
            rows -= 1;
        }
    }
    let mut points = Vec::new();
    for row in 0..rows {
        for column in 0..columns {
            let into = Vec2::new(
                wide * (column as f64 + 0.5) / columns as f64,
                high * (row as f64 + 0.5) / rows as f64,
            );
            points.push(ground.position + into);
        }
    }
    points
}

/// The rows that may stand in a park on this ground: none that ends the day, moves, is sited while she walks, or whose body
/// would close a park this small.
fn what_a_park_can_hold(given: &Given<'_>, ground: Rect) -> Vec<Rc<EventDef>> {
    let shortest = base::floats::minf(ground.size.x(), ground.size.y());
    let widest = maxf(BODY_A_PARK_CAN_HOLD, shortest / 16.0);
    let day = given.day();
    let mut rows = given.rows.of_kind(EventKind::Recurring, day, given.heat);
    rows.retain(|row| {
        !row.ends_the_day()
            && !row.moves()
            && row.obstructs_within() <= widest
            && row.spawn_mode_on(day) == SpawnMode::Map
            && !row.is_handed_to_her_walk()
    });
    rows
}

#[cfg(test)]
mod tests;
