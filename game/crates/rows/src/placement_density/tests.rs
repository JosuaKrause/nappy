//! The table of the events' density. Carries over `tests/test_placement_density.gd`.

use super::*;
use crate::placement_ground::Kind;

const VIEWS: [PlacementView; 3] = [
    PlacementView::OnTheRoute,
    PlacementView::RouteAdjacent,
    PlacementView::OffTheRoute,
];
const GROUNDS: [Kind; 4] = [Kind::Street, Kind::Junction, Kind::Alley, Kind::Open];

#[test]
fn every_day_has_a_share_for_every_ground_and_owes_her_moments() {
    for day in 1..=tuning::RUN_LENGTH_DAYS {
        for view in &VIEWS {
            for ground in GROUNDS {
                let share = events_per_hundred(view, ground, day);
                assert!(
                    (0.0..100.0).contains(&share),
                    "day {day}, {view:?}, {ground:?}"
                );
            }
        }
        assert!(moments_on(day) >= 1);
    }
}

#[test]
fn the_last_day_is_no_emptier_than_the_first() {
    let last = tuning::RUN_LENGTH_DAYS;
    for view in &VIEWS {
        for ground in GROUNDS {
            assert!(events_per_hundred(view, ground, last) >= events_per_hundred(view, ground, 1));
        }
    }
    assert!(moments_on(last) >= moments_on(1));
}

#[test]
fn a_day_reads_its_own_acts_column() {
    for (act, &from) in tuning::ACT_START_DAYS.iter().enumerate() {
        let next = tuning::ACT_START_DAYS.get(act + 1);
        for day in from..next.copied().unwrap_or(tuning::RUN_LENGTH_DAYS + 1) {
            assert_eq!(moments_on(day), MOMENTS_PER_ACT[act], "day {day}");
            let share = events_per_hundred(&PlacementView::RouteAdjacent, Kind::Junction, day);
            assert_eq!(share, EVENTS_PER_HUNDRED[1][1][act], "day {day}");
        }
    }
}
