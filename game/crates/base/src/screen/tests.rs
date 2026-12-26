use super::*;

#[test]
fn only_a_touch_device_held_upright_turns() {
    assert!(wants_rotation(Vec2::new(720.0, 1280.0), true));
    assert!(!wants_rotation(Vec2::new(720.0, 1280.0), false));
    assert!(!wants_rotation(Vec2::new(1280.0, 720.0), true));
}

#[test]
fn a_press_on_the_turned_screen_lands_where_it_was_drawn() {
    let near = |a: Vec2, b: Vec2| a.distance_to(b) < 0.01;
    assert_eq!(
        to_design_space(Vec2::new(10.0, 20.0), false),
        Vec2::new(10.0, 20.0)
    );
    assert!(near(
        to_design_space(ROTATED_SIZE * 0.5, true),
        DESIGN_SIZE * 0.5
    ));
    assert!(near(
        to_design_space(Vec2::new(720.0, 0.0), true),
        Vec2::ZERO
    ));
}

#[test]
fn a_button_catches_five_percent_past_its_paint() {
    assert!(contains(Vec2::new(104.9, 0.0), Vec2::ZERO, 100.0));
    assert!(!contains(Vec2::new(105.1, 0.0), Vec2::ZERO, 100.0));
    let drawn = Rect::at(Vec2::ZERO, Vec2::new(100.0, 40.0));
    assert_eq!(margin_rect(drawn).center(), drawn.center());
}
