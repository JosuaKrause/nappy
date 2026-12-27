//! What was sent down her line and cannot reach her: how long it is kept, and what counts as closing on her.

use super::Unreachable;
use crate::the_event::testing::*;
use base::Vec2;
use ports::{Ability, EventPhase, FakeCore, HerNow};

/// The seconds until it is gone with her `beyond` px past what is out of sight and the gap shrinking by `closing` a second.
fn gone_after(beyond: f64, closing: f64, ability: &mut Unreachable) -> Option<f64> {
    let row = row_of(|_| {});
    let mut core = FakeCore::of(&row, here());
    let mut street = Street::new();
    let start = row.out_of_sight_beyond() + beyond;
    for step in 0..600 {
        let gap = start - closing * f64::from(step) * 0.1;
        core.her = Some(HerNow::standing(here() + Vec2::new(gap, 0.0), Vec2::RIGHT));
        street.around(|around| ability.step(&mut core, around, 0.1));
        if core.phase == EventPhase::Gone {
            return Some(f64::from(step + 1) * 0.1);
        }
    }
    None
}

#[test]
fn it_is_gone_after_two_seconds_and_a_look_out_of_sight_unless_it_closes_on_her() {
    let lasted = gone_after(200.0, 0.0, &mut Unreachable::default()).expect("gone");
    assert!((2.5..2.7).contains(&lasted), "{lasted}");
    let lasted = gone_after(200.0, 8.0, &mut Unreachable::default()).expect("gone");
    assert!((2.5..2.7).contains(&lasted), "{lasted}");
    let lasted = gone_after(2000.0, 12.0, &mut Unreachable::default());
    assert_eq!(lasted, None, "it closes");
    assert_eq!(gone_after(-1.0, 0.0, &mut Unreachable::default()), None);
}

#[test]
fn a_look_at_her_starts_the_wait_anew_and_a_save_keeps_it() {
    let row = row_of(|_| {});
    let mut core = FakeCore::of(&row, here());
    let far = here() + Vec2::new(row.out_of_sight_beyond() + 200.0, 0.0);
    core.her = Some(HerNow::standing(far, Vec2::RIGHT));
    let mut street = Street::new();
    let mut ability = Unreachable::default();
    street.around(|around| (0..20).for_each(|_| ability.step(&mut core, around, 0.1)));
    let (_, state) = ability.save(&core).expect("kept");
    let mut again = Unreachable::default();
    street.around(|around| again.restore(&state, &mut core, &mut around.on));
    let mut left = 0;
    while core.phase != EventPhase::Gone && left < 100 {
        street.around(|around| again.step(&mut core, around, 0.1));
        left += 1;
    }
    assert!(left <= 7, "it had waited most of its time: {left}");

    core.phase = EventPhase::Running;
    core.her = Some(HerNow::standing(here(), Vec2::RIGHT));
    street.around(|around| again.step(&mut core, around, 0.1));
    core.her = Some(HerNow::standing(far, Vec2::RIGHT));
    street.around(|around| (0..20).for_each(|_| again.step(&mut core, around, 0.1)));
    assert_eq!(
        core.phase,
        EventPhase::Running,
        "seen once, the wait is new"
    );
}

#[test]
fn a_moment_of_closing_on_her_starts_the_wait_anew() {
    let row = row_of(|_| {});
    let mut core = FakeCore::of(&row, here());
    let mut street = Street::new();
    let mut ability = Unreachable::default();
    let mut look = |gap: f64, core: &mut FakeCore| {
        let at = here() + Vec2::new(row.out_of_sight_beyond() + gap, 0.0);
        core.her = Some(HerNow::standing(at, Vec2::RIGHT));
        street.around(|around| ability.step(core, around, 0.5));
    };
    for gap in [400.0, 400.0, 400.0, 400.0, 300.0, 300.0, 300.0, 300.0] {
        look(gap, &mut core);
    }
    assert_eq!(core.phase, EventPhase::Running, "a second and a half since");
    look(300.0, &mut core);
    assert_eq!(core.phase, EventPhase::Gone);
}
