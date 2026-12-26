//! Carried over from `tests/test_site_crew.gd`.

use super::*;
use crate::test_art;

#[test]
fn two_work_there_and_every_picture_and_shadow_of_theirs_is_there() {
    for runs_up in [false, true] {
        let crew = at(runs_up);
        assert_eq!(crew.len(), 2);
        for worker in crew {
            for named in worker.pictures() {
                assert!(test_art::exists(&named), "{named}");
                assert!(test_art::exists(&format!("{named}_shadow")), "{named}");
            }
        }
    }
}

#[test]
fn both_begin_again_together() {
    for runs_up in [false, true] {
        let crew = at(runs_up);
        assert!(base::floats::is_equal_approx(
            crew[0].round_seconds(),
            crew[1].round_seconds()
        ));
        assert!(crew[0].has_shadows() && crew[1].has_shadows());
    }
}

#[test]
fn who_digs_moves_on_within_half_a_second() {
    for runs_up in [false, true] {
        let crew = at(runs_up);
        let digger = &crew[1];
        let steps = base::floats::roundi(digger.round_seconds() / STEP);
        let (mut still, mut longest) = (0.0, 0.0);
        for step in 0..steps {
            let now = (step as f64 + 0.5) * STEP;
            still = if digger.picture(now) == digger.picture(now + STEP) {
                still + STEP
            } else {
                0.0
            };
            longest = base::floats::maxf(longest, still);
        }
        assert!(longest < 0.5, "{longest}");
    }
}
