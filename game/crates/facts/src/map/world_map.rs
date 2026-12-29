//! The ground asked where it lies: which tile a place is in, who may stand on it, what street it is on.
//!
//! Replaces `src/world/world_map.gd`. The places that are asked are few and differ: a day's city (`CityNow`), the
//! inside of the escape's building (the part `escape-building`), and the drawn streets of the tests. So the questions
//! are one trait, whose answers but the first few follow from those few, and it is handed on as `&dyn WorldMap`.
//!
//! What the old class also held is elsewhere: who means to step where is `Moves`, and what stands on the ground today
//! is written through `Today`.

use crate::below::*;
use base::floats::{deg_to_rad, floori, is_equal_approx, maxf, minf, signf};

/// A tile no walk has reached, in the field of a walk (`CityMap::walk_field()`).
pub const UNREACHED: i32 = -1;
/// A tile nobody may enter, in the field of a walk.
pub const BLOCKED: i32 = -2;

/// The ground of one place in the world, read and never changed.
///
/// An answer with a body here is what the old base class answers, which is what a map with no street or no wall says;
/// a map that has them answers it itself. The others are worked out here once and for every map.
pub trait WorldMap {
    /// What stands on the ground today, by the layer a mover may be stopped by.
    fn blocked(&self) -> &BlockedLayer;

    /// Every tile the blocked record holds in `layers` (`Mover`'s layer bits), as one set: the ground a flood over
    /// another grid is handed as shut (`BlockedLayer.tiles_of()`).
    fn tiles_shut_to(&self, layers: i64) -> CellSet {
        self.blocked().tiles_of(layers)
    }

    /// A number a reader only compares with the one its own answer was built from: it changes whenever a per-day
    /// record that is not a body (a hold, a soft seal, a closure) is written.
    fn day_record_version(&self) -> i64 {
        0
    }

    /// The city's fixtures, the street trees and the crossings' lamps (`CityFixtures`): which there are and where,
    /// the tiles the day is refused for them, the streets that have one and the one nearest a place. The city lays
    /// its own (`CityMap.lay_fixtures()`); a map that is no city answers one that holds nothing.
    fn fixtures(&self) -> &CityFixtures;

    /// Whether this map has ground of its own. False only for open ground, where the navigator takes every step
    /// whole and every way straight rather than searching a grid that is not there.
    fn has_ground(&self) -> bool {
        false
    }

    /// Where every tile of this map lies in px: the street lattice's grid on a map with streets, and on a map with
    /// none the even grid of `Tuning.TILE_SIZE`. Every conversion between a place and a tile is asked of it,
    /// through the three methods below or directly, and no reader divides a place by a tile's size (`TileGrid`).
    fn grid(&self) -> &TileGrid;

    /// How a length up the screen counts beside one across it on this map (`GroundRule`), for whoever moves on it:
    /// its lattice's on a map with streets, and on a map with none the one it was handed (`use_ground_rule()`), or
    /// the shipped one.
    fn ground_rule(&self) -> &GroundRule;

    /// The tile a world point is on.
    fn world_to_tile(&self, world_position: Vec2) -> Cell {
        self.grid().tile_at(world_position)
    }

    /// Centre of a tile in world space.
    fn tile_to_world(&self, tile: Cell) -> Vec2 {
        self.grid().middle_of(tile)
    }

    /// The ground a rect of tiles covers.
    fn tile_rect_to_world(&self, rect: CellRect) -> Rect {
        self.grid().rect_of(rect)
    }

    /// The map's size in world space, where its last tile ends; zero for open ground.
    fn world_size(&self) -> Vec2 {
        self.grid().start_of(self.size_in_tiles())
    }

    /// The map's size in tiles; zero for open ground, which has no edge.
    fn size_in_tiles(&self) -> Cell;

    fn in_bounds(&self, tile: Cell) -> bool {
        let size = self.size_in_tiles();
        tile.x >= 0 && tile.y >= 0 && tile.x < size.x && tile.y < size.y
    }

    /// Whether the ground as built lets anybody stand on `tile`: `passable()` for `Mover.lattice()`.
    fn is_walkable(&self, tile: Cell) -> bool;

    /// Every tile's ground type as one byte a tile, row by row, with `walkable_lut()` saying which bytes are
    /// walkable: what a sweep over the whole map reads by index rather than by call (`WalkField`). Empty for open
    /// ground.
    fn walk_tiles(&self) -> &[u8];

    /// `1` at each byte of `walk_tiles()` that is walkable ground, `0` elsewhere.
    fn walkable_lut(&self) -> &[u8];

    /// Whether the ground as built lets a mover stopped by `layers` (`Mover`) onto `tile`: the ground's own type, a
    /// post, and street ground, as `layers` asks. Each map answers for its own ground; open ground lets everybody.
    fn ground_lets(&self, tile: Cell, layers: i64) -> bool;

    /// Whether the way from `from` to `to` meets the closed part of `tile`, a tile `ground_lets()` refuses a mover
    /// stopped by `layers`: the whole tile, unless a map's ground is closed over only part of a tile (the flights of
    /// the escape's building), where a line through the open part of it passes.
    fn ground_stops(&self, _tile: Cell, _layers: i64, _from: Vec2, _to: Vec2) -> bool {
        true
    }

    /// Whether the tile at (`x`, `y`) is open to sight, for `wall_between()`: walkable ground, posts left open, since
    /// a post blocks a body and not a look.
    fn is_open_to_sight(&self, x: i64, y: i64) -> bool;

    /// Whether `mover` may stand on `tile`: the one question every step, line, flood and placement asks of the
    /// ground, for the layers the mover names (`Mover`). The ground's own type, a post and street ground are the
    /// map as built (`_ground_lets()`); today's closures, soft seals and bodies are the day's blocked record.
    fn passable(&self, tile: Cell, mover: Mover) -> bool {
        let layers = mover.layers_blocked();
        self.ground_lets(tile, layers) && !self.blocked().blocks(tile, layers & Mover::ON_RECORD)
    }

    /// Whether nothing the day lays down that stops `mover` stands on `tile`: its closures, its soft seals and its
    /// stationary bodies, as far as the mover is stopped by each. `passable()` less the ground's own type and the
    /// posts, so for a tile the ground lets the mover onto the two are the same answer, and this one reads the
    /// blocked record alone.
    fn is_clear_today(&self, tile: Cell, mover: Mover) -> bool {
        !self
            .blocked()
            .blocks(tile, mover.layers_blocked() & Mover::ON_RECORD)
    }

    /// Tiles a stationary solid body stands on today, as tile -> how many bodies stand there
    /// (`BlockedLayer.todays_body_tiles()`).
    fn obstructed_tiles(&self) -> &OrderedMap<Cell, i64> {
        self.blocked().todays_body_tiles()
    }

    /// Changes whenever a tile enters or leaves `obstructed_tiles()` or the lanes the bodies shut: a version a
    /// reader compares with the one its own answer was built from (`BlockedLayer.body_ground_changes()`).
    fn obstruction_version(&self) -> i64 {
        self.blocked().body_ground_changes()
    }

    /// Whether what is put down for her, or sent at her, may stand on `tile` (`plan::placing::is_legal_ground()`):
    /// on the map, walkable, not shut, in none of `walled_alleys`, and on a city not on the home's block and, unless
    /// `allow_held`, on no street held for the day. A map with no streets and no home block holds nothing back.
    fn is_legal_ground(&self, tile: Cell, walled_alleys: &[CellRect], _allow_held: bool) -> bool {
        self.in_bounds(tile)
            && self.passable(
                tile,
                Mover::of(Mover::GROUND | Mover::POSTS | Mover::CLOSED),
            )
            && !walled_alleys.iter().any(|rect| rect.has_cell(tile))
    }

    /// Whether a stationary solid body is standing on a tile today.
    fn is_obstructed(&self, tile: Cell) -> bool {
        self.blocked().todays_body_tiles().has(&tile)
    }

    /// Whether the straight line from `from` to `to` crosses only ground `mover` may enter (`passable()`,
    /// `Mover.lattice()` when none is named): every tile the segment enters is asked, found by stepping from one
    /// tile boundary to the next along it rather than by sampling, so a line that clips a wall's corner by a pixel
    /// is blocked however short it is, and a line through a corner point exactly asks both tiles beside it.
    fn clear_line(&self, from: Vec2, to: Vec2, mover: Option<Mover>, own_tiles: &CellSet) -> bool {
        line_is_clear(
            self,
            from,
            to,
            mover.unwrap_or_else(Mover::lattice),
            Some(own_tiles),
        )
    }

    /// Whether the swept step from `from` to `to` crosses only ground `mover` may enter, its landing tile included:
    /// `clear_line()` without the far end left out, what `Navigator.step()` asks.
    fn step_is_clear(&self, from: Vec2, to: Vec2, mover: Mover) -> bool {
        line_is_clear(self, from, to, mover, None)
    }

    /// The ground a sweep over the whole map runs on for `mover`: each tile `UNREACHED`, or `BLOCKED` where a layer
    /// of the day's record `mover` names stands. The ground's own types are not laid out: a sweep reads them off
    /// `walk_tiles()` itself, a lookup per neighbor against a call. **A map that shows less than those tiles hold (an
    /// authored scene's stretch) answers this itself** and shuts what it does not show, or a sweep walks out of it.
    fn ground_for(&self, mover: Mover) -> Vec<i32> {
        ground_of_the_record(self, mover)
    }

    /// Whether a wall stands between two points deeply enough to keep a source's excitement at one from reaching
    /// the other: true when the straight segment between them passes the middle of a wall one tile thick, or one
    /// tile deep into anything thicker, measured from the nearest open ground (`_open()`).
    /// The old default of `depth`: `Tuning.WALL_SHIELD_DEPTH`.
    /// The old default of `thin_depth`: `Tuning.THIN_WALL_SHIELD_DEPTH`.
    fn wall_between(&self, from: Vec2, to: Vec2, depth: f64, thin_depth: f64) -> bool {
        self.has_ground() && wall_stands_between(self, from, to, depth, thin_depth)
    }

    /// The layout of this map's streets and blocks, or none on a map with no streets.
    fn lattice(&self) -> Option<&StreetLattice> {
        None
    }

    /// Street ground: sidewalk, carriageway or crossing.
    fn is_street(&self, _tile: Cell) -> bool {
        false
    }

    /// Whether a car on `tile` is on the carriageway, where a car that drives at her strikes her
    /// (`EventCarDriving._on_the_carriageway()`). Open ground is open to a car everywhere.
    fn is_carriageway(&self, _tile: Cell) -> bool {
        false
    }

    /// How wide the road is of the street `tile` stands in, in px (`StreetLattice.road_px_at()`): what a horn has
    /// to leave her the time to walk off (`Tuning.car_horn_time()`). `0` where there is no street.
    fn road_px_at(&self, tile: Cell) -> f64 {
        self.lattice()
            .map_or(0.0, |streets| streets.road_px_at(tile))
    }

    /// Whether `tile` is a zebra's paint.
    fn is_crossing(&self, _tile: Cell) -> bool {
        false
    }

    /// Which way is away from the carriageway from a sidewalk tile, as a unit tile step; zero where there is no
    /// single answer, and everywhere off a sidewalk.
    /// Old name: `pavement_inward`.
    fn sidewalk_inward(&self, _tile: Cell) -> Cell {
        Cell::ZERO
    }

    /// How far into a street's corridor `tile` lies on each axis — `x` across a north-south street, `y` across an
    /// east-west one, `-1` where the tile is in no corridor on that axis. A tile in both is a junction; a tile in
    /// neither is off the streets (a square, a park, a courtyard, a building).
    fn corridor_offsets(&self, _tile: Cell) -> Cell {
        Cell::new(-1, -1)
    }

    /// The junction box `tile` stands in, or `(-1, -1)` where it stands in none.
    fn junction_box_at(&self, _tile: Cell) -> Cell {
        Cell::new(-1, -1)
    }

    /// The kind of street a tile lies on, looking along `vertical`'s axis: a car gives way at a zebra on anything
    /// but the main road. `MAIN` where there is no street, so nothing gives way there.
    fn street_kind_at(&self, _vertical: bool, _tile: Cell) -> StreetKind {
        StreetKind::Main
    }

    /// The alley `tile` lies in, as a tile rect, or an empty rect where it lies in none.
    fn alley_at(&self, _tile: Cell) -> CellRect {
        CellRect::new(0, 0, 0, 0)
    }

    /// The lot of the building whose frontage `tile` lies in, as a tile rect, or an empty rect.
    fn lot_at(&self, _tile: Cell) -> CellRect {
        CellRect::new(0, 0, 0, 0)
    }

    /// `+1` where `world_position` is on a flight of stairs descending east, `-1` descending west, `0` off a
    /// flight: what the stroller turns a sideways press along (`Stroller._physics_process()`). Only the building
    /// has stairs.
    fn slope_dir_at(&self, _world_position: Vec2) -> i64 {
        0
    }

    /// How far off straight into a wall a press has to be, in radians, for her to go along it rather than stand
    /// still against it (`Stroller.set_map()`): the engine's own 15 degrees, on every street.
    fn goes_along_a_wall_from(&self) -> f64 {
        deg_to_rad(15.0)
    }
}

/// `WorldMap::ground_for()` as the day's record alone shuts it, for a map that has more to shut.
pub(super) fn ground_of_the_record<M: WorldMap + ?Sized>(map: &M, mover: Mover) -> Vec<i32> {
    let size = map.size_in_tiles();
    let mut ground = vec![UNREACHED; size.x as usize * size.y as usize];
    map.blocked().lay_out(
        &mut ground,
        i64::from(size.x),
        i64::from(size.y),
        mover.layers_blocked(),
        BLOCKED,
    );
    ground
}

/// **The way a checkpoint hut standing at `at` has its doorway**: facing the carriageway, read off the sidewalk it
/// stands on and not stored, since the placement never turns. South off a sidewalk or with no map, as open ground has
/// it. It says where the hut's guard stands (`rows::event_boxes::hut_guard_beside()`) and which booth it is
/// (`hut_place()`), for the event's core and the hut's look alike. Replaces `EventFootprints.hut_doorway()`.
pub fn hut_doorway(world: Option<&dyn WorldMap>, at: Vec2) -> Cell {
    let inward = world.map_or(Cell::ZERO, |world| {
        world.sidewalk_inward(world.world_to_tile(at))
    });
    if inward == Cell::ZERO {
        Cell::new(0, 1)
    } else {
        -inward
    }
}

/// Open ground: a map with no ground of its own, where every tile may be stood on, every line is clear, and there is no
/// wall and no street. What somebody who is in no world yet is handed. The old `WorldMap.open_ground()`.
#[derive(Clone, Debug)]
pub struct OpenGround {
    blocked: BlockedLayer,
    fixtures: CityFixtures,
    grid: TileGrid,
    ground_rule: GroundRule,
}

impl OpenGround {
    /// Open ground on which a way is as long as `rule` says (the old `use_ground_rule()`).
    pub fn new(rule: GroundRule) -> Self {
        Self {
            blocked: BlockedLayer::default(),
            fixtures: CityFixtures::none(),
            grid: TileGrid::even(),
            ground_rule: rule,
        }
    }
}

impl WorldMap for OpenGround {
    fn blocked(&self) -> &BlockedLayer {
        &self.blocked
    }

    fn fixtures(&self) -> &CityFixtures {
        &self.fixtures
    }

    fn grid(&self) -> &TileGrid {
        &self.grid
    }

    fn ground_rule(&self) -> &GroundRule {
        &self.ground_rule
    }

    fn size_in_tiles(&self) -> Cell {
        Cell::ZERO
    }

    fn is_walkable(&self, _tile: Cell) -> bool {
        true
    }

    fn walk_tiles(&self) -> &[u8] {
        &[]
    }

    fn walkable_lut(&self) -> &[u8] {
        &[1]
    }

    fn ground_lets(&self, _tile: Cell, _layers: i64) -> bool {
        true
    }

    fn is_open_to_sight(&self, _x: i64, _y: i64) -> bool {
        true
    }

    fn is_carriageway(&self, _tile: Cell) -> bool {
        true
    }
}

/// The one walk along a line of `clear_line()` and `step_is_clear()`. A line to somebody is handed the tiles its owner
/// stands on, `own_tiles`, and leaves the last tile out of the day's layers; a step has none and asks its last tile too.
///
/// **A body somebody starts inside of does not hold him**: those layers are not asked until the line is out of it.
fn line_is_clear<M: WorldMap + ?Sized>(
    map: &M,
    from: Vec2,
    to: Vec2,
    mover: Mover,
    own_tiles: Option<&CellSet>,
) -> bool {
    if !map.has_ground() {
        return true;
    }
    let blocked = map.blocked();
    let to_somebody = own_tiles.is_some();
    let is_own = |tile: Cell| own_tiles.is_some_and(|tiles| tiles.has(&tile));
    let layers = mover.layers_blocked();
    let stops =
        |tile: Cell| !map.ground_lets(tile, layers) && map.ground_stops(tile, layers, from, to);
    let today = layers & Mover::LEFT_FROM_INSIDE;
    let mut tile = map.world_to_tile(from);
    if stops(tile) {
        return false;
    }
    let mut leaving = today != 0 && blocked.blocks(tile, today) && !is_own(tile);
    let last = map.world_to_tile(to);
    let delta = to - from;
    let grid = map.grid();
    let side = grid.even_side();
    let even = side.x > 0.0;
    let step = Cell::new(signf(delta.x()) as i32, signf(delta.y()) as i32);
    // The share of the line at which it next crosses an upright (x) or a level (y) edge of a tile.
    let across_x = |tile: Cell| {
        if step.x == 0 {
            return f64::INFINITY;
        }
        let line = i64::from(tile.x + step.x.max(0));
        let edge = if even {
            line as f64 * side.x()
        } else {
            grid.columns().start_of(line)
        };
        (edge - from.x()) / delta.x()
    };
    let across_y = |tile: Cell| {
        if step.y == 0 {
            return f64::INFINITY;
        }
        let line = i64::from(tile.y + step.y.max(0));
        let edge = if even {
            line as f64 * side.y()
        } else {
            grid.rows().start_of(line)
        };
        (edge - from.y()) / delta.y()
    };
    let mut next_x = across_x(tile);
    let mut next_y = across_y(tile);
    while minf(next_x, next_y) <= 1.0 {
        if is_equal_approx(next_x, next_y) {
            for beside in [tile + Cell::new(step.x, 0), tile + Cell::new(0, step.y)] {
                if stops(beside) {
                    return false;
                }
                if today != 0
                    && !leaving
                    && blocked.blocks(beside, today)
                    && !is_own(beside)
                    && !(to_somebody && beside == last)
                {
                    return false;
                }
            }
            tile += step;
            next_x = across_x(tile);
            next_y = across_y(tile);
        } else if next_x < next_y {
            tile.x += step.x;
            next_x = across_x(tile);
        } else {
            tile.y += step.y;
            next_y = across_y(tile);
        }
        if stops(tile) {
            return false;
        }
        if today == 0 {
            continue;
        }
        if !blocked.blocks(tile, today) || is_own(tile) {
            leaving = false;
        } else if !leaving && !(to_somebody && tile == last) {
            return false;
        }
    }
    true
}

/// `WorldMap::wall_between()` on a map with ground.
///
/// **It is measured from open ground, not by the tiles that are touched**: a line that clips a corner or runs along a
/// face never gets deep. A closed tile with a corner where four closed tiles meet is a whole tile from open ground there
/// and asks `depth`; every other is part of a wall one tile thick, deepest at its middle, and asks `thin_depth`. Only the
/// eight tiles round a tile can be nearer than a whole tile, so neither depth may be more than a tile.
fn wall_stands_between<M: WorldMap + ?Sized>(
    map: &M,
    from: Vec2,
    to: Vec2,
    depth: f64,
    thin_depth: f64,
) -> bool {
    let side = map.grid().even_side();
    if side.x == 0.0 {
        return wall_between_on_uneven_tiles(map, from, to, depth, thin_depth);
    }
    // On tiles of one size the walk adds the same share for each tile it steps.
    let (side_x, side_y) = (side.x(), side.y());
    let mut x = floori(from.x() / side_x);
    let mut y = floori(from.y() / side_y);
    let delta = to - from;
    let step_x = signf(delta.x()) as i64;
    let step_y = signf(delta.y()) as i64;
    let (mut next_x, mut each_x) = (f64::INFINITY, f64::INFINITY);
    if step_x != 0 {
        next_x = ((x + step_x.max(0)) as f64 * side_x - from.x()) / delta.x();
        each_x = side_x / delta.x().abs();
    }
    let (mut next_y, mut each_y) = (f64::INFINITY, f64::INFINITY);
    if step_y != 0 {
        next_y = ((y + step_y.max(0)) as f64 * side_y - from.y()) / delta.y();
        each_y = side_y / delta.y().abs();
    }
    loop {
        if !map.is_open_to_sight(x, y) {
            let low = Vec2::new(x as f64 * side_x, y as f64 * side_y);
            if reaches_the_middle_of(map, (x, y), low, low + side, from, delta, depth, thin_depth) {
                return true;
            }
        }
        if minf(next_x, next_y) > 1.0 {
            return false;
        }
        // Through a corner exactly, the two tiles beside it share only that point with the line, and the tile across
        // the corner, asked next, holds that point too.
        if next_x < next_y {
            x += step_x;
            next_x += each_x;
        } else if next_y < next_x {
            y += step_y;
            next_y += each_y;
        } else {
            x += step_x;
            y += step_y;
            next_x += each_x;
            next_y += each_y;
        }
    }
}

/// The walk of `wall_stands_between()` where the tiles differ in size: it reads each edge between them.
fn wall_between_on_uneven_tiles<M: WorldMap + ?Sized>(
    map: &M,
    from: Vec2,
    to: Vec2,
    depth: f64,
    thin_depth: f64,
) -> bool {
    let columns = map.grid().columns();
    let rows = map.grid().rows();
    let mut x = columns.index_at(from.x());
    let mut y = rows.index_at(from.y());
    let delta = to - from;
    let step_x = signf(delta.x()) as i64;
    let step_y = signf(delta.y()) as i64;
    let across_x = |x: i64| (columns.start_of(x + step_x.max(0)) - from.x()) / delta.x();
    let across_y = |y: i64| (rows.start_of(y + step_y.max(0)) - from.y()) / delta.y();
    let mut next_x = if step_x == 0 {
        f64::INFINITY
    } else {
        across_x(x)
    };
    let mut next_y = if step_y == 0 {
        f64::INFINITY
    } else {
        across_y(y)
    };
    loop {
        if !map.is_open_to_sight(x, y) {
            let low = Vec2::new(columns.start_of(x), rows.start_of(y));
            let high = Vec2::new(columns.start_of(x + 1), rows.start_of(y + 1));
            if reaches_the_middle_of(map, (x, y), low, high, from, delta, depth, thin_depth) {
                return true;
            }
        }
        if minf(next_x, next_y) > 1.0 {
            return false;
        }
        // Through a corner exactly (both edges at once), both steps are taken.
        let cross_x = next_x <= next_y;
        let cross_y = next_y <= next_x;
        if cross_x {
            x += step_x;
            next_x = across_x(x);
        }
        if cross_y {
            y += step_y;
            next_y = across_y(y);
        }
    }
}

/// Whether the line from `from` along `delta` meets the part of the closed tile `tile` that is the depth asked of it or
/// more from every open tile: the tile, from `low` to `high`, drawn in by that depth on each side facing an open tile,
/// less a disc of that radius round each corner an open tile meets only across it.
fn reaches_the_middle_of<M: WorldMap + ?Sized>(
    map: &M,
    tile: (i64, i64),
    low: Vec2,
    high: Vec2,
    from: Vec2,
    delta: Vec2,
    depth: f64,
    thin_depth: f64,
) -> bool {
    let open = |x: i64, y: i64| map.is_open_to_sight(tile.0 + x, tile.1 + y);
    let (west, east, north, south) = (open(-1, 0), open(1, 0), open(0, -1), open(0, 1));
    let (north_west, north_east) = (open(-1, -1), open(1, -1));
    let (south_west, south_east) = (open(-1, 1), open(1, 1));
    let thick = (!west && !north && !north_west)
        || (!east && !north && !north_east)
        || (!west && !south && !south_west)
        || (!east && !south && !south_east);
    let depth = if thick { depth } else { thin_depth };
    let inset = |open: bool| if open { depth } else { 0.0 };
    let span = clip_to(
        from.x(),
        delta.x(),
        low.x() + inset(west),
        high.x() - inset(east),
        Vec2::new(0.0, 1.0),
    );
    let span = clip_to(
        from.y(),
        delta.y(),
        low.y() + inset(north),
        high.y() - inset(south),
        span,
    );
    if span.x > span.y {
        return false;
    }
    // A corner whose two sides are both closed and whose tile across is open: the open tile is nearest at the corner
    // itself, so the shallow ground there is a disc round it.
    let shallow = [
        (!west && !north && north_west, low),
        (!east && !north && north_east, Vec2::new(high.x(), low.y())),
        (!west && !south && south_west, Vec2::new(low.x(), high.y())),
        (!east && !south && south_east, high),
    ]
    .map(|(is_shallow, corner)| is_shallow.then(|| inside_disc(from, delta, corner, depth)));
    // Forward from the start of the span through every disc that holds the point reached so far. The line reaches the
    // middle unless that walk goes past the span's end.
    let mut reached = span.x;
    let mut moved = true;
    while moved {
        moved = false;
        for within in shallow.iter().flatten() {
            if within.x < reached && reached < within.y {
                reached = within.y;
                moved = true;
            }
        }
    }
    reached <= span.y
}

/// The part of `span`, a stretch of a line's shares, in which the line that starts at `start` and goes `along` lies from
/// `low` to `high` on one axis; an empty one, its start past its end, where it never does.
fn clip_to(start: f64, along: f64, low: f64, high: f64, span: Vec2) -> Vec2 {
    const NOWHERE: Vec2 = Vec2::new(1.0, 0.0);
    if low > high {
        return NOWHERE;
    }
    if along == 0.0 {
        return if start >= low && start <= high {
            span
        } else {
            NOWHERE
        };
    }
    let mut a = (low - start) / along;
    let mut b = (high - start) / along;
    if a > b {
        (a, b) = (b, a);
    }
    Vec2::new(maxf(span.x(), a), minf(span.y(), b))
}

/// The shares of the line from `from` along `delta` at which it goes into and out of the disc of `radius` round
/// `center`; an empty stretch where it misses it.
fn inside_disc(from: Vec2, delta: Vec2, center: Vec2, radius: f64) -> Vec2 {
    const NOWHERE: Vec2 = Vec2::new(1.0, 0.0);
    let offset = from - center;
    let a = delta.dot(delta);
    let c = offset.dot(offset) - radius * radius;
    if a == 0.0 {
        return if c < 0.0 {
            Vec2::new(f64::NEG_INFINITY, f64::INFINITY)
        } else {
            NOWHERE
        };
    }
    let b = 2.0 * offset.dot(delta);
    let discriminant = b * b - 4.0 * a * c;
    if discriminant <= 0.0 {
        return NOWHERE;
    }
    let root = discriminant.sqrt();
    Vec2::new((-b - root) / (2.0 * a), (-b + root) / (2.0 * a))
}

#[cfg(test)]
mod tests;
