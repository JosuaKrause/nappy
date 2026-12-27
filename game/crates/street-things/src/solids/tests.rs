//! What of the street's things is solid near her.

use super::*;
use crate::StreetThings;

#[test]
fn a_body_is_told_where_it_reaches_in_the_order_it_was_stood() {
    let mut things = StreetThings::default();
    for x in [0.0, 100.0, 40.0] {
        things.solids.push(Body::new(
            Vec2::new(x, 0.0),
            SolidShape::Disc(5.0),
            SolidOf::StreetThing,
        ));
    }
    let mut out = Vec::new();
    things.solid_within(Rect::new(-10.0, -10.0, 56.0, 20.0), &mut out);
    let at: Vec<f64> = out.iter().map(|solid| solid.at.x()).collect();
    assert_eq!(at, [0.0, 40.0]);
}

/// A body is told to whoever asks a box it reaches into, by as little as its last px on any side, and to nobody who only
/// asks up to it: each shape by its own size.
#[test]
fn each_shape_of_a_body_reaches_as_far_as_it_is_wide() {
    let at = Vec2::new(100.0, 200.0);
    let corners = vec![
        Vec2::new(-30.0, 2.0),
        Vec2::new(5.0, -12.0),
        Vec2::new(20.0, 8.0),
    ];
    let shapes = [
        (
            SolidShape::Rectangle(Vec2::new(30.0, 12.0)),
            Vec2::new(30.0, 12.0),
        ),
        (SolidShape::Disc(7.0), Vec2::new(7.0, 7.0)),
        (SolidShape::Capsule(20.0, 6.0), Vec2::new(26.0, 6.0)),
        (SolidShape::Outline(corners), Vec2::new(30.0, 12.0)),
        (
            SolidShape::Ground(base::GroundShape::point(9.0)),
            Vec2::new(9.0, 9.0),
        ),
    ];
    for (shape, half) in shapes {
        let mut things = StreetThings::default();
        things
            .solids
            .push(Body::new(at, shape.clone(), SolidOf::Park));
        let told = |within: Rect| {
            let mut out = Vec::new();
            things.solid_within(within, &mut out);
            // Turned by nothing, at the place it was stood.
            assert!(
                out.iter()
                    .all(|solid| solid.axis == Vec2::RIGHT && solid.at == at)
            );
            out.len()
        };
        let (left, right) = (at.x() - half.x(), at.x() + half.x());
        let (top, bottom) = (at.y() - half.y(), at.y() + half.y());
        for into in [
            Rect::new(left - 4.0, at.y() - 1.0, 5.0, 2.0),
            Rect::new(right - 1.0, at.y() - 1.0, 5.0, 2.0),
            Rect::new(at.x() - 1.0, top - 4.0, 2.0, 5.0),
            Rect::new(at.x() - 1.0, bottom - 1.0, 2.0, 5.0),
        ] {
            assert_eq!(told(into), 1, "{shape:?} {into:?}");
        }
        for up_to in [
            Rect::new(left - 5.0, at.y() - 1.0, 5.0, 2.0),
            Rect::new(right, at.y() - 1.0, 5.0, 2.0),
            Rect::new(at.x() - 1.0, top - 5.0, 2.0, 5.0),
            Rect::new(at.x() - 1.0, bottom, 2.0, 5.0),
        ] {
            assert_eq!(told(up_to), 0, "{shape:?} {up_to:?}");
        }
    }
}
