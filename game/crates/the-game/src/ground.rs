//! The ground of now for whoever stands a body on it while she walks: the map, today, and the heaps that give way.

use base::{Cell, CellRect, ShutLanes, StreetKind, StreetLattice, TileGrid, Vec2};
use city_dressing::Dressing;
use facts::{
    BlockedLayer, BodyOwner, CityFixtures, CityMap, CityNow, CityState, Mover, Today, WorldMap,
};
use ports::{DaysPlans, Dressing as _, HoldsGround, WhatComesToStand};

/// Lent for one call, out of the fields the city keeps apart.
pub(crate) struct GroundNow<'a> {
    pub map: &'a CityMap,
    pub today: &'a mut Today,
    pub dressing: &'a mut Dressing,
    /// The tiles a body was laid on since the crowd last took its cars off such ground.
    pub cars_leave: &'a mut Vec<Cell>,
    /// Whether a heap has moved, whose picture and solid part are the street's things' to stand anew.
    pub heaps_moved: &'a mut bool,
}

impl GroundNow<'_> {
    fn now(&self) -> CityNow<'_> {
        CityNow {
            map: self.map,
            today: self.today,
        }
    }
}

/// The city's own answers, each asked of the map and of today as they stand.
impl WorldMap for GroundNow<'_> {
    fn is_legal_ground(&self, tile: Cell, walled_alleys: &[CellRect], allow_held: bool) -> bool {
        self.now().is_legal_ground(tile, walled_alleys, allow_held)
    }
    fn blocked(&self) -> &BlockedLayer {
        self.today.blocked()
    }
    fn has_ground(&self) -> bool {
        self.now().has_ground()
    }
    fn grid(&self) -> &TileGrid {
        self.map.grid()
    }
    fn ground_rule(&self) -> &base::GroundRule {
        self.map.ground_rule()
    }
    fn size_in_tiles(&self) -> Cell {
        self.map.size_in_tiles()
    }
    fn fixtures(&self) -> &CityFixtures {
        self.map.fixtures()
    }
    fn lattice(&self) -> Option<&StreetLattice> {
        Some(self.map.lattice())
    }
    fn day_record_version(&self) -> i64 {
        self.now().day_record_version()
    }
    fn is_walkable(&self, tile: Cell) -> bool {
        self.now().is_walkable(tile)
    }
    fn walk_tiles(&self) -> &[u8] {
        self.today.walk_tiles()
    }
    fn walkable_lut(&self) -> &[u8] {
        &facts::Tile::WALKABLE
    }
    fn ground_for(&self, mover: Mover) -> Vec<i32> {
        self.now().ground_for(mover)
    }
    fn ground_lets(&self, tile: Cell, layers: i64) -> bool {
        self.now().ground_lets(tile, layers)
    }
    fn is_open_to_sight(&self, x: i64, y: i64) -> bool {
        self.now().is_open_to_sight(x, y)
    }
    fn is_street(&self, tile: Cell) -> bool {
        self.now().is_street(tile)
    }
    fn is_carriageway(&self, tile: Cell) -> bool {
        self.now().is_carriageway(tile)
    }
    fn is_crossing(&self, tile: Cell) -> bool {
        self.now().is_crossing(tile)
    }
    fn sidewalk_inward(&self, tile: Cell) -> Cell {
        self.now().sidewalk_inward(tile)
    }
    fn corridor_offsets(&self, tile: Cell) -> Cell {
        self.now().corridor_offsets(tile)
    }
    fn junction_box_at(&self, tile: Cell) -> Cell {
        self.now().junction_box_at(tile)
    }
    fn street_kind_at(&self, vertical: bool, tile: Cell) -> StreetKind {
        self.now().street_kind_at(vertical, tile)
    }
    fn alley_at(&self, tile: Cell) -> CellRect {
        self.now().alley_at(tile)
    }
    fn lot_at(&self, tile: Cell) -> CellRect {
        self.now().lot_at(tile)
    }
}

impl HoldsGround for GroundNow<'_> {
    fn city(&self) -> Option<CityNow<'_>> {
        Some(self.now())
    }
    fn obstruct(&mut self, owner: BodyOwner, tiles: &[Cell], lanes_shut: Option<&ShutLanes>) {
        let lanes = lanes_shut.expect("a city has streets, so whoever stands on it says its lanes");
        self.today.obstruct_body(owner, tiles, lanes);
    }
    fn release(&mut self, owner: BodyOwner) {
        self.today.release_obstruction(owner);
    }
    fn recompute_calm(&mut self, blocks: &CityState) {
        self.today.recompute_calm(self.map, blocks);
    }
    fn make_way_for(&mut self, what: WhatComesToStand<'_>, plans: &dyn DaysPlans) {
        let before: Vec<(&'static str, Vec2)> = self.dressing.laid().to_vec();
        self.dressing.make_way_for(what, plans, self.today);
        *self.heaps_moved |= before != self.dressing.laid();
    }
    fn clear_of_cars(&mut self, tiles: &[Cell]) {
        self.cars_leave.extend_from_slice(tiles);
    }
}
