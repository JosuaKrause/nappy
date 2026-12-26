//! The rules of cutting and joining outlines. Which corner comes first, and each last digit, is held to the engine's own
//! answers in `tests/old_game/cuts.rs`.

use super::{clip, intersect, is_clockwise, merge};
use crate::Vec2;

fn outline(corners: &[(f64, f64)]) -> Vec<Vec2> {
    corners.iter().map(|(x, y)| Vec2::new(*x, *y)).collect()
}

fn a_box(west: f64, north: f64, east: f64, south: f64) -> Vec<Vec2> {
    outline(&[(west, north), (east, north), (east, south), (west, south)])
}

/// A hole counts against the ground, since it runs the other way.
fn ground(outlines: &[Vec<Vec2>]) -> f64 {
    let ground = |outline: &Vec<Vec2>| {
        let last = outline.iter().cycle().skip(outline.len() - 1);
        let twice: f64 = last.zip(outline).map(|(a, b)| a.cross(*b)).sum();
        twice / 2.0
    };
    outlines.iter().map(ground).sum()
}

/// A comb: its teeth stand on a level back, so that whatever crosses them falls into pieces.
fn a_comb() -> Vec<Vec2> {
    outline(&[
        (0.0, 0.0),
        (10.0, 0.0),
        (10.0, 30.0),
        (20.0, 30.0),
        (20.0, 0.0),
        (30.0, 0.0),
        (30.0, 40.0),
        (0.0, 40.0),
    ])
}

#[test]
fn two_boxes_that_share_a_side_become_one_with_no_corner_at_the_seam() {
    for (one, other, whole) in [
        (
            (0.0, 0.0, 32.0, 32.0),
            (32.0, 0.0, 64.0, 32.0),
            (0.0, 0.0, 64.0, 32.0),
        ),
        (
            (0.0, 0.0, 32.0, 32.0),
            (0.0, 32.0, 32.0, 64.0),
            (0.0, 0.0, 32.0, 64.0),
        ),
    ] {
        let of = |(west, north, east, south)| a_box(west, north, east, south);
        let joined = merge(&of(one), &of(other));
        assert_eq!(joined.len(), 1, "{joined:?}");
        assert_eq!(joined[0].len(), 4, "{joined:?}");
        for corner in of(whole) {
            assert!(joined[0].contains(&corner), "{joined:?}");
        }
    }
}

#[test]
fn what_shares_only_a_side_or_a_corner_shares_nothing() {
    let tile = a_box(0.0, 0.0, 32.0, 32.0);
    for beside in [
        a_box(32.0, 0.0, 64.0, 32.0),
        a_box(0.0, 32.0, 32.0, 64.0),
        a_box(32.0, 32.0, 64.0, 64.0),
        a_box(100.0, 0.0, 132.0, 32.0),
    ] {
        assert!(intersect(&tile, &beside).is_empty());
        assert_eq!(ground(&clip(&tile, &beside)), 32.0 * 32.0);
        assert_eq!(ground(&merge(&tile, &beside)), 2.0 * 32.0 * 32.0);
    }
}

#[test]
fn a_cut_inside_leaves_a_hole_that_runs_the_other_way() {
    let left = clip(&a_box(0.0, 0.0, 40.0, 40.0), &a_box(10.0, 10.0, 20.0, 30.0));
    assert_eq!(left.len(), 2);
    assert_eq!(left.iter().filter(|part| is_clockwise(part)).count(), 1);
    assert_eq!(ground(&left), 1600.0 - 200.0);
}

#[test]
fn what_is_covered_whole_is_gone() {
    let small = a_box(10.0, 10.0, 20.0, 30.0);
    let large = a_box(0.0, 0.0, 40.0, 40.0);
    assert!(clip(&small, &large).is_empty());
    assert!(clip(&small, &small).is_empty());
    assert_eq!(ground(&intersect(&small, &large)), 200.0);
    assert_eq!(ground(&merge(&small, &large)), 1600.0);
}

#[test]
fn a_dented_outline_falls_into_pieces() {
    let teeth = intersect(&a_comb(), &a_box(-5.0, 5.0, 35.0, 15.0));
    assert_eq!(teeth.len(), 2, "{teeth:?}");
    assert_eq!(ground(&teeth), 2.0 * 10.0 * 10.0);
    let joined = merge(&a_comb(), &a_box(-5.0, 5.0, 35.0, 15.0));
    assert_eq!(
        joined.len(),
        2,
        "one outline round it and one hole: {joined:?}"
    );
}

/// What is left and what is shared make up the first; the two and what is shared twice make up both.
#[test]
fn no_ground_is_lost_and_none_is_made() {
    let outlines = [
        a_comb(),
        a_box(5.0, -7.0, 25.0, 33.0),
        outline(&[(-3.0, 12.0), (18.0, -9.0), (41.0, 22.0), (12.0, 47.0)]),
        outline(&[(0.0, 0.0), (32.0, 0.0), (0.0, 32.0)]),
        outline(&[
            (7.0, 3.0),
            (7.0, 44.0),
            (15.0, 20.0),
            (31.0, 44.0),
            (31.0, 3.0),
        ]),
    ];
    for one in &outlines {
        for other in &outlines {
            let size = |outline: &Vec<Vec2>| ground(std::slice::from_ref(outline)).abs();
            let shared = ground(&intersect(one, other));
            let near = |a: f64, b: f64| (a - b).abs() < 0.01;
            assert!(
                near(ground(&clip(one, other)) + shared, size(one)),
                "{one:?} {other:?}"
            );
            assert!(
                near(ground(&merge(one, other)) + shared, size(one) + size(other)),
                "{one:?} {other:?}"
            );
        }
    }
}

#[test]
fn an_outline_that_crosses_itself_is_filled_by_turns() {
    let bow = outline(&[(0.0, 0.0), (20.0, 20.0), (20.0, 0.0), (0.0, 20.0)]);
    let halves = intersect(&bow, &a_box(-10.0, -10.0, 30.0, 30.0));
    assert_eq!(halves.len(), 2, "{halves:?}");
    assert_eq!(ground(&halves), 200.0);
}

#[test]
fn what_is_no_outline_cuts_nothing() {
    let tile = a_box(0.0, 0.0, 32.0, 32.0);
    for nothing in [
        vec![],
        outline(&[(5.0, 5.0)]),
        outline(&[(5.0, 5.0), (9.0, 9.0)]),
        outline(&[(5.0, 5.0), (9.0, 5.0), (20.0, 5.0)]),
        // Too far out for the whole numbers the cut is reckoned in.
        outline(&[(0.0, 0.0), (1e30, 0.0), (0.0, 1e30)]),
    ] {
        assert_eq!(ground(&clip(&tile, &nothing)), 1024.0, "{nothing:?}");
        assert_eq!(ground(&merge(&tile, &nothing)), 1024.0, "{nothing:?}");
        assert!(intersect(&tile, &nothing).is_empty(), "{nothing:?}");
        assert!(clip(&nothing, &tile).is_empty(), "{nothing:?}");
    }
}
