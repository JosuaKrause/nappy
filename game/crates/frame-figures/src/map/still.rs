//! What of the map does not move, and what it was made from.
//!
//! **A mark is read against what lies under it**, so the order is what the picture says: the routes under all that is
//! measured against them, what the day placed over the routes, her way over that, and the fixed points (built over,
//! calm, closures, home) over everything but her.

use super::{Frame, MARGIN, MapNow, filled, legend};
use base::{BlockerRole, Cell, CellRect, Color, TileType, Vec2, palette};
use facts::{CityNow, PlanId, RouteCells, WorldMap};
use paint::Drawn;
use ports::DaysPlans;

pub(super) const BUILDING_GROUND: Color = Color::hex(0x211f26);
pub(super) const HOME: Color = Color::hex(0xff4059);
pub(super) const CALM: Color = Color::hex(0x33ff73);
pub(super) const SPINE: Color = Color::hex(0xff8c1a);
pub(super) const CLOSURE: Color = Color::hex(0xff2626);
pub(super) const CORRIDOR: Color = Color::hex(0xb366ff);
pub(super) const DEAD_END: Color = Color::hex(0x2ee6d0);
pub(super) const WALL: Color = Color::hex(0xffe14d);
pub(super) const FRICTION: Color = Color::hex(0x4db8ff);
pub(super) const SET_PIECE: Color = Color::hex(0xff5ce0);
pub(super) const NO_ROLE: Color = Color::hex(0x8c93a1);
pub(super) const TRAIL: Color = Color::hex(0xffd166);
pub(super) const TRAIL_RUNNING: Color = Color::hex(0xff3b30);
/// What the screen is darkened with behind the map and its words.
pub(super) const BACKDROP: Color = Color::with_alpha(0.0, 0.0, 0.0, 0.9);

pub(super) const CORRIDOR_SHARE: f64 = 0.55;
/// Much fainter than the mark it belongs to, so that a routed event's band is not read as a route of hers.
pub(super) const ROUTE_SHARE: f64 = 0.18;
/// More than the old picture's: her way is followed on a phone, a tile wide.
const TRAIL_SHARE: f64 = 0.75;
/// How much a closed tile's ground is darkened.
const CLOSED_DARKENED: f64 = 0.55;
/// The least side of home's mark in tiles: its own two tiles would be lost on a phone.
const HOME_LEAST: i32 = 4;

pub(super) fn trail_color(is_running: bool) -> Color {
    let color = if is_running { TRAIL_RUNNING } else { TRAIL };
    color.faded_to(TRAIL_SHARE)
}

/// What a tile's ground is drawn in. A building is no color of the game's ground, so it has one of its own.
fn ground_color(tile: TileType) -> Color {
    match tile {
        TileType::Building => BUILDING_GROUND,
        TileType::Road | TileType::Crossing => palette::ASPHALT,
        TileType::Sidewalk => palette::SIDEWALK,
        TileType::Park => palette::GRASS,
        TileType::Playground => palette::PLAYGROUND,
        TileType::Square => palette::SQUARE_STONE,
        TileType::Alley => palette::ALLEY_FLOOR,
        TileType::Home => palette::HOME_STOOP,
        TileType::Forest => palette::FOREST_FLOOR,
        TileType::QuietSquare => palette::QUIET_STONE,
        TileType::Courtyard => palette::COURTYARD_STONE,
        TileType::Spoiled => palette::SPOILED_GROUND,
    }
}

pub(super) fn role_color(role: BlockerRole) -> Color {
    match role {
        BlockerRole::Wall => WALL,
        BlockerRole::Friction => FRICTION,
        BlockerRole::SetPiece => SET_PIECE,
        BlockerRole::None => NO_ROLE,
    }
}

/// The ground of every tile, row by row, the closed ones darkened.
fn ground_colors(city: CityNow<'_>) -> Vec<Color> {
    let size = city.map.size_in_tiles();
    let closed = city.today.closed_tile_set();
    let row = |y| (0..size.x).map(move |x| Cell::new(x, y));
    (0..size.y)
        .flat_map(row)
        .map(|tile| {
            let color = ground_color(city.tile_at(tile));
            if closed.has(&tile) {
                color.darkened(CLOSED_DARKENED)
            } else {
                color
            }
        })
        .collect()
}

/// The tiles as few rectangles of one color: each row's runs, one that lies under the same run of the row above made
/// taller. So a city of 40,000 tiles is some thousands of lines on the list.
pub(super) fn merged(colors: &[Color], size: Cell) -> Vec<(CellRect, Color)> {
    let mut rects: Vec<(CellRect, Color)> = Vec::new();
    // The rectangles that end at the row above, from left to right.
    let mut open: Vec<usize> = Vec::new();
    let mut next: Vec<usize> = Vec::new();
    for (y, row) in (0..).zip(colors.chunks(size.x.max(1) as usize)) {
        let mut above = open.iter().copied().peekable();
        let mut x = 0;
        for run in row.chunk_by(|one, two| one == two) {
            let width = run.len() as i32;
            let color = run[0];
            while above.peek().is_some_and(|at| rects[*at].0.position.x < x) {
                above.next();
            }
            let joins = above.peek().copied().filter(|at| {
                let (rect, its) = rects[*at];
                rect.position.x == x && rect.size.x == width && its == color
            });
            if let Some(at) = joins {
                rects[at].0.size.y += 1;
                next.push(at);
            } else {
                next.push(rects.len());
                rects.push((CellRect::new(x, y, width, 1), color));
            }
            x += width;
        }
        std::mem::swap(&mut open, &mut next);
        next.clear();
    }
    rects
}

/// Marks in tiles, as they are laid.
#[derive(Default)]
pub(super) struct Marks(pub(super) Vec<(CellRect, Color)>);

impl Marks {
    fn fill(&mut self, tiles: CellRect, color: Color) {
        self.0.push((tiles, color));
    }

    /// The four sides of `tiles`, one tile thick.
    fn outline(&mut self, tiles: CellRect, color: Color) {
        let (from, size) = (tiles.position, tiles.size);
        let past = from + size;
        let along = Cell::new(size.x, 1);
        let down = Cell::new(1, size.y);
        self.fill(CellRect::at(from, along), color);
        self.fill(CellRect::at(Cell::new(from.x, past.y - 1), along), color);
        self.fill(CellRect::at(from, down), color);
        self.fill(CellRect::at(Cell::new(past.x - 1, from.y), down), color);
    }

    /// What the day placed: colored by its role, filled where it ends the day and a cross where it does not, with the
    /// band it goes along under it.
    fn events(&mut self, city: CityNow<'_>, plans: &dyn DaysPlans) {
        let tile_of = |at: Vec2| city.world_to_tile(at);
        for &id in plans.ids() {
            let plan = plans.plan(id);
            if !plan.is_placed() {
                continue;
            }
            let color = role_color(plan.role());
            if let (false, [from, .., to]) = (plan.stands_still(), plan.walks()) {
                let (from, to) = (tile_of(*from), tile_of(*to));
                let low = Cell::new(from.x.min(to.x), from.y.min(to.y));
                let high = Cell::new(from.x.max(to.x), from.y.max(to.y));
                let band = CellRect::at(low, high - low + Cell::ONE);
                self.fill(band, color.faded_to(ROUTE_SHARE));
            }
            let at = tile_of(plan.placed_at());
            if plan.ends_the_day() {
                self.fill(CellRect::at(at - Cell::ONE, Cell::new(3, 3)), color);
            } else {
                let across = Cell::new(at.x - 1, at.y);
                let up = Cell::new(at.x, at.y - 1);
                self.fill(CellRect::at(across, Cell::new(3, 1)), color);
                self.fill(CellRect::at(up, Cell::new(1, 3)), color);
            }
        }
    }
}

/// Home's tiles, grown about their middle to [`HOME_LEAST`] a side.
fn home_mark(home: CellRect) -> CellRect {
    let grown = Cell::new(home.size.x.max(HOME_LEAST), home.size.y.max(HOME_LEAST));
    let by = grown - home.size;
    CellRect::at(home.position - Cell::new(by.x / 2, by.y / 2), grown)
}

/// The marks under her way: the main road, the day's routes and what the day placed.
pub(super) fn under_her_way(now: MapNow<'_>) -> Vec<(CellRect, Color)> {
    let map = now.city.map;
    let size = map.size_in_tiles();
    let mut marks = Marks::default();
    let spine = map.main_road_corridor();
    if spine >= 0 {
        let up = map.lattice().up();
        let at = up.start_of(spine);
        for offset in [0, up.width() - 1] {
            let column = Cell::new((at + offset) as i32, 0);
            marks.fill(CellRect::at(column, Cell::new(1, size.y)), SPINE);
        }
    }
    let cells = RouteCells::new(map.lattice(), size);
    for cell in (now.route_cells)() {
        marks.fill(cells.rect_of(cell), CORRIDOR.faded_to(CORRIDOR_SHARE));
    }
    marks.events(now.city, now.plans);
    marks.0
}

/// The marks over her way: what was built over, the calm areas, the closed streets' mouths and home.
pub(super) fn over_her_way(now: MapNow<'_>) -> Vec<(CellRect, Color)> {
    let map = now.city.map;
    let mut marks = Marks::default();
    for &built_over in map.streets_built_over().values() {
        marks.fill(built_over, DEAD_END);
    }
    for &block in now.city.today.calm_blocks_now() {
        marks.outline(map.lot_rect(block), CALM);
    }
    for closure in now.closures {
        for mouth in closure.mouth_rects() {
            marks.fill(mouth, CLOSURE);
        }
    }
    marks.fill(home_mark(map.home_tile_rect()), HOME);
    marks.0
}

/// `tiles` cut to the map.
fn on_the_map(tiles: CellRect, size: Cell) -> Option<CellRect> {
    let from = Cell::new(tiles.position.x.max(0), tiles.position.y.max(0));
    let end = tiles.end();
    let to = Cell::new(end.x.min(size.x), end.y.min(size.y));
    (from.x < to.x && from.y < to.y).then(|| CellRect::at(from, to - from))
}

/// The kept part of the map and what it was made from.
#[derive(Clone, Debug)]
pub(super) struct Still {
    frame: Frame,
    day: i64,
    record_version: i64,
    calm: Vec<Cell>,
    /// Where each placed thing stood and for what, in the plans' order.
    placed: Vec<(Vec2, BlockerRole)>,
    under: Vec<Drawn>,
    over: Vec<Drawn>,
}

fn placed(plans: &dyn DaysPlans) -> impl Iterator<Item = (Vec2, BlockerRole)> {
    let of = |id: &PlanId| {
        let plan = plans.plan(*id);
        plan.is_placed().then(|| (plan.placed_at(), plan.role()))
    };
    plans.ids().iter().filter_map(of)
}

impl Still {
    pub(super) fn of(now: MapNow<'_>, frame: Frame) -> Self {
        let size = now.city.map.size_in_tiles();
        let on_screen = |(tiles, color): (CellRect, Color)| {
            on_the_map(tiles, size).map(|tiles| filled(frame.rect(tiles), color))
        };
        let mut under = vec![filled(frame.panel(), BACKDROP)];
        under.extend(
            merged(&ground_colors(now.city), size)
                .into_iter()
                .filter_map(on_screen),
        );
        under.extend(under_her_way(now).into_iter().filter_map(on_screen));
        let mut over: Vec<Drawn> = over_her_way(now)
            .into_iter()
            .filter_map(on_screen)
            .collect();
        let words = frame.map().end().x() + super::GAP;
        legend::write(
            &mut over,
            Vec2::new(words, frame.map().position.y() + MARGIN),
        );
        Self {
            frame,
            day: now.city.today.day(),
            record_version: now.city.today.record_version(),
            calm: now.city.today.calm_blocks_now().to_vec(),
            placed: placed(now.plans).collect(),
            under,
            over,
        }
    }

    /// Whether what it was made from stands as it did: the day, its records, the calm areas, and every placed thing's
    /// place and role, which are moved as she walks.
    pub(super) fn holds(&self, now: MapNow<'_>) -> bool {
        self.day == now.city.today.day()
            && self.record_version == now.city.today.record_version()
            && self.calm == now.city.today.calm_blocks_now()
            && placed(now.plans).eq(self.placed.iter().copied())
    }

    pub(super) fn frame(&self) -> Frame {
        self.frame
    }

    pub(super) fn under(&self) -> &[Drawn] {
        &self.under
    }

    pub(super) fn over(&self) -> &[Drawn] {
        &self.over
    }
}

#[cfg(test)]
mod tests;
