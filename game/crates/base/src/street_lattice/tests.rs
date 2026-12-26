//! Carries over `tests/test_street_lattice.gd`, the parts about where streets, blocks and junction boxes lie, and
//! `tests/test_city_map_kerb.gd`, where the curb and the middle of the street are beside a point. Each direction is
//! asked on lattices of which one has two directions that differ, since an answer taken from the wrong direction is
//! right on square tiles. A street's own cross-section is `StreetSection`'s.

use super::*;
use crate::test_lattices::{
    asked_for, game, seven_up_six_across, square_tiles, the_players_streets,
};
use crate::{Rect, StreetSection};

const PX: f64 = 32.0;

/// Streets seven tiles wide up the screen and six across it, on blocks of eight: the periods are fifteen and
/// fourteen.
fn odd() -> StreetLattice {
    seven_up_six_across(8, 2)
}

/// Blocks ten tiles wide and thirteen deep, where whoever takes a block's other side is wrong.
fn deep() -> StreetLattice {
    asked_for(&[
        ("block", "10x13"),
        ("streets-up", "64,96"),
        ("streets-across", "64,64"),
    ])
}

fn every_lattice() -> [StreetLattice; 3] {
    [square_tiles(), odd(), deep()]
}

fn cell_of(x: i32, y: i32) -> Cell {
    Cell::new(x, y)
}

fn at(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

/// A point `across` a street and `along` it, for a street that runs up the screen or across it.
fn on_a_street(vertical: bool, across: f64, along: f64) -> Vec2 {
    if vertical {
        at(across, along)
    } else {
        at(along, across)
    }
}

#[test]
fn every_answer_with_two_directions_takes_each_from_its_own() {
    let odd = odd();
    let (up, across) = (odd.up(), odd.across());
    assert_eq!((up.width(), up.road(), up.period()), (7, 3, 15));
    assert_eq!((across.width(), across.road(), across.period()), (6, 2, 14));
    let blocks = tuning::CITY_BLOCKS;
    assert_eq!(
        odd.map_tiles(),
        cell_of(blocks.x * 15 + 7, blocks.y * 14 + 6)
    );
    assert_eq!(odd.block_rect(cell_of(1, 2)), CellRect::new(22, 34, 8, 8));
    assert_eq!(odd.box_rect(cell_of(1, 2)), CellRect::new(15, 28, 7, 6));
    assert_eq!(odd.box_middle(cell_of(1, 2)), at(18.5, 31.0));
    assert_eq!(odd.offsets_at(cell_of(21, 33)), cell_of(6, 5));
    assert_eq!(odd.offsets_at(cell_of(22, 34)), -Cell::ONE);
    let lot = CellRect::new(22, 34, 8, 8);
    assert_eq!(
        odd.with_the_streets_round(lot),
        CellRect::new(15, 28, 22, 20)
    );
}

#[test]
fn a_vertical_street_runs_up_and_the_streets_it_meets_run_the_other_way() {
    let odd = odd();
    assert!(odd.up().runs_up() && !odd.across().runs_up());
    assert_eq!(odd.streets(true).width(), odd.up().width());
    assert_eq!(odd.streets(false).width(), odd.across().width());
    assert!(!odd.cross_streets(true).runs_up() && odd.cross_streets(false).runs_up());
}

#[test]
fn the_blocks_fill_the_map_between_the_streets() {
    for lattice in every_lattice() {
        let last = tuning::CITY_BLOCKS - Cell::ONE;
        assert_eq!(
            lattice.block_rect(last).end() + lattice.box_size(),
            lattice.map_tiles()
        );
        assert_eq!(
            lattice.box_rect(tuning::CITY_BLOCKS).end(),
            lattice.map_tiles()
        );
        for which in [Cell::ZERO, cell_of(3, 5), last] {
            let rect = lattice.block_rect(which);
            assert_eq!(rect.size, lattice.block_size());
            assert_eq!(lattice.block_of(rect.position), which);
            assert_eq!(lattice.block_of(rect.end() - Cell::ONE), which);
        }
        let pair = lattice.blocks_rect(CellRect::new(2, 3, 2, 2));
        assert_eq!(pair.position, lattice.block_rect(cell_of(2, 3)).position);
        assert_eq!(pair.end(), lattice.block_rect(cell_of(3, 4)).end());
        assert_eq!(
            pair.size,
            lattice.block_size() * 2 + lattice.box_size(),
            "four blocks take in the streets between them"
        );
        let one = lattice.blocks_rect(CellRect::new(2, 3, 1, 1));
        assert_eq!(one, lattice.block_rect(cell_of(2, 3)));
    }
}

#[test]
fn a_tile_is_in_a_box_a_street_or_a_block() {
    for lattice in every_lattice() {
        let junction = cell_of(2, 1);
        let square = lattice.box_rect(junction);
        assert_eq!(lattice.streets_before(square.position), junction);
        assert_eq!(lattice.streets_before(square.end()), junction);
        assert_eq!(
            lattice.streets_before(square.position - Cell::ONE),
            cell_of(1, 0)
        );
        assert_eq!(lattice.box_origin(junction), square.position);
        assert_eq!(lattice.box_size(), square.size);
        for tile in [square.position, square.end() - Cell::ONE] {
            assert_eq!(lattice.junction_at(tile), junction, "{tile:?}");
        }
        for tile in [
            square.position - cell_of(1, 0),
            square.position - cell_of(0, 1),
            cell_of(square.end().x, square.position.y),
            cell_of(square.position.x, square.end().y),
            square.end(),
        ] {
            assert_eq!(lattice.junction_at(tile), cell_of(-1, -1), "{tile:?}");
        }
    }
}

#[test]
fn a_street_lies_between_its_two_boxes() {
    for lattice in every_lattice() {
        let from = cell_of(2, 3);
        let square = lattice.box_rect(from);
        let east = lattice.street_rect(from, true);
        assert_eq!(east.position, cell_of(square.end().x, square.position.y));
        assert_eq!(
            east.end(),
            cell_of(
                lattice.box_rect(from + Cell::RIGHT).position.x,
                square.end().y
            )
        );
        let south = lattice.street_rect(from, false);
        assert_eq!(south.position, cell_of(square.position.x, square.end().y));
        assert_eq!(
            south.end(),
            cell_of(
                square.end().x,
                lattice.box_rect(from + Cell::DOWN).position.y
            )
        );
    }
}

/// Every tile of a street is on the road or in one of its two sidewalks, and says which side of the road it is on.
#[test]
fn the_sidewalks_line_the_road() {
    for lattice in every_lattice() {
        for horizontal in [true, false] {
            let street = lattice.street_rect(cell_of(1, 1), horizontal);
            let bands = lattice.sidewalk_bands(street, horizontal);
            assert_eq!(bands.len(), 2);
            assert_eq!(bands[0].position, street.position);
            assert_eq!(bands[1].end(), street.end());
            for tile in street.cells() {
                let offsets = lattice.offsets_at(tile);
                let across = if horizontal { offsets.y } else { offsets.x };
                let road = lattice.streets(!horizontal).is_road(i64::from(across));
                let side = if road {
                    0
                } else if bands[0].has_cell(tile) {
                    -1
                } else {
                    1
                };
                assert_eq!(
                    road,
                    !(bands[0].has_cell(tile) || bands[1].has_cell(tile)),
                    "{tile:?}"
                );
                let way = if horizontal { Cell::DOWN } else { Cell::RIGHT };
                assert_eq!(lattice.sidewalk_side_at(tile), way * side, "{tile:?}");
            }
        }
        let box_corner = lattice.box_origin(Cell::ONE);
        assert_eq!(lattice.sidewalk_side_at(box_corner), Cell::ZERO);
        let block = lattice.block_rect(Cell::ONE).position;
        assert_eq!(lattice.sidewalk_side_at(block), Cell::ZERO);
    }
}

/// The four corner squares of a box are its tiles on no road of either street, and the two roads' edges meet at each
/// square's inner corner, which is what a figure turns round.
#[test]
fn a_box_has_four_corners_of_sidewalk() {
    for lattice in every_lattice() {
        let junction = cell_of(2, 1);
        let square = lattice.box_rect(junction);
        let mut squares = Vec::new();
        for corner in [cell_of(0, 0), cell_of(1, 0), cell_of(0, 1), cell_of(1, 1)] {
            let one = lattice.corner_rect(junction, corner);
            assert!(square.encloses(one), "{one:?} in {square:?}");
            squares.extend(one.cells());
            let px: Rect = lattice.grid().rect_of(one);
            let inner = at(
                if corner.x == 1 {
                    px.position.x()
                } else {
                    px.end().x()
                },
                if corner.y == 1 {
                    px.position.y()
                } else {
                    px.end().y()
                },
            );
            let found = lattice.curb_corner(junction, corner);
            assert!(found.is_equal_approx(inner), "{found:?} of {px:?}");
        }
        for tile in square.cells() {
            let offsets = lattice.offsets_at(tile);
            let on_a_road = lattice.up().is_road(i64::from(offsets.x))
                || lattice.across().is_road(i64::from(offsets.y));
            assert_ne!(squares.contains(&tile), on_a_road, "{tile:?}");
        }
    }
}

/// A point in a lane goes to the curb on its own side and to the street's middle, kept where it is along the street.
#[test]
fn a_road_lane_has_its_curb_and_its_middle() {
    for lattice in every_lattice() {
        for vertical in [true, false] {
            let street: &StreetSection = lattice.streets(vertical);
            let along = lattice.cross_streets(vertical).end_px(1) + 10.0;
            let start = street.start_px(1);
            let lanes = street.road_lanes();
            let curbs = [
                (lanes[0], start + street.road_start() as f64 * PX),
                (lanes[1], start + street.road_end() as f64 * PX),
            ];
            for (lane, curb) in curbs {
                let point = on_a_street(vertical, start + (lane as f64 + 0.5) * PX, along);
                let to_curb = lattice.curb_beside(point);
                assert!(
                    to_curb.is_equal_approx(on_a_street(vertical, curb, along)),
                    "lane {lane}: {to_curb:?}"
                );
                let to_middle = lattice.street_middle_beside(point);
                let middle = on_a_street(vertical, street.middle_px(1), along);
                assert!(
                    to_middle.is_equal_approx(middle),
                    "lane {lane}: {to_middle:?}"
                );
            }
            for off in [
                on_a_street(vertical, start + 0.5 * PX, along),
                on_a_street(vertical, street.end_px(1) + 10.0, along),
                lattice.box_middle(Cell::ONE) * PX,
            ] {
                assert_eq!(lattice.curb_beside(off), off);
                assert_eq!(lattice.street_middle_beside(off), off);
            }
        }
    }
}

/// A point already on a curb is where asking again puts it, so a body that stands there stays; a sidewalk, a junction
/// box, its crosswalk and ground off the streets have no one curb and are kept.
#[test]
fn a_thing_that_spans_the_street_stands_at_the_curb_of_its_own_lane() {
    let lattice = game();
    let middle = |x: i32, y: i32| lattice.grid().middle_of(cell_of(x, y));
    let off = lattice.box_size() + Cell::ONE * 3;
    let along = middle(off.x, off.y).y();
    for curb in [
        lattice.up().px_of(lattice.up().road_start()),
        lattice.up().px_of(lattice.up().road_end()),
    ] {
        let on_it = at(curb, along);
        assert_eq!(lattice.curb_beside(on_it), on_it);
        let once = lattice.curb_beside(on_it + at(-9.0, 0.0));
        assert_eq!(lattice.curb_beside(once), once);
    }
    let sidewalk = lattice.sidewalk() as i32;
    for off_a_road in [
        middle(1, off.y),
        middle(sidewalk, sidewalk),
        middle(sidewalk, 0),
        middle(off.x, off.y),
    ] {
        assert_eq!(lattice.curb_beside(off_a_road), off_a_road);
        assert_eq!(lattice.street_middle_beside(off_a_road), off_a_road);
    }
}

/// The player's widths, every number worked out from them: a period up is seven tiles of street and ten of block,
/// 608 px, one across 560, and a block's tiles stay 32 px square.
#[test]
fn the_players_streets_lie_on_the_map_in_px() {
    let lattice = the_players_streets();
    assert_eq!(
        (lattice.up().period_px(), lattice.across().period_px()),
        (608.0, 560.0)
    );
    let third = (
        lattice.up().start_px(2),
        lattice.up().end_px(2),
        lattice.up().middle_px(2),
    );
    assert_eq!(third, (1216.0, 1504.0, 1360.0));
    let grid = lattice.grid();
    assert_eq!(lattice.map_tiles(), cell_of(194, 182));
    assert_eq!(grid.start_of(lattice.map_tiles()), at(6976.0, 6400.0));
    assert_eq!(
        grid.rect_of(lattice.box_rect(Cell::ONE)),
        Rect::new(608.0, 560.0, 288.0, 240.0)
    );
    assert_eq!(
        grid.rect_of(lattice.block_rect(Cell::ONE)),
        Rect::new(896.0, 800.0, 320.0, 320.0)
    );
    // 608 + 123 is the last px of the street's third tile, the road's first; 608 + 124 the first of its fourth.
    assert_eq!(grid.tile_at(at(731.0, 800.0)), cell_of(19, 22));
    assert_eq!(grid.tile_at(at(732.0, 832.0)), cell_of(20, 23));
}

/// The second street up starts at 608, with its curbs at 688 and 816 and its middle at 752; the second across at
/// 560, with them at 632 and 728 and it at 680.
#[test]
fn a_point_across_the_players_streets_goes_to_its_curb_and_the_middle() {
    let lattice = the_players_streets();
    for (vertical, from, curb, middle) in [
        (true, 690.0, 688.0, 752.0),
        (true, 751.0, 688.0, 752.0),
        (true, 753.0, 816.0, 752.0),
        (true, 815.0, 816.0, 752.0),
        (false, 634.0, 632.0, 680.0),
        (false, 681.0, 728.0, 680.0),
    ] {
        let along = if vertical { 850.0 } else { 950.0 };
        let point = on_a_street(vertical, from, along);
        assert_eq!(
            lattice.curb_beside(point),
            on_a_street(vertical, curb, along)
        );
        assert_eq!(
            lattice.street_middle_beside(point),
            on_a_street(vertical, middle, along)
        );
    }
}

/// A promise on whatever street it is kept is measured on the bound that binds: the two that differ by direction.
#[test]
fn each_bound_is_the_one_of_the_street_that_binds() {
    let players = the_players_streets();
    assert_eq!(players.widest_street_px(), 288.0);
    assert_eq!(
        (
            players.narrowest_sidewalk_px(),
            players.widest_sidewalk_px()
        ),
        (72.0, 80.0)
    );
    assert_eq!(players.widest_road_px(), 128.0);
    assert_eq!(players.nearest_far_lane_px(), 36.0);
    assert_eq!(players.longest_period_px(), 608.0);
    let odd = odd();
    assert_eq!((odd.widest_street(), odd.widest_street_px()), (7, 7.0 * PX));
    assert_eq!(odd.longest_period_px(), 15.0 * PX);
    for lattice in every_lattice() {
        let sides = (
            lattice.narrowest_sidewalk_px(),
            lattice.widest_sidewalk_px(),
            lattice.nearest_far_lane_px(),
        );
        assert_eq!(sides, (64.0, 64.0, 32.0));
    }
}

/// The road somebody stands on is her street's, and in a junction box the wider of its two, on the fourth street up
/// (seven tiles of street and ten of block to a period) and the fourth across (six and ten).
#[test]
fn the_road_under_a_tile_is_its_streets_and_in_a_box_the_wider_one() {
    let lattice = the_players_streets();
    let road = |x, y| lattice.road_px_at(cell_of(51 + x, 48 + y));
    assert_eq!(road(3, 11), 128.0, "in a street up, between two junctions");
    assert_eq!(road(12, 2), 96.0, "in one across");
    assert_eq!(road(3, 2), 128.0, "in the box of the two");
    assert_eq!(road(12, 11), 0.0, "and in a block");
}

#[test]
fn every_tile_of_a_street_is_a_tile_of_the_grid() {
    let odd = odd();
    let (grid, up) = (odd.grid(), odd.up());
    let period = up.period_px();
    assert_eq!(period, up.period() as f64 * PX);
    assert_eq!(up.px_of(3), 3.0 * PX);
    assert_eq!(grid.columns().start_of(up.period() + 2), period + 2.0 * PX);
    let across = odd.across();
    assert_eq!(grid.rows().start_of(across.period()), across.period_px());
    let past = period + 2.5 * PX;
    assert_eq!(up.coordinate_at(past), up.period() + 2);
    assert_eq!(up.into_px(past), 2.5 * PX);
    assert_eq!(
        grid.tile_at(at(past, 0.5 * PX)),
        cell_of(up.period() as i32 + 2, 0)
    );
}

/// Nothing here knows the game's numbers: a block of twelve and a sidewalk of one.
#[test]
fn the_block_and_the_sidewalk_are_numbers_too() {
    let lattice = seven_up_six_across(12, 1);
    assert_eq!(lattice.block_size(), cell_of(12, 12));
    assert_eq!(lattice.sidewalk(), 1);
    assert_eq!((lattice.up().road(), lattice.across().road()), (5, 4));
}

/// A block's width is the streets up's and its depth the streets across's, in tiles and in px.
#[test]
fn a_block_and_its_tiles_have_a_width_and_a_depth() {
    let lattice = asked_for(&[("block", "10x13"), ("tile", "28x48")]);
    assert_eq!(lattice.block_size(), cell_of(10, 13));
    assert_eq!((lattice.up().block(), lattice.across().block()), (10, 13));
    assert_eq!(lattice.up().period_px(), 288.0 + 280.0);
    assert_eq!(lattice.across().period_px(), 240.0 + 624.0);
    let block = lattice.grid().rect_of(lattice.block_rect(Cell::ONE));
    assert_eq!(block.size, at(280.0, 624.0));
    assert_eq!(
        lattice.street_rect(Cell::ONE, false).size,
        cell_of(7, 13),
        "a street running up is thirteen tiles long"
    );
    assert_eq!(lattice.street_rect(Cell::ONE, true).size, cell_of(10, 6));
}
