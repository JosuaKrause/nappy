use super::*;

fn at(x: f64) -> Vec2 {
    Vec2::new(x, 0.0)
}

#[test]
fn a_taper_who_has_stopped_comes_on_along_the_round_to_short_of_it_and_then_with_it() {
    let mut trail = Trail::new(at(0.0));
    trail.round_is_at(at(10.0));
    assert_eq!(trail.stands_at(), at(10.0));
    trail.stop();
    trail.round_is_at(at(40.0));
    assert_eq!((trail.stands_at(), trail.left()), (at(10.0), 30.0));
    trail.come_on(100.0, 10.0);
    assert_eq!((trail.stands_at(), trail.left()), (at(30.0), 10.0));
    trail.come_on(100.0, 0.0);
    assert!(!trail.has_stopped());
    assert_eq!(trail.stands_at(), at(40.0));
}

#[test]
fn he_goes_with_his_round_until_he_stops_and_a_wait_of_the_rounds_own_counts_once() {
    let mut trail = Trail::new(at(0.0));
    trail.round_is_at(at(4.0));
    assert_eq!((trail.stands_at(), trail.heading()), (at(4.0), Vec2::RIGHT));
    trail.stop();
    for point in [at(8.0), at(8.0), Vec2::new(8.0, 5.0)] {
        trail.round_is_at(point);
    }
    assert_eq!((trail.stands_at(), trail.left()), (at(4.0), 9.0));
}

#[test]
fn he_comes_on_the_way_his_round_went_and_never_walks_back() {
    let mut trail = Trail::new(at(0.0));
    trail.stop();
    trail.round_is_at(at(10.0));
    trail.round_is_at(Vec2::new(10.0, 10.0));
    trail.come_on(12.0, 0.0);
    assert_eq!(
        (trail.stands_at(), trail.heading()),
        (Vec2::new(10.0, 2.0), Vec2::DOWN)
    );
    trail.come_on(100.0, 25.0);
    assert_eq!(trail.stands_at(), Vec2::new(10.0, 2.0));
    trail.come_on(100.0, 0.0);
    assert!(!trail.has_stopped());
    assert_eq!(trail.stands_at(), Vec2::new(10.0, 10.0));
}
