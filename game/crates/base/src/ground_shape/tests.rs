//! Carries over `tests/test_shapes.gd`, the parts that are about the shape itself: its reach, its distances, its
//! point nearest another, the ground it covers, its shadow and the field around it. Which row of the catalogue has
//! which shape is `rows`', what the world holds for a body is the parts' that move and stop her, and the car's strike
//! box is the cars'.

use super::*;
use crate::TileAxis;
use crate::floats::is_equal_approx;

fn at(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

fn close(value: f64, wanted: f64) -> bool {
    is_equal_approx(value, wanted)
}

#[test]
fn a_reach_is_the_radius_the_half_length_and_radius_or_the_corner() {
    assert!(close(GroundShape::point(9.0).reach(), 9.0));
    assert!(close(GroundShape::segment(12.0, 5.0).reach(), 17.0));
    let corner = GroundShape::rect(at(30.0, 10.0)).reach();
    assert!(close(corner, at(30.0, 10.0).length()));
}

#[test]
fn a_points_spine_is_its_centre() {
    let shape = GroundShape::point(6.0);
    assert!(close(shape.distance_to_spine(Vec2::ZERO), 0.0));
    assert!(close(shape.distance_to_spine(at(3.0, 4.0)), 5.0));
}

/// On the spine between its ends and at them is zero; past an end it is measured to the end, not to the line.
#[test]
fn a_segments_spine_is_the_line_between_its_ends() {
    let shape = GroundShape::segment(10.0, 3.0);
    assert!(close(shape.distance_to_spine(at(5.0, 0.0)), 0.0));
    assert!(close(shape.distance_to_spine(at(-10.0, 0.0)), 0.0));
    assert!(close(shape.distance_to_spine(at(0.0, 7.0)), 7.0));
    let past = at(15.0, 4.0);
    assert!(close(
        shape.distance_to_spine(past),
        past.distance_to(at(10.0, 0.0))
    ));
}

#[test]
fn a_rects_spine_is_its_whole_inside() {
    let shape = GroundShape::rect(at(30.0, 10.0));
    for inside in [Vec2::ZERO, at(20.0, 5.0), at(30.0, 5.0)] {
        assert!(close(shape.distance_to_spine(inside), 0.0), "{inside:?}");
    }
    assert!(
        close(shape.distance_to_spine(at(40.0, 5.0)), 10.0),
        "beside an edge"
    );
    let past_a_corner = shape.distance_to_spine(at(40.0, 20.0));
    assert!(close(past_a_corner, at(10.0, 10.0).length()));
}

#[test]
fn the_point_of_a_body_nearest_another() {
    let disc = GroundShape::point(10.0);
    let nearest = |shape: &GroundShape, point, at, axis| shape.nearest_to(point, at, axis);
    let found = nearest(&disc, at(30.0, 0.0), Vec2::ZERO, Vec2::RIGHT);
    assert!(
        found.is_equal_approx(at(10.0, 0.0)),
        "a disc's edge toward the point"
    );
    let found = nearest(&disc, at(3.0, 4.0), Vec2::ZERO, Vec2::RIGHT);
    assert!(
        found.is_equal_approx(at(3.0, 4.0)),
        "a point it covers is its own"
    );
    let long = GroundShape::segment(40.0, 5.0);
    let found = nearest(&long, at(20.0, 50.0), Vec2::ZERO, Vec2::RIGHT);
    assert!(
        found.is_equal_approx(at(20.0, 5.0)),
        "beside a segment, straight across"
    );
    let found = nearest(&long, at(0.0, 100.0), at(0.0, 10.0), Vec2::DOWN);
    assert!(
        found.is_equal_approx(at(0.0, 55.0)),
        "past the end, its rounded end"
    );
}

/// Asked of a rect 12 by 8 px round the origin: from its side, past its corner, from inside, and of a segment whose
/// ends are both well off it.
#[test]
fn a_shape_reaches_over_a_rect_by_its_radius_and_the_way_it_lies() {
    let ground = Rect::new(-6.0, -4.0, 12.0, 8.0);
    let over = |shape: GroundShape, from: Vec2, axis: Vec2| shape.reaches_over(ground, from, axis);
    let round = GroundShape::point(10.0);
    assert!(over(round, at(15.9, 0.0), Vec2::RIGHT));
    assert!(
        !over(round, at(16.0, 0.0), Vec2::RIGHT),
        "touching is not reaching over"
    );
    assert!(over(round, at(11.9, 12.0), Vec2::RIGHT));
    assert!(
        !over(round, at(12.1, 12.0), Vec2::RIGHT),
        "past a corner, to the corner"
    );
    assert!(over(GroundShape::point(1.0), Vec2::ZERO, Vec2::RIGHT));
    let long = GroundShape::segment(40.0, 5.0);
    assert!(over(long, at(0.0, 8.0), Vec2::RIGHT) && !over(long, at(0.0, 10.0), Vec2::RIGHT));
    assert!(
        over(long, Vec2::ZERO, Vec2::DOWN),
        "lying across it, its ends 36 px off"
    );
    assert!(!over(long, at(0.0, 50.0), Vec2::RIGHT));
    assert!(
        over(long, at(0.0, 48.0), Vec2::DOWN),
        "the way it lies is the way it is asked"
    );
}

/// A band wider than `BAND_RADIUS` is a capsule that keeps the reach asked for; at or under it there is no spine to
/// be a capsule about, so it is a point.
#[test]
fn a_band_is_a_capsule_or_a_point_of_the_reach_asked() {
    let wide = GroundShape::band(60.0);
    assert!(wide.spine_half_length() > 0.0 && close(wide.reach(), 60.0));
    for reach in [20.0, BAND_RADIUS] {
        let narrow = GroundShape::band(reach);
        assert!(narrow.spine_half_length() <= 0.0 && close(narrow.reach(), reach));
    }
}

/// A body 100 by 80 px at the middle of a tile of 44 by 48 px covers the three tiles of its row; on the even grid the
/// same body names others, so the grid handed in is the one that counts.
#[test]
fn a_shape_covers_the_tiles_of_the_grid_it_is_handed() {
    let uneven = TileGrid::new(
        &TileAxis::new(&[40, 40, 44, 40, 44, 40, 40, 32]),
        &TileAxis::new(&[36, 36, 48, 48, 36, 36, 32]),
    );
    let shape = GroundShape::rect(at(50.0, 40.0));
    let middle = uneven.middle_of(Cell::new(2, 3));
    let mut found = shape.tiles_under(&uneven, middle, Vec2::RIGHT);
    found.sort();
    assert_eq!(found, [Cell::new(1, 3), Cell::new(2, 3), Cell::new(3, 3)]);
    let mut even = shape.tiles_under(&TileGrid::even(), middle, Vec2::RIGHT);
    even.sort();
    assert_ne!(even, found);
}

/// Standing still, a field's distance is the plain distance to the body: the circle round a point.
#[test]
fn a_standing_points_field_is_a_circle() {
    let shape = GroundShape::point(9.0);
    for off in [at(30.0, 0.0), at(0.0, -50.0), at(12.0, 40.0)] {
        let d = shape.field_distance(Vec2::ZERO, Vec2::RIGHT, Vec2::ZERO, off);
        assert!(close(d, off.length()), "{off:?}: {d}");
    }
}

#[test]
fn a_standing_segments_field_is_a_capsule() {
    let shape = GroundShape::segment(40.0, 24.0);
    let outer = 90.0;
    let field = |point| shape.field_distance(Vec2::ZERO, Vec2::RIGHT, Vec2::ZERO, point);
    let along = at(shape.spine_half_length() + outer, 0.0);
    assert!(
        close(field(along), outer),
        "half_length + outer from the centre along it"
    );
    assert!(
        close(field(at(0.0, outer)), outer),
        "no half_length added across its middle"
    );
}

/// Moving, the field grows forward: the resting width is kept abeam, `Field::scale(e)` times as far ahead and
/// `1 / (1 + e)` behind.
#[test]
fn a_moving_points_field_is_an_ellipse() {
    let speed = 130.0;
    let e = field::eccentricity(speed);
    let velocity = at(speed, 0.0);
    let outer = 100.0;
    let level = |point| GroundShape::eccentric_distance(Vec2::ZERO, velocity, point);
    let ahead = outer * field::scale(e);
    let behind = outer / (1.0 + e);
    assert!(close(level(at(ahead, 0.0)), outer));
    assert!(close(level(at(-behind, 0.0)), outer));
    assert!(
        close(level(at(0.0, outer)), outer),
        "the width is the resting disc's"
    );
    assert!(behind < outer && outer < ahead);
}

#[test]
fn abeam_the_width_is_the_resting_radius_at_every_speed() {
    let outer = 120.0;
    for speed in [0.0, 40.0, 130.0, 165.0, 240.0, 500.0] {
        let d = GroundShape::eccentric_distance(Vec2::ZERO, at(speed, 0.0), at(0.0, outer));
        assert!(close(d, outer), "{speed}: {d}");
    }
}

#[test]
fn the_reach_ahead_only_grows_with_speed() {
    let outer = 120.0;
    let mut previous = outer;
    for speed in [0.0, 50.0, 100.0, 130.0, 165.0, 240.0, 390.0, 500.0] {
        let ahead = outer * field::scale(field::eccentricity(speed));
        assert!(
            ahead >= previous - 0.001,
            "{speed}: {ahead} after {previous}"
        );
        previous = ahead;
    }
    assert!(previous > outer);
}

#[test]
fn a_standing_emitter_is_a_disc() {
    let point = at(37.0, -14.0);
    let d = GroundShape::eccentric_distance(Vec2::ZERO, Vec2::ZERO, point);
    assert!(close(d, point.length()));
}

#[test]
fn the_same_distance_costs_more_ahead_than_behind() {
    let velocity = at(150.0, 0.0);
    let level = |x| GroundShape::eccentric_distance(Vec2::ZERO, velocity, at(x, 0.0));
    assert!(level(80.0) < level(-80.0));
}

/// The box round an outline.
fn bounds(points: &[Vec2]) -> Rect {
    points
        .iter()
        .fold(Rect::at(points[0], Vec2::ZERO), |rect, point| {
            rect.expand(*point)
        })
}

/// A car seen side on casts one oval under each wheel pair, on its picture's ground line, and nothing above it
/// (minty-hedgehog 1: a car's shadow only where its wheels would be, never above its roof).
#[test]
fn a_side_on_car_casts_one_oval_per_wheel_pair() {
    let shape = GroundShape::segment(11.0, 15.0);
    let line = 14.0;
    let outlines = shape.paired_shadow_outlines(Vec2::ZERO, Vec2::RIGHT, line);
    assert_eq!(outlines.len(), 2);
    let (rear, front) = (bounds(&outlines[0]), bounds(&outlines[1]));
    let half = shape.spine_half_length();
    assert!(rear.center().distance_to(at(-half, line)) < 0.01);
    assert!(front.center().distance_to(at(half, line)) < 0.01);
    assert!(rear.end().x() < front.position.x(), "the ovals do not meet");
    let width = GroundShape::point(shape.rounding_radius());
    let point = bounds(&width.shadow_outline(at(0.0, line), Vec2::RIGHT));
    assert!(rear.position.y().min(front.position.y()) >= point.position.y() - 0.01);
}

/// End on, the far pair lies behind the near one, nearer than the ground's own distance between them since the
/// pictures foreshorten what lies behind, and each oval spans the car's whole width.
#[test]
fn an_end_on_car_lays_its_far_pair_behind_the_near_one() {
    let shape = GroundShape::segment(11.0, 15.0);
    let line = 26.0;
    let outlines = shape.paired_shadow_outlines(Vec2::ZERO, Vec2::DOWN, line);
    assert_eq!(outlines.len(), 2);
    let (far, near) = (bounds(&outlines[0]), bounds(&outlines[1]));
    assert!(near.center().distance_to(at(0.0, line)) < 0.01);
    let behind = near.center().y() - far.center().y();
    assert!(
        behind > 0.0 && behind < 2.0 * shape.spine_half_length(),
        "{behind}"
    );
    assert!((near.size.x() - 2.0 * shape.rounding_radius()).abs() < 0.5);
}

/// So a parked van's shadow is two patches rather than one disc its width.
#[test]
fn a_point_vehicle_stands_on_two_pairs_inside_its_reach() {
    let shape = GroundShape::point(22.0);
    let outlines = shape.paired_shadow_outlines(Vec2::ZERO, Vec2::RIGHT, 0.0);
    assert_eq!(outlines.len(), 2);
    let (rear, front) = (bounds(&outlines[0]), bounds(&outlines[1]));
    assert!(close(rear.center().x(), -front.center().x()));
    assert!(rear.end().x() < front.position.x());
    assert!(rear.position.x() >= -shape.reach() && front.end().x() <= shape.reach());
}

#[test]
fn a_shape_under_half_a_pixel_casts_no_shadow() {
    assert!(!GroundShape::point(MIN_DRAWN_SHADOW_RADIUS * 0.5).casts_a_shadow());
    assert!(GroundShape::point(MIN_DRAWN_SHADOW_RADIUS).casts_a_shadow());
}

/// A point casts one oval, which the debug view traces and the drawings fill; a capsule and a rect cast none, their
/// shadows being polygons, and a vehicle's polygons are its pair's ovals.
#[test]
fn a_shadow_is_the_ovals_the_picture_is_drawn_into() {
    let ovals = GroundShape::point(12.0).shadow_ovals(at(5.0, 7.0));
    assert_eq!(ovals.len(), 1);
    assert!(ovals[0].center().is_equal_approx(at(5.0, 7.0)));
    assert!(close(ovals[0].size.x(), 24.0));
    assert!(close(
        ovals[0].size.y(),
        f64::from((24.0 * SHADOW_SQUASH) as f32)
    ));
    assert!(GroundShape::point(0.2).shadow_ovals(Vec2::ZERO).is_empty());
    let capsule = GroundShape::segment(11.0, 15.0);
    let rect = GroundShape::rect(at(10.0, 5.0));
    assert!(
        capsule.shadow_ovals(Vec2::ZERO).is_empty() && rect.shadow_ovals(Vec2::ZERO).is_empty()
    );
    let pairs = capsule.paired_shadow_ovals(Vec2::ZERO, Vec2::RIGHT, 4.0);
    let outlines = capsule.paired_shadow_outlines(Vec2::ZERO, Vec2::RIGHT, 4.0);
    assert_eq!((pairs.len(), outlines.len()), (2, 2));
    assert_eq!(outlines[0], GroundShape::oval_outline(pairs[0]));
    assert!(
        rect.paired_shadow_ovals(Vec2::ZERO, Vec2::RIGHT, 0.0)
            .is_empty()
    );
}
