//! Which name each thing told is counted under. Every name is written out as text: the counter's page holds them, and a
//! renamed one starts a new series there.

use super::*;
use base::{BuildInfo, CityExit, Vec2};
use facts::EventId;
use ports::FakePage;
use rows::RunConfig;

/// A counter behind an open gate, its page, and what it is handed of the run.
struct Handed {
    counter: VisitCounter,
    page: FakePage,
    at: Counted,
}

fn counter() -> Handed {
    Handed {
        counter: VisitCounter::new(Gate::open()),
        page: FakePage::default(),
        at: Counted {
            run_day: 1,
            hard: false,
            walk_day: 1,
        },
    }
}

impl Handed {
    /// The names `told` is counted under.
    fn hear(&mut self, told: Told) -> Vec<String> {
        self.counter.hear(&told, self.at, &mut self.page);
        std::mem::take(&mut self.page.counts)
    }

    fn begin(&mut self, day: i64) -> Vec<String> {
        self.at.walk_day = day;
        self.hear(Told::DayStarted)
    }
}

fn ended(day: u32, result: DayResult, cause: &str) -> Told {
    Told::DayEnded {
        day,
        result,
        cause: cause.to_owned(),
        elapsed: 3.0,
    }
}

const EVENT: EventId = EventId {
    seat: 0,
    filling: 1,
};

#[test]
fn a_closed_gate_counts_nothing() {
    let mut page = FakePage::default();
    let config = rows::RunConfig::parse(&[], "", false, false, None, false);
    let build = base::BuildInfo {
        version: "v",
        commit: "c",
        channel: base::BuildInfo::RELEASE,
    };
    let mut counter = VisitCounter::new(Gate::of(
        base::THE_NEW_GAME_HAS_TAKEN_OVER,
        &config,
        &build,
        true,
    ));
    counter.hear(&Told::PosterTorn, Counted::default(), &mut page);
    assert!(page.counts.is_empty());
}

#[test]
fn every_line_that_is_counted_has_its_name() {
    let mut c = counter();
    c.begin(3);
    for (told, name) in [
        (
            Told::EventSighted("burning_building"),
            "nappy-day-3-seen-fire",
        ),
        (
            Told::EventLitUnmet("burning_building"),
            "nappy-day-3-fire-unmet",
        ),
        (Told::CityWentDark, "nappy-day-3-blackout"),
        (
            Told::PursuitWarned("charging_dog"),
            "nappy-day-3-dog-warned",
        ),
        (
            Told::PursuitBegan("charging_dog_tutorial"),
            "nappy-day-3-dog-tutorial-chased",
        ),
        (
            Told::PursuitCaught("alley_robbery"),
            "nappy-day-3-alley-robbery-caught",
        ),
        (
            Told::PursuitCutShort("task_guard"),
            "nappy-day-3-task-guard-ended",
        ),
        (
            Told::PursuitEnded {
                row: "charging_dog",
                shaken_off: true,
            },
            "nappy-day-3-dog-shaken",
        ),
        (
            Told::PursuitEnded {
                row: "charging_dog",
                shaken_off: false,
            },
            "nappy-day-3-dog-outlasted",
        ),
        (
            Told::EncounterSeen {
                day: 4,
                name: "dog_walker".to_owned(),
            },
            "nappy-day-4-seen-dog-walker",
        ),
        (
            Told::EncounterInfluenced {
                day: 4,
                name: "pelican".to_owned(),
                seen: true,
            },
            "nappy-day-4-influenced-pelican",
        ),
        (
            Told::EncounterInfluenced {
                day: 4,
                name: "crew_van".to_owned(),
                seen: false,
            },
            "nappy-day-4-influenced-unseen-crew-van",
        ),
        (Told::RunBoutBegan { day: 2 }, "nappy-day-2-ran"),
        (
            Told::PelicanSpawned(EVENT, "cyclist"),
            "nappy-day-3-pelican-spawned",
        ),
        (
            Told::PelicanSighted(EVENT, "cyclist"),
            "nappy-day-3-pelican-seen",
        ),
        (
            Told::PelicanExcitedHer(EVENT, "cyclist"),
            "nappy-day-3-pelican-excited",
        ),
        (
            Told::PelicanStruckHer(EVENT, "cyclist"),
            "nappy-day-3-pelican-hit",
        ),
        (Told::PosterTorn, "nappy-day-3-poster-torn"),
        (Told::PosterPursuitSent, "nappy-day-3-poster-pursuit"),
        (Told::PasserByTaken, "nappy-day-3-van-took-a-passer-by"),
        (Told::PlayerDetained("chatting_mother"), "nappy-day-3-chat"),
        (
            Told::PlayerDetained("checkpoint_hut"),
            "nappy-day-3-checkpoint",
        ),
        (Told::EscapeBegun, "nappy-escape-begun"),
        (Told::EscapeCityEntered, "nappy-escape-city"),
        (
            Told::EscapeLost {
                section: 1,
                result: DayResult::LostCrying,
            },
            "nappy-escape-lost",
        ),
        (Told::EscapeOut(CityExit::Bridge), "nappy-escape-out"),
        (Told::RunRestarted { day: 9 }, "nappy-day-9-restarted"),
        (Told::RunEnded(Ending::Bad), "nappy-ending-bad"),
        (Told::RunEnded(Ending::Neutral), "nappy-ending-neutral"),
        (Told::RunEnded(Ending::Good), "nappy-ending-good"),
        (
            Told::WentBackToACheckpoint {
                day: 8,
                lost_day: 11,
            },
            "nappy-checkpoint-8-from-day-11",
        ),
        (
            Told::ControlsChosen {
                joystick: true,
                by_key: false,
            },
            "nappy-controls-joystick",
        ),
        (
            Told::ControlsChosen {
                joystick: false,
                by_key: false,
            },
            "nappy-controls-tap",
        ),
        (
            Told::ControlsChosen {
                joystick: false,
                by_key: true,
            },
            "nappy-controls-keys",
        ),
        (
            Told::ControlsChosen {
                joystick: true,
                by_key: true,
            },
            "nappy-controls-keys",
        ),
    ] {
        assert_eq!(c.hear(told.clone()), [name], "{told:?}");
    }
}

#[test]
fn what_nobody_counts_sends_nothing() {
    let mut c = counter();
    c.begin(3);
    for told in [
        Told::EventSighted("dog_walker"),
        Told::EventLitUnmet("dog_walker"),
        Told::DayPlanned,
        Told::NervesChanged(1),
        Told::CrowdBumped(Vec2::ZERO, None),
        Told::CarNearMiss(Vec2::ZERO, 1.0),
        Told::CarStruck(1.0),
        Told::ReachedTheExit,
        Told::TutorialPlaceEntered(WalkPlace::None),
    ] {
        assert!(c.hear(told.clone()).is_empty(), "{told:?}");
    }
}

#[test]
fn a_day_ends_under_its_result_and_only_two_results_name_a_cause() {
    let mut c = counter();
    for (result, cause, name) in [
        (DayResult::Won, "", "nappy-day-2-won"),
        (DayResult::Won, "car", "nappy-day-2-won"),
        (DayResult::LostTimeout, "car", "nappy-day-2-lost-timeout"),
        (DayResult::LostCrying, "", "nappy-day-2-lost-crying"),
        (
            DayResult::LostCrying,
            "traffic",
            "nappy-day-2-lost-crying-traffic",
        ),
        (
            DayResult::LostHardFail,
            "car",
            "nappy-day-2-lost-hard-fail-car",
        ),
        (DayResult::LostHardFail, "", "nappy-day-2-lost-hard-fail"),
    ] {
        assert_eq!(c.hear(ended(2, result, cause)), [name]);
    }
}

#[test]
fn each_day_begun_is_counted_and_a_hard_run_counts_it_twice() {
    let mut c = counter();
    assert_eq!(c.begin(4), ["nappy-day-4-began"]);
    c.at.hard = true;
    assert_eq!(
        c.begin(16),
        ["nappy-day-16-began", "nappy-day-16-began-hard"]
    );
}

#[test]
fn a_hard_run_sends_the_copy_of_the_day_behind_its_title() {
    let mut c = counter();
    assert_eq!(
        c.hear(Told::RunModeChosen {
            hard: false,
            day: 1
        }),
        ["nappy-mode-normal"]
    );
    assert_eq!(
        c.hear(Told::RunModeChosen { hard: true, day: 1 }),
        ["nappy-mode-hard", "nappy-day-1-began-hard"]
    );
}

#[test]
fn what_happens_is_counted_under_the_walk_last_begun_and_before_any_under_the_runs_day() {
    let mut c = counter();
    c.at.run_day = 7;
    assert_eq!(c.hear(Told::PosterTorn), ["nappy-day-7-poster-torn"]);
    c.begin(15);
    c.at.run_day = 14;
    assert_eq!(c.hear(Told::PosterTorn), ["nappy-day-15-poster-torn"]);
}

#[test]
fn a_run_is_counted_fresh_or_resumed_once_and_its_own_reload_not_at_all() {
    let mut c = counter();
    let resumed = |resumed| Told::RunBegun { day: 6, resumed };
    assert_eq!(c.hear(resumed(true)), ["nappy-run-resumed-day-6"]);
    assert!(c.hear(resumed(true)).is_empty());
    assert_eq!(c.hear(resumed(false)), ["nappy-run-fresh"]);
    let mut fresh = counter();
    assert_eq!(fresh.hear(resumed(false)), ["nappy-run-fresh"]);
    assert!(fresh.hear(resumed(true)).is_empty());
}

#[test]
fn day_one_milestones_are_sent_once_an_attempt_and_only_on_day_one() {
    let mut c = counter();
    c.begin(1);
    let passed = || Told::EncounterPassed {
        day: 1,
        name: "bus".to_owned(),
    };
    assert_eq!(c.hear(passed()), ["nappy-day-1-first-obstacle"]);
    assert!(c.hear(passed()).is_empty());
    assert_eq!(c.hear(Told::RoadEntered), ["nappy-day-1-first-crossing"]);
    assert!(c.hear(Told::RoadEntered).is_empty());
    assert_eq!(
        c.hear(Told::CalmGroundEntered),
        ["nappy-day-1-park-reached"]
    );
    assert_eq!(c.hear(Told::ReturnBegan), ["nappy-day-1-asleep"]);
    assert!(c.hear(Told::ReturnBegan).is_empty());
    c.begin(1);
    assert_eq!(c.hear(Told::RoadEntered), ["nappy-day-1-first-crossing"]);
    c.begin(2);
    assert!(c.hear(passed()).is_empty());
    assert!(c.hear(Told::RoadEntered).is_empty());
    assert!(c.hear(Told::CalmGroundEntered).is_empty());
    assert_eq!(c.hear(Told::ReturnBegan), ["nappy-day-2-asleep"]);
    c.begin(3);
    assert!(c.hear(Told::ReturnBegan).is_empty());
}

#[test]
fn day_two_milestones_are_the_places_of_the_route_once_an_attempt() {
    let mut c = counter();
    c.begin(2);
    for (place, name) in [
        (
            WalkPlace::RememberedParkJunction,
            "nappy-day-2-old-park-reached",
        ),
        (WalkPlace::RememberedPark, "nappy-day-2-old-park-entered"),
        (WalkPlace::DeadEnd, "nappy-day-2-dead-end"),
        (WalkPlace::Park, "nappy-day-2-park-reached"),
    ] {
        assert_eq!(c.hear(Told::TutorialPlaceEntered(place)), [name]);
        assert!(c.hear(Told::TutorialPlaceEntered(place)).is_empty());
    }
    c.begin(1);
    assert!(
        c.hear(Told::TutorialPlaceEntered(WalkPlace::Park))
            .is_empty()
    );
}

#[test]
fn a_step_the_calendar_does_not_know_is_counted_as_a_task() {
    let mut c = counter();
    c.begin(5);
    assert_eq!(
        c.hear(Told::ResistanceStepCompleted(40)),
        ["nappy-day-5-task-done"]
    );
    assert_eq!(
        c.hear(Told::ResistanceStepFailed(40)),
        ["nappy-day-5-task-skipped"]
    );
}

#[test]
fn a_mark_seen_that_was_never_offered_is_counted_under_the_walk() {
    let mut c = counter();
    c.begin(5);
    assert_eq!(
        c.hear(Told::ResistanceMarkSeen(1)),
        ["nappy-day-5-mark-seen"]
    );
}

/// Step 1 is a chalk mark, step 2 the task it unlocks, by the calendar of the resistance.
#[test]
fn a_step_is_counted_as_its_kind_under_the_day_that_offered_it() {
    let mut c = counter();
    c.begin(5);
    c.hear(Told::ResistanceContactAvailable(1));
    c.hear(Told::ResistanceContactAvailable(2));
    assert_eq!(
        c.hear(Told::ResistanceMarkSeen(1)),
        ["nappy-day-5-mark-seen"]
    );
    c.begin(6);
    assert_eq!(
        c.hear(Told::ResistanceMarkSeen(1)),
        ["nappy-day-5-mark-seen"]
    );
    assert_eq!(
        c.hear(Told::ResistanceStepCompleted(1)),
        ["nappy-day-5-mark-read"]
    );
    assert_eq!(
        c.hear(Told::ResistanceStepFailed(2)),
        ["nappy-day-5-task-skipped"]
    );
    // Neither stands open any more, so each is counted under the walk that now is.
    assert_eq!(
        c.hear(Told::ResistanceStepCompleted(2)),
        ["nappy-day-6-task-done"]
    );
    assert_eq!(
        c.hear(Told::ResistanceStepFailed(1)),
        ["nappy-day-6-mark-missed"]
    );
}

#[test]
fn a_day_that_ends_counts_each_step_still_open_on_it_in_the_order_offered() {
    let mut c = counter();
    c.begin(5);
    c.hear(Told::ResistanceContactAvailable(2));
    c.hear(Told::ResistanceContactAvailable(1));
    c.begin(6);
    c.hear(Told::ResistanceContactAvailable(3));
    assert_eq!(c.hear(ended(9, DayResult::Won, "")), ["nappy-day-9-won"]);
    assert_eq!(
        c.hear(ended(5, DayResult::Won, "")),
        [
            "nappy-day-5-won",
            "nappy-day-5-task-skipped",
            "nappy-day-5-mark-missed"
        ]
    );
    assert_eq!(c.hear(ended(5, DayResult::Won, "")), ["nappy-day-5-won"]);
    assert_eq!(
        c.hear(ended(6, DayResult::Won, "")),
        ["nappy-day-6-won", "nappy-day-6-mark-missed"]
    );
}

/// Each once for as long as the page is open: a browser that keeps nothing refuses every write.
#[test]
fn a_fault_of_the_store_is_counted_once_under_its_own_name() {
    let mut counter = VisitCounter::new(Gate::open());
    let mut page = FakePage::default();
    let at = Counted::default();
    for operation in 1..3 {
        let kept = Told::SaveSettled {
            operation,
            kept: true,
        };
        counter.hear(&kept, at, &mut page);
        assert!(operation > 1 || page.counts.is_empty(), "it was kept");
        let refused = Told::SaveSettled {
            operation,
            kept: false,
        };
        counter.hear(&refused, at, &mut page);
        let refused = Told::SaveDeletionSettled {
            operation,
            kept: false,
        };
        counter.hear(&refused, at, &mut page);
        for fault in [
            StoreFault::OldSaveDidNotCome,
            StoreFault::OldSaveIsBroken,
            StoreFault::SaveIsBroken,
        ] {
            counter.hear_a_fault(fault, &mut page);
        }
    }
    assert_eq!(
        page.counts,
        [
            "nappy-fault-save-not-kept",
            "nappy-fault-old-save-did-not-come",
            "nappy-fault-old-save-broken",
            "nappy-fault-save-broken",
        ]
    );
}

#[test]
fn a_deletion_the_browser_did_not_keep_is_a_fault_as_a_write_is() {
    let mut counter = VisitCounter::new(Gate::open());
    let mut page = FakePage::default();
    for kept in [true, false] {
        let settled = Told::SaveDeletionSettled { operation: 1, kept };
        counter.hear(&settled, Counted::default(), &mut page);
        assert_eq!(page.counts.len(), usize::from(!kept));
    }
    assert_eq!(page.counts, ["nappy-fault-save-not-kept"]);
}

#[test]
fn a_page_that_may_not_count_counts_no_fault_of_the_store() {
    let config = RunConfig::parse(&[], "", false, false, None, false);
    let candidate = BuildInfo {
        version: "v1",
        commit: "abc",
        channel: BuildInfo::RELEASE_CANDIDATE,
    };
    let mut counter = VisitCounter::new(Gate::of(true, &config, &candidate, true));
    let mut page = FakePage::default();
    counter.hear_a_fault(StoreFault::OldSaveIsBroken, &mut page);
    assert!(page.counts.is_empty());
}
