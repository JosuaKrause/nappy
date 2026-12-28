//! **A day is a function of its seed and of what she does**: how many pictures are drawn between its steps is no input
//! of it. Carries over `tests/test_repeatable_day.gd`.

use super::*;

/// Where she, every event and everybody of the crowd are.
fn stands(play: &Play) -> String {
    let living = play.events().living();
    let events: Vec<_> = living
        .ids()
        .iter()
        .filter_map(|id| living.now(*id).map(|now| (*id, now.place)))
        .collect();
    let crowd = play.people().crowd().seen();
    let crowd: Vec<_> = crowd.iter().map(|body| (body.id, body.place)).collect();
    format!("{:?} {events:?} {crowd:?}", play.day().her().now().place)
}

/// Day 8 walked by the same keys, with `pictures` drawn before the step of each number. What stands after each step,
/// and whether anything came into the street on the way.
fn walked(pictures: impl Fn(u32) -> u32) -> (Vec<String>, bool) {
    let mut play = play("day=8&invincible");
    let (mut seen, mut has_been_sent) = (Vec::new(), false);
    let mut known = play.events().living().ids().to_vec();
    for step in 0..90 {
        for picture in 0..pictures(step) {
            play.draw(f64::from(picture + 1) / 3.0);
            play.work_ahead();
        }
        let way = [Vec2::DOWN, Vec2::RIGHT][usize::from(step >= 40)];
        play.step(STEP, HerKeys { way, runs: false });
        let now = play.events().living().ids();
        has_been_sent |= now.iter().any(|id| !known.contains(id));
        known.extend_from_slice(now);
        seen.push(stands(&play));
    }
    (seen, has_been_sent)
}

#[test]
fn a_day_walked_alike_stands_everything_alike_however_many_pictures_are_drawn() {
    let (every_step, has_been_sent) = walked(|_| 1);
    assert!(
        has_been_sent,
        "something came into the street as she walked"
    );
    let (uneven, _) = walked(|step| if step % 3 == 0 { 2 } else { 0 });
    let apart = every_step.iter().zip(&uneven).position(|(a, b)| a != b);
    assert_eq!(apart, None, "the step they part at");
    assert_eq!(every_step.len(), uneven.len());
}
