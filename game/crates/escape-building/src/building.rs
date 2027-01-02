//! The building as ground: where she may stand, what stops a line, where its walls are. Replaces the part of
//! `src/interior/interior_map_plan.gd` that answers as a map, and the walls `src/interior/interior_scene.gd` puts up.

use crate::city_walk::EscapeRoute;
use crate::flights;
use crate::inside;
use crate::layout::{Door, Layout, Part};
use base::floats::deg_to_rad;
use base::{Cell, CellRect, GroundRule, OrderedMap, Rect, ShutLanes, TileGrid, Vec2, polygons};
use facts::map::tiles::InteriorTile;
use facts::{
    BlockedLayer, BodyOwner, CityFixtures, CityNow, EscapeWalk, EventPlan, Mover, WorldMap,
};
use ports::{
    DaysPlans, HoldsGround, PlansTheEscape, Solid, SolidNearHer, SolidOf, SolidShape, SolidThings,
    WhatComesToStand,
};
use rows::EventCatalogue;

/// How far past the building's own tiles its walls go on, so that she cannot leave its edge.
const MARGIN: i32 = 1;
/// How far past the building the camera may look, in px: more than half of what it sees, so that it always follows her.
const CAMERA_MARGIN: f64 = 400.0;

/// The escape's building, whole and at once: there is nothing to load behind a door. It is made once and only the bodies on
/// its ground change.
#[derive(Clone, Debug)]
pub struct Building {
    pub(crate) plan: Layout,
    size: Cell,
    /// A byte a tile, 1 where she may stand.
    walk_tiles: Vec<u8>,
    /// What stays solid of each tile beside a flight, in the world.
    cut: OrderedMap<Cell, Vec<Vec2>>,
    /// The wedge between two flights at a landing, with the slope of the one that goes down.
    wedges: OrderedMap<Cell, i64>,
    /// Its walls, a tile each, row by row, those of the empty ground between two parts too.
    walls: OrderedMap<Cell, Solid>,
    /// What is ground beside the fire and stops her alone: before it, and the steps below it.
    burning: Vec<(Rect, Solid)>,
    blocked: BlockedLayer,
    fixtures: CityFixtures,
    grid: TileGrid,
    ground_rule: GroundRule,
}

impl Building {
    /// The building, on which a way is as long as `ground_rule` says.
    pub fn new(ground_rule: GroundRule) -> Self {
        let plan = Layout::laid();
        let size = plan.footprint().end();
        let grid = TileGrid::even();
        let bands = flights::bands_of(&plan);
        let mut cut = OrderedMap::new();
        let mut wedges = OrderedMap::new();
        for tile in bands.iter().flat_map(flights::Band::beside) {
            let down = flights::slope_down_from_the_wedge(&plan, &bands, tile);
            if down != 0 {
                wedges.insert(tile, down);
            }
            if let Some(outline) = flights::cut_outline(&plan, &bands, tile) {
                let middle = grid.middle_of(tile);
                cut.insert(tile, outline.iter().map(|point| middle + *point).collect());
            }
        }
        let mut walls = OrderedMap::new();
        for tile in plan.footprint().grow(MARGIN).cells() {
            let is_open =
                plan.is_walkable(tile) || (!plan.floor.has(&tile) && plan.clear_corners.has(&tile));
            if !is_open {
                let shape = flights::cut_outline(&plan, &bands, tile).map_or_else(
                    || SolidShape::Rectangle(grid.size_of(tile) * 0.5),
                    SolidShape::Outline,
                );
                walls.insert(tile, wall(grid.middle_of(tile), shape));
            }
        }
        let mut building = Self {
            walk_tiles: CellRect::at(Cell::ZERO, size)
                .cells()
                .map(|tile| u8::from(plan.is_walkable(tile)))
                .collect(),
            plan,
            size,
            cut,
            wedges,
            walls,
            burning: Vec::new(),
            blocked: BlockedLayer::default(),
            fixtures: CityFixtures::none(),
            grid,
            ground_rule,
        };
        building.burning = [
            inside::before_the_fire(&building),
            inside::burning_steps(&building),
        ]
        .into_iter()
        .flatten()
        .map(|ground| {
            let shape = SolidShape::Rectangle(ground.size * 0.5);
            (ground, wall(ground.center(), shape))
        })
        .collect();
        building
    }

    /// Where the escape begins: her own door, on the upper floor.
    pub fn start(&self) -> Vec2 {
        self.tile_to_world(self.plan.start)
    }

    /// Where `--start-escape`'s word begins the escape in the building: in the part that `stairwell:left`,
    /// `stairwell:right`, `floor:1` (the hallway below her own), `lobby` or `basement` names, never on a door, and at her
    /// own door for any other word, a bare flag's empty one among them. None for `city`, which is no place in here: the
    /// escape then begins with its city section.
    ///
    /// The word is for the first walk of a sitting alone: a lost section begins at [`Building::start`]. Replaces
    /// `_escape_part_for()` of `src/main.gd`.
    pub fn start_in(&self, word: &str) -> Option<Vec2> {
        let part = match word {
            "city" => return None,
            "stairwell:left" => Part::StairwellLeft,
            "stairwell:right" => Part::StairwellRight,
            "floor:1" => Part::HallwayFirst,
            "lobby" => Part::Lobby,
            "basement" => Part::Basement,
            _ => Part::HallwaySecond,
        };
        Some(self.tile_to_world(self.plan.start_of(part)))
    }

    /// The ground the camera stays in.
    pub fn camera_bounds(&self) -> Rect {
        self.tile_rect_to_world(self.plan.footprint())
            .grow(CAMERA_MARGIN)
    }

    /// Where whoever comes out of `door` is put down.
    pub(crate) fn comes_out_at(&self, door: &Door) -> Vec2 {
        self.tile_to_world(door.tile) + Vec2::new(0.0, door.lower_by)
    }

    /// The part `at` is in.
    pub fn part_at(&self, at: Vec2) -> Option<Part> {
        Part::at(self.world_to_tile(at))
    }

    /// Whether `tile` is floor with no floor on both sides of it along `across`.
    fn is_one_wide(&self, tile: Cell, across: Cell) -> bool {
        self.is_walkable(tile)
            && !self.is_walkable(tile + across)
            && !self.is_walkable(tile - across)
    }
}

fn wall(at: Vec2, shape: SolidShape) -> Solid {
    Solid {
        at,
        axis: Vec2::RIGHT,
        shape,
        of: SolidOf::City,
    }
}

impl WorldMap for Building {
    fn blocked(&self) -> &BlockedLayer {
        &self.blocked
    }
    fn fixtures(&self) -> &CityFixtures {
        &self.fixtures
    }
    fn has_ground(&self) -> bool {
        true
    }
    fn grid(&self) -> &TileGrid {
        &self.grid
    }
    fn ground_rule(&self) -> &GroundRule {
        &self.ground_rule
    }
    fn size_in_tiles(&self) -> Cell {
        self.size
    }
    fn is_walkable(&self, tile: Cell) -> bool {
        self.plan.is_walkable(tile)
    }
    fn walk_tiles(&self) -> &[u8] {
        &self.walk_tiles
    }
    fn walkable_lut(&self) -> &[u8] {
        &[0, 1]
    }
    fn is_open_to_sight(&self, x: i64, y: i64) -> bool {
        self.is_walkable(Cell::new(x as i32, y as i32))
    }

    /// Floor for whatever a floor stops, and no street anywhere.
    fn ground_lets(&self, tile: Cell, layers: i64) -> bool {
        layers & Mover::STREETS == 0 && (layers & Mover::GROUND == 0 || self.is_walkable(tile))
    }

    /// A line beside a flight meets what her body meets there: it passes the part of a tile that is cut off, so that a man
    /// who runs down the stairs from corner to corner goes where she can.
    fn ground_stops(&self, tile: Cell, layers: i64, from: Vec2, to: Vec2) -> bool {
        if layers & Mover::STREETS != 0 {
            return true;
        }
        let Some(solid) = self.cut.get(&tile) else {
            return true;
        };
        polygons::is_inside(from, solid)
            || polygons::is_inside(to, solid)
            || (0..solid.len()).any(|index| {
                let next = solid[(index + 1) % solid.len()];
                polygons::where_segments_cross(from, to, solid[index], next).is_some()
            })
    }

    /// The building's alleys are its passages one tile wide: the run of such tiles `tile` lies in. So the basement's rat
    /// runs across the passage from wall to wall as one in an alley does.
    fn alley_at(&self, tile: Cell) -> CellRect {
        for across in [Cell::RIGHT, Cell::DOWN] {
            if !self.is_one_wide(tile, across) {
                continue;
            }
            let along = Cell::new(across.y, across.x);
            let mut first = tile;
            while self.is_one_wide(first - along, across) {
                first -= along;
            }
            let mut last = tile;
            while self.is_one_wide(last + along, across) {
                last += along;
            }
            return CellRect::at(first, last - first + Cell::ONE);
        }
        CellRect::new(0, 0, 0, 0)
    }

    /// On the wedge between two flights she is on the one that goes down: her middle is over its tile only where its point
    /// is cut off, so a press to that side takes her down whatever its angle.
    fn slope_dir_at(&self, world_position: Vec2) -> i64 {
        let tile = self.world_to_tile(world_position);
        self.wedges
            .get(&tile)
            .copied()
            .unwrap_or_else(|| InteriorTile::flight_direction(self.plan.kind_at(tile)))
    }

    /// Only a press all but straight into a wall stops her here: she runs down a landing with somebody after her.
    fn goes_along_a_wall_from(&self) -> f64 {
        deg_to_rad(5.0)
    }
}

/// The building holds its own bodies, so the root lends it where it lends the city and its day. It has no street, no calm
/// ground and no heap, so what is asked about those does nothing.
impl HoldsGround for Building {
    fn city(&self) -> Option<CityNow<'_>> {
        None
    }
    fn obstruct(&mut self, owner: BodyOwner, tiles: &[Cell], lanes_shut: Option<&ShutLanes>) {
        self.blocked.obstruct(owner, tiles, lanes_shut, false);
    }
    fn release(&mut self, owner: BodyOwner) {
        self.blocked.release(owner);
    }
    fn recompute_calm(&mut self, _blocks: &facts::CityState) {}
    fn make_way_for(&mut self, _what: WhatComesToStand<'_>, _plans: &dyn DaysPlans) {}
    fn clear_of_cars(&mut self, _tiles: &[Cell]) {}
}

/// What the planner of a day asks for the escape's two sections. The city's asks the building nothing, but the root has one
/// at hand and need not keep another thing for it.
impl PlansTheEscape for Building {
    fn walk_through_the_city(&self, city: CityNow<'_>) -> EscapeWalk {
        EscapeRoute::through(city).walk().clone()
    }
    fn plans_of_the_building(&self, rows: &EventCatalogue) -> Vec<EventPlan> {
        inside::plans(rows, self)
    }
}

impl SolidThings for Building {
    fn solid_within(&self, within: Rect, out: &mut SolidNearHer) {
        let first = self.world_to_tile(within.position);
        let last = self.world_to_tile(within.end());
        let near = CellRect::at(first, last - first + Cell::ONE);
        out.extend(
            near.cells()
                .filter_map(|tile| self.walls.get(&tile))
                .cloned(),
        );
        let burning = self.burning.iter();
        out.extend(
            burning
                .filter(|(ground, _)| ground.touches(within))
                .map(|(_, solid)| solid.clone()),
        );
    }
}

#[cfg(test)]
mod tests;
