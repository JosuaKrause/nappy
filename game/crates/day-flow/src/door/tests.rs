use super::*;
use base::Vec2;
use ports::FakeHerPicture;

const STEP: f64 = 0.25;

fn her(y: f64) -> HerNow {
    HerNow::standing(Vec2::new(0.0, y), Vec2::DOWN)
}

fn seen(y: f64) -> HerSeen {
    let at = Vec2::new(0.0, y);
    HerSeen {
        place_before: at,
        place: at,
        way: 0,
        facing: Vec2::DOWN,
        gait: 0.0,
        is_running: false,
        stride: 0.0,
        covered_last_step: 0.0,
        goes_in_a_cycle: Vec2::ZERO,
        rolled: 0.0,
        is_the_father: false,
        is_carrying: false,
        is_shown: true,
        cue: ports::BabyCue::None,
        alert: ports::Alert::None,
        alert_phase: 0.0,
        in_the_dark: 0.0,
        doorway: None,
    }
}

fn doorway() -> Rect {
    Rect::new(-10.0, 0.0, 20.0, 40.0)
}

fn opened(fronts: &mut Vec<FrontOrder>) -> DoorOpening {
    let walk = StepOut::wait_behind(
        doorway(),
        Vec2::new(0.0, 100.0),
        Vec2::DOWN,
        &mut Vec::new(),
    );
    DoorOpening::begin(walk, fronts)
}

#[test]
fn the_door_stands_open_half_a_second_before_she_sets_off() {
    let (mut fronts, mut orders) = (Vec::new(), Vec::new());
    let mut door = opened(&mut fronts);
    assert_eq!(fronts, [FrontOrder::HomeDoor { is_open: true }]);
    assert!(!door.count(STEP, &her(-32.0), &mut orders));
    assert_eq!(door.lead(STEP, &her(-32.0), &mut orders), (None, false));
    assert_eq!(orders, []);
    door.count(STEP, &her(-32.0), &mut orders);
    assert!(!orders.is_empty(), "she is led");
}

#[test]
fn it_shuts_only_once_she_is_through_and_drawn_clear_of_it() {
    let (mut fronts, mut orders) = (Vec::new(), Vec::new());
    let mut door = opened(&mut fronts);
    fronts.clear();
    let picture = FakeHerPicture(20.0);
    // Still inside and clear of the doorway, which shuts nothing.
    door.watch(&seen(-100.0), 1.0, &picture, doorway(), &mut fronts);
    assert_eq!(fronts, []);
    door.count(1.0, &her(-32.0), &mut orders);
    door.lead(STEP, &her(41.0), &mut orders);
    door.watch(&seen(45.0), 1.0, &picture, doorway(), &mut fronts);
    assert_eq!(fronts, [], "still drawn over it");
    door.watch(&seen(60.0), 1.0, &picture, doorway(), &mut fronts);
    door.watch(&seen(70.0), 1.0, &picture, doorway(), &mut fronts);
    assert_eq!(fronts, [FrontOrder::HomeDoor { is_open: false }]);
}

#[test]
fn a_press_ends_the_walk_and_the_sequence_says_so_once() {
    let (mut fronts, mut orders) = (Vec::new(), Vec::new());
    let mut door = opened(&mut fronts);
    assert!(door.step_out_now(&her(-32.0), &mut orders));
    assert!(!door.step_out_now(&her(100.0), &mut orders));
    assert_eq!(door.seconds_until_she_steps_out(&her(100.0)), 0.0);
}

#[test]
fn the_time_left_is_the_beat_and_the_walk() {
    let door = opened(&mut Vec::new());
    let walk = StepOut::to(100.0, Vec2::DOWN);
    let here = her(100.0 - 124.2);
    // A place is kept in 32 bits, so the walk comes out a hair over a second.
    assert!((DoorOpening::takes(&walk, &here) - 1.5).abs() < 1e-6);
    assert!((door.seconds_until_she_steps_out(&here) - 1.5).abs() < 1e-6);
}

#[test]
fn a_door_that_has_shut_stays_shut_when_she_comes_back() {
    let (mut fronts, mut orders) = (Vec::new(), Vec::new());
    let mut door = opened(&mut fronts);
    door.step_out_now(&her(-32.0), &mut orders);
    fronts.clear();
    let picture = FakeHerPicture(20.0);
    door.watch(&seen(100.0), 1.0, &picture, doorway(), &mut fronts);
    door.watch(&seen(20.0), 1.0, &picture, doorway(), &mut fronts);
    door.watch(&seen(100.0), 1.0, &picture, doorway(), &mut fronts);
    assert_eq!(fronts, [FrontOrder::HomeDoor { is_open: false }]);
}
