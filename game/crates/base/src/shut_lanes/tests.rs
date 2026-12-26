//! Carries over `tests/test_shut_lanes.gd`: which lanes of the road something standing in a street shuts to the cars,
//! on streets of two widths, seven tiles up the screen and six across on blocks of eight. The second street up starts
//! at tile 15, so its road runs from 544 px to 640, its lanes down 568 and 616, named by the tiles 17 and 19. The
//! second across starts at tile 14: road from 512 to 576, lanes along 528 and 560, named by 16 and 17.
//!
//! What a map keeps of the lanes bodies shut, and that it gives them back, is the map's, in `facts`.

use super::*;
use crate::test_lattices::{seven_up_six_across, the_players_streets};

/// The row of tiles the bodies on the street up stand in, in the block under its second box, and its middle.
const ROW: i32 = 24;
const ROW_MIDDLE: f64 = 784.0;

fn at(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

fn shut(shape: &GroundShape, place: Vec2, axis: Vec2) -> ShutLanes {
    let mut shut = ShutLanes::new(&seven_up_six_across(8, 2));
    shut.shut_by(shape, place, axis);
    shut
}

fn truck() -> GroundShape {
    GroundShape::rect(at(26.6, 10.0))
}

/// A fire truck stopped in one lane shuts it and leaves the other; a disc covering neither line shuts the lane its
/// middle is in; a firefight over both lines shuts both. The middle tile of the three is nobody's lane.
#[test]
fn on_a_road_of_three_a_body_shuts_the_lanes_it_covers_or_stands_in() {
    let near = Cell::new(17, ROW);
    let far = Cell::new(19, ROW);
    let firefight = GroundShape::segment(20.0, 10.0);
    for (body, shape, from_curb, expected) in [
        ("a fire truck near", truck(), 24.0, vec![near]),
        ("a fire truck far", truck(), 72.0, vec![far]),
        (
            "a disc beside the near line",
            GroundShape::point(12.0),
            38.0,
            vec![near],
        ),
        ("a firefight over both", firefight, 48.0, vec![near, far]),
    ] {
        let shut = shut(&shape, at(544.0 + from_curb, ROW_MIDDLE), Vec2::RIGHT);
        assert_eq!(shut.up(), expected, "{body}");
        assert!(shut.across().is_empty(), "{body}: {:?}", shut.across());
    }
}

/// The player's widths: a lane is half of its own road. The second street up has its road from 688 px to 816, its lanes
/// down 720 and 784 named by the tiles 19 and 21, the second across from 632 to 728, along 656 and 704 named 18 and 19.
#[test]
fn on_the_players_roads_a_lane_is_half_its_own_road() {
    for (vertical, curb, near, past_the_line, far, names) in [
        (true, 688.0, 32.0, 50.0, 96.0, [19, 21]),
        (false, 632.0, 24.0, 40.0, 72.0, [18, 19]),
    ] {
        let axis = if vertical { Vec2::RIGHT } else { Vec2::DOWN };
        for (body, shape, off_curb, expected) in [
            ("a fire truck near", truck(), near, vec![names[0]]),
            ("a fire truck far", truck(), far, vec![names[1]]),
            (
                "a disc past the near line",
                GroundShape::point(12.0),
                past_the_line,
                vec![names[0]],
            ),
            (
                "a body over both",
                GroundShape::segment(30.0, 10.0),
                (near + far) * 0.5,
                names.to_vec(),
            ),
        ] {
            let across = curb + off_curb;
            // The middle of the third row (or column) of the block past the second box.
            let place = if vertical {
                at(across, 880.0)
            } else {
                at(976.0, across)
            };
            let mut shut = ShutLanes::new(&the_players_streets());
            shut.shut_by(&shape, place, axis);
            let expected: Vec<Cell> = expected
                .into_iter()
                .map(|tile| {
                    if vertical {
                        Cell::new(tile, 24)
                    } else {
                        Cell::new(26, tile)
                    }
                })
                .collect();
            let found = if vertical { shut.up() } else { shut.across() };
            assert_eq!(found, expected, "{body}, up {vertical}");
        }
    }
}

/// Along its street a body shuts a lane in each row whose middle it covers: a fire truck 110 px long over its row and
/// the one to each side.
#[test]
fn a_body_shuts_the_rows_it_covers_the_line_in() {
    let long = GroundShape::rect(at(55.0, 26.6));
    let shut = shut(&long, at(568.0, ROW_MIDDLE), Vec2::DOWN);
    let rows = [ROW - 1, ROW, ROW + 1].map(|row| Cell::new(17, row));
    assert_eq!(shut.up(), rows);
}

/// On a road of two a lane's line is its tile's middle, so a body shuts the tiles of the road it stands on.
#[test]
fn on_a_road_of_two_a_body_shuts_the_lanes_it_stands_on() {
    let column: i32 = 24;
    for (body, shape, y, expected) in [
        (
            "a body at the curb",
            GroundShape::point(22.0),
            496.0,
            vec![],
        ),
        (
            "a truck in the low lane",
            GroundShape::point(26.6),
            528.0,
            vec![16],
        ),
        (
            "a small thing by the middle line",
            GroundShape::point(6.0),
            546.0,
            vec![17],
        ),
        (
            "a tree across the street",
            GroundShape::segment(72.0, 24.0),
            544.0,
            vec![16, 17],
        ),
    ] {
        let place = at((f64::from(column) + 0.5) * 32.0, y);
        let shut = shut(&shape, place, Vec2::DOWN);
        let expected: Vec<Cell> = expected
            .into_iter()
            .map(|row| Cell::new(column, row))
            .collect();
        assert_eq!(shut.across(), expected, "{body}");
        assert!(shut.up().is_empty(), "{body}");
    }
}

/// Each of a junction box's two streets is asked by its own line: a body on the middle line of the street up, where the
/// low lane of the street across meets it, shuts a lane of each; above the box's road only the street up's.
#[test]
fn a_box_is_in_a_lane_of_each_street() {
    let disc = GroundShape::point(12.0);
    let inside = shut(&disc, at(592.0, 528.0), Vec2::RIGHT);
    assert_eq!(inside.up(), [Cell::new(19, 16)]);
    assert_eq!(inside.across(), [Cell::new(18, 16)]);
    let above = shut(&disc, at(568.0, 496.0), Vec2::RIGHT);
    assert_eq!(above.up(), [Cell::new(17, 15)]);
    assert!(above.across().is_empty(), "{:?}", above.across());
}

/// The sidewalk lanes a body shuts to the crowd's walkers are the ones it names, each once.
#[test]
fn a_walkers_lane_named_twice_is_held_once() {
    let lane = Cell::new(24, 14);
    let mut shut = ShutLanes::new(&seven_up_six_across(8, 2));
    shut.shut_to_walkers(&[lane, lane]);
    assert_eq!(shut.walkers(), [lane]);
}

/// Something known only by the tiles it stands on shuts the lanes those tiles name: the road's outer tiles, the
/// middle one and the sidewalk's none.
#[test]
fn tiles_alone_shut_the_lanes_they_name() {
    let road = [16, 17, 18, 19].map(|x| Cell::new(x, ROW));
    let shut = ShutLanes::under(&seven_up_six_across(8, 2), &road);
    assert_eq!(shut.up(), [Cell::new(17, ROW), Cell::new(19, ROW)]);
    assert!(shut.across().is_empty());
}
