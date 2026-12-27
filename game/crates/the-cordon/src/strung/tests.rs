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
