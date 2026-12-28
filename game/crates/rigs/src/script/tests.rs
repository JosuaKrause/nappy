use super::*;

fn ground() -> UnshortenedGround {
    UnshortenedGround::new(1.0)
}

fn step(direction: Vec2, seconds: f64, runs: bool) -> Step {
    Step {
        direction,
        seconds,
        runs,
    }
}

#[test]
fn a_script_is_read_step_by_step() {
    let walk = Walk::of("1.5s2E0.5p3@90@").expect("a script");
    let right = bearing(90.0);
    assert!((right.x() - 1.0).abs() < 1e-6 && right.y().abs() < 1e-6);
    assert_eq!(
        walk,
        Walk::Script(vec![
            step(Vec2::DOWN, 1.5, false),
            step(Vec2::RIGHT, 2.0, true),
            step(Vec2::ZERO, 0.5, false),
            step(right, 3.0, false),
        ])
    );
}

#[test]
fn a_bare_direction_is_held() {
    assert_eq!(Walk::of("north"), Some(Walk::Held(Vec2::UP)));
    assert_eq!(Walk::of("west"), Some(Walk::Held(Vec2::LEFT)));
}

#[test]
fn a_malformed_word_names_no_walk() {
    for word in [
        "", "nort", "s", "1", "1x", "0s", "1.2.3s", "1@@", "1@9", "1@x@", "1s2", "-1s", "1@-4@",
    ] {
        assert_eq!(Walk::of(word), None, "{word}");
    }
}

#[test]
fn the_heading_counts_clockwise_from_north() {
    assert!(bearing(0.0).y() < -0.999);
    assert!(bearing(180.0).y() > 0.999);
    assert!(bearing(270.0).x() < -0.999);
}

/// The press of each of the first `steps` steps of a walk at thirty a second.
fn presses(walker: &mut Walker, steps: usize) -> Vec<Press> {
    (0..steps)
        .map(|_| {
            let press = walker.press();
            walker.advance(1.0 / 30.0);
            press
        })
        .collect()
}

#[test]
fn steps_are_pressed_for_their_times_and_then_nothing() {
    let walk = Walk::of("1s0.1p1E").expect("a script");
    let mut walker = Walker::new(walk, ground(), false, 30);
    let held = presses(&mut walker, 80);
    let south = Press {
        axis: Vec2::DOWN,
        runs: false,
    };
    // Thirty steps of a thirtieth add up to a hair under a second, so the old clock turns on the thirty-first.
    assert_eq!(held[0], south);
    assert_eq!(held[30], south);
    assert_eq!(held[31], Press::NONE);
    let east = held.iter().position(|press| press.runs).expect("a run");
    assert!((32..36).contains(&east));
    assert_eq!(held[east].axis, Vec2::RIGHT);
    assert_eq!(held[79], Press::NONE);
}

#[test]
fn a_bare_direction_is_held_for_good() {
    let mut walker = Walker::new(Walk::Held(Vec2::UP), ground(), false, 30);
    assert!(presses(&mut walker, 200).iter().all(|p| p.axis == Vec2::UP));
}

/// Where a walk of `plan` from standing ends, with her own easing on open ground.
fn end_of(plan: &Plan, ticks: i64) -> (Vec2, Vec<Vec2>) {
    let delta = 1.0 / 30.0;
    let (mut velocity, mut place, mut ways) = (Vec2::ZERO, Vec2::ZERO, Vec::new());
    for tick in 0..ticks {
        let input = plan.input_at(tick);
        let speed = speed_of(input.runs);
        let held = plan.press(input).keys(&plan.ground).way;
        velocity = plan.ground.eased(velocity, held, speed, delta);
        place += velocity * delta;
        ways.push(held);
    }
    (place, ways)
}

#[test]
fn a_smoothed_turn_sweeps_and_ends_where_the_abrupt_one_does() {
    for script in ["2w2n", "2s2e2n", "2n2s", "2@45@2@300@", "3N3E"] {
        let steps = parse(script).expect("a script");
        let abrupt = Plan::new(&steps, 30, false, ground());
        let smooth = Plan::new(&steps, 30, true, ground());
        let ticks = 30 * 8;
        let (from, hard) = end_of(&abrupt, ticks);
        let (to, soft) = end_of(&smooth, ticks);
        assert!(from.distance_to(to) < 0.5, "{script}: {from:?} {to:?}");
        assert_ne!(hard, soft, "{script} is not smoothed");
    }
}

#[test]
fn a_smoothed_script_runs_where_it_says_so_and_turns_in_eight_tenths_of_a_second() {
    let steps = parse("3N3E").expect("a script");
    let mut walker = Walker::new(Walk::Script(steps.clone()), ground(), true, 30);
    assert!(presses(&mut walker, 170).iter().all(|press| press.runs));
    let smooth = Plan::new(&steps, 30, true, ground());
    let turns = (0..180).filter(|&tick| smooth.input_at(tick).is_blending);
    assert!((23..=24).contains(&turns.count()));
}

#[test]
fn a_smoothed_turn_goes_through_the_ways_between() {
    let steps = parse("2w2n").expect("a script");
    let smooth = Plan::new(&steps, 30, true, ground());
    let halfway = (0..120)
        .map(|tick| smooth.input_at(tick))
        .filter(|input| input.is_blending)
        .count();
    assert!(halfway > 10);
    let between = (0..120)
        .map(|tick| smooth.input_at(tick).direction)
        .any(|way| way.x() < -0.3 && way.y() < -0.3);
    assert!(between);
}

#[test]
fn a_stand_and_a_change_of_pace_stay_abrupt() {
    for script in ["2w1p2n", "2w2N", "0.1w0.1n"] {
        let smooth = Plan::new(&parse(script).expect("a script"), 30, true, ground());
        assert!(
            (0..200).all(|tick| !smooth.input_at(tick).is_blending),
            "{script}"
        );
    }
}

#[test]
fn a_step_ends_at_its_time_and_the_next_is_timed_from_there() {
    let pressed = |delta: f64, steps: usize| {
        let walk = Walk::of("0.5s0.5e0.5w").expect("a script");
        let mut walker = Walker::new(walk, ground(), false, 30);
        for _ in 0..steps {
            walker.advance(delta);
        }
        walker.press().axis
    };
    assert_eq!(
        (pressed(0.125, 3), pressed(0.125, 4)),
        (Vec2::DOWN, Vec2::RIGHT)
    );
    // A step late by a quarter of a second takes nothing from the ones after it.
    assert_eq!(
        (pressed(0.375, 2), pressed(0.375, 3)),
        (Vec2::RIGHT, Vec2::LEFT)
    );
    assert_eq!(pressed(0.375, 4), Vec2::ZERO);
}

#[test]
fn what_is_pressed_for_a_way_on_the_screen_is_read_back_as_that_way() {
    let short = UnshortenedGround::new(0.5);
    let way = Vec2::new(0.6, -0.8);
    let press = Press {
        axis: short.heading_of_seen(way),
        runs: true,
    };
    let keys = press.keys(&short);
    assert!(keys.way.distance_to(way) < 1e-6 && keys.runs);
}

#[test]
fn a_blended_press_is_read_as_the_way_it_blends_to_and_a_turn_back_keeps_its_line() {
    for script in ["2w2n", "2n2s"] {
        let smooth = Plan::new(&parse(script).expect("a script"), 30, true, ground());
        let blended = (0..120)
            .map(|tick| smooth.input_at(tick))
            .filter(|input| input.is_blending);
        let mut read = 0;
        for input in blended {
            let way = smooth.press(input).keys(&ground()).way;
            assert!(way.distance_to(input.direction) < 1e-4, "{input:?} {way:?}");
            assert!(script == "2w2n" || way.x() == 0.0, "{way:?}");
            read += 1;
        }
        assert!(read > 5, "{script}: {read}");
    }
}
