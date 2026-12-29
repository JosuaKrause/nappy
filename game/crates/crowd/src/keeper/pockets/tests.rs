//! Which lanes nobody gets out of: a piece of lane that leads to no second junction, however it bends, over streets
//! drawn to the case and streets shut for the day.

use super::*;
use crate::keeper::tests::{bare_streets, streets_of};
use base::{CitySizes, OrderedMap, StreetId, StreetLattice, TileType};
use facts::{
    CityDraft, CityMap, ClosureKind, HeldFor, PrecinctSpan, RoadClosure, Segment, Today, WorldMap,
};

const WEST: Cell = Cell { x: 0, y: 2 };
const EAST: Cell = Cell { x: 1, y: 2 };

fn pockets_of(map: &CityMap, today: &Today) -> CrowdPockets {
    let mut pockets = CrowdPockets::default();
    pockets.refresh(CityNow { map, today });
    pockets
}

/// The tiles of the map a car would be on in a pocket.
fn held(pockets: &CrowdPockets, map: &CityMap) -> Vec<Cell> {
    let whole = CellRect::at(Cell::ZERO, map.lattice().map_tiles());
    whole.cells().filter(|tile| pockets.holds(*tile)).collect()
}

/// A city of buildings but for the tiles named, which are road.
fn drawn(road: &[Cell]) -> CityMap {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
        let is_road = road.contains(&tile);
        draft.set_tile(
            tile,
            if is_road {
                TileType::Road
            } else {
                TileType::Building
            },
        );
    }
    draft.finish()
}

/// A crooked lane in the box of a junction at the west edge, with a tile above it, one to its side and its start over
/// it, so that going over it takes every way; and a lane from it along `offset` of the street across, `to` a column.
fn crooked(offset: i32, to: i32) -> Vec<Cell> {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let top = lattice.cross_streets(true).start_of(i64::from(WEST.y)) as i32;
    let line = top + offset;
    let mut road: Vec<Cell> = (top..=line).map(|y| Cell::new(2, y)).collect();
    road.extend((3..=to).map(|x| Cell::new(x, line)));
    road.push(Cell::new(4, line - 1));
    road.push(Cell::new(1, line - 1));
    road
}

/// The column of a tile inside the box east of the western one.
fn in_the_east_box() -> i32 {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    lattice.cross_streets(false).start_of(i64::from(EAST.x)) as i32 + 1
}

#[test]
fn a_crooked_lane_that_reaches_a_second_junction_is_no_pocket_in_any_part() {
    let road = crooked(2, in_the_east_box());
    let map = drawn(&road);
    let today = Today::new(&map);
    assert_eq!(map.lattice().junction_at(road[0]), WEST);
    assert_eq!(held(&pockets_of(&map, &today), &map), []);
}

#[test]
fn a_crooked_lane_that_ends_before_the_second_junction_is_a_pocket_in_every_part() {
    let mut road = crooked(2, 10);
    let map = drawn(&road);
    let today = Today::new(&map);
    let pockets = pockets_of(&map, &today);
    road.sort_by_key(|tile| (tile.y, tile.x));
    assert_eq!(held(&pockets, &map), road);
    assert!(!pockets.holds(Cell::new(-1, 0)), "off the map");
}

/// The street across has a sidewalk where the one up the screen has road, and a lane is one of its own street's.
#[test]
fn a_lane_is_of_the_road_of_its_own_street() {
    let road = crooked(4, in_the_east_box());
    let map = drawn(&road);
    let today = Today::new(&map);
    let held = held(&pockets_of(&map, &today), &map);
    assert!(
        held.contains(&road[0]),
        "nothing leads on from the box: {held:?}"
    );
}

/// The box of a junction shut in by its four streets: every tile of it a car may drive, and nothing beside.
fn the_box(map: &CityMap, junction: Cell) -> Vec<Cell> {
    let lattice = map.lattice();
    let whole = CellRect::at(Cell::ZERO, lattice.map_tiles());
    let in_it = whole
        .cells()
        .filter(|tile| lattice.junction_at(*tile) == junction && map.is_driveable_at(true, *tile));
    in_it.collect()
}

fn arms(junction: Cell) -> [StreetId; 4] {
    [
        (junction, false),
        (junction, true),
        (junction + Cell::LEFT, false),
        (junction + Cell::UP, true),
    ]
    .map(|(junction, runs_up)| StreetId { junction, runs_up })
}

/// A street held for the day is no lane, but one held that may still be crossed, as beside her home, stays one.
#[test]
fn only_a_street_that_may_not_be_crossed_shuts_its_lanes() {
    let junction = Cell::new(2, 2);
    for (why, shut) in [(HeldFor::Wall, true), (HeldFor::Home, false)] {
        let map = bare_streets().1;
        let mut today = Today::new(&map);
        for arm in arms(junction) {
            today.hold_segment(arm, why);
        }
        let pockets = pockets_of(&map, &today);
        let want = if shut {
            the_box(&map, junction)
        } else {
            Vec::new()
        };
        assert_eq!(held(&pockets, &map), want, "{why:?}");
    }
}

#[test]
fn a_closed_street_is_no_lane() {
    let junction = Cell::new(2, 2);
    let map = bare_streets().1;
    let mut today = Today::new(&map);
    let closures = [
        (junction, true),
        (junction, false),
        (junction + Cell::LEFT, true),
        (junction + Cell::UP, false),
    ]
    .map(|(at, across)| {
        let street = Segment::new(map.lattice(), at, across);
        RoadClosure::of_a_street(ClosureKind::Roadworks, street)
    });
    today.close_streets(&map, &closures, &[]);
    assert!(!today.closed_tile_set().is_empty());
    let pockets = pockets_of(&map, &today);
    assert!(pockets.holds(the_box(&map, junction)[5]));
}

/// A car may not drive a street of walkers, so what only such streets lead out of is a pocket.
#[test]
fn a_street_of_walkers_is_no_lane() {
    let junction = Cell::new(2, 2);
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    let bare = bare_streets().1;
    let bare_day = Today::new(&bare);
    let laid = CityNow {
        map: &bare,
        today: &bare_day,
    };
    for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
        draft.set_tile(tile, laid.tile_at(tile));
    }
    for (runs_up, corridor, block) in [(false, 2, 2), (false, 2, 1), (true, 2, 2), (true, 2, 1)] {
        draft.add_precinct(PrecinctSpan {
            runs_up,
            corridor,
            from_block: block,
            to_block: block,
        });
    }
    let map = draft.finish();
    let today = Today::new(&map);
    let pockets = pockets_of(&map, &today);
    let inside = the_box(&bare, junction);
    assert!(
        held(&pockets, &map)
            .iter()
            .all(|tile| map.is_driveable_at(true, *tile)),
        "no tile of a street of walkers"
    );
    let is_shut_in = inside
        .iter()
        .filter(|tile| map.is_driveable_at(true, **tile))
        .all(|tile| pockets.holds(*tile));
    assert!(is_shut_in);
}

/// The pockets are those of the city asked of, whatever the last one was; and the quick no is the ground round them all.
#[test]
fn the_pockets_are_those_of_the_city_asked_of() {
    let junctions = [Cell::new(2, 2), Cell::new(5, 6)];
    let shut = |sizes: &CitySizes| {
        let (_, map) = streets_of(sizes, false);
        let mut today = Today::new(&map);
        for arm in junctions.into_iter().flat_map(arms) {
            today.hold_segment(arm, HeldFor::Wall);
        }
        (map, today)
    };
    let mut wider = OrderedMap::new();
    wider.insert("block".to_owned(), "14x12".to_owned());
    let (small, its_day) = shut(&CitySizes::of_the_game());
    let (large, other_day) = shut(&CitySizes::read(&wider));
    assert_ne!(small.lattice().map_tiles(), large.lattice().map_tiles());
    assert_eq!(its_day.record_version(), other_day.record_version());
    let mut pockets = CrowdPockets::default();
    for (map, today) in [(&small, &its_day), (&large, &other_day)] {
        pockets.refresh(CityNow { map, today });
        let want: Vec<Cell> = {
            let mut both: Vec<Cell> = junctions.iter().flat_map(|at| the_box(map, *at)).collect();
            both.sort_by_key(|tile| (tile.y, tile.x));
            both
        };
        assert_eq!(held(&pockets, map), want);
        let city = CityNow { map, today };
        let middle = |tile: Cell| {
            city.tile_rect_to_world(CellRect::at(tile, Cell::ONE))
                .center()
        };
        let (first, last) = (want[0], want[want.len() - 1]);
        assert!(pockets.may_hold(middle(first)) && pockets.may_hold(middle(last)));
        // Between the two is within the ground round them, and past it nothing is.
        let between = Cell::new((first.x + last.x) / 2, (first.y + last.y) / 2);
        assert!(pockets.may_hold(middle(between)));
        assert!(!pockets.may_hold(middle(last + Cell::new(3, 3))));
    }
}
