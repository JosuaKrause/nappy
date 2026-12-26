use super::*;
use crate::floats::deg_to_rad;

fn at(degrees: f64) -> Vec2 {
    Vec2::from_angle(deg_to_rad(degrees))
}

#[test]
fn a_facing_holds_five_degrees_past_its_sector() {
    assert_eq!(nearest(at(12.0)), 1);
    assert_eq!(update(0, at(16.0)), 0);
    assert_eq!(update(0, at(17.0)), 1);
    assert_eq!(nearest(at(-22.5)), 15);
    assert_eq!(WAYS.len(), 16);
}
