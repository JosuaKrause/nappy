//! A warning that begins when she sees the thing whole: how long it takes, and whom it lets get out of the way.

use super::SeenWarning;
use crate::the_event::testing::*;
use base::Vec2;
use ports::{Ability, FakeCore, HerNow};
use rows::WarningSpec;
use std::rc::Rc;

/// It looks down the screen, warns for a second once seen and is over within 50 px; she walks `going` at `px` to its side.
fn core(share_in_view: f64, px: f64, going: Vec2) -> FakeCore {
    let row: Rc<rows::EventDef> = row_of(|d| {
        d.warning = WarningSpec::lasting(9.0).from_the_moment_she_sees_it(1.0, 50.0);
    });
    let mut core = FakeCore::of(&row, here());
    let mut her = HerNow::standing(here() + Vec2::new(px, 0.0), Vec2::RIGHT);
    her.velocity = going;
    core.her = Some(her);
    core.heard = 150.0;
    core.share_in_view = share_in_view;
    core
}

fn after(seconds: f64, core: &mut FakeCore) -> SeenWarning {
    let mut warning = SeenWarning::default();
    let mut street = Street::new();
    for _ in 0..(seconds * 60.0).round() as u32 {
        street.around(|around| warning.mind_the_notice(core, around, STEP));
    }
    warning
}

#[test]
fn it_is_over_after_its_time_in_her_sight_and_the_time_counts_only_while_she_sees_all_of_it() {
    let still = Vec2::ZERO;
    for (share, seconds, over) in [
        (1.0, 0.9, false),
        (1.0, 1.1, true),
        (0.9995, 1.1, true),
        (0.99, 3.0, false),
    ] {
        let warning = after(seconds, &mut core(share, 100.0, still));
        assert_eq!(
            warning.is_its_warning_over(),
            Some(over),
            "{share} {seconds}"
        );
    }
    for (px, over) in [(49.5, true), (50.5, false)] {
        let warning = after(STEP, &mut core(0.0, px, still));
        assert_eq!(warning.is_its_warning_over(), Some(over), "{px}");
    }
}

#[test]
fn it_is_silent_at_whoever_walks_across_its_line_in_its_noise_and_loud_at_who_walks_along_it() {
    let (across, along, between) = (
        Vec2::new(60.0, 10.0),
        Vec2::new(10.0, 60.0),
        Vec2::new(-30.0, -30.0),
    );
    for (px, going, spared) in [
        (100.0, across, true),
        (100.0, -across, true),
        (100.0, between, true),
        (100.0, along, false),
        (100.0, -along, false),
        (100.0, Vec2::ZERO, false),
        (200.0, across, false),
    ] {
        let mut core = core(1.0, px, going);
        let warning = after(2.0, &mut core);
        assert_eq!(
            warning.loudness(&core) == Some(0.0),
            spared,
            "{px} {going:?}"
        );
    }
}

#[test]
fn while_it_warns_it_is_silent_and_while_she_is_leaving_its_way_it_is_not_over() {
    let mut core = core(1.0, 10.0, Vec2::new(60.0, 0.0));
    let warning = after(3.0, &mut core);
    assert_eq!(warning.is_its_warning_over(), Some(false), "she is spared");
    core.her.as_mut().expect("her").velocity = Vec2::new(0.0, 60.0);
    assert_eq!(warning.loudness(&core), Some(0.0), "not over yet");
}
