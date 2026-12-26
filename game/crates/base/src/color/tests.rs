use super::*;

#[test]
fn darkening_and_lerping_leave_how_solid_it_is() {
    let half = Color::with_alpha(1.0, 0.5, 0.25, 0.5);
    assert_eq!(half.darkened(0.5), Color::with_alpha(0.5, 0.25, 0.125, 0.5));
    assert_eq!(half.lerp(half, 0.7), half);
    assert_eq!(
        Color::BLACK.lerp(Color::WHITE, 0.25),
        Color::new(0.25, 0.25, 0.25)
    );
}
