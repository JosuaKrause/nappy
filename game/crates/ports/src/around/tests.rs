use super::*;

fn fit(width: f64, height: f64, has_touch: bool) -> ScreenFit {
    ScreenFit::of(Vec2::new(width, height), has_touch)
}

#[test]
fn only_an_upright_window_with_fingers_is_turned() {
    assert!(fit(1008.0, 1824.0, true).is_turned);
    assert!(
        !fit(1008.0, 1824.0, false).is_turned,
        "a narrow window on a desk"
    );
    assert!(!fit(1824.0, 1008.0, true).is_turned);
    assert!(!fit(900.0, 900.0, true).is_turned);
}

#[test]
fn the_box_is_as_large_as_fits_and_lies_in_the_middle() {
    let on = fit(2400.0, 1080.0, true).on_the_window();
    assert_eq!(on, Rect::new(240.0, 0.0, 1920.0, 1080.0));
    let on = fit(1024.0, 768.0, false).on_the_window();
    assert_eq!(on, Rect::new(0.0, 96.0, 1024.0, 576.0));
}

#[test]
fn the_corners_of_what_is_drawn_are_the_corners_of_the_box() {
    for (width, height) in [(2400.0, 1080.0), (1008.0, 1824.0), (333.0, 777.0)] {
        let fit = fit(width, height, true);
        let on = fit.on_the_window();
        assert!(fit.to_presented(on.position).length() < 0.01);
        assert!(fit.to_presented(on.end()).distance_to(fit.presented()) < 0.01);
    }
}

#[test]
fn a_window_without_a_size_has_no_place_on_it() {
    let fit = fit(0.0, 0.0, true);
    assert_eq!(fit.on_the_window(), Rect::default());
    assert_eq!(fit.to_presented(Vec2::new(5.0, 5.0)), Vec2::ZERO);
}
