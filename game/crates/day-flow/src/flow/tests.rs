use super::*;
use crate::day::{DayRules, Ground};
use base::DayResult;
use rows::day_spec::DEFAULT_ESCAPE_BAG;

fn ended(mark: impl FnOnce(&mut DayEnd)) -> DayEnd {
    let mut end = DayEnd::new(DayResult::LostCrying, "", 1.0, -1);
    mark(&mut end);
    end
}

fn after(mark: impl FnOnce(&mut DayEnd), scene: bool) -> (Mode, Step) {
    let mut flow = RunFlow::new(scene);
    flow.day_ended(&ended(mark));
    let mode = flow.mode();
    (mode, flow.continued(mode.number()))
}

#[test]
fn each_screen_leads_to_its_step() {
    assert_eq!(after(|_| {}, false), (Mode::DayOver, Step::NextDay));
    let back = after(DayEnd::mark_sending_the_run_back, false);
    assert_eq!(back, (Mode::BackToCheckpoint, Step::CarryToCheckpoint));
    let over = after(DayEnd::mark_ending_the_run, false);
    assert_eq!(over, (Mode::RunOver, Step::ShowEnding));
    let escape = after(DayEnd::mark_continuing_into_the_escape, false);
    assert_eq!(escape, (Mode::IntoEscape, Step::ReloadScene));
}

#[test]
fn an_authored_scene_plays_again_from_every_screen() {
    for mark in [
        DayEnd::mark_sending_the_run_back,
        DayEnd::mark_ending_the_run,
    ] {
        assert_eq!(after(mark, true).1, Step::ReloadScene);
    }
    let mut flow = RunFlow::new(true);
    assert_eq!(flow.section_lost(true), Step::RetryAuthored);
    assert_eq!(flow.mode(), Mode::Booting);
    assert!(!flow.escape_follows() && RunFlow::new(false).escape_follows());
}

#[test]
fn a_continue_from_a_screen_that_was_left_leads_nowhere() {
    let mut flow = RunFlow::new(false);
    for quiet in [Mode::Booting.number(), Mode::DayOver.number()] {
        assert_eq!(flow.continued(quiet), Step::Nothing);
    }
    let mut told = Vec::new();
    flow.open_brief(&mut told);
    assert_eq!(told, [Told::BriefOpened]);
    assert_eq!(flow.continued(Mode::Brief.number()), Step::Engage);
    assert_eq!(flow.mode(), Mode::Walking);
    assert_eq!(flow.continued(Mode::Brief.number()), Step::Nothing);
    assert_eq!(flow.continued(Mode::Walking.number()), Step::Nothing);
    // A brief's continue that comes late, over the summary of the day it began.
    flow.day_ended(&ended(|_| {}));
    assert_eq!(flow.continued(Mode::Brief.number()), Step::Nothing);
    assert_eq!(flow.mode(), Mode::DayOver);
}

#[test]
fn nothing_is_continued_once_a_reload_is_on_its_way() {
    let mut flow = RunFlow::new(false);
    flow.show_ending();
    flow.reload();
    assert_eq!(flow.mode(), Mode::Reloading);
    for left in [Mode::Ending.number(), Mode::Reloading.number()] {
        assert_eq!(flow.continued(left), Step::Nothing);
    }
}

/// A day of `spec`, `lost` or not yet begun.
fn day(spec: DaySpec, is_lost: bool) -> Day {
    let ground = Ground {
        home: None,
        route: None,
    };
    let rules = DayRules {
        is_invincible: false,
        daylight: 1.0,
    };
    let mut day = Day::new(spec, rules, base::Vec2::ZERO, ground);
    if is_lost {
        day.engage(&mut Vec::new());
        day.tick(1000.0, base::Vec2::ZERO, ground, &mut Vec::new());
    }
    day
}

#[test]
fn escape_opens_a_pause_by_the_screen_that_stands() {
    let unbegun = day(DaySpec::for_day(3, 100.0), false);
    let lost = day(DaySpec::for_day(3, 100.0), true);
    let section = day(
        DaySpec::for_section(1, 100.0, "", DEFAULT_ESCAPE_BAG),
        false,
    );
    let mut flow = RunFlow::new(false);
    assert!(!flow.takes_a_pause(&unbegun), "the boot");
    flow.open_title();
    assert!(!flow.takes_a_pause(&unbegun), "the title");
    flow.open_brief(&mut Vec::new());
    assert!(flow.takes_a_pause(&unbegun), "a day's brief");
    assert!(!flow.takes_a_pause(&section), "a section's brief");
    assert!(!flow.takes_a_pause(&lost), "the day says no");
    flow.escape_won();
    assert!(!flow.takes_a_pause(&section), "the epilogue");
    flow.show_ending();
    assert!(!flow.takes_a_pause(&unbegun), "the ending a load came to");
    let mut won = day(
        DaySpec::for_section(1, 100.0, "", DEFAULT_ESCAPE_BAG),
        false,
    );
    won.engage(&mut Vec::new());
    won.reach_the_exit();
    assert!(flow.takes_a_pause(&won), "over a won run's ending");
    flow.reload();
    assert!(!flow.takes_a_pause(&unbegun));
}

#[test]
fn a_section_lost_is_tried_again_behind_its_brief_until_the_run_is_over() {
    let mut flow = RunFlow::new(false);
    assert_eq!(flow.section_lost(false), Step::ShowOutcome);
    assert_eq!(
        flow.continued(Mode::SectionLost.number()),
        Step::RetrySection
    );
    assert_eq!(flow.mode(), Mode::Brief);
    flow.section_lost(true);
    assert_eq!(flow.continued(Mode::RunOver.number()), Step::ShowEnding);
    assert_eq!(flow.continued(Mode::Ending.number()), Step::RestartRun);
    assert_eq!(flow.mode(), Mode::Reloading);
    flow.escape_won();
    let spec = DaySpec::for_section(2, 100.0, "", DEFAULT_ESCAPE_BAG);
    assert!(flow.escape_screen_waits(&spec));
    assert!(!flow.escape_screen_waits(&DaySpec::for_day(1, 100.0)));
}

#[test]
fn only_an_escape_a_run_handed_over_has_a_run_behind_it() {
    for (opening, stands) in [
        (Opening::Fresh, false),
        (Opening::Resumed, false),
        (Opening::CarriedFromCheckpoint, false),
        (Opening::EscapeHandedOver, true),
        (Opening::EscapeResumed, true),
        (Opening::EscapeByFlag, false),
    ] {
        let mut flow = RunFlow::new(false);
        flow.set_opening(opening);
        assert_eq!(
            (flow.opening(), flow.escape_from_a_run()),
            (opening, stands)
        );
    }
}

#[test]
fn only_a_sections_brief_and_the_epilogue_hold_escape_back() {
    let section = DaySpec::for_section(1, 100.0, "", DEFAULT_ESCAPE_BAG);
    let mut flow = RunFlow::new(false);
    assert!(!flow.escape_screen_waits(&section), "no screen");
    flow.open_title();
    assert!(!flow.escape_screen_waits(&section));
    flow.open_brief(&mut Vec::new());
    assert!(flow.escape_screen_waits(&section));
    flow.engage();
    assert!(!flow.escape_screen_waits(&section));
    flow.show_ending();
    assert_eq!(flow.continued(Mode::Ending.number()), Step::RestartRun);
}

#[test]
fn every_mode_has_a_number_of_its_own_and_a_scenes_ending_plays_it_again() {
    let modes = [
        Mode::Booting,
        Mode::Title,
        Mode::Brief,
        Mode::Walking,
        Mode::DayOver,
        Mode::BackToCheckpoint,
        Mode::IntoEscape,
        Mode::SectionLost,
        Mode::RunOver,
        Mode::Ending,
        Mode::Epilogue,
        Mode::Reloading,
    ];
    for (i, mode) in modes.iter().enumerate() {
        assert!(
            modes[..i]
                .iter()
                .all(|other| other.number() != mode.number())
        );
    }
    let mut flow = RunFlow::new(true);
    flow.show_ending();
    assert_eq!(flow.continued(Mode::Ending.number()), Step::ReloadScene);
}
