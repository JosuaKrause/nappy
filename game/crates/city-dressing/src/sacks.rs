//! The garbage of a day: single sacks and piles along the walls, more on later days, and the large heaps that are
//! solid. Replaces `src/city/garbage_sacks.gd`, with the sizes of `src/city/trash_kit.gd` that only this asks.

use crate::litter::place_of;
use crate::taken::{Asked, CLEAR, TakenGround, keeps_a_body_off};
use base::hash::hash_text;
use base::tuning::{DEGRADATION_FIRST_DAY, degradation_for};
use base::{Cell, GroundShape, Json, OrderedMap, Random, Rect, TileGrid, TileType, Vec2};
use facts::{CityNow, EventPlan, Mover, ShutGround, WorldMap};
use ports::WhatComesToStand;
use rows::trash_kit;

const FRONT_DAY: i64 = DEGRADATION_FIRST_DAY + 1;
const FIRST_FRONTS: f64 = 0.5;
const HEAP_DAY: i64 = 8;
pub(crate) const LARGE_DAY: i64 = 12;
const DENSITY_SHARE: f64 = 0.22;
const PILE_SHARE: f64 = 0.35;
const LARGE_OF_100: i64 = 50;
const BOARDS_OF_100: i64 = 35;
const TORN_OF_100: i64 = 15;
const SUNK_OF_100: i64 = 40;
const SHIFTS: [i32; 7] = [0, 1, -1, 2, -2, 3, -3];
const LARGE_SHIFTS: [i32; 17] = [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 7, -7, 8, -8];
const APART: f64 = 2.0;
const LARGE_APART: f64 = rows::sidewalk_stance::HER_WIDTH + 4.0;
const CLEAR_TILES: i64 = 2;
const WIDEST: f64 = 64.0;
const CELL: f64 = 128.0;

/// One thing of the kit: its name, the picture's name and size, what of it is solid and how far from the wall it
/// stands.
struct Thing {
    name: &'static str,
    picture: &'static str,
    size: (f64, f64),
    solid: &'static [(f64, f64, f64, f64)],
    from_the_wall: f64,
}

macro_rules! thing {
    ($name:literal, $size:expr, $solid:expr, $from:expr) => {
        Thing {
            name: $name,
            picture: concat!("illustrated/garbage/", $name),
            size: $size,
            solid: $solid,
            from_the_wall: $from,
        }
    };
}

const THINGS: [Thing; 10] = [
    thing!("sack_a", (21.0, 30.0), &[], 11.0),
    thing!("sack_b", (23.0, 24.0), &[], 11.0),
    thing!("sack_torn", (22.0, 33.0), &[], 11.0),
    thing!("sacks_two", (35.0, 32.0), &[], 15.0),
    thing!("heap_small_across", (50.0, 39.0), &[], 14.0),
    thing!("heap_small_up", (34.0, 47.0), &[], 16.0),
    thing!("heap_boards_across", (50.0, 39.0), &[], 14.0),
    thing!("heap_boards_up", (36.0, 41.0), &[], 16.0),
    thing!(
        "heap_large_across",
        (87.0, 56.0),
        &[(-36.0, -10.0, 62.0, 19.0), (26.0, -10.0, 19.0, 10.0)],
        20.0
    ),
    thing!(
        "heap_large_up",
        (37.0, 74.0),
        &[(-16.0, -23.0, 31.0, 42.0), (-16.0, 19.0, 14.0, 6.0)],
        17.0
    ),
];

fn thing(name: &str) -> &'static Thing {
    THINGS
        .iter()
        .find(|thing| thing.name == name)
        .expect("only a thing of the kit is put out")
}

/// A place garbage is put out: its tile, the way to the wall behind it, and its look.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Site {
    pub(crate) tile: Cell,
    pub(crate) wall: Cell,
    pub(crate) pile: bool,
    pub(crate) roll: i64,
    pub(crate) in_an_alley: bool,
}

impl Site {
    /// The pictures to try, the largest first.
    pub(crate) fn pictures(&self, day: i64, may_stop_her: bool) -> Vec<&'static str> {
        if !self.pile {
            if day >= HEAP_DAY && self.roll < TORN_OF_100 {
                return vec!["sack_torn"];
            }
            return vec![if self.roll >= 100 - SUNK_OF_100 {
                "sack_b"
            } else {
                "sack_a"
            }];
        }
        if day < HEAP_DAY {
            return vec!["sacks_two"];
        }
        let up = self.wall.x != 0;
        let boards = self.roll >= 100 - BOARDS_OF_100;
        let heap = match (boards, up) {
            (true, true) => "heap_boards_up",
            (true, false) => "heap_boards_across",
            (false, true) => "heap_small_up",
            (false, false) => "heap_small_across",
        };
        let mut found = Vec::new();
        if may_stop_her && day >= LARGE_DAY && self.roll < LARGE_OF_100 && !self.in_an_alley {
            found.push(if up {
                "heap_large_up"
            } else {
                "heap_large_across"
            });
        }
        found.push(heap);
        found.push("sacks_two");
        found
    }
}

/// One thing put out: its site, its picture and where it stands.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Placed {
    pub(crate) site: Site,
    name: &'static str,
    pub(crate) at: Vec2,
}

fn vec_of(cell: Cell) -> Vec2 {
    Vec2::new(f64::from(cell.x), f64::from(cell.y))
}

impl Placed {
    pub(crate) fn picture(&self) -> &'static str {
        thing(self.name).picture
    }

    fn ground(&self) -> Rect {
        let covered = trash_kit::covers(self.name);
        Rect::at(self.at + covered.position, covered.size)
    }

    /// The rectangles that stop whoever meets it, each drawn out to the wall it leans on; none for what is walked
    /// over.
    pub(crate) fn solid(&self) -> impl Iterator<Item = Rect> + use<> {
        let (at, wall) = (self.at, self.site.wall);
        let kit = thing(self.name);
        let to_the_wall = vec_of(wall) * kit.from_the_wall;
        kit.solid.iter().map(move |&(x, y, w, h)| {
            let rect = Rect::new(x, y, w, h);
            let back = rect.center() * vec_of(wall.abs());
            let reached = rect.expand(rect.center() - back + to_the_wall);
            Rect::at(at + reached.position, reached.size)
        })
    }

    fn body(&self) -> Vec<Rect> {
        self.solid().collect()
    }

    pub(crate) fn stops_her(&self) -> bool {
        !thing(self.name).solid.is_empty()
    }

    pub(crate) fn tiles_under(&self, grid: &TileGrid) -> Vec<Cell> {
        let mut found: Vec<Cell> = Vec::new();
        for rect in self.body() {
            let under =
                GroundShape::rect(rect.size * 0.5).tiles_under(grid, rect.center(), Vec2::RIGHT);
            for tile in under {
                if !found.contains(&tile) {
                    found.push(tile);
                }
            }
        }
        found
    }

    fn seen(&self) -> Rect {
        let (w, h) = thing(self.name).size;
        let at = self.at - trash_kit::ground_point(self.name);
        Rect::at(at, Vec2::new(w, h))
    }
}

/// The things that are out, and the ground that says where one more may stand. Each thing keeps its number for as long
/// as it is out, which is what its solid ground is written on the day under.
pub(crate) struct Sacks {
    day: i64,
    taken: TakenGround,
    out: Vec<Option<Placed>>,
    near: OrderedMap<Cell, Vec<usize>>,
    large: OrderedMap<usize, Rect>,
}

fn cell_of(at: Vec2) -> Cell {
    let cell = (at / CELL).floor();
    Cell::new(cell.x() as i32, cell.y() as i32)
}

impl Sacks {
    pub(crate) fn new(day: i64, taken: TakenGround) -> Self {
        Self {
            day,
            taken,
            out: Vec::new(),
            near: OrderedMap::new(),
            large: OrderedMap::new(),
        }
    }

    pub(crate) fn placed(&self) -> impl Iterator<Item = (usize, &Placed)> {
        self.out
            .iter()
            .enumerate()
            .filter_map(|(at, placed)| Some((at, placed.as_ref()?)))
    }

    /// The large heaps that are out, which alone of all garbage stop anybody, each with its number, in the order they
    /// were stood.
    pub(crate) fn heaps(&self) -> impl Iterator<Item = (usize, &Placed)> {
        self.large
            .iter()
            .map(|(&at, _)| (at, self.out[at].as_ref().expect("a large heap is out")))
    }

    /// Puts out the piles first, then the single sacks, each where there is room; the numbers of what now stands.
    pub(crate) fn put_out(&mut self, on: Asked<'_>, sites: &[Site]) -> Vec<usize> {
        let mut found = Vec::new();
        for piles in [true, false] {
            for site in sites.iter().filter(|site| site.pile == piles) {
                found.extend(self.stand(on, *site, true));
            }
        }
        found
    }

    /// Moves aside every thing where `plan`, told as `what`, will stand, and lays nothing there from now on. The numbers
    /// of those taken away and of those that stand anew. **None for what is put down with no plan and only passes**: that
    /// is done just out of her picture, and a heap beside it may reach into it, where she would see it change. A plan's
    /// walk is drawn far from her, and no large heap stays on it.
    pub(crate) fn make_way_for(
        &mut self,
        on: Asked<'_>,
        what: WhatComesToStand<'_>,
        plan: &EventPlan,
    ) -> (Vec<usize>, Vec<usize>) {
        if matches!(what, WhatComesToStand::WithNoPlan(_)) && plan.row().only_passes_through() {
            return (Vec::new(), Vec::new());
        }
        self.taken.add(what, plan);
        let unspent = match what {
            WhatComesToStand::Plan(id) => on.plans.unspent(id),
            WhatComesToStand::WithNoPlan(plan) => Some(plan),
        };
        let mut moved: Vec<usize> = Vec::new();
        if !plan.is_placed() {
            return (moved, Vec::new());
        }
        let ground = plan.standing_ground();
        let mut reach = plan.bounds().grow(WIDEST);
        if !ground.is_empty() {
            reach = reach.merge(ground.bounds(0.0));
        }
        for (&at, &way_past) in self.large.iter() {
            let placed = self.out[at].expect("a large heap is out");
            if way_past.intersects(reach) && keeps_a_body_off(unspent, &placed.body(), way_past) {
                moved.push(at);
            }
        }
        if !ground.is_empty() {
            for at in self.near_ground(ground.bounds(CLEAR)) {
                let placed = self.out[at].expect("what is near is out");
                if ground.overlaps(&ShutGround::rect(placed.ground().grow(CLEAR)))
                    && !moved.contains(&at)
                {
                    moved.push(at);
                }
            }
        }
        let mut was = Vec::new();
        for &at in &moved {
            let placed = self.out[at].take().expect("what is moved is out");
            if let Some(there) = self.near.get_mut(&cell_of(placed.at)) {
                there.retain(|&other| other != at);
            }
            self.large.erase(&at);
            was.push(placed.site);
        }
        let new: Vec<usize> = was
            .into_iter()
            .filter_map(|site| self.stand(on, site, false))
            .collect();
        (moved, new)
    }

    fn stand(&mut self, on: Asked<'_>, site: Site, may_stop_her: bool) -> Option<usize> {
        let city = on.city;
        for name in site.pictures(self.day, may_stop_her) {
            let shifts: &[i32] = if thing(name).solid.is_empty() {
                &SHIFTS
            } else {
                &LARGE_SHIFTS
            };
            let along = Cell::new(site.wall.y.abs(), site.wall.x.abs());
            for &shift in shifts {
                let tile = site.tile + along * shift;
                if shift != 0
                    && (site.wall == Cell::ZERO
                        || wall_behind(city, tile) != site.wall
                        || city.tile_at(tile) != city.tile_at(site.tile))
                {
                    continue;
                }
                let placed = Placed {
                    site,
                    name,
                    at: leant_on(city, site.wall, tile, name),
                };
                if self.has_room(on, &placed) {
                    let at = self.out.len();
                    self.out.push(Some(placed));
                    let cell = cell_of(placed.at);
                    if !self.near.has(&cell) {
                        self.near.insert(cell, Vec::new());
                    }
                    self.near.get_mut(&cell).expect("inserted above").push(at);
                    if placed.stops_her() {
                        self.large.insert(at, way_past(city, &placed));
                    }
                    return Some(at);
                }
            }
        }
        None
    }

    fn has_room(&self, on: Asked<'_>, placed: &Placed) -> bool {
        let city = on.city;
        let ground = placed.ground();
        let wall = placed.site.wall;
        if wall != Cell::ZERO {
            let along = vec_of(Cell::new(wall.y.abs(), wall.x.abs()));
            let step = Cell::new(wall.y.abs(), wall.x.abs());
            let mut over = city.world_to_tile(placed.at + (ground.position - placed.at) * along);
            let last = city.world_to_tile(placed.at + (ground.end() - placed.at) * along);
            while over != last + step {
                if wall_behind(city, over) != wall {
                    return false;
                }
                over += step;
            }
        }
        let apart = ground.grow(APART);
        if self.near_ground(apart).into_iter().any(|at| {
            self.out[at]
                .expect("near is out")
                .ground()
                .intersects(apart)
        }) {
            return false;
        }
        if placed.stops_her() {
            let apart = ground.grow(LARGE_APART);
            if self.near_ground(apart).into_iter().any(|at| {
                let other = self.out[at].expect("near is out");
                other.stops_her() && other.ground().intersects(apart)
            }) {
                return false;
            }
        }
        self.taken.is_free(on, ground)
            && !on.marks.is_hidden_by(placed.seen())
            && (!placed.stops_her()
                || self
                    .taken
                    .lets_a_body_stand(on, &placed.body(), way_past(city, placed)))
    }

    fn near_ground(&self, area: Rect) -> Vec<usize> {
        let from = cell_of(area.position) - Cell::new(1, 1);
        let to = cell_of(area.end()) + Cell::new(1, 1);
        let mut found = Vec::new();
        for y in from.y..=to.y {
            for x in from.x..=to.x {
                if let Some(there) = self.near.get(&Cell::new(x, y)) {
                    found.extend_from_slice(there);
                }
            }
        }
        found
    }
}

/// The ground between a solid heap and the curb, and as far along as she may walk on past it.
fn way_past(city: CityNow<'_>, placed: &Placed) -> Rect {
    let wall = placed.site.wall;
    let body = placed.body();
    let mut covered = body[0];
    for &rect in &body {
        covered = covered.merge(rect);
    }
    let size = wall.abs();
    let along = vec_of(Cell::new(size.y, size.x));
    let out = -vec_of(wall);
    let front = covered.center() + out * covered.size * 0.5;
    let sidewalk = city.map.lattice().streets(wall.x != 0).sidewalk_px();
    let curb = front + out * (sidewalk - covered.size.dot(vec_of(size)));
    let half = along * covered.size * 0.5;
    let before = half + along * goes_on(city, curb - half, -along, out);
    let after = half + along * goes_on(city, curb + half, along, out);
    Rect::at(front, Vec2::ZERO).expand(curb).grow_individual(
        before.x(),
        before.y(),
        after.x(),
        after.y(),
    )
}

fn goes_on(city: CityNow<'_>, curb: Vec2, way: Vec2, out: Vec2) -> f64 {
    let tile = city.world_to_tile(curb - out);
    let mut far = 0.0;
    let step = Cell::new(way.x() as i32, way.y() as i32);
    let walkers = Mover::of(Mover::GROUND | Mover::POSTS | Mover::CLOSED | Mover::SOFT_SEALS);
    for n in 1..=CLEAR_TILES {
        let next = tile + step * n as i32;
        if !city.passable(next, walkers) {
            break;
        }
        far += city.grid().size_of(next).dot(way.abs());
    }
    far
}

fn leant_on(city: CityNow<'_>, wall: Cell, tile: Cell, name: &str) -> Vec2 {
    let middle = city.tile_to_world(tile);
    if wall == Cell::ZERO {
        return middle;
    }
    let kit = thing(name);
    let to_the_wall = city.grid().size_of(tile) * 0.5 - Vec2::new(1.0, 1.0) * kit.from_the_wall;
    let mut at = middle + vec_of(wall) * to_the_wall;
    if wall.y != 0 && !kit.solid.is_empty() {
        let first = kit.solid[0];
        let last = kit.solid[kit.solid.len() - 1];
        let last_end = Rect::new(last.0, last.1, last.2, last.3).end().x();
        let first_at = Rect::new(first.0, first.1, first.2, first.3).position.x();
        let shift = city.grid().size_of(tile).x() * 0.5 - (first_at + last_end) * 0.5;
        at = Vec2::new(at.x() + shift, at.y());
    }
    at.round()
}

/// The way to the wall behind a tile, or none: a building beside an alley, or behind a sidewalk.
pub(crate) fn wall_behind(city: CityNow<'_>, tile: Cell) -> Cell {
    if city.tile_at(tile) == TileType::Alley {
        for way in [Cell::UP, Cell::LEFT, Cell::RIGHT, Cell::DOWN] {
            if city.tile_at(tile + way) == TileType::Building {
                return way;
            }
        }
        return Cell::ZERO;
    }
    let inward = city.map.sidewalk_inward(tile);
    if inward != Cell::ZERO && city.tile_at(tile + inward) == TileType::Building {
        inward
    } else {
        Cell::ZERO
    }
}

fn site_on(city: CityNow<'_>, tile: Cell, day: i64, density: f64) -> Option<Site> {
    let kind = city.tile_at(tile);
    if kind != TileType::Alley
        && (kind != TileType::Sidewalk || day < FRONT_DAY || wall_behind(city, tile) == Cell::ZERO)
    {
        return None;
    }
    let name = format!("sack:{}:{}:{}", city.map.city_seed(), tile.x, tile.y);
    let mut draws = Random::new(hash_text(&name));
    let severity = draws.randf();
    let mut share = density * DENSITY_SHARE;
    if kind == TileType::Sidewalk && day == FRONT_DAY {
        share *= FIRST_FRONTS;
    }
    if severity >= share {
        return None;
    }
    let pile = draws.randf() < density * PILE_SHARE;
    Some(site_of(city, tile, pile))
}

/// The site on `tile`, which a scene may list itself.
pub(crate) fn site_of(city: CityNow<'_>, tile: Cell, pile: bool) -> Site {
    let name = format!("sack-look:{}:{}:{}", city.map.city_seed(), tile.x, tile.y);
    Site {
        tile,
        wall: wall_behind(city, tile),
        pile,
        roll: hash_text(&name).rem_euclid(100),
        in_an_alley: city.tile_at(tile) == TileType::Alley,
    }
}

/// Every place garbage is put out on this day, row by row.
pub(crate) fn sites_on(city: CityNow<'_>, day: i64) -> Vec<Site> {
    let mut found = Vec::new();
    let density = degradation_for(day);
    if density <= 0.0 {
        return found;
    }
    let size = city.size_in_tiles();
    for y in 0..size.y {
        for x in 0..size.x {
            found.extend(site_on(city, Cell::new(x, y), day, density));
        }
    }
    found
}

/// The alley tiles where a pile lies on this day.
pub(crate) fn alley_pile_tiles(city: CityNow<'_>, day: i64) -> Vec<Cell> {
    let mut tiles = Vec::new();
    let density = degradation_for(day);
    if density <= 0.0 {
        return tiles;
    }
    let size = city.size_in_tiles();
    for y in 0..size.y {
        for x in 0..size.x {
            let tile = Cell::new(x, y);
            if city.tile_at(tile) == TileType::Alley
                && site_on(city, tile, day, density).is_some_and(|site| site.pile)
            {
                tiles.push(tile);
            }
        }
    }
    tiles
}

/// The places a scene lists garbage at, in place of the day's own rolls.
pub(crate) fn scene_sites(city: CityNow<'_>, listed: &[Json]) -> Vec<Site> {
    listed
        .iter()
        .filter_map(|thing| {
            let pile = match thing.get("kind").and_then(Json::as_str) {
                Some("sack") => false,
                Some("sack_pile") => true,
                _ => return None,
            };
            let at = place_of(thing)?;
            Some(site_of(city, city.world_to_tile(at), pile))
        })
        .collect()
}

#[cfg(test)]
pub(crate) mod tests;
