use super::*;
use crate::testing::{Ground, frame};
use base::Vec2;

#[test]
fn it_speaks_once_a_walk_when_todays_mark_is_in_the_picture() {
    let mut ground = Ground::new();
    let at = ground.walk(0, 3);
    let mut watcher = ChalkMark::default();
    let asks = |ground: &mut Ground, watcher: &mut ChalkMark| {
        ground.look_from(at);
        ground.ask(|ask| watcher.asks(ask, &frame(1, at, Vec2::RIGHT)))
    };
    assert!(!asks(&mut ground, &mut watcher), "no mark today");
    ground.mark = Some(at + Vec2::new(5000.0, 0.0));
    assert!(!asks(&mut ground, &mut watcher), "out of sight");
    ground.mark = Some(at + Vec2::new(40.0, 0.0));
    assert!(asks(&mut ground, &mut watcher));
    ground.ask(|ask| watcher.shown(ask));
    assert!(!asks(&mut ground, &mut watcher));
    ground.ask(|ask| watcher.begin_walk(ask));
    assert!(asks(&mut ground, &mut watcher));
}
