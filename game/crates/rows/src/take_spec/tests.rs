use super::*;
use crate::{DaySpec, EventCatalogue};
use base::{CitySizes, StreetLattice, tuning};
use std::rc::Rc;

/// The man who takes a passer-by runs inside the band every pursuer on foot is held to, its ends included, and a row
/// whose man runs outside it says so.
#[test]
fn a_man_who_runs_at_a_passer_by_outside_the_band_is_found_out() {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let van = rows.by_id("abduction").expect("the catalogue has the van");
    let man = rows.man_out_of(&van, &DaySpec::for_day(1, tuning::DAY_LENGTH_SECONDS));
    assert!(man.is_after_a_passer_by() && !man.runs_at_a_passer_by_outside_the_band());
    let outside = |pace: f64| {
        let take = TakeSpec {
            runs_at: pace,
            ..TakeSpec::a_passer_by()
        };
        let mut draft = man.redraft();
        draft.pursuit = man.pursuit().map(|chase| chase.after_a_passer_by(&take));
        draft.build().runs_at_a_passer_by_outside_the_band()
    };
    let (floor, ceiling) = (
        tuning::pursuit_speed_floor(),
        tuning::pursuit_speed_ceiling(),
    );
    assert!(outside(floor - 1.0) && outside(ceiling + 1.0));
    assert!(!outside(floor) && !outside(ceiling));
}
