//! The ground asked where it lies: which tile a place is in, who may stand on it, what street it is on.
//!
//! Replaces `src/world/world_map.gd`. The places that are asked are few and differ: a day's city (`CityNow`), the
//! inside of the escape's building (the part `escape-building`), and the drawn streets of the tests. So the questions
//! are one trait, whose answers but the first few follow from those few, and it is handed on as `&dyn WorldMap`.
//!
//! What the old class also held is elsewhere: who means to step where is `Moves`, and what stands on the ground today
//! is written through `Today`.

use crate::below::*;

/// A tile no walk has reached, in the field of a walk (`CityMap::walk_field()`).
pub const UNREACHED: i32 = -1;
/// A tile nobody may enter, in the field of a walk.
pub const BLOCKED: i32 = -2;

/// The ground of one place in the world, read and never changed.
///
/// An answer with a body here is what the old base class answers, which is what a map with no street or no wall says;
/// a map that has them answers it itself. A body that is `todo!()` here is written once and for every map.
pub trait WorldMap {
    /// What stands on the ground today, by the layer a mover may be stopped by.
    fn blocked(&self) -> &BlockedLayer;

    /// Every tile the blocked record holds in `layers` (`Mover`'s layer bits), as one set: the ground a flood over
    /// another grid is handed as shut (`BlockedLayer.tiles_of()`).
    fn tiles_shut_to(&self, layers: i64) -> CellSet {
        todo!()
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
        todo!()
    }

    /// Centre of a tile in world space.
    fn tile_to_world(&self, tile: Cell) -> Vec2 {
        todo!()
    }

    /// The ground a rect of tiles covers.
    fn tile_rect_to_world(&self, rect: CellRect) -> Rect {
        todo!()
    }

    /// The map's size in world space, where its last tile ends; zero for open ground.
    fn world_size(&self) -> Vec2 {
        todo!()
    }

    /// The map's size in tiles; zero for open ground, which has no edge.
    fn size_in_tiles(&self) -> Cell;

    fn in_bounds(&self, tile: Cell) -> bool {
        todo!()
    }

    /// Whether the ground as built lets anybody stand on `tile`: `passable()` for `Mover.lattice()`.
    fn is_walkable(&self, tile: Cell) -> bool;

    /// Every tile's ground type as one byte a tile, row by row, with `walkable_lut()` saying which bytes are
    /// walkable: what a sweep over the whole map reads by index rather than by call (`WalkField`). Empty for open
    /// ground.
    fn walk_tiles(&self) -> &[u8];

    /// `1` at each byte of `walk_tiles()` that is walkable ground, `0` elsewhere.
    fn walkable_lut(&self) -> &[u8] {
        todo!()
    }

    /// Whether `mover` may stand on `tile`: the one question every step, line, flood and placement asks of the
    /// ground, for the layers the mover names (`Mover`). The ground's own type, a post and street ground are the
    /// map as built (`_ground_lets()`); today's closures, soft seals and bodies are the day's blocked record.
    fn passable(&self, tile: Cell, mover: Mover) -> bool {
        todo!()
    }

    /// Whether nothing the day lays down that stops `mover` stands on `tile`: its closures, its soft seals and its
    /// stationary bodies, as far as the mover is stopped by each. `passable()` less the ground's own type and the
    /// posts, so for a tile the ground lets the mover onto the two are the same answer, and this one reads the
    /// blocked record alone.
    fn is_clear_today(&self, tile: Cell, mover: Mover) -> bool {
        todo!()
    }

    /// Tiles a stationary solid body stands on today, as tile -> how many bodies stand there
    /// (`BlockedLayer.todays_body_tiles()`).
    fn obstructed_tiles(&self) -> &OrderedMap<Cell, i64> {
        todo!()
    }

    /// Changes whenever a tile enters or leaves `obstructed_tiles()` or the lanes the bodies shut: a version a
    /// reader compares with the one its own answer was built from (`BlockedLayer.body_ground_changes()`).
    fn obstruction_version(&self) -> i64 {
        todo!()
    }

    /// Whether a stationary solid body is standing on a tile today.
    fn is_obstructed(&self, tile: Cell) -> bool {
        todo!()
    }

    /// Whether the straight line from `from` to `to` crosses only ground `mover` may enter (`passable()`,
    /// `Mover.lattice()` when none is named): every tile the segment enters is asked, found by stepping from one
    /// tile boundary to the next along it rather than by sampling, so a line that clips a wall's corner by a pixel
    /// is blocked however short it is, and a line through a corner point exactly asks both tiles beside it.
    fn clear_line(&self, from: Vec2, to: Vec2, mover: Option<Mover>, own_tiles: &CellSet) -> bool {
        todo!()
    }

    /// Whether the swept step from `from` to `to` crosses only ground `mover` may enter, its landing tile included:
    /// `clear_line()` without the far end left out, what `Navigator.step()` asks.
    fn step_is_clear(&self, from: Vec2, to: Vec2, mover: Mover) -> bool {
        todo!()
    }

    /// The ground a sweep over the whole map runs on for `mover`: each tile `UNREACHED`, or `BLOCKED` where a layer
    /// of the day's record `mover` names stands. The ground's own types are not laid out: a sweep reads them off
    /// `walk_tiles()` itself, a lookup per neighbor against a call.
    fn ground_for(&self, mover: Mover) -> Vec<i32> {
        todo!()
    }

    /// Whether a wall stands between two points deeply enough to keep a source's excitement at one from reaching
    /// the other: true when the straight segment between them passes the middle of a wall one tile thick, or one
    /// tile deep into anything thicker, measured from the nearest open ground (`_open()`).
    /// The old default of `depth`: `Tuning.WALL_SHIELD_DEPTH`.
    /// The old default of `thin_depth`: `Tuning.THIN_WALL_SHIELD_DEPTH`.
    fn wall_between(&self, from: Vec2, to: Vec2, depth: f64, thin_depth: f64) -> bool {
        todo!()
    }

    /// The layout of this map's streets and blocks, or none on a map with no streets.
    fn lattice(&self) -> Option<&StreetLattice> {
        None
    }

    /// Street ground: sidewalk, carriageway or crossing.
    fn is_street(&self, tile: Cell) -> bool {
        false
    }

    /// Whether a car on `tile` is on the carriageway, where a car that drives at her strikes her
    /// (`EventCarDriving._on_the_carriageway()`). Open ground is open to a car everywhere.
    fn is_carriageway(&self, tile: Cell) -> bool {
        false
    }

    /// How wide the road is of the street `tile` stands in, in px (`StreetLattice.road_px_at()`): what a horn has
    /// to leave her the time to walk off (`Tuning.car_horn_time()`). `0` where there is no street.
    fn road_px_at(&self, tile: Cell) -> f64 {
        todo!()
    }

    /// Whether `tile` is a zebra's paint.
    fn is_crossing(&self, tile: Cell) -> bool {
        false
    }

    /// Which way is away from the carriageway from a sidewalk tile, as a unit tile step; zero where there is no
    /// single answer, and everywhere off a sidewalk.
    /// Old name: `pavement_inward`.
    fn sidewalk_inward(&self, tile: Cell) -> Cell {
        Cell::ZERO
    }

    /// How far into a street's corridor `tile` lies on each axis — `x` across a north-south street, `y` across an
    /// east-west one, `-1` where the tile is in no corridor on that axis. A tile in both is a junction; a tile in
    /// neither is off the streets (a square, a park, a courtyard, a building).
    fn corridor_offsets(&self, tile: Cell) -> Cell {
        Cell::new(-1, -1)
    }

    /// The junction box `tile` stands in, or `(-1, -1)` where it stands in none.
    fn junction_box_at(&self, tile: Cell) -> Cell {
        Cell::new(-1, -1)
    }

    /// The kind of street a tile lies on, looking along `vertical`'s axis: a car gives way at a zebra on anything
    /// but the main road. `MAIN` where there is no street, so nothing gives way there.
    fn street_kind_at(&self, vertical: bool, tile: Cell) -> StreetKind {
        StreetKind::Main
    }

    /// The alley `tile` lies in, as a tile rect, or an empty rect where it lies in none.
    fn alley_at(&self, tile: Cell) -> CellRect {
        CellRect::new(0, 0, 0, 0)
    }

    /// The lot of the building whose frontage `tile` lies in, as a tile rect, or an empty rect.
    fn lot_at(&self, tile: Cell) -> CellRect {
        CellRect::new(0, 0, 0, 0)
    }

    /// `+1` where `world_position` is on a flight of stairs descending east, `-1` descending west, `0` off a
    /// flight: what the stroller turns a sideways press along (`Stroller._physics_process()`). Only the building
    /// has stairs.
    fn slope_dir_at(&self, world_position: Vec2) -> i64 {
        0
    }

    /// How far off straight into a wall a press has to be, in radians, for her to go along it rather than stand
    /// still against it (`Stroller.set_map()`): the engine's own 15 degrees, on every street.
    fn goes_along_a_wall_from(&self) -> f64 {
        todo!()
    }
}
