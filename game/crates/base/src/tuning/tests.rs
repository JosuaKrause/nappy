use super::*;

#[test]
fn a_step_aside_takes_no_more_ground_than_a_stop() {
    let going = Vec2::new(100.0, 0.0);
    assert_eq!(quickness(Vec2::ZERO, going), ACCELERATION);
    assert_eq!(quickness(going, going), ACCELERATION);
    assert_eq!(quickness(going, Vec2::ZERO), FRICTION);
    assert_eq!(quickness(going, Vec2::new(0.0, 100.0)), FRICTION);
    assert_eq!(quickness(going, -going), FRICTION);
}

#[test]
fn a_single_block_fills_her_twice_as_fast_as_four() {
    assert_eq!(
        sleepiness_calm_multiplier(1),
        2.0 * sleepiness_calm_multiplier(4)
    );
    assert_eq!(sleepiness_calm_multiplier(0), sleepiness_calm_multiplier(1));
}

#[test]
fn the_acts_cover_the_run_without_a_gap() {
    let mut next = 1;
    for act in 1..=ACT_START_DAYS.len() as i64 {
        let days = act_days(act);
        assert_eq!(i64::from(days.x), next);
        for day in days.x..=days.y {
            assert_eq!(act_for_day(i64::from(day)), act);
        }
        next = i64::from(days.y) + 1;
    }
    assert_eq!(next, RUN_LENGTH_DAYS + 1);
    assert_eq!(calm_areas_needed(), longest_act_days() + 1);
    assert_eq!(crowd_cars(0), crowd_cars(1));
    assert_eq!(crowd_cars(99), crowd_cars(ACT_START_DAYS.len() as i64));
}

#[test]
fn a_warning_shorter_than_the_walk_out_is_refused() {
    let needed = required_telegraph_time(20.0, 144.2, false, 0.0);
    assert_eq!(
        unfair_warning_for("row", needed, 20.0, 144.2, false, 0.0),
        None
    );
    assert!(unfair_warning_for("row", needed - 0.01, 20.0, 144.2, false, 0.0).is_some());
    assert_eq!(
        required_telegraph_time(20.0, 144.2, true, 0.0),
        needed * TELEGRAPH_HARD_FAIL_MARGIN
    );
    assert_eq!(
        unfair_warning_before_it_is_there("row", 0.5, 1.0).as_deref(),
        Some("Unfair event 'row': warned 0.50s before it can reach her < required 1.00s")
    );
}

#[test]
fn a_pursuit_is_refused_for_its_first_broken_clause_alone() {
    let fair = Chase {
        id: "man",
        speed: PURSUER_SPEED,
        chase_time: PURSUIT_TIME,
        inner: 20.0,
        telegraph: 2.0,
        notice_within: 0.0,
        outer: 0.0,
        standoff_from: 0.0,
        arrives_chasing: false,
        sets_off_beside_her: false,
        least_gap: 0.0,
    };
    assert_eq!(unfair_in_pursuit(&fair), Vec::<String>::new());
    let slow = Chase {
        speed: 100.0,
        telegraph: 0.0,
        ..fair
    };
    assert_eq!(
        unfair_in_pursuit(&slow),
        ["Unfair pursuit 'man': 100px/s is not enough faster than a walk (124)"]
    );
    for broken in [
        Chase {
            speed: 220.0,
            ..fair
        },
        Chase {
            chase_time: 0.0,
            ..fair
        },
        Chase {
            inner: 5000.0,
            ..fair
        },
        Chase {
            telegraph: 1.0,
            ..fair
        },
        Chase {
            least_gap: 50.0,
            ..fair
        },
        Chase {
            notice_within: 50.0,
            ..fair
        },
    ] {
        assert_eq!(unfair_in_pursuit(&broken).len(), 1, "{broken:?}");
    }
}

#[test]
fn out_of_sight_is_the_corner_of_the_view_led_the_furthest() {
    let across =
        VIEW_HALF_EXTENT.x() + CAMERA_LOOK_AHEAD + CAMERA_LEAD_GROWS_ACROSS_MOST + VIEW_SHAKE_PX;
    let up = VIEW_HALF_EXTENT.y() + CAMERA_LOOK_AHEAD_UP + VIEW_SHAKE_PX;
    assert_eq!(
        OUT_OF_SIGHT,
        (across * across + up * up).sqrt() + OUT_OF_SIGHT_SPARE
    );
}
