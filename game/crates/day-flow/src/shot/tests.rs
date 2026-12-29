use super::*;

fn at(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

#[test]
fn the_line_leaves_the_park_straight_across_to_the_street_it_comes_in_by() {
    let up = line_from(
        at(0.0, 0.0),
        [at(500.0, 200.0), at(500.0, 600.0)].into_iter(),
    );
    assert_eq!(
        up,
        [
            at(0.0, 0.0),
            at(500.0, 0.0),
            at(500.0, 200.0),
            at(500.0, 600.0)
        ]
    );
    let across = line_from(
        at(0.0, 0.0),
        [at(500.0, 200.0), at(900.0, 200.0)].into_iter(),
    );
    assert_eq!(across[1], at(0.0, 200.0));
}

#[test]
fn a_corner_is_a_quarter_circle_but_for_the_last_one() {
    let line = [
        at(0.0, 0.0),
        at(1000.0, 0.0),
        at(1000.0, 1000.0),
        at(1500.0, 1000.0),
    ];
    let way = rounded(&line);
    // Twelve pieces in place of the first corner, and the last stays square.
    assert_eq!(way.len(), 1 + 13 + 1 + 1);
    assert_eq!(way[1], at(880.0, 0.0));
    assert_eq!(way[13], at(1000.0, 120.0));
    assert_eq!(way[14], at(1000.0, 1000.0));
    // As wide as half its shorter leg allows.
    let short = rounded(&[
        at(0.0, 0.0),
        at(100.0, 0.0),
        at(100.0, 100.0),
        at(200.0, 100.0),
    ]);
    assert_eq!(short[1], at(50.0, 0.0));
}

fn shot() -> OpeningShot {
    let line = [at(0.0, 0.0), at(600.0, 0.0), at(600.0, 300.0)];
    OpeningShot::begin(
        &line,
        at(900.0, 300.0),
        1.0,
        Rect::new(850.0, 250.0, 100.0, 100.0),
    )
}

#[test]
fn it_rests_then_travels_at_one_speed_and_arrives_once() {
    let mut shot = shot();
    // Level with her door: the way goes on along the last leg with no corner of its own.
    assert!(!shot.step(3.0));
    assert_eq!(shot.looks_at(), at(0.0, 0.0));
    assert!(!shot.step(1.0));
    assert_eq!(shot.looks_at(), at(300.0, 0.0));
    assert_eq!(shot.point_in(0.5), at(450.0, 0.0));
    let mut arrivals = 0;
    for _ in 0..200 {
        arrivals += i32::from(shot.step(0.1));
    }
    assert_eq!((arrivals, shot.looks_at()), (1, at(900.0, 300.0)));
}

#[test]
fn a_picture_between_two_steps_shows_the_way_between_them() {
    let mut shot = shot();
    assert_eq!(shot.drawn_from(0.5), at(0.0, 0.0), "before the first step");
    shot.step(3.0);
    shot.step(1.0);
    let seen = [0.0, 0.25, 1.0].map(|between| shot.drawn_from(between));
    assert_eq!(seen, [at(0.0, 0.0), at(75.0, 0.0), at(300.0, 0.0)]);
    while !shot.step(1.0) {}
    shot.step(1.0);
    let seen = [0.0, 1.0].map(|between| shot.drawn_from(between));
    assert_eq!(seen, [at(900.0, 300.0); 2], "it rests at her door");
}

#[test]
fn a_press_cuts_to_her_door_once() {
    let mut shot = shot();
    assert!(shot.cut_to_her_door());
    let seen = [0.0, 1.0].map(|between| shot.drawn_from(between));
    assert_eq!(seen, [at(900.0, 300.0); 2], "a cut and no way there");
    assert_eq!(shot.looks_at(), at(900.0, 300.0));
    assert!(!shot.cut_to_her_door() && !shot.step(1.0));
}

#[test]
fn the_ground_held_shrinks_as_the_hand_over_nears() {
    let mut shot = shot();
    let drive = |shot: &OpeningShot| shot.held_ground(2.0, 0.5).map(|ground| ground.drive);
    // 3 s of rest, the way at 300 px a second, then the door.
    let to_go = 3.0 + shot.way(0.0).path.length() / 300.0 + 2.0;
    assert_eq!(drive(&shot), Some(185.0 * to_go + 64.0));
    shot.cut_to_her_door();
    assert_eq!(drive(&shot), Some(185.0 * 0.5 + 64.0));
    shot.picture = Rect::default();
    assert_eq!(drive(&shot), None, "no picture, no patch");
}

#[test]
fn the_crowd_is_told_the_way_and_no_car_drives_into_its_last_picture() {
    let shot = shot();
    let way = shot.way(1.0);
    assert_eq!((way.now(), way.point_at(0.0)), (0.0, at(0.0, 0.0)));
    assert_eq!(way.ends_at(), way.kept().ends_at());
    // Driving at her door from just beside it.
    assert!(!way.lets_a_car_drive(at(700.0, 300.0), at(100.0, 0.0), 0.0, 1.0));
    // Far off and driving away.
    assert!(way.lets_a_car_drive(at(9000.0, 9000.0), at(100.0, 0.0), 0.0, 1.0));
    // Far off the view but near enough to reach the picture in the time left.
    assert!(!way.lets_a_car_drive(at(1000.0, 900.0), at(100.0, 0.0), 0.0, 0.0));
}

#[test]
fn the_way_turns_once_to_her_door_and_not_at_all_where_it_is_level_with_it() {
    let line = [at(0.0, 0.0), at(0.0, 300.0)];
    let level = OpeningShot::begin(&line, at(0.0, 600.0), 0.0, Rect::default());
    assert_eq!(
        level.path.line,
        [at(0.0, 0.0), at(0.0, 300.0), at(0.0, 600.0)]
    );
    // Else along her own street to level with her door, then straight to it, both corners square but the first.
    let aside = OpeningShot::begin(&line, at(50.0, 600.0), 0.0, Rect::default());
    let last = &aside.path.line[aside.path.line.len() - 3..];
    assert_eq!(last[1..], [at(50.0, 300.0), at(50.0, 600.0)]);
}

#[test]
fn the_door_the_shot_waits_for_holds_a_still_car_off_longer() {
    let line = [at(0.0, 0.0), at(6000.0, 0.0)];
    let picture = Rect::new(6000.0, 0.0, 10.0, 10.0);
    let shot = OpeningShot::begin(&line, at(6000.0, 0.0), 0.0, picture);
    // 2 s of rest and 20 of way: the patch reaches 185 px a second of what is left and 64 more.
    let still = at(6010.0 + 4300.0, 0.0);
    assert!(shot.way(0.0).lets_a_car_drive(still, Vec2::ZERO, 0.0, 0.0));
    assert!(!shot.way(2.0).lets_a_car_drive(still, Vec2::ZERO, 0.0, 0.0));
}

/// Whoever waits for what the way back shows waits before the step that begins it, and not again.
#[test]
fn it_starts_back_in_one_step_and_no_other() {
    let mut shot = shot();
    let mut starts = Vec::new();
    for step in 0..100 {
        let stood = shot.looks_at();
        if shot.starts_back_in(0.125) {
            starts.push(step);
            assert_eq!(stood, at(0.0, 0.0));
            assert!(shot.starts_back_in(0.125), "asked twice, answered twice");
            shot.step(0.125);
            assert_ne!(shot.looks_at(), stood);
        } else {
            shot.step(0.125);
        }
    }
    assert_eq!(starts, [24], "after 3 s of rest");
    let mut cut = self::shot();
    cut.cut_to_her_door();
    assert!(!cut.starts_back_in(0.125));
}

/// However long somebody waits at the park, the way back is the same after it, and so is the ground held free of cars.
#[test]
fn a_view_that_stays_goes_on_as_if_it_had_not() {
    let (mut shot, mut other) = (shot(), shot());
    while !shot.starts_back_in(0.125) {
        shot.step(0.125);
        other.step(0.125);
    }
    let held = shot.held_ground(1.0, 1.0);
    for _ in 0..40 {
        shot.stay_for_a_step();
        assert!(!shot.step(0.125));
        assert_eq!(shot.drawn_from(0.5), at(0.0, 0.0));
        assert!(shot.starts_back_in(0.125), "it can wait on");
        assert_eq!(shot.held_ground(1.0, 1.0), held);
    }
    for _ in 0..200 {
        assert_eq!(shot.step(0.125), other.step(0.125));
        assert_eq!(shot.drawn_from(0.5), other.drawn_from(0.5));
        assert_eq!(shot.held_ground(1.0, 1.0), other.held_ground(1.0, 1.0));
    }
}
