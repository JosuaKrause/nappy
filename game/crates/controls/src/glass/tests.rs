use super::*;

fn near(one: Vec2, other: Vec2) -> bool {
    one.distance_to(other) < 0.01
}

#[test]
fn what_the_camera_looks_at_is_in_the_middle_of_the_screen() {
    let at = Vec2::new(3000.0, 1700.0);
    assert!(near(
        Glass::of_a_camera(at, 2.0, false).seen(at),
        DESIGN_SIZE * 0.5
    ));
    assert!(near(
        Glass::of_a_camera(at, 2.0, true).seen(at),
        ROTATED_SIZE * 0.5
    ));
}

#[test]
fn a_place_goes_there_and_back() {
    for is_turned in [false, true] {
        let glass = Glass::of_a_camera(Vec2::new(812.0, 455.0), 2.0, is_turned);
        let at = Vec2::new(700.0, 500.0);
        assert!(near(glass.on_the_ground(glass.seen(at)), at));
    }
}

#[test]
fn the_world_turns_the_same_way_as_the_layout() {
    // A px to the right of her goes down on a phone held upright, for the ground and for the buttons alike.
    let glass = Glass::of_a_camera(Vec2::ZERO, 1.0, true);
    let ground = glass.seen(Vec2::RIGHT) - glass.seen(Vec2::ZERO);
    let layout = to_presented(Vec2::RIGHT, true) - to_presented(Vec2::ZERO, true);
    assert!(near(ground, Vec2::DOWN) && near(layout, Vec2::DOWN));
}

#[test]
fn the_layouts_place_is_found_again_from_where_it_is_presented() {
    let at = Vec2::new(1218.0, 62.0);
    for is_turned in [false, true] {
        let there = to_presented(at, is_turned);
        assert!(near(base::screen::to_design_space(there, is_turned), at));
    }
}
