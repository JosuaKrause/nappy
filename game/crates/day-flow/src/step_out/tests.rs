use super::*;

const STEP: f64 = 1.0 / 30.0;

/// What she is ordered, standing `left` px above where play begins and facing `facing`.
fn ordered(walk: &mut StepOut, left: f64, facing: Vec2) -> Vec<HerOrder> {
    let her = HerNow::standing(Vec2::new(0.0, 100.0 - left), facing);
    let mut orders = Vec::new();
    walk.step(STEP, &her, &mut orders);
    orders
}

/// She is never taken past the place, nor past walking.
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

/// The first press that moves her is hers only once she faces the way the lesson goes.
#[test]
fn she_turns_on_the_spot_and_is_given_back_once() {
    let mut walk = StepOut::to(100.0, Vec2::LEFT);
    let turning = ordered(&mut walk, 0.4, Vec2::DOWN);
    assert_eq!(turning, [HerOrder::Lead(Vec2::LEFT, 0.0)]);
    assert!(!walk.is_over());
    let done = ordered(&mut walk, 0.4, Vec2::LEFT);
    assert_eq!(done, [HerOrder::Release, HerOrder::ReleaseCameraFocus]);
    assert!(walk.is_over());
    assert_eq!(ordered(&mut walk, 0.4, Vec2::LEFT), []);
}

/// Eased as she is, she runs past the place by a px or two, and stands on it all the same.
#[test]
fn she_is_set_on_the_place_once_as_she_comes_down() {
    let mut walk = StepOut::to(100.0, Vec2::LEFT);
    let mut set_on = |left: f64| {
        let her = HerNow::standing(Vec2::new(0.0, 100.0 - left), Vec2::DOWN);
        walk.step(STEP, &her, &mut Vec::new())
    };
    assert_eq!(
        [60.0, 0.6, -1.3, 0.0].map(&mut set_on),
        [None, None, Some(100.0), None]
    );
}
