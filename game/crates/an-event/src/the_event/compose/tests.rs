//! The order in which the abilities of the catalogue's rows take their turns.

use super::*;
use base::{CitySizes, StreetLattice};
use ports::FakeAbility;
use rows::EventCatalogue;

struct StandIns;

impl MakesTheOthers for StandIns {
    fn make(&self, kind: AbilityKind, _row: &Rc<EventDef>) -> Box<dyn Ability> {
        Box::new(FakeAbility {
            kind,
            steps: 0,
            steps_leaving: 0,
            asked: Vec::new(),
            can_begin: false,
        })
    }
}

#[test]
fn every_row_has_each_ability_once_and_in_the_order_they_need() {
    use AbilityKind::*;
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let mut seen = 0;
    for row in rows.all() {
        let kinds: Vec<AbilityKind> = compose(row, &StandIns)
            .iter()
            .map(|ability| ability.kind())
            .collect();
        let place = |kind| kinds.iter().position(|here| *here == kind);
        for kind in &kinds {
            assert_eq!(
                kinds.iter().filter(|here| *here == kind).count(),
                1,
                "{} {kind:?}",
                row.id()
            );
        }
        let comes_first = |first, then| match (place(first), place(then)) {
            (Some(first), Some(then)) => first < then,
            _ => true,
        };
        assert!(place(Departure).is_some(), "{}", row.id());
        for (first, then) in [
            (Flock, NoticeRun),
            (Investigation, CarDriving),
            (RouteWalk, Pursuit),
            (Pursuit, Grab),
            (Grab, Officer),
            (NoticeRun, RouteWalk),
            (SetOffRun, RouteWalk),
            (RouteWalk, Bump),
            (SeenWarning, Departure),
        ] {
            assert!(
                comes_first(first, then),
                "{}: {first:?} before {then:?}",
                row.id()
            );
        }
        if let Some(trail) = place(Trail) {
            seen += 1;
            assert_eq!(trail, kinds.len() - 1, "{}", row.id());
        }
        assert_eq!(
            place(RouteWalk).or(place(CarDriving)).is_some(),
            row.moves() || row.drives(),
            "{}",
            row.id()
        );
    }
    assert!(seen > 0, "a row that trails something was asked");
}
