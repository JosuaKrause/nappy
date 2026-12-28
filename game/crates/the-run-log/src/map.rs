//! The picture of a day's grid, as the list of what is drawn. Replaces `src/telemetry/telemetry_map.gd`.
//!
//! It shows the grid and not the rendered city: the ground, the main road, the day's routes, what the day placed, where
//! she walked, what was built over, the calm areas, the closed streets and home. Every mark is in tiles. **A mark is read
//! against what lies under it**, so the order is what the picture says: the routes under all that is measured against
//! them, and the fixed points (dead ends, calm, closures, home) over everything.

use crate::Walk;
use base::{BlockerRole, Cell, CellRect, Color, OrderedSet, TileType, Vec2, palette};
use facts::{CityNow, PlanId, RouteCells, WorldMap};
use ports::{DaysPlans, MapDrawing, MapMark};

const BUILDING_GROUND: Color = Color::hex(0x211f26);
const HOME: Color = Color::hex(0xff4059);
const CALM: Color = Color::hex(0x33ff73);
const SPINE: Color = Color::hex(0xff8c1a);
const CLOSURE: Color = Color::hex(0xff2626);
const CORRIDOR: Color = Color::hex(0xb366ff);
const DEAD_END: Color = Color::hex(0x2ee6d0);
const WALL: Color = Color::hex(0xffe14d);
const FRICTION: Color = Color::hex(0x4db8ff);
const SET_PIECE: Color = Color::hex(0xff5ce0);
const NO_ROLE: Color = Color::hex(0x8c93a1);
const MET: Color = Color::hex(0xffffff);
const TRAIL: Color = Color::hex(0xffd166);
const TRAIL_RUNNING: Color = Color::hex(0xff3b30);

const CORRIDOR_SHARE: f64 = 0.55;
/// Much fainter than the mark it belongs to, so that a routed event's band is not read as a route of hers.
const ROUTE_SHARE: f64 = 0.18;
const TRAIL_SHARE: f64 = 0.45;
/// How much a closed tile's ground is darkened.
const CLOSED_DARKENED: f64 = 0.55;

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

fn role_color(role: BlockerRole) -> Color {
    match role {
        BlockerRole::Wall => WALL,
        BlockerRole::Friction => FRICTION,
        BlockerRole::SetPiece => SET_PIECE,
        BlockerRole::None => NO_ROLE,
    }
}

/// The marks as they are laid.
struct Marks(Vec<MapMark>);

impl Marks {
    fn fill(&mut self, tiles: CellRect, color: Color) {
        self.mix(tiles, color, 1.0);
    }

    fn mix(&mut self, tiles: CellRect, color: Color, share: f64) {
        self.0.push(MapMark {
            tiles,
            color,
            share,
        });
    }

    fn tile(&mut self, at: Cell, color: Color, share: f64) {
        self.mix(CellRect::at(at, Cell::ONE), color, share);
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
    /// band it goes along under it and a white tile in it where she met it.
    fn events(&mut self, city: CityNow<'_>, plans: &dyn DaysPlans, met: &OrderedSet<PlanId>) {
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
                self.mix(
                    CellRect::at(low, high - low + Cell::ONE),
                    color,
                    ROUTE_SHARE,
                );
            }
            let at = tile_of(plan.placed_at());
            if plan.ends_the_day() {
                self.fill(CellRect::at(at - Cell::ONE, Cell::new(3, 3)), color);
            } else {
                self.fill(
                    CellRect::at(Cell::new(at.x - 1, at.y), Cell::new(3, 1)),
                    color,
                );
                self.fill(
                    CellRect::at(Cell::new(at.x, at.y - 1), Cell::new(1, 3)),
                    color,
                );
            }
            if met.has(&id) {
                self.tile(at, MET, 1.0);
            }
        }
    }
}

/// The ground of every tile, the closed ones darkened.
fn ground(city: CityNow<'_>) -> Vec<Color> {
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

/// The picture of the day as it stands, `None` in the escape's building, which has no streets to draw. At dawn `trail`
/// and `met` are empty, since nothing has been walked yet; at dusk they are where she went and what she came near.
pub(crate) fn of(
    walk: &Walk<'_>,
    trail: &[(Vec2, bool)],
    met: &OrderedSet<PlanId>,
) -> Option<MapDrawing> {
    let city = walk.city?;
    let map = city.map;
    let size = map.size_in_tiles();
    let mut marks = Marks(Vec::new());

    let spine = map.main_road_corridor();
    if spine >= 0 {
        let up = map.lattice().up();
        let at = up.start_of(spine);
        for offset in [0, up.width() - 1] {
            let column = Cell::new((at + offset) as i32, 0);
            marks.fill(CellRect::at(column, Cell::new(1, size.y)), SPINE);
        }
    }
    if let Some(routes) = walk.routes {
        let cells = RouteCells::new(map.lattice(), size);
        for cell in routes.cells() {
            marks.mix(cells.rect_of(cell), CORRIDOR, CORRIDOR_SHARE);
        }
    }
    if let Some(plans) = walk.plans {
        marks.events(city, plans, met);
    }
    for &(at, is_running) in trail {
        let color = if is_running { TRAIL_RUNNING } else { TRAIL };
        marks.tile(city.world_to_tile(at), color, TRAIL_SHARE);
    }
    for &built_over in map.streets_built_over().values() {
        marks.fill(built_over, DEAD_END);
    }
    for &block in city.today.calm_blocks_now() {
        marks.outline(map.lot_rect(block), CALM);
    }
    let closures = walk.streets.map_or(&[][..], |streets| streets.closures());
    for closure in closures {
        for mouth in closure.mouth_rects() {
            marks.fill(mouth, CLOSURE);
        }
    }
    marks.fill(map.home_tile_rect(), HOME);

    Some(MapDrawing {
        size,
        ground: ground(city),
        marks: marks.0,
    })
}

#[cfg(test)]
mod tests;
