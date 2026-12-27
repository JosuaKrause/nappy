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
