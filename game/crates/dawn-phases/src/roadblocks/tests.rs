use super::draw;
use base::{Random, Vec2};
use ports::LocationId;

#[test]
fn a_section_twice_as_far_from_the_roadblocks_is_drawn_four_times_as_often() {
    let pool = [
        (LocationId(0), Vec2::new(100.0, 0.0)),
        (LocationId(1), Vec2::new(200.0, 0.0)),
    ];
    let mut draws = Random::new(3);
    let far = |placed: &[Vec2], draws: &mut Random| {
        let hits = (0..4000).filter(|_| draw(&pool, placed, draws) == LocationId(1));
        hits.count() as f64 / 4000.0
    };
    let with_one_standing = far(&[Vec2::ZERO], &mut draws);
    assert!(
        (with_one_standing - 0.8).abs() < 0.03,
        "{with_one_standing}"
    );
    let the_first = far(&[], &mut draws);
    assert!((the_first - 0.5).abs() < 0.03, "{the_first}");
}
