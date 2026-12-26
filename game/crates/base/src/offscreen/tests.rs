use super::*;

#[test]
fn the_view_is_nearest_straight_up_or_down() {
    assert_eq!(boundary(Vec2::new(0.0, 1.0)), min_boundary());
    assert!(boundary(Vec2::new(1.0, 0.0)) > min_boundary());
    assert_eq!(boundary(Vec2::ZERO), f64::INFINITY);
    assert_eq!(lead(Vec2::new(0.0, -1.0), 100.0, 0.5), min_lead(100.0, 0.5));
}
