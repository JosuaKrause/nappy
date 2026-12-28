use super::*;
use ports::CordonCarries;

fn hand_at(place: Vec2) -> CordonHandSeen {
    CordonHandSeen {
        place,
        carries: CordonCarries {
            is_right: true,
            arm: 6,
        },
        way: 2,
        walked: None,
    }
}

#[test]
fn the_arm_drops_a_pole_and_has_the_next_one_ready_by_the_next_place_and_stays_empty_after_the_last()
 {
    let mut arm = Arm::default();
    assert!(arm.is_ready());
    arm.let_go(true);
    assert_eq!(arm.state(), EMPTY);
    arm.follow(AT_THE_BUNDLE, 0.0);
    assert_eq!(arm.state(), 3);
    arm.follow(32.0 - AT_THE_BUNDLE, 0.0);
    assert!(arm.is_ready(), "a stretch is about a tile");
    arm.let_go(false);
    arm.follow(100.0, 0.0);
    assert_eq!(arm.state(), EMPTY);
}

#[test]
fn a_pole_is_let_go_just_before_its_place_never_with_an_empty_hand_and_never_two_at_one_place() {
    let (mut poles, mut arm) = (Poles::default(), Arm::default());
    let place = Vec2::new(100.0, 0.0);
    poles.come_toward(
        &mut arm,
        hand_at(place),
        place,
        LETS_GO_BEFORE + 0.5,
        80.0,
        true,
    );
    poles.come_toward(&mut arm, hand_at(place), place, LETS_GO_BEFORE, 10.0, true);
    assert!(poles.0.is_empty(), "too far, or too long in the air");
    poles.come_toward(&mut arm, hand_at(place), place, 8.0, 80.0, true);
    assert_eq!((poles.0.len(), poles.0[0].falls_for), (1, 0.1));
    assert!(!arm.is_ready());
    poles.plant(&mut arm, hand_at(place), place, true);
    assert_eq!(poles.0.len(), 1);
    poles.plant(&mut arm, hand_at(place), Vec2::new(200.0, 0.0), true);
    assert_eq!(
        poles.0[1].fallen,
        f64::INFINITY,
        "an empty hand drops nothing"
    );
}

#[test]
fn the_arm_goes_through_each_of_its_pictures_once_and_is_ready_within_a_tile_at_any_pace() {
    let mut arm = Arm::default();
    arm.let_go(true);
    let mut states = Vec::new();
    for _ in 0..40 {
        arm.follow(1.0, 0.0);
        if states.last() != Some(&arm.state()) {
            states.push(arm.state());
        }
    }
    assert_eq!(states, [0, 1, 2, 3, 4, 5, 6]);
    for pace in [30.0, 80.0, 160.0] {
        let mut arm = Arm::default();
        arm.let_go(true);
        let mut walked = 0.0;
        while !arm.is_ready() && walked < 100.0 {
            arm.follow(pace / 30.0, 1.0 / 30.0);
            walked += pace / 30.0;
        }
        assert!(walked < 32.0, "{pace}: {walked}");
    }
    let mut standing = Arm::default();
    standing.let_go(true);
    for _ in 0..30 {
        standing.follow(0.0, 1.0 / 30.0);
    }
    assert!(standing.is_ready(), "one who stands fetches it as well");
}

#[test]
fn a_due_pole_falls_from_the_hand_beside_it_and_else_simply_stands() {
    let place = Vec2::new(100.0, 0.0);
    let beside = Vec2::new(100.0, 24.0);
    let past = Vec2::new(100.0, 25.0);
    let (mut poles, mut arm) = (Poles::default(), Arm::default());
    poles.plant(&mut arm, hand_at(past), place, true);
    assert!(!poles.0[0].is_falling() && arm.is_ready());
    let other = Vec2::new(200.0, 0.0);
    poles.plant(&mut arm, hand_at(Vec2::new(200.0, 24.0)), other, true);
    assert!(poles.0[1].is_falling() && !arm.is_ready(), "{beside:?}");
    poles.plant(&mut arm, hand_at(other), Vec2::new(200.4, 0.0), true);
    assert_eq!(poles.0.len(), 2, "a place that has its pole gets no other");
    // It falls for its time and bounces, then stands.
    for _ in 0..9 {
        poles.0[1].step(0.03);
    }
    assert!(!poles.0[1].is_falling());
}

fn two_poles() -> Poles {
    let mut poles = Poles::default();
    for x in [0.0, 32.0, 64.0] {
        let at = Vec2::new(x, 0.0);
        poles.plant(&mut Arm::default(), hand_at(Vec2::new(x, 100.0)), at, true);
    }
    poles
}

fn reach(from: f64, to: f64, gets_tape: bool, is_crossed: bool) -> Option<Reach> {
    Some(Reach {
        from: Vec2::new(from, 0.0),
        to: Vec2::new(to, 0.0),
        gets_tape,
        is_crossed,
    })
}

fn pass(ribbons: &mut Ribbons, seconds: f64) {
    for _ in 0..(seconds * 100.0).round() as usize {
        ribbons.loose.step(0.01);
        ribbons.pulled.step(0.01);
    }
}

#[test]
fn the_loose_tape_is_seen_while_it_runs_from_a_pole_to_his_hand() {
    let poles = two_poles();
    let officer = Vec2::new(20.0, -24.0);
    let mut ribbons = Ribbons::default();
    ribbons.pull(&poles, officer, reach(0.0, 100.0, true, false), None);
    assert!(!ribbons.loose.is_shown(), "it has not run out yet");
    pass(&mut ribbons, 0.2);
    assert!(ribbons.loose.is_shown() && !ribbons.pulled.is_shown());
    assert_eq!(ribbons.loose.from, Some(0));
    // A side that gets no tape, and one he has walked away from, have none in hand.
    for (near, gets) in [(officer, false), (Vec2::new(20.0, -25.0), true)] {
        let mut ribbons = Ribbons::default();
        ribbons.pull(&poles, near, reach(0.0, 100.0, gets, false), None);
        pass(&mut ribbons, 0.2);
        assert!(!ribbons.loose.is_shown(), "{near:?} {gets}");
    }
}

#[test]
fn the_loose_tape_hangs_across_the_screen_along_a_side_that_runs_across_and_up_it_along_one_that_runs_up()
 {
    let poles = two_poles();
    let officer = Vec2::new(-16.0, 16.0);
    for (to, is_across) in [
        (Vec2::new(100.0, 0.0), true),
        (Vec2::new(0.0, 100.0), false),
    ] {
        let mut ribbons = Ribbons::default();
        let now = Reach {
            from: Vec2::ZERO,
            to,
            gets_tape: true,
            is_crossed: false,
        };
        ribbons.pull(&poles, officer, Some(now), None);
        pass(&mut ribbons, 0.2);
        assert!(ribbons.loose.is_shown(), "{to:?}");
        assert_eq!(ribbons.loose.is_across, is_across, "{to:?}");
    }
}

#[test]
fn between_two_poles_it_is_there_at_once_and_gone_at_once_and_the_next_stretch_runs_on() {
    let poles = two_poles();
    let officer = Vec2::new(40.0, -16.0);
    let mut ribbons = Ribbons::default();
    ribbons.pull(
        &poles,
        officer,
        reach(0.0, 32.0, true, false),
        reach(32.0, 100.0, true, false),
    );
    assert!(ribbons.pulled.is_shown(), "pulled taut");
    assert_eq!(
        (ribbons.pulled.from, ribbons.pulled.to),
        (Some(0), End::Pole(1))
    );
    pass(&mut ribbons, 0.2);
    assert_eq!((ribbons.loose.from, ribbons.loose.to), (Some(1), End::Hand));
    ribbons.pull(&poles, officer, None, None);
    assert!(
        !ribbons.pulled.is_shown(),
        "the closed stretch takes its place"
    );
}

#[test]
fn where_somebody_crosses_it_it_sinks_and_comes_up_again_and_handed_across_it_lies_from_the_first()
{
    let poles = two_poles();
    let officer = Vec2::new(16.0, -16.0);
    let mut ribbons = Ribbons::default();
    ribbons.pull(&poles, officer, reach(0.0, 32.0, true, true), None);
    pass(&mut ribbons, 0.4);
    assert_eq!(ribbons.pulled.sunk, 1.0);
    ribbons.pull(&poles, officer, reach(0.0, 32.0, true, false), None);
    pass(&mut ribbons, 0.4);
    assert_eq!(ribbons.pulled.sunk, 0.0);

    let mut across = Ribbons::default();
    across.lay_across(&poles, Vec2::new(0.0, 0.0), Vec2::new(64.0, 0.0));
    assert_eq!((across.pulled.sunk, across.pulled.out), (1.0, 0.0));
    pass(&mut across, 0.15);
    let half = across.pulled.out;
    assert!(
        half > 0.4 && half < 0.6,
        "handed across at its own pace: {half}"
    );
    across.lay_across(&poles, Vec2::new(0.0, 0.0), Vec2::new(64.0, 0.0));
    assert_eq!(across.pulled.out, half, "laid again it goes on");
    pass(&mut across, 0.3);
    assert!(across.pulled.is_shown() && !across.loose.is_shown());
}
