use super::*;

fn her(at: Vec2) -> HerNow {
    HerNow::standing(at, Vec2::DOWN)
}

#[test]
fn into_the_tunnel_she_walks_into_the_dark_and_arrives() {
    let threshold = Vec2::new(100.0, 1000.0);
    let mut orders = Vec::new();
    let walk = EscapeWalkIn::begin(
        CityExit::Tunnel,
        threshold,
        32.0,
        &her(threshold),
        &mut orders,
    );
    let end = threshold.y() - 16.0 - DARK_FROM_PX;
    assert_eq!(
        orders,
        [HerOrder::Lead(
            Vec2::new(0.0, end - 1000.0),
            tuning::WALK_SPEED
        )]
    );
    orders.clear();
    let half = Vec2::new(100.0, end + DARK_FROM_PX * 0.5);
    assert!(!walk.step(&her(half), &mut orders));
    assert_eq!(orders[0], HerOrder::GoIntoTheDark(0.5));
    orders.clear();
    assert!(walk.step(&her(Vec2::new(100.0, end)), &mut orders));
    assert_eq!(orders, [HerOrder::GoIntoTheDark(1.0), HerOrder::Release]);
}

#[test]
fn across_the_bridge_she_runs_and_bends_toward_the_middle() {
    let threshold = Vec2::new(100.0, 1000.0);
    let mut orders = Vec::new();
    EscapeWalkIn::begin(
        CityExit::Bridge,
        threshold,
        32.0,
        &her(Vec2::new(60.0, 1000.0)),
        &mut orders,
    );
    let down = 16.0 + BRIDGE_DECK_PX;
    assert_eq!(
        orders,
        [HerOrder::Lead(Vec2::new(2.0, down), tuning::RUN_SPEED)]
    );
    // Nothing over her goes dark on the bridge, and she is in only once she is there.
    let walk = EscapeWalkIn::begin(
        CityExit::Bridge,
        threshold,
        32.0,
        &her(threshold),
        &mut Vec::new(),
    );
    let mut orders = Vec::new();
    assert!(!walk.step(&her(Vec2::new(100.0, 1000.0 + down - 1.5)), &mut orders));
    assert!(walk.step(&her(Vec2::new(100.0, 1000.0 + down)), &mut orders));
    assert!(
        !orders
            .iter()
            .any(|order| matches!(order, HerOrder::GoIntoTheDark(_)))
    );
}
