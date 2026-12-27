use super::*;

const STEP: f64 = 1.0 / 30.0;

fn her(y: f64, facing: Vec2) -> HerNow {
    HerNow::standing(Vec2::new(0.0, y), facing)
}

fn ordered(walk: &mut StepOut, left: f64, facing: Vec2) -> Vec<HerOrder> {
    let mut orders = Vec::new();
    walk.step(STEP, &her(100.0 - left, facing), &mut orders);
    orders
}

#[test]
fn she_is_led_down_at_a_walk_and_her_last_step_ends_on_the_place() {
    let mut walk = StepOut::to(100.0, Vec2::LEFT);
    let far = ordered(&mut walk, 60.0, Vec2::DOWN);
    assert_eq!(far, [HerOrder::Lead(Vec2::DOWN, tuning::WALK_SPEED)]);
    let near = ordered(&mut walk, 2.0, Vec2::DOWN);
    let [HerOrder::Lead(Vec2::DOWN, speed)] = near[..] else {
        panic!("she is led down: {near:?}");
    };
    assert!((speed * STEP - 2.0).abs() < 1e-9, "{speed}");
}

#[test]
fn she_is_set_on_the_place_once_and_given_back_once_she_has_turned() {
    let mut walk = StepOut::to(100.0, Vec2::LEFT);
    let mut orders = Vec::new();
    let came = walk.step(STEP, &her(99.6, Vec2::DOWN), &mut orders);
    assert_eq!(came.stand_at, Some(100.0));
    assert_eq!(orders, [HerOrder::Lead(Vec2::LEFT, 0.0)]);
    orders.clear();
    let done = walk.step(STEP, &her(100.0, Vec2::LEFT), &mut orders);
    assert_eq!((done.stand_at, done.walked_out), (None, true));
    assert_eq!(orders, [HerOrder::Release, HerOrder::ReleaseCameraFocus]);
    assert!(walk.is_over());
    assert_eq!(ordered(&mut walk, 0.0, Vec2::LEFT), []);
}

#[test]
fn she_waits_inside_until_the_door_is_open_and_the_wall_is_told_once() {
    let doorway = Rect::new(-10.0, 0.0, 20.0, 40.0);
    let mut orders = Vec::new();
    let mut walk = StepOut::wait_behind(doorway, Vec2::new(0.0, 100.0), Vec2::DOWN, &mut orders);
    assert_eq!(
        orders,
        [
            HerOrder::ResetAt(Vec2::new(0.0, 100.0), Vec2::DOWN),
            HerOrder::FocusCameraOn(Vec2::new(0.0, 100.0)),
            HerOrder::ComeFromBehind {
                doorway,
                inside: Vec2::new(0.0, -32.0)
            },
            HerOrder::Lead(Vec2::DOWN, 0.0),
        ]
    );
    assert_eq!(ordered(&mut walk, 132.0, Vec2::DOWN), []);
    let mut orders = Vec::new();
    let off = walk.set_off(STEP, &her(-32.0, Vec2::DOWN), &mut orders);
    assert!(!off.came_through && !orders.is_empty());
    // Her feet at the foot of the wall are not through it yet.
    for y in [0.0, 39.5, 40.0] {
        assert!(
            !walk
                .step(STEP, &her(y, Vec2::DOWN), &mut orders)
                .came_through,
            "{y}"
        );
    }
    assert!(
        walk.step(STEP, &her(40.5, Vec2::DOWN), &mut orders)
            .came_through
    );
    assert!(
        !walk
            .step(STEP, &her(50.0, Vec2::DOWN), &mut orders)
            .came_through
    );
}

#[test]
fn cut_short_she_stands_at_the_end_and_is_given_back() {
    let doorway = Rect::new(-10.0, 0.0, 20.0, 40.0);
    let mut walk =
        StepOut::wait_behind(doorway, Vec2::new(0.0, 100.0), Vec2::LEFT, &mut Vec::new());
    let mut orders = Vec::new();
    let out = walk.arrive_now(&her(-32.0, Vec2::DOWN), &mut orders);
    assert!(out.came_through && out.walked_out);
    assert_eq!(
        orders,
        [
            HerOrder::ResetAt(Vec2::new(0.0, 100.0), Vec2::LEFT),
            HerOrder::Release,
            HerOrder::ReleaseCameraFocus,
        ]
    );
    assert_eq!(
        walk.arrive_now(&her(100.0, Vec2::LEFT), &mut orders),
        Walked::default()
    );
}

#[test]
fn the_time_left_is_her_walk_and_her_turn() {
    let walk = StepOut::to(100.0, Vec2::LEFT);
    let quarter = std::f64::consts::FRAC_PI_2;
    let left = walk.seconds_left(&her(100.0 - tuning::WALK_SPEED, Vec2::DOWN));
    assert!((left - (1.0 + quarter / TURNS_AT)).abs() < 1e-6, "{left}");
    let past = walk.seconds_left(&her(200.0, Vec2::LEFT));
    assert_eq!(past, 0.0);
}

#[test]
fn already_on_the_place_and_turned_she_is_given_back_at_once() {
    let mut walk = StepOut::to(100.0, Vec2::LEFT);
    let mut orders = Vec::new();
    let done = walk.step(STEP, &her(100.0, Vec2::LEFT), &mut orders);
    assert!(done.walked_out && !done.came_through);
    assert_eq!(orders, [HerOrder::Release, HerOrder::ReleaseCameraFocus]);
}

#[test]
fn she_is_not_given_back_until_she_has_turned_and_sets_off_only_from_waiting() {
    let mut walk = StepOut::to(100.0, Vec2::LEFT);
    let mut orders = Vec::new();
    let half = Vec2::new(-1.0, 1.0).normalized();
    assert!(!walk.step(STEP, &her(100.0, half), &mut orders).walked_out);
    assert!(!walk.is_over());
    orders.clear();
    assert_eq!(
        walk.set_off(STEP, &her(100.0, half), &mut orders),
        Walked::default()
    );
    assert_eq!(orders, []);
}
