//! A city drawn by hand for the tests of the seals: the game's whole lattice of streets round blocks of buildings, her
//! door on one block; and a walk that runs the whole of the streets a case names.

use base::{
    BlockPurpose, Cell, CellRect, CitySizes, OrderedSet, StreetId, StreetLattice, TileType, Vec2,
};
use facts::map::street_network::Segment;
use facts::{BlockPlan, CityDraft, CityFixtures, CityMap, CityNow, DayWalk, EscapeWalk, Today};
use rows::EventCatalogue;
use rows::fixture::{Fixture, Kind as FixtureKind};
use std::rc::Rc;

/// The block her door is in.
pub(crate) const HOME: Cell = Cell::new(2, 4);
/// The corridor of the main road, which runs up the screen.
pub(crate) const MAIN_ROAD: i64 = 7;

pub(crate) fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

pub(crate) fn rows() -> EventCatalogue {
    EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(lattice()),
    )
}

pub(crate) struct City {
    map: CityMap,
    today: Today,
}

impl City {
    pub(crate) fn map(&self) -> &CityMap {
        &self.map
    }

    pub(crate) fn today(&self) -> Today {
        self.today.clone()
    }

    pub(crate) fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }

    pub(crate) fn street(&self, x: i32, y: i32, runs_up: bool) -> Segment {
        *self
            .map
            .street_network()
            .by_key(key(x, y, runs_up))
            .expect("a street of the lattice")
    }

    /// A walk that runs the whole of `streets` and sets off in her own.
    pub(crate) fn walk(&self, streets: &[StreetId]) -> DayWalk {
        let tiles: OrderedSet<Cell> = self
            .map
            .street_network()
            .segments()
            .iter()
            .filter(|segment| streets.contains(&segment.key()))
            .flat_map(|segment| segment.tile_rect().cells())
            .collect();
        DayWalk::Escape(Box::new(EscapeWalk {
            streets: streets.to_vec(),
            street_tiles: tiles.clone(),
            tiles,
            end_tiles: OrderedSet::new(),
            starts_in: Some(self.map.home_street().key()),
            start: Vec2::ZERO,
            ends: Vec::new(),
            corridor: None,
        }))
    }
}

pub(crate) fn key(x: i32, y: i32, runs_up: bool) -> StreetId {
    StreetId {
        junction: Cell::new(x, y),
        runs_up,
    }
}

pub(crate) fn city() -> City {
    city_with(|_| {})
}

pub(crate) fn city_with(more: impl FnOnce(&mut CityDraft)) -> City {
    let lattice = lattice();
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
        let offsets = lattice.offsets_at(tile);
        if offsets.x < 0 && offsets.y < 0 {
            continue;
        }
        let road = (offsets.x >= 0 && lattice.up().is_road(i64::from(offsets.x)))
            || (offsets.y >= 0 && lattice.across().is_road(i64::from(offsets.y)));
        let kind = if road {
            TileType::Road
        } else {
            TileType::Sidewalk
        };
        draft.set_tile(tile, kind);
    }
    let home = lattice.block_rect(HOME);
    let door = CellRect::new(home.position.x + 3, home.end().y - 1, 1, 1);
    draft.fill_rect(door, TileType::Home);
    draft.record_home_block(HOME);
    draft.lay_home(door);
    for block in CellRect::at(Cell::ZERO, Cell::new(11, 11)).cells() {
        draft.plan_block(block, BlockPlan::of(BlockPurpose::Residential));
    }
    draft.lay_main_road(MAIN_ROAD);
    more(&mut draft);
    let map = draft.finish();
    let today = Today::new(&map);
    City { map, today }
}

/// The city with a street tree at the curb of the middle of each of `streets`.
pub(crate) fn city_with_trees(streets: &[StreetId]) -> City {
    let bare = city();
    let trees: Vec<Fixture> = streets
        .iter()
        .map(|&street| {
            let segment = bare.street(street.junction.x, street.junction.y, street.runs_up);
            let rect = segment.tile_rect();
            let mut tile = rect.position + Cell::new(rect.size.x / 2, rect.size.y / 2);
            if segment.is_horizontal() {
                tile.y = rect.position.y + 1;
            } else {
                tile.x = rect.position.x + 1;
            }
            let at = bare.map.grid().middle_of(tile);
            Fixture::new(FixtureKind::StreetTree, at, tile, street, Vec2::ZERO)
        })
        .collect();
    let fixtures = CityFixtures::new(&trees, bare.map.grid());
    city_with(|draft| draft.lay_fixtures(fixtures))
}
