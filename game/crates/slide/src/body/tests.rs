//! A circle against each shape: whether it touches, and which way out is.

use super::*;

const EAST: Vec2 = Vec2::new(1.0, 0.0);

fn solid(axis: Vec2, shape: SolidShape) -> Solid {
    Solid {
        at: Vec2::new(100.0, 50.0),
        axis,
        shape,
        of: SolidOf::City,
    }
}

fn touches(solid: &Solid, off: Vec2, radius: f64) -> bool {
    Body::of(solid).is_touched(solid.at + off, radius, Vec2::ZERO)
}

#[test]
fn a_box_is_touched_by_its_sides_and_not_past_its_corner() {
    let it = solid(EAST, SolidShape::Rectangle(Vec2::new(20.0, 10.0)));
    assert!(touches(&it, Vec2::new(0.0, 14.9), 5.0));
    assert!(!touches(&it, Vec2::new(0.0, 15.1), 5.0));
    // 4 px past the corner both ways is 5.66 px from it.
    assert!(!touches(&it, Vec2::new(24.0, 14.0), 5.0));
    assert!(touches(&it, Vec2::new(23.0, 13.0), 5.0));
}

#[test]
fn a_box_is_turned_by_its_axis() {
    let it = solid(
        Vec2::new(0.0, 1.0),
        SolidShape::Rectangle(Vec2::new(20.0, 10.0)),
    );
    assert!(touches(&it, Vec2::new(0.0, 24.0), 5.0));
    assert!(!touches(&it, Vec2::new(16.0, 0.0), 5.0));
}

#[test]
fn a_pole_is_long_along_its_axis_and_round_at_its_ends() {
    let it = solid(EAST, SolidShape::Capsule(20.0, 4.0));
    assert!(touches(&it, Vec2::new(28.0, 0.0), 5.0));
    assert!(touches(&it, Vec2::new(10.0, 8.9), 5.0));
    assert!(!touches(&it, Vec2::new(10.0, 9.1), 5.0));
    assert!(!touches(&it, Vec2::new(27.0, 7.0), 5.0));
}

#[test]
fn the_way_of_a_circle_is_asked_as_a_whole() {
    let it = solid(EAST, SolidShape::Disc(3.0));
    let body = Body::of(&it);
    let (before, over) = (it.at - EAST * 30.0, EAST * 60.0);
    assert!(!body.is_touched(before, 5.0, Vec2::ZERO));
    assert!(body.is_touched(before, 5.0, over));
    assert!(!body.is_touched(before + Vec2::new(0.0, 8.5), 5.0, over));
}

#[test]
fn the_way_out_is_straight_off_the_side_whichever_way_round_an_outline_is_listed() {
    let corners = [(-20.0, -10.0), (20.0, -10.0), (20.0, 10.0), (-20.0, 10.0)];
    let mut listed: Vec<Vec2> = corners.map(|(x, y)| Vec2::new(x, y)).to_vec();
    for _ in 0..2 {
        let it = solid(EAST, SolidShape::Outline(listed.clone()));
        let at = it.at + Vec2::new(7.0, 13.0);
        let contact = Body::of(&it).contact(at, 5.0, 0.0).expect("they touch");
        assert!((contact.edge - Vec2::new(107.0, 60.0)).length() < 0.001);
        assert!((contact.inside - Vec2::new(107.0, 58.0)).length() < 0.001);
        listed.reverse();
    }
}
