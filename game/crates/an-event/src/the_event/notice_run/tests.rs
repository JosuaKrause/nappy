//! What waits for her and then does its own thing: whom it notices, and when its birds go up.

use super::NoticeRun;
use crate::the_event::testing::*;
use base::{Vec2, tuning};
use ports::{Ability, CoreWord, EventPhase, FakeCore, HerNow};
use rows::{FlockSpec, NoticeSpec};

fn with_her(row: &std::rc::Rc<rows::EventDef>, px: f64) -> FakeCore {
    let mut core = FakeCore::of(row, here());
    core.her = Some(HerNow::standing(here() + Vec2::new(px, 0.0), Vec2::RIGHT));
    core.is_waiting = true;
    core.notice_has_run = false;
    core
}

fn step(core: &mut FakeCore) {
    Street::new().around(|around| NoticeRun.step(core, around, STEP));
}

#[test]
fn it_notices_her_at_its_radius_and_no_farther_and_turns_to_her() {
    let row = row_of(|d| d.notice = Some(NoticeSpec::at(100.0)));
    let mut core = with_her(&row, 100.5);
    step(&mut core);
    assert!(core.ended.is_empty() && core.is_waiting);
    let mut core = with_her(&row, 100.0);
    step(&mut core);
    assert_eq!(core.ended, [CoreWord::NoticedHer]);
    assert_eq!(core.heading, Vec2::RIGHT);
    let turned = Vec2::new(0.0, 1.0);
    core.heading = turned;
    step(&mut core);
    assert_eq!((core.ended.len(), core.heading), (1, turned), "once");
}

#[test]
fn a_flock_goes_up_as_she_gets_among_it_and_nothing_else_cuts_its_warning_short() {
    let birds = row_of(|d| {
        d.notice = Some(NoticeSpec::at(200.0));
        d.flock = FlockSpec::of(5, 40.0);
    });
    let man = row_of(|d| d.notice = Some(NoticeSpec::at(200.0)));
    let among = 40.0 + tuning::PLAYER_BODY_RADIUS;
    for (row, px, goes_up) in [
        (&birds, among - 0.5, true),
        (&birds, among + 0.5, false),
        (&man, 1.0, false),
    ] {
        let mut core = with_her(row, px);
        step(&mut core);
        assert_eq!(core.phase == EventPhase::Running, goes_up, "{px}");
    }
}
