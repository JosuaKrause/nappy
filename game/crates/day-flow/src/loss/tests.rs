use super::*;

const SCREEN: Vec2 = Vec2::new(1280.0, 720.0);

fn framing(cause: Option<Vec2>) -> LossFraming {
    LossFraming {
        drawn: LossView {
            center: Vec2::new(0.0, 0.0),
            zoom: 1.0,
        },
        turned: 0.0,
        view_size: SCREEN,
        her: Vec2::new(0.0, 0.0),
        cause,
        words_end: 0.0,
    }
}

#[test]
fn a_cause_beside_her_is_closed_in_on_and_a_far_one_never_zooms_out() {
    assert_eq!(aim(&framing(None)).zoom, 1.25);
    assert_eq!(aim(&framing(Some(Vec2::new(10.0, 0.0)))).zoom, 1.25);
    let far = aim(&framing(Some(Vec2::new(5000.0, 0.0))));
    assert_eq!(far.zoom, 1.0);
    // She stays inside the margin: half the screen less 90.
    assert_eq!(far.center, Vec2::new(550.0, 0.0));
    let near = aim(&framing(Some(Vec2::new(100.0, -60.0))));
    assert_eq!(near.center, Vec2::new(50.0, -30.0));
}

#[test]
fn with_no_cause_she_stands_below_the_sentence() {
    let mut told = framing(None);
    told.words_end = 350.0;
    let cleared = aim(&told);
    let wanted = 350.0 + 12.0 - f64::from(CLOUD.position.y) * 1.25 - 360.0;
    assert_eq!(cleared.center, Vec2::new(0.0, -wanted / 1.25));
    told.words_end = 5000.0;
    assert_eq!(aim(&told).center, Vec2::new(0.0, -270.0 / 1.25));
    told.words_end = 1.0;
    assert_eq!(aim(&told).center, Vec2::new(0.0, 0.0));
    // With a cause the sentence moves nothing.
    let cause = Some(Vec2::new(0.0, 100.0));
    let mut told = framing(cause);
    told.words_end = 350.0;
    assert_eq!(aim(&told), aim(&framing(cause)));
}

#[test]
fn it_flashes_once_stands_eases_holds_and_gives_her_mark_back() {
    let mut orders = Vec::new();
    let mut hold = LossHold::begin(framing(Some(Vec2::new(100.0, 0.0))), &mut orders);
    assert_eq!(orders, [HerOrder::MuteAlert(true)]);
    orders.clear();
    assert_eq!((hold.flash(), hold.shows_the_words()), (0.6, false));
    assert!(!hold.step(0.3, &mut orders));
    assert_eq!((hold.flash(), hold.shows_the_words()), (0.0, true));
    assert_eq!(hold.view().center, Vec2::new(0.0, 0.0), "still");
    assert!(!hold.step(1.0, &mut orders));
    assert_eq!(hold.view().center, Vec2::new(50.0, 0.0));
    assert_eq!((hold.view().zoom, hold.vignette()), (1.25, 0.85));
    assert!(!hold.step(1.2, &mut orders));
    assert!(hold.step(0.1, &mut orders), "2.55 s");
    assert_eq!(orders, [HerOrder::MuteAlert(false)]);
    assert!(!hold.is_running() && !hold.step(1.0, &mut orders));
    assert_eq!(hold.view().center, Vec2::new(50.0, 0.0), "the view is kept");
}

#[test]
fn a_picture_between_two_steps_shows_the_middle_gliding() {
    let framing = framing(Some(Vec2::new(100.0, 0.0)));
    let mut hold = LossHold::begin(framing, &mut Vec::new());
    assert_eq!(hold.drawn_from(0.5), framing.drawn);
    hold.step(0.3, &mut Vec::new());
    hold.step(1.0, &mut Vec::new());
    let seen = [0.0, 0.5, 1.0].map(|between| hold.drawn_from(between));
    assert_eq!(seen.map(|view| view.center.x()), [0.0, 25.0, 50.0]);
    assert_eq!(seen.map(|view| view.zoom), [1.25; 3]);
    hold.step(0.1, &mut Vec::new());
    assert_eq!(hold.drawn_from(0.0), hold.view(), "it stands");
    hold.turn(0.0, framing.view_size);
    assert_eq!(hold.drawn_from(0.0), hold.view(), "a turn is a cut");
}

#[test]
fn a_turned_screen_is_framed_again_without_a_jump() {
    let mut hold = LossHold::begin(framing(Some(Vec2::new(400.0, 0.0))), &mut Vec::new());
    hold.step(0.7, &mut Vec::new());
    let before = hold.view();
    hold.turn(0.0, Vec2::new(720.0, 1280.0));
    assert!(before.center.distance_to(hold.view().center) < 0.01);
    assert!((before.zoom - hold.view().zoom).abs() < 1e-5);
}

#[test]
fn it_draws_the_grey_and_the_flash_while_it_runs() {
    let view = Rect::new(0.0, 0.0, 100.0, 100.0);
    let mut hold = LossHold::begin(framing(None), &mut Vec::new());
    let mut list = DrawList::default();
    hold.draw(view, view, &mut list);
    assert_eq!(list.drawn().len(), 2);
    hold.step(1.0, &mut Vec::new());
    let mut list = DrawList::default();
    hold.draw(view, view, &mut list);
    assert_eq!(list.drawn().len(), 1);
    hold.step(2.0, &mut Vec::new());
    let mut list = DrawList::default();
    hold.draw(view, view, &mut list);
    assert_eq!(list.drawn().len(), 0);
}

#[test]
fn where_both_fit_they_stand_in_the_clear_middle_and_the_nearer_the_closer() {
    let mut told = framing(Some(Vec2::new(0.0, 220.0)));
    told.drawn.zoom = 1.0;
    let near = aim(&told);
    told.cause = Some(Vec2::new(0.0, 225.0));
    let farther = aim(&told);
    assert!(near.zoom > farther.zoom && farther.zoom >= 1.0);
    // Half the way apart, on screen, is inside the clear middle: 35 % of half the screen's height.
    let half = 225.0 * 0.5 * farther.zoom;
    assert!(half <= 360.0 * 0.35 + 1e-3, "{half}");
}

#[test]
fn a_cause_out_of_reach_keeps_her_own_zoom_at_any_zoom() {
    let mut told = framing(Some(Vec2::new(0.0, 5000.0)));
    told.drawn.zoom = 3.0;
    let view = aim(&told);
    assert_eq!(view.zoom, 3.0);
    // Toward the cause, with her inside the margin: half the screen less 90, at this zoom.
    assert_eq!(view.center, Vec2::new(0.0, 90.0));
}

#[test]
fn a_turned_view_is_framed_along_its_own_axes() {
    let mut told = framing(Some(Vec2::new(5000.0, 0.0)));
    told.view_size = Vec2::new(720.0, 1280.0);
    told.turned = std::f64::consts::FRAC_PI_2;
    let view = aim(&told);
    // The world is turned a quarter: its x axis lies along the screen's long side.
    assert!((view.center.x() - 550.0).abs() < 1e-3, "{:?}", view.center);
}

#[test]
fn the_corners_darken_with_the_ease_and_not_before() {
    let mut hold = LossHold::begin(framing(None), &mut Vec::new());
    hold.step(0.3, &mut Vec::new());
    assert_eq!(hold.vignette(), 0.0);
    hold.step(0.4, &mut Vec::new());
    assert!(hold.vignette() > 0.0 && hold.vignette() < 0.85);
    hold.step(0.4, &mut Vec::new());
    assert_eq!(hold.vignette(), 0.85);
}

#[test]
fn a_turned_screen_is_framed_by_its_new_size_and_angle() {
    let mut told = framing(Some(Vec2::new(0.0, 225.0)));
    let straight = aim(&told);
    told.turned = std::f64::consts::FRAC_PI_2;
    let turned = aim(&told);
    assert!(
        straight.zoom < 1.2 && turned.zoom == 1.25,
        "{straight:?} {turned:?}"
    );
    let mut hold = LossHold::begin(framing(Some(Vec2::new(0.0, 225.0))), &mut Vec::new());
    hold.turn(told.turned, SCREEN);
    hold.step(2.0, &mut Vec::new());
    assert_eq!(hold.view().zoom, 1.25);
    let mut hold = LossHold::begin(framing(Some(Vec2::new(0.0, 225.0))), &mut Vec::new());
    hold.turn(0.0, Vec2::new(720.0, 1280.0));
    hold.step(2.0, &mut Vec::new());
    assert_eq!(hold.view().zoom, 1.25, "the long side has the room");
}
