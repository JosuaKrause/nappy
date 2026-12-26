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
