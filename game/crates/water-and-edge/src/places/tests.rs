//! A city of small numbers: blocks of 10 tiles of 32 px between streets of two sidewalk tiles and two road tiles each
//! way, so a street is 192 px wide, one comes every 512 px and a lantern every 256.

use super::{Edge, RailRun};
use base::{Cell, CitySizes, StreetLattice, StreetSizes, Vec2};

fn lattice() -> StreetLattice {
    let street = StreetSizes::new(64, 64, 2, 2);
    let sizes = CitySizes::new(
        Cell::new(10, 10),
        Cell::new(32, 32),
        &street,
        &street,
        2,
        1,
        0,
    );
    StreetLattice::new(&sizes, None)
}

/// The main road is the second street running up, its middle at 512 + 96.
fn edge() -> Edge {
    Edge::new(&lattice(), 1, Vec2::new(2048.0, 1000.0))
}

#[test]
fn the_ways_out_are_in_the_middle_of_the_main_road_at_the_north_and_the_south_edge() {
    assert_eq!(edge().tunnel(), Vec2::new(608.0, 0.0));
    assert_eq!(edge().bridge(), Vec2::new(608.0, 1000.0));
}

/// Past each end of the map as far as anything is seen from her, and up to the stone the bridge comes ashore on,
/// 119 px either side of the road's middle; the posts 4.5 px south of the edge.
#[test]
fn the_rail_runs_the_shore_but_for_the_bridge() {
    let reach = 553.0;
    assert_eq!(
        edge().rails(),
        [
            RailRun {
                foot: Vec2::new(-reach, 1004.5),
                length: reach + 489.0,
            },
            RailRun {
                foot: Vec2::new(727.0, 1004.5),
                length: 2048.0 + reach - 727.0,
            },
        ]
    );
}

#[test]
fn a_lantern_stands_opposite_every_street_and_every_block_but_the_bridges() {
    let lanterns = edge().lanterns().to_vec();
    let xs: Vec<f64> = lanterns.iter().map(|foot| foot.x()).collect();
    // The axis of the first street is at 96: from 2 half periods west of it, the last one inside 553 px past the
    // map's east end, without the main road's own at 608.
    let expected: Vec<f64> = (-2..=9)
        .map(|step| 96.0 + 256.0 * f64::from(step))
        .filter(|x| *x != 608.0)
        .collect();
    assert_eq!(xs, expected);
    assert!(
        lanterns.iter().all(|foot| foot.y() == 1005.0),
        "{lanterns:?}"
    );
}

/// The wider the map, the more lanterns; none stands further than the reach past either end.
#[test]
fn no_lantern_and_no_rail_is_further_out_than_she_can_see() {
    let narrow = Edge::new(&lattice(), 1, Vec2::new(1024.0, 1000.0));
    let wide = edge();
    assert!(narrow.lanterns().len() < wide.lanterns().len());
    for foot in wide.lanterns() {
        assert!(foot.x() >= -553.0 && foot.x() <= 2048.0 + 553.0);
    }
}
