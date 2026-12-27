use super::*;
use paint::FakePictures;

const FINGER: Pointer = Pointer::Finger(0);
const THUMB: Pointer = Pointer::Finger(1);

/// Controls of a running game, with her in the middle of the screen.
struct Play {
    controls: Controls,
    now: Now,
    ground: GroundRule,
}

impl Play {
    fn new(mode: Mode, side: Side) -> Self {
        let pictures = FakePictures(vec![
            (PAUSE_PICTURE.to_owned(), Vec2::new(128.0, 128.0)),
            (RUN_PICTURE.to_owned(), Vec2::new(128.0, 128.0)),
        ]);
        let mut controls = Controls::new(true, &pictures);
        controls.set_mode(mode, side);
        controls.match_the_pause(false);
        let her = Vec2::new(2000.0, 1000.0);
        let now = Now {
            is_stopped: false,
            milliseconds: 1000.0,
            picture: 1,
            her: Some(her),
            glass: Glass::of_a_camera(her, 2.0, false),
        };
        Self {
            controls,
            now,
            ground: GroundRule::shipped(),
        }
    }

    fn take(&mut self, input: ScreenInput) -> Option<Asked> {
        self.controls.take(input, true, &self.now, &self.ground)
    }
    fn down(&mut self, who: Pointer, at: Vec2) {
        assert_eq!(self.take(ScreenInput::Down(who, at)), None);
    }
    fn key(&mut self, key: Key, is_down: bool) {
        self.take(ScreenInput::Key {
            key,
            is_down,
            is_repeat: false,
            has_modifier: false,
        });
    }
    fn keys(&self) -> HerKeys {
        self.controls.her_keys(&self.ground)
    }
    fn stop(&mut self, is_stopped: bool) {
        self.now.is_stopped = is_stopped;
        self.controls.match_the_pause(is_stopped);
    }
    fn walks(&self, way: Vec2) -> bool {
        self.keys().way.normalized().distance_to(way.normalized()) < 1.0e-3
    }
    fn stands(&self) -> bool {
        self.keys().way == Vec2::ZERO
    }
    /// Where she is seen.
    fn on_her(&self) -> Vec2 {
        self.now.glass.seen(self.now.her.expect("she is there"))
    }
    fn drawn(&self) -> Vec<Drawn> {
        let mut list = DrawList::default();
        self.controls.draw(None, &self.ground, 1.0, &mut list);
        list.drawn().to_vec()
    }
}

fn joystick() -> Play {
    Play::new(Mode::Joystick, Side::Left)
}

fn tap() -> Play {
    Play::new(Mode::Tap, Side::Left)
}

#[test]
fn a_press_walks_her_where_it_points_and_goes_on_without_the_finger() {
    let mut play = joystick();
    let way = Vec2::new(30.0, -40.0);
    play.down(FINGER, FOCUS_LEFT + way);
    assert!(play.walks(way));
    play.take(ScreenInput::Up(FINGER, FOCUS_LEFT + way));
    assert!(play.walks(way) && !play.keys().runs);
}

#[test]
fn the_tap_points_from_her_and_not_from_the_ring() {
    let mut play = tap();
    let at = play.on_her() + Vec2::new(-200.0, 0.0);
    play.down(FINGER, at);
    assert!(play.walks(Vec2::LEFT));
}

#[test]
fn a_press_on_her_body_stops_her_and_one_below_her_feet_steers() {
    let mut play = tap();
    let feet = play.on_her();
    play.down(FINGER, feet + Vec2::new(300.0, 0.0));
    play.down(FINGER, feet - Vec2::new(0.0, TAP_STOP_LIFT * 2.0));
    assert!(play.stands());
    play.down(FINGER, feet + Vec2::new(0.0, 20.0));
    assert!(play.walks(Vec2::DOWN));
    play.down(FINGER, feet);
    assert!(play.stands(), "the very px of her feet points nowhere");
}

#[test]
fn the_joystick_does_not_stop_her_by_a_press_on_her() {
    let mut play = joystick();
    let at = play.on_her() - Vec2::new(0.0, TAP_STOP_LIFT * 2.0);
    play.down(FINGER, at);
    assert!(!play.stands());
}

#[test]
fn every_press_is_a_whole_way_however_near_the_middle() {
    for far in [17.0, 40.0, 200.0] {
        let mut play = joystick();
        play.down(FINGER, FOCUS_LEFT + Vec2::new(far, 0.0));
        assert!((play.keys().way.length() - 1.0).abs() < 1.0e-6);
    }
}

#[test]
fn the_dead_zone_stops_her_and_a_drag_out_of_it_steers_again() {
    let mut play = joystick();
    play.down(FINGER, FOCUS_LEFT + Vec2::new(DEAD_ZONE_RADIUS, 0.0));
    assert!(play.stands());
    play.take(ScreenInput::Moved(
        FINGER,
        FOCUS_LEFT + Vec2::new(0.0, 30.0),
    ));
    assert!(play.walks(Vec2::DOWN));
    play.take(ScreenInput::Moved(FINGER, FOCUS_LEFT));
    assert!(play.stands());
}

#[test]
fn a_swipe_over_the_middle_walks_her_where_it_was_let_go() {
    let mut play = joystick();
    play.down(FINGER, FOCUS_LEFT + Vec2::new(-60.0, 0.0));
    play.take(ScreenInput::Moved(FINGER, FOCUS_LEFT));
    play.take(ScreenInput::Up(FINGER, FOCUS_LEFT + Vec2::new(60.0, 0.0)));
    assert!(play.walks(Vec2::RIGHT));
}

#[test]
fn the_steering_half_reaches_nearer_to_the_run_than_the_middle_and_leaves_its_disc_free() {
    for (steering, side) in [(FOCUS_LEFT, 1.0), (FOCUS_RIGHT, -1.0)] {
        let edge = steering_edge(steering);
        assert!((edge - DESIGN_SIZE.x() / 2.0) * side > 0.0);
        assert!(
            !is_on_the_runs_side(Vec2::new(edge - side * 0.01, 100.0), steering),
            "up to its edge it steers"
        );
        assert!(is_on_the_runs_side(Vec2::new(edge + side, 100.0), steering));
        let run = other_focus(steering);
        assert!(
            (run.x() - edge).abs() > RUN_RADIUS * 1.05,
            "all of the disc is the run's"
        );
        assert!(is_in_the_stop_band(
            Vec2::new(edge - side * (RING_RADIUS - 0.1), 0.0),
            steering
        ));
        assert!(!is_in_the_stop_band(
            Vec2::new(edge - side * (RING_RADIUS + 1.0), 0.0),
            steering
        ));
    }
}

#[test]
fn the_band_stops_her_and_a_drag_past_it_goes_on_steering() {
    let mut play = joystick();
    let edge = steering_edge(FOCUS_LEFT);
    play.down(FINGER, Vec2::new(edge - 10.0, 480.0));
    assert!(play.stands());
    play.take(ScreenInput::Moved(FINGER, Vec2::new(edge + 200.0, 480.0)));
    assert!(play.walks(Vec2::RIGHT) && !play.keys().runs);
}

#[test]
fn the_right_side_steers_when_the_title_chose_it() {
    let mut play = Play::new(Mode::Joystick, Side::Right);
    play.down(FINGER, FOCUS_RIGHT + Vec2::new(0.0, -60.0));
    assert!(play.walks(Vec2::UP));
    play.down(THUMB, FOCUS_LEFT);
    assert!(play.keys().runs && play.walks(Vec2::UP));
}

#[test]
fn the_run_lasts_while_any_finger_is_on_it() {
    let mut play = joystick();
    play.down(FINGER, FOCUS_RIGHT);
    play.down(THUMB, FOCUS_RIGHT + Vec2::new(90.0, 0.0));
    assert!(play.keys().runs && play.stands());
    play.take(ScreenInput::Up(FINGER, Vec2::ZERO));
    assert!(play.keys().runs);
    play.take(ScreenInput::Up(THUMB, Vec2::ZERO));
    assert!(!play.keys().runs);
}

#[test]
fn a_stop_keeps_the_run_that_a_finger_holds() {
    let mut play = joystick();
    play.down(THUMB, FOCUS_RIGHT);
    play.down(FINGER, FOCUS_LEFT);
    assert!(play.stands() && play.keys().runs);
}

#[test]
fn two_quick_presses_near_each_other_run() {
    let at = FOCUS_LEFT + Vec2::new(100.0, 0.0);
    let second = |after: f64, beside: f64| {
        let mut play = joystick();
        play.down(FINGER, at);
        play.now.milliseconds += after;
        play.down(FINGER, at + Vec2::new(beside, 0.0));
        play.keys().runs
    };
    assert!(second(DOUBLE_TAP_SECONDS * 1000.0 - 10.0, 10.0));
    assert!(
        !second(DOUBLE_TAP_SECONDS * 1000.0 + 10.0, 10.0),
        "too late"
    );
    assert!(!second(10.0, DOUBLE_TAP_DISTANCE + 5.0), "too far");
    // The old game's 60 px, written out, since this game is held to it.
    assert!(second(10.0, 60.0));
    assert!(!second(10.0, 61.0));
}

#[test]
fn a_double_press_runs_on_through_its_drag_and_after_a_finger_leaves_the_run() {
    let mut play = joystick();
    let at = FOCUS_LEFT + Vec2::new(100.0, 0.0);
    play.down(FINGER, at);
    play.down(FINGER, at);
    play.take(ScreenInput::Moved(
        FINGER,
        FOCUS_LEFT + Vec2::new(0.0, 90.0),
    ));
    assert!(play.keys().runs && play.walks(Vec2::DOWN));
    play.down(THUMB, FOCUS_RIGHT);
    play.take(ScreenInput::Up(THUMB, FOCUS_RIGHT));
    assert!(play.keys().runs);
}

#[test]
fn the_pause_acts_when_it_is_let_go_over_itself_and_steers_nothing() {
    let mut play = joystick();
    play.down(FINGER, PAUSE_MIDDLE);
    assert!(play.stands() && !play.keys().runs);
    let near = PAUSE_MIDDLE + Vec2::new(0.0, PAUSE_CATCH);
    assert_eq!(play.take(ScreenInput::Up(FINGER, near)), Some(Asked::Pause));
    play.down(FINGER, PAUSE_MIDDLE);
    let beside = PAUSE_MIDDLE + Vec2::new(0.0, PAUSE_CATCH + 1.0);
    assert_eq!(play.take(ScreenInput::Up(FINGER, beside)), None);
}

#[test]
fn the_pause_knows_its_own_finger() {
    let mut play = joystick();
    play.down(FINGER, PAUSE_MIDDLE);
    assert_eq!(play.take(ScreenInput::Up(THUMB, PAUSE_MIDDLE)), None);
    assert_eq!(
        play.take(ScreenInput::Up(FINGER, PAUSE_MIDDLE)),
        Some(Asked::Pause)
    );
}

#[test]
fn the_corner_is_an_ordinary_place_until_the_button_is_there() {
    let mut play = tap();
    play.controls.is_shown = false;
    play.down(FINGER, PAUSE_MIDDLE);
    assert!(!play.stands());
}

#[test]
fn a_catch_is_larger_than_what_is_painted() {
    const { assert!(PAUSE_CATCH >= PAUSE_RADIUS * 1.05) }
}

#[test]
fn on_a_turned_phone_the_same_places_do_the_same() {
    let mut play = joystick();
    play.controls.turn(true);
    play.now.glass = Glass::of_a_camera(play.now.her.expect("she is there"), 2.0, true);
    play.down(
        FINGER,
        to_presented(FOCUS_LEFT + Vec2::new(60.0, 0.0), true),
    );
    assert!(play.walks(Vec2::RIGHT));
    play.down(THUMB, to_presented(PAUSE_MIDDLE, true));
    let up = ScreenInput::Up(THUMB, to_presented(PAUSE_MIDDLE, true));
    assert_eq!(play.take(up), Some(Asked::Pause));
}

#[test]
fn a_mouse_is_a_finger_only_where_there_are_none() {
    let at = FOCUS_LEFT + Vec2::new(60.0, 0.0);
    let mut play = joystick();
    play.down(Pointer::Mouse, at);
    assert!(play.stands(), "the browser makes a click of every tap");
    play.controls.has_touch = false;
    play.down(Pointer::Mouse, at);
    assert!(play.walks(Vec2::RIGHT));
}

#[test]
fn a_stop_of_the_game_lets_go_of_all_and_its_presses_steer_nothing() {
    let mut play = joystick();
    let at = FOCUS_LEFT + Vec2::new(60.0, 0.0);
    play.down(FINGER, at);
    play.down(THUMB, FOCUS_RIGHT);
    play.stop(true);
    assert!(play.stands() && !play.keys().runs);
    play.down(FINGER, at);
    play.stop(false);
    play.take(ScreenInput::Moved(FINGER, at + Vec2::ONE));
    assert!(
        play.stands(),
        "the finger that closed the screen is forgotten"
    );
}

#[test]
fn after_the_pause_she_walks_on_as_before() {
    let mut play = joystick();
    let at = FOCUS_LEFT + Vec2::new(0.0, 60.0);
    play.down(FINGER, at);
    play.down(FINGER, at);
    play.controls.remember_before_the_pause();
    play.stop(true);
    play.stop(false);
    play.controls.go_on_after_the_pause(&play.ground);
    assert!(play.walks(Vec2::DOWN) && play.keys().runs);
}

#[test]
fn a_finger_held_at_her_door_walks_her_as_play_begins() {
    let mut play = joystick();
    play.stop(true);
    play.controls.wait_at_her_door();
    play.down(FINGER, FOCUS_LEFT + Vec2::new(60.0, 0.0));
    play.take(ScreenInput::Moved(
        FINGER,
        FOCUS_LEFT + Vec2::new(-60.0, 0.0),
    ));
    play.now.picture += 5;
    play.stop(false);
    play.controls
        .walk_with_the_held_finger(&play.now, &play.ground);
    assert!(play.walks(Vec2::LEFT), "from where the finger is by then");
}

#[test]
fn a_finger_that_came_one_picture_before_play_began_walks_her() {
    let mut play = joystick();
    play.stop(true);
    play.controls.wait_at_her_door();
    play.down(FINGER, FOCUS_LEFT + Vec2::new(60.0, 0.0));
    play.now.picture += 1;
    play.stop(false);
    play.controls
        .walk_with_the_held_finger(&play.now, &play.ground);
    assert!(play.walks(Vec2::RIGHT));
}

#[test]
fn the_press_that_cuts_the_opening_short_walks_nobody() {
    let mut play = joystick();
    play.stop(true);
    play.controls.wait_at_her_door();
    play.down(FINGER, FOCUS_LEFT + Vec2::new(60.0, 0.0));
    play.stop(false);
    play.controls
        .walk_with_the_held_finger(&play.now, &play.ground);
    assert!(play.stands());
}

#[test]
fn a_key_takes_the_place_of_what_a_finger_locked() {
    let mut play = joystick();
    play.down(FINGER, FOCUS_LEFT + Vec2::new(60.0, 60.0));
    play.key(Key::Left, true);
    assert_eq!(play.keys().way, Vec2::LEFT);
    play.take(ScreenInput::Moved(
        FINGER,
        FOCUS_LEFT + Vec2::new(60.0, 0.0),
    ));
    assert_eq!(play.keys().way, Vec2::LEFT, "the drag is over");
    play.key(Key::Left, false);
    assert!(play.stands());
}

#[test]
fn a_key_is_followed_while_nothing_is_heard_and_a_press_is_not() {
    let mut play = joystick();
    let key = ScreenInput::Key {
        key: Key::Right,
        is_down: true,
        is_repeat: false,
        has_modifier: false,
    };
    let press = ScreenInput::Down(FINGER, FOCUS_LEFT + Vec2::new(0.0, 60.0));
    for input in [key, press] {
        play.controls.take(input, false, &play.now, &play.ground);
    }
    assert_eq!(play.keys().way, Vec2::RIGHT);
}

#[test]
fn a_page_that_lost_the_keyboard_holds_nothing() {
    let mut play = joystick();
    play.key(Key::Up, true);
    play.key(Key::Shift, true);
    play.take(ScreenInput::KeysLost);
    assert!(play.stands() && !play.keys().runs);
}

#[test]
fn out_of_a_gatehouse_she_stands_unless_the_finger_is_still_down() {
    let mut play = joystick();
    let at = FOCUS_LEFT + Vec2::new(60.0, 0.0);
    play.down(FINGER, at);
    play.controls.stand_still_after_the_hold();
    assert!(play.walks(Vec2::RIGHT));
    play.take(ScreenInput::Up(FINGER, at));
    play.controls.stand_still_after_the_hold();
    assert!(play.stands());
}

#[test]
fn another_way_of_steering_lets_go_of_the_run() {
    let mut play = joystick();
    play.down(FINGER, FOCUS_RIGHT);
    play.controls.set_mode(Mode::Joystick, Side::Right);
    assert!(!play.keys().runs);
}

#[test]
fn the_joystick_covers_both_lower_corners_and_the_tap_none() {
    let mut play = joystick();
    let covered = play.controls.now().covered.clone();
    let [left, right] = covered.as_slice() else {
        panic!("two corners: {covered:?}");
    };
    assert!(left.has_point(FOCUS_LEFT) && right.has_point(FOCUS_RIGHT));
    assert_eq!((left.position.x(), right.end().x()), (0.0, DESIGN_SIZE.x()));
    assert_eq!(
        (left.end().y(), right.end().y()),
        (DESIGN_SIZE.y(), DESIGN_SIZE.y())
    );
    assert_eq!(left.end().x(), FOCUS_LEFT.x() + RUN_RADIUS);
    assert!(play.controls.now().is_a_joystick && play.controls.now().is_left_handed);
    play.controls.set_mode(Mode::Joystick, Side::Right);
    assert_eq!(play.controls.now().covered, covered);
    assert!(!play.controls.now().is_left_handed);
    play.controls.set_mode(Mode::Tap, Side::Left);
    assert!(play.controls.now().covered.is_empty());
}

/// Where the last thing drawn, the knob, has its middle.
fn knob(drawn: &[Drawn]) -> Vec2 {
    let Some(Shape::Outline(points)) = drawn.last().map(|last| &last.what) else {
        panic!("a disc is drawn last");
    };
    points.iter().fold(Vec2::ZERO, |sum, at| sum + *at) / points.len() as f64
}

#[test]
fn the_buttons_lie_where_they_are_pressed_and_the_knob_goes_the_way_she_walks() {
    let mut play = joystick();
    let drawn = play.drawn();
    assert_eq!(drawn.len(), 4, "pause, run, the ring and the knob");
    assert!(knob(&drawn).distance_to(FOCUS_LEFT) < 0.01);
    for (thing, middle, radius) in [
        (0, PAUSE_MIDDLE, PAUSE_RADIUS),
        (1, FOCUS_RIGHT, RUN_RADIUS),
    ] {
        let Shape::Picture { on, .. } = drawn[thing].what else {
            panic!("a picture");
        };
        assert!(on.center().distance_to(middle) < 0.01);
        assert!((on.size.x() / 2.0 * PAINTED / PICTURE_HALF - radius).abs() < 0.01);
    }
    play.key(Key::Up, true);
    let up = FOCUS_LEFT - Vec2::new(0.0, KNOB_OFFSET);
    assert!(
        knob(&play.drawn()).distance_to(up) < 0.01,
        "by the keys too"
    );
}

#[test]
fn a_held_button_is_lit_behind_its_picture() {
    let mut play = joystick();
    play.down(FINGER, PAUSE_MIDDLE);
    play.down(THUMB, FOCUS_RIGHT);
    let drawn = play.drawn();
    for lit in [0, 2] {
        assert_eq!(drawn[lit].tint, palette::BUTTON_PRESSED);
        assert_eq!(drawn[lit + 1].tint, Color::WHITE);
    }
}

#[test]
fn nothing_is_drawn_while_the_game_is_stopped_and_only_the_pause_with_the_tap() {
    let mut play = tap();
    assert_eq!(play.drawn().len(), 1);
    play.stop(true);
    assert!(play.drawn().is_empty());
}

#[test]
fn the_knob_stands_in_the_middle_while_she_is_held() {
    let mut play = joystick();
    play.key(Key::Up, true);
    let mut her = HerNow::standing(Vec2::ZERO, Vec2::DOWN);
    her.hold.detained_for = 1.0;
    let mut list = DrawList::default();
    play.controls.draw(Some(&her), &play.ground, 0.5, &mut list);
    assert!(knob(list.drawn()).distance_to(FOCUS_LEFT) < 0.01);
    assert!(
        (f64::from(list.drawn()[0].tint.a) - 0.35).abs() < 1.0e-6,
        "half of it shows"
    );
}

#[test]
fn the_runs_disc_ends_where_the_rings_line_does() {
    let play = joystick();
    let drawn = play.drawn();
    let (Shape::Picture { on, .. }, Shape::Line(ring, width)) = (&drawn[1].what, &drawn[2].what)
    else {
        panic!("the run's picture and the ring: {drawn:?}");
    };
    let painted = on.size.x() / 2.0 * PAINTED / PICTURE_HALF;
    let outer = ring[0].distance_to(FOCUS_LEFT) + width / 2.0;
    assert!((painted - outer).abs() < 0.01);
}

#[test]
fn the_time_between_two_presses_is_counted_in_whole_milliseconds() {
    let mut play = joystick();
    let at = FOCUS_LEFT + Vec2::new(100.0, 0.0);
    play.now.milliseconds = 0.0;
    play.down(FINGER, at);
    play.now.milliseconds = DOUBLE_TAP_SECONDS * 1000.0 + 0.9;
    play.down(FINGER, at);
    assert!(play.keys().runs, "as the old game's clock has it");
}

#[test]
fn a_key_that_points_as_the_finger_does_goes_on_by_itself() {
    let mut play = joystick();
    play.down(FINGER, FOCUS_LEFT + Vec2::new(60.0, 0.0));
    play.key(Key::Right, true);
    assert_eq!(
        play.keys().way,
        Vec2::RIGHT,
        "it is not let go of with the finger's own"
    );
}

#[test]
fn a_key_with_shift_held_leaves_the_fingers_way() {
    // The old game asks for the bare key, and both ways add up. It is carried over as it is.
    let mut play = joystick();
    play.down(FINGER, FOCUS_LEFT + Vec2::new(60.0, 0.0));
    play.take(ScreenInput::Key {
        key: Key::Up,
        is_down: true,
        is_repeat: false,
        has_modifier: true,
    });
    let way = play.keys().way;
    assert!(way.x() > 0.0 && way.y() < 0.0);
}

#[test]
fn another_way_of_steering_forgets_what_the_pause_kept() {
    let mut play = joystick();
    play.down(FINGER, FOCUS_LEFT + Vec2::new(60.0, 0.0));
    play.controls.remember_before_the_pause();
    play.stop(true);
    play.controls.set_mode(Mode::Tap, Side::Left);
    play.stop(false);
    play.controls.go_on_after_the_pause(&play.ground);
    assert!(play.stands());
}

#[test]
fn a_second_finger_on_a_held_pause_steers() {
    let mut play = tap();
    play.down(FINGER, PAUSE_MIDDLE);
    play.down(THUMB, PAUSE_MIDDLE);
    assert!(!play.stands());
    assert_eq!(
        play.take(ScreenInput::Up(FINGER, PAUSE_MIDDLE)),
        Some(Asked::Pause)
    );
}

/// The camera shows the ground at twice its size, so one px of the screen is half a px of the ground.
#[test]
fn a_press_half_a_px_of_ground_from_where_she_stands_still_points() {
    let mut play = tap();
    play.down(FINGER, play.on_her() + Vec2::new(1.0, 0.0));
    assert!(play.walks(Vec2::RIGHT));
}
