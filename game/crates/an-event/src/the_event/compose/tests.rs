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

#[test]
fn a_row_has_the_abilities_of_what_it_says_and_no_other() {
    use AbilityKind::*;
    let kinds = |set: fn(&mut rows::EventDraft)| -> Vec<AbilityKind> {
        let row = crate::the_event::testing::row_of(set);
        compose(&row, &StandIns)
            .iter()
            .map(|one| one.kind())
            .collect()
    };
    assert_eq!(kinds(|_| {}), [Departure]);
    let waits = kinds(|d| d.notice = Some(rows::NoticeSpec::at(9.0)));
    assert_eq!(waits, [Departure, NoticeRun]);
    let holds = kinds(|d| d.hold = rows::HoldSpec::for_seconds(1.0));
    assert_eq!(holds, [Departure, Hold]);
    let comes = kinds(|d| {
        d.spawn_mode = rows::event_def::SpawnMode::TowardPlayer;
        d.warning = d.warning.unannounced();
    });
    assert_eq!(comes, [Departure, Unreachable]);
    let announced = kinds(|d| d.spawn_mode = rows::event_def::SpawnMode::TowardPlayer);
    assert_eq!(announced, [Departure]);
    let set_off = kinds(|d| {
        d.set_off_within = 9.0;
        d.route = rows::RouteSpec::at(9.0, rows::route_spec::Kind::AlongStreet);
    });
    assert_eq!(set_off, [Departure, SetOffRun, RouteWalk]);
    assert_eq!(kinds(|d| d.set_off_within = 9.0), [Departure]);
    let seen = kinds(|d| {
        d.warning = d.warning.from_the_moment_she_sees_it(1.0, 9.0);
        d.body = rows::BodySpec::solid(base::GroundShape::point(8.0)).walked_into();
    });
    assert_eq!(seen, [SeenWarning, Departure, Bump]);
}
