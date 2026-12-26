use super::*;

#[test]
fn her_stroller_reaches_as_far_as_it_stands_and_turns_with_her() {
    let alone = HerGround::new(Vec2::ZERO);
    assert_eq!(alone.reach(), tuning::PLAYER_BODY_RADIUS);
    assert_eq!(alone.circles().len(), 1);
    let pushing = HerGround::with_stroller(Vec2::ZERO, Vec2::new(14.0, 0.0), 8.0);
    assert_eq!(pushing.reach(), 22.0);
    assert_eq!(pushing.turned_every_way().stroller_radius(), 22.0);
    assert_eq!(
        pushing.moved_to(Vec2::new(5.0, 5.0)).stroller(),
        Vec2::new(19.0, 5.0)
    );
    assert!(!alone.moved_to(Vec2::new(5.0, 5.0)).has_stroller());
}

#[test]
fn facing_the_way_is_sooner_than_standing_along_it() {
    let east = Vec2::new(1.0, 0.0);
    let pushing = HerGround::with_stroller(Vec2::ZERO, Vec2::new(14.0, 0.0), 8.0);
    let north = Vec2::new(0.0, -1.0);
    assert_eq!(pushing.seconds_to_reach(20.0, east, Vec2::ZERO), 0.0);
    assert!(
        pushing.seconds_to_reach(24.0, east, Vec2::ZERO)
            < pushing.seconds_to_reach(24.0, north, Vec2::ZERO)
    );
}
