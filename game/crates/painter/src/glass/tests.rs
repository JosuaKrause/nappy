use super::{Glass, Onto};
use base::{Rect, Vec2, screen};

fn glass(area: Rect, is_turned: bool) -> Glass {
    Glass {
        width: 2000,
        height: 2000,
        area,
        is_turned,
    }
}

#[test]
fn the_view_fills_the_games_part_of_the_canvas() {
    let onto = Onto::of(
        &glass(Rect::new(100.0, 50.0, 1280.0, 720.0), false),
        Rect::new(1000.0, 500.0, 640.0, 360.0),
    );
    assert_eq!(onto.place(Vec2::new(1000.0, 500.0)), [100.0, 50.0]);
    assert_eq!(onto.place(Vec2::new(1010.0, 520.0)), [120.0, 90.0]);
    assert_eq!(onto.place(Vec2::new(1640.0, 860.0)), [1380.0, 770.0]);
}

/// Laid with its right edge at the foot, as `screen::to_design_space` takes a touch back.
#[test]
fn on_a_phone_held_upright_a_touch_finds_what_is_drawn_there() {
    let onto = Onto::screen(&glass(Rect::new(0.0, 0.0, 720.0, 1280.0), true));
    for drawn in [Vec2::ZERO, Vec2::new(1280.0, 0.0), Vec2::new(300.0, 500.0)] {
        let [x, y] = onto.place(drawn);
        let touched = screen::to_design_space(Vec2 { x, y }, true);
        assert!(touched.distance_to(drawn) < 0.001, "{drawn:?} {touched:?}");
    }
}

#[test]
fn a_view_far_from_the_maps_corner_is_turned_about_nothing_but_itself() {
    let area = Rect::new(10.0, 20.0, 360.0, 640.0);
    let onto = Onto::of(&glass(area, true), Rect::new(1000.0, 500.0, 640.0, 360.0));
    assert_eq!(onto.place(Vec2::new(1000.0, 500.0)), [370.0, 20.0]);
    assert_eq!(onto.place(Vec2::new(1640.0, 860.0)), [10.0, 660.0]);
}
