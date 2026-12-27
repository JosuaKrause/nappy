use super::*;
use base::{CitySizes, StreetLattice, Vec2};
use ports::{EventNow, EventSeen};
use rows::EventCatalogue;
use std::rc::Rc;

/// A man who is running at her: past his warning, moving, and no flag up.
fn a_running_man() -> (EventIs, EventSeen) {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id("alley_robbery").expect("a row of the catalogue");
    let mut seen = EventSeen::of(&EventNow::standing(&row, Vec2::ZERO));
    seen.phase = EventPhase::Running;
    seen.covered_last_step = 1.0;
    (EventIs::default(), seen)
}

fn pose(change: impl FnOnce(&mut EventIs, &mut EventSeen)) -> FigurePose {
    let (mut is, mut seen) = a_running_man();
    change(&mut is, &mut seen);
    pursuer_pose(&is, &seen, FigurePose::Jogging)
}

#[test]
fn he_runs_while_nothing_else_is_so() {
    assert_eq!(pose(|_, _| ()), FigurePose::Running);
}

#[test]
fn whoever_he_holds_comes_before_everything_else() {
    let held = pose(|is, seen| {
        is.holding_somebody = true;
        is.at_her = true;
        seen.is_telegraphing = true;
        seen.phase = EventPhase::Leaving;
    });
    assert_eq!(held, FigurePose::Holding);
}

#[test]
fn through_his_notice_he_warns_standing_or_creeps_at_her() {
    let standing_still = pose(|_, seen| {
        seen.is_telegraphing = true;
        seen.covered_last_step = 0.0;
    });
    assert_eq!(standing_still, FigurePose::Alert);
    let stands_though_it_moved = pose(|_, seen| {
        seen.is_telegraphing = true;
        seen.is_standing_for_its_notice = true;
    });
    assert_eq!(stands_though_it_moved, FigurePose::Alert);
    assert_eq!(
        pose(|_, seen| seen.is_telegraphing = true),
        FigurePose::Creeping
    );
    // The notice comes before his reach for her.
    let near_and_warning = pose(|is, seen| {
        seen.is_telegraphing = true;
        is.at_her = true;
    });
    assert_eq!(near_and_warning, FigurePose::Creeping);
}

#[test]
fn within_his_lunge_he_reaches_for_her_even_standing() {
    let reaching = pose(|is, seen| {
        is.at_her = true;
        seen.covered_last_step = 0.0;
    });
    assert_eq!(reaching, FigurePose::Lunging);
}

#[test]
fn he_stands_while_he_waits_is_still_or_is_stopping_her() {
    assert_eq!(pose(|_, seen| seen.is_waiting = true), FigurePose::Standing);
    assert_eq!(
        pose(|_, seen| seen.covered_last_step = 0.0),
        FigurePose::Standing
    );
    assert_eq!(pose(|is, _| is.stopping_her = true), FigurePose::Standing);
}

#[test]
fn once_his_chase_is_over_he_goes_off_at_the_gait_handed_in() {
    assert_eq!(
        pose(|_, seen| seen.phase = EventPhase::Leaving),
        FigurePose::Jogging
    );
    // The stop he made of his catch no longer holds him once he turns to walk back.
    let walking_back = pose(|is, seen| {
        is.stopping_her = true;
        seen.phase = EventPhase::Leaving;
    });
    assert_eq!(walking_back, FigurePose::Jogging);
    let stuck = pose(|_, seen| {
        seen.phase = EventPhase::Leaving;
        seen.covered_last_step = 0.0;
    });
    assert_eq!(stuck, FigurePose::Standing);
}
