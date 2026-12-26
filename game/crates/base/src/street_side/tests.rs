//! Carries over `tests/test_street_side.gd`: one sidewalk of one street, on the game's streets, on streets whose two
//! directions and tiles differ and on longer blocks.

use super::*;
use crate::floats::is_equal_approx;
use crate::test_lattices::{asked_for, game, the_players_streets};
use crate::{Cell, CellRect};

/// The px of a rect across its street and along it: low across, high across, low along, high along.
fn in_street(rect: Rect, runs_up: bool) -> [f64; 4] {
    let (position, end) = (rect.position, rect.end());
    if runs_up {
        [position.x(), end.x(), position.y(), end.y()]
    } else {
        [position.y(), end.y(), position.x(), end.x()]
    }
}

/// The lattice, whether the street runs up the screen, whether the side is the one of the lower curb lane, and it.
fn every_side() -> Vec<(StreetLattice, bool, bool, StreetSide)> {
    let lattices = [
        game(),
        the_players_streets(),
        asked_for(&[("block", "10x14")]),
    ];
    let mut sides = Vec::new();
    for lattice in lattices {
        for runs_up in [false, true] {
            for low in [true, false] {
                let key = StreetId {
                    junction: Cell::new(4, 3),
                    runs_up,
                };
                let curb = lattice.streets(runs_up).curb_lanes()[usize::from(!low)];
                let side = StreetSide::new(&lattice, key, curb);
                sides.push((lattice.clone(), runs_up, low, side));
            }
        }
    }
    sides
}

#[test]
fn a_side_lies_between_its_road_and_its_block() {
    for (lattice, runs_up, low, side) in every_side() {
        let street = lattice.streets(runs_up);
        let road_edge = street.start_px(if runs_up { 4 } else { 3 })
            + if low {
                street.sidewalk_px()
            } else {
                street.sidewalk_px() + street.road_px()
            };
        let ground = in_street(side.ground(), runs_up);
        let curb = in_street(side.curb_lane(), runs_up);
        assert!(is_equal_approx(
            if low { ground[1] } else { ground[0] },
            road_edge
        ));
        assert!(is_equal_approx(ground[1] - ground[0], street.sidewalk_px()));
        assert!(is_equal_approx(
            if low { curb[1] } else { curb[0] },
            road_edge
        ));
        assert!(side.ground().encloses(side.curb_lane()));
        assert_eq!(
            (curb[2], curb[3]),
            (ground[2], ground[3]),
            "as long as it is"
        );
        let toward = side.toward_the_road();
        assert_eq!(
            if runs_up { toward.x } else { toward.y },
            if low { 1 } else { -1 }
        );
        let beside = lattice.grid().rect_of(lattice.block_rect(side.block()));
        let faces = in_street(beside, runs_up);
        let (block_edge, side_edge) = if low {
            (faces[1], ground[0])
        } else {
            (faces[0], ground[1])
        };
        assert!(
            is_equal_approx(block_edge, side_edge),
            "the block begins where it ends"
        );
        assert!(is_equal_approx(faces[2], ground[2]));
    }
}

/// The length of one tile along the side's street.
fn tile_long(lattice: &StreetLattice, side: &StreetSide, runs_up: bool) -> f64 {
    let size = lattice.grid().size_of(side.tiles().position);
    if runs_up { size.y() } else { size.x() }
}

#[test]
fn its_tiles_are_counted_from_either_end() {
    for (lattice, runs_up, _, side) in every_side() {
        let ground = in_street(side.ground(), runs_up);
        let long = tile_long(&lattice, &side, runs_up);
        let near = in_street(side.stretch(false, 3, 2), runs_up);
        assert!(is_equal_approx(near[2] - ground[2], 2.0 * long));
        assert!(is_equal_approx(near[3] - near[2], 2.0 * long));
        let far = in_street(side.stretch(true, 3, 2), runs_up);
        assert!(is_equal_approx(ground[3] - far[3], 2.0 * long));
        assert!(is_equal_approx(far[3] - far[2], 2.0 * long));
    }
}

#[test]
fn a_foot_is_laid_behind_the_road_and_its_cross_section_is_the_whole_sidewalk() {
    for (lattice, runs_up, low, side) in every_side() {
        let from = in_street(side.ground(), runs_up)[2] + 70.0;
        let foot = side.foot_at(from, Vec2::new(15.0, 10.0), 6.0);
        let there = in_street(foot, runs_up);
        let curb = in_street(side.curb_lane(), runs_up);
        assert_eq!(foot.size, Vec2::new(15.0, 10.0));
        assert!(is_equal_approx(there[2], from));
        let gap = if low {
            curb[1] - there[1]
        } else {
            there[0] - curb[0]
        };
        assert!(is_equal_approx(gap, 6.0), "{foot:?}");
        let section = in_street(side.cross_section(foot, 2), runs_up);
        let ground = in_street(side.ground(), runs_up);
        let more = 2.0 * tile_long(&lattice, &side, runs_up);
        let wanted = [ground[0], ground[1], there[2] - more, there[3] + more];
        for (found, wanted) in section.into_iter().zip(wanted) {
            assert!(is_equal_approx(found, wanted), "{section:?}");
        }
    }
}

#[test]
fn an_opening_takes_the_sidewalk_before_it() {
    for (lattice, runs_up, low, side) in every_side() {
        let away = -side.toward_the_road();
        let along = Cell::new(away.y.abs(), away.x.abs());
        let start = if low {
            side.tiles().position
        } else {
            side.tiles().end() - Cell::ONE - along * 9
        };
        let at_the_house = start + away + along * 4;
        let opening = CellRect::at(at_the_house, Cell::ONE);
        let before = side.ground_before(opening, 1);
        let long = tile_long(&lattice, &side, runs_up);
        let found = in_street(before, runs_up);
        assert!(side.ground().encloses(before));
        assert!(
            is_equal_approx(found[3] - found[2], 3.0 * long),
            "{before:?}"
        );
        let beyond = CellRect::at(at_the_house + away, Cell::ONE);
        assert!(
            !side.ground_before(beyond, 1).has_area(),
            "it does not reach the sidewalk"
        );
    }
}
