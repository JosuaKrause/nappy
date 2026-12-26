use super::*;

/// 0.1 has no exact 32-bit form, so a sum kept in 64 bits would read otherwise.
#[test]
fn a_place_is_narrowed_at_every_step() {
    let place = Vec2::new(0.1, 0.0) * 3.0;
    assert_eq!(place.x(), f64::from(0.1_f32 * 3.0_f32));
    assert_ne!(place.x(), 0.1 * 3.0);
}
