//! The rules that hardly a cut comes to, each held by an outline that does, so that one of them changed is seen
//! without the old game. Which corner comes first and each bit are Clipper2's answers.

use super::{Cut, Sweep, cut};
use crate::Vec2;

fn px(corners: &[(f64, f64)]) -> Vec<Vec2> {
    corners.iter().map(|(x, y)| Vec2::new(*x, *y)).collect()
}

/// Corners in the whole steps the cut reckons in, 131,072 to the px.
fn steps(corners: &[(f64, f64)]) -> Vec<Vec2> {
    let px = |steps: f64| steps / 131_072.0;
    corners
        .iter()
        .map(|(x, y)| Vec2::new(px(*x), px(*y)))
        .collect()
}

#[test]
fn crossings_at_one_height_are_worked_from_west_to_east() {
    let first = px(&[
        (-327.9711, -0.00048828125),
        (-344.66644, -0.00048065186),
        (-343.56598, -0.00048828125),
    ]);
    let second = px(&[
        (54.127674, -0.00016021729),
        (-336.3188, -0.00048446655),
        (-343.56598, -0.00048828125),
        (619.97406, -0.00008392334),
    ]);
    let left = [
        px(&[
            (-329.08728, -0.00048065186),
            (-344.66644, -0.00048065186),
            (-343.56598, -0.00048828125),
        ]),
        px(&[
            (-332.2114, -0.00048065186),
            (-336.3188, -0.00048828125),
            (-327.9711, -0.00048828125),
        ]),
    ];
    assert_eq!(cut(Cut::Less, &first, &second), left);
}

#[test]
fn where_the_two_edges_of_a_low_run_in_one_line_a_newcomer_stands_to_their_right() {
    let first = px(&[(64.0, 48.0), (48.0, 16.0), (0.0, 64.0), (64.0, 0.0)]);
    let second = px(&[(0.0, 64.0), (64.0, 48.0), (64.0, 0.0)]);
    let joined = [px(&[(64.0, 48.0), (0.0, 64.0), (64.0, 0.0)])];
    assert_eq!(cut(Cut::Together, &first, &second), joined);
}

#[test]
fn a_ring_of_under_one_square_step_is_thrown_away_where_its_sides_cross() {
    let first = steps(&[(-1.0, 0.0), (-3.0, -2.0), (-4.0, -5.0)]);
    let second = steps(&[(-3.0, -2.0), (-3.5, -3.5), (-1.0, -1.0)]);
    assert!(cut(Cut::Less, &first, &second).is_empty());
}

#[test]
fn a_triangle_cut_off_at_a_crossing_is_a_ring_from_half_a_square_step_on() {
    let first = steps(&[(7.0, 2.0), (11.0, 1.0), (2.0, 10.0)]);
    let second = steps(&[(9.0, 0.0), (0.0, 11.0), (6.0, 3.0)]);
    let joined = [
        steps(&[(3.0, 6.0), (6.0, 3.0), (8.0, 1.0), (11.0, 1.0), (2.0, 10.0)]),
        // Half a square step, the least there is.
        steps(&[(5.0, 3.0), (0.0, 11.0), (3.0, 6.0)]),
    ];
    assert_eq!(cut(Cut::Together, &first, &second), joined);
}

/// A side of a slope of 100 or less takes no crossing that rounding put outside the stretch: the steeper of the two
/// says where the two are at its end.
#[test]
fn a_crossing_beside_its_stretch_is_moved_onto_a_side_only_where_that_side_is_nearly_level() {
    let first = px(&[
        (42.776566, -10.413429),
        (38.23333, -10.357185),
        (38.9299, -11.650681),
    ]);
    let second = px(&[
        (42.776566, -10.413429),
        (-84.47584, 69.784515),
        (41.640755, -10.399368),
        (87.21653, -11.887556),
        (-70.92588, 30.358421),
        (-21.26259, -72.30728),
        (38.40747, -10.680559),
        (22.2737, 68.09602),
    ]);
    let left = [px(&[
        (42.71157, -10.434326),
        (41.640755, -10.399368),
        (38.341515, -10.3585205),
        (38.40747, -10.680557),
        (38.9299, -11.650681),
    ])];
    assert_eq!(cut(Cut::Less, &first, &second), left);
}

#[test]
fn an_edge_that_goes_on_is_joined_to_a_neighbor_a_little_beside_its_foot() {
    let first = steps(&[(6.0, 3.0), (2.0, -1.0), (1.0, -3.0)]);
    assert!(cut(Cut::Less, &first, &[]).is_empty());
}

/// The one that goes ahead changes places with the one it passes, which is worked next: the rest are not moved up.
#[test]
fn where_rounding_puts_another_crossing_first_the_next_two_neighbors_go_ahead_of_it() {
    let first = px(&[
        (631.8352, 0.00017547607),
        (455.59558, 0.0001373291),
        (389.03677, 0.00011444092),
    ]);
    let second = px(&[
        (-347.72693, -0.0005493164),
        (499.6555, 0.00014686584),
        (389.03677, 0.00011444092),
        (162.93938, -0.0011062622),
        (422.31616, 0.00012588501),
    ]);
    let left = [
        px(&[
            (422.36844, 0.00012207031),
            (499.6555, 0.0001449585),
            (494.88376, 0.0001373291),
            (631.8352, 0.00017547607),
            (455.59558, 0.0001373291),
        ]),
        px(&[
            (420.78906, 0.00012207031),
            (420.96234, 0.00012207031),
            (412.28552, 0.00011444092),
            (411.38205, 0.00011444092),
        ]),
        px(&[
            (412.28552, 0.00011444092),
            (415.22446, 0.00012207031),
            (389.03677, 0.00011444092),
        ]),
    ];
    assert_eq!(cut(Cut::Less, &first, &second), left);
}

/// Three places so far apart that only rounding puts them in one line count as in one line.
#[test]
fn whether_two_sides_cross_is_asked_of_rounded_numbers() {
    let first = px(&[
        (14267559000.0, 293817550000.0),
        (-369634440000.0, 409226840000.0),
        (-131072970000.0, 172942430000.0),
    ]);
    let second = px(&[
        (14267559000.0, 293817550000.0),
        (-5.5, -0.75),
        (-190713330000.0, 232013530000.0),
        (-3.5, 0.0),
    ]);
    let joined = [
        px(&[
            (-5.354065, 2.2555542),
            (-190713320000.0, 232013510000.0),
            (-131072970000.0, 172942430000.0),
            (14267559000.0, 293817550000.0),
            (-369634440000.0, 409226840000.0),
            (-190713320000.0, 232013510000.0),
            (-5.5, -0.75),
        ]),
        px(&[
            (14267559000.0, 293817550000.0),
            (-5.354065, 2.2555542),
            (-3.5, 0.0),
        ]),
    ];
    assert_eq!(cut(Cut::Together, &first, &second), joined);
}

/// One step off level and 2^40 long: 2^30 steps above its top it lies 2^70 to the side.
#[test]
fn a_side_asked_for_an_x_that_no_i64_holds_gives_the_least_one_and_the_sum_wraps() {
    let long = 1_099_511_627_776.0;
    let height = 1_073_741_824.0;
    for (foot, lean) in [
        (0.0, 1.0),
        (5.0, 1.0),
        (-5.0, 1.0),
        (0.0, -1.0),
        (-5.0, -1.0),
    ] {
        let mut sweep = Sweep::new(Cut::Less);
        let outline = steps(&[(foot, 0.0), (foot + lean * long, -1.0), (foot, 8.0)]);
        sweep.add(&outline, false);
        let side = sweep.new_edge(0, true);
        let x = sweep.edges[side].x_at(-(height as i64));
        assert_eq!(x, i64::MIN.wrapping_add(foot as i64), "{foot} {lean}");
    }
}

/// The walk of a level side asks this of the sides above it.
#[test]
fn outlines_far_wider_than_a_city_are_cut_all_the_same() {
    let first = px(&[
        (395.1985, 0.0002822876),
        (392.6749, 0.0002822876),
        (398.53842, 0.0002746582),
    ]);
    let second = px(&[
        (395.1985, 0.0002822876),
        (392.6749, 0.0002822876),
        (-1071453950.0, -1882270500.0),
        (1362392300.0, -172951860.0),
        (392.6749, 0.0002822876),
    ]);
    assert_eq!(cut(Cut::Less, &first, &second), [first]);
}
