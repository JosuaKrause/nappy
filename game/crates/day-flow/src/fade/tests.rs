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
