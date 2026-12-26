use super::{offset_of, parts};
use base::{Rect, Vec2};

const PERIOD: Vec2 = Vec2::new(32.0, 32.0);

#[test]
#[ignore = "runs once the bodies of base are in"]
fn the_parts_cover_the_ground_once_and_each_lies_in_one_repeat() {
    let ground = Rect::new(10.0, -5.0, 70.0, 40.0);
    let cut = parts(ground, PERIOD, Vec2::new(4.0, 0.0));
    let area: f64 = cut
        .iter()
        .map(|part| part.area())
        .fold(0.0, |all, one| all + one);
    assert_eq!(area, ground.area());
    for part in &cut {
        let from = offset_of(part.position, PERIOD, Vec2::new(4.0, 0.0));
        assert!(from.x() + part.size.x() <= 32.0 && from.y() + part.size.y() <= 32.0);
    }
    assert_eq!(cut.len(), 9, "three columns in three rows");
}

#[test]
#[ignore = "runs once the bodies of base are in"]
fn ground_of_one_repeat_is_not_cut_and_a_period_of_nothing_cuts_nothing() {
    let tile = Rect::new(32.0, 64.0, 32.0, 32.0);
    assert_eq!(parts(tile, PERIOD, Vec2::default()), [tile]);
    assert_eq!(parts(tile, Vec2::default(), Vec2::default()), [tile]);
}
