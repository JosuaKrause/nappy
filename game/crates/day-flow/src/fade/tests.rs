use super::*;

#[test]
fn it_goes_black_once_and_then_comes_up_through_morning_colors() {
    let mut clock = MorningFadeClock::default();
    assert_eq!(clock.cover().a, 0.0);
    assert!(!clock.advance(0.2));
    assert_eq!(clock.cover(), BLACK.faded_to(0.5));
    assert!(clock.advance(0.3), "black");
    assert_eq!(
        clock.cover(),
        BLACK.faded_to(1.0),
        "the overshoot is not carried"
    );
    assert!(!clock.advance(0.6));
    assert_eq!(clock.cover(), MORNING.faded_to(0.5));
    assert!(!clock.advance(0.6));
    assert!(clock.is_done() && clock.cover().a == 0.0);
}

#[test]
fn a_skip_lands_on_the_normal_picture_only_once_the_park_is_under_it() {
    let mut clock = MorningFadeClock::default();
    clock.skip();
    assert!(!clock.is_done());
    clock.advance(1.0);
    clock.skip();
    assert!(clock.is_done());
}

#[test]
fn it_lies_over_the_whole_screen_until_it_is_done() {
    let screen = Rect::new(0.0, 0.0, 1280.0, 720.0);
    let mut list = DrawList::default();
    let mut fade = MorningFade::default();
    fade.draw(screen, &mut list);
    assert_eq!(list.drawn().len(), 1);
    fade.0.advance(1.0);
    fade.0.skip();
    let mut list = DrawList::default();
    fade.draw(screen, &mut list);
    assert_eq!(list.drawn().len(), 0);
}

#[test]
fn the_park_comes_up_evenly_over_its_time_with_no_jump() {
    let mut clock = MorningFadeClock::default();
    clock.advance(OUT_SECONDS);
    let step = 0.05;
    let mut last = clock.cover().a;
    let mut taken = 0.0;
    while !clock.is_done() {
        clock.advance(step);
        taken += step;
        let now = clock.cover().a;
        assert!(now < last && f64::from(last - now) <= step / IN_SECONDS + 1e-6);
        last = now;
    }
    assert!((taken - IN_SECONDS).abs() < 2.0 * step);
}
