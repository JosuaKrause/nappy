use super::stand_the_scars;
use crate::hand::{Day, PARK, ids, tiles_of};
use crate::{Given, Made, SILENCED_MAST};
use base::Cell;
use facts::Scar;

const PHASE: [fn(&Given<'_>, &mut Made); 1] = [stand_the_scars];
const AT: Cell = Cell::new(20, 20);

fn with_a_scar(id: &str, since_day: i64) -> Day {
    let mut day = Day::new(5);
    day.scars = vec![Scar {
        id: id.to_owned(),
        position: day.middle_of(AT),
        since_day,
    }];
    day
}

#[test]
fn what_an_earlier_day_left_stands_again_where_it_happened() {
    let day = with_a_scar("busker", 4);
    let made = day.after(&PHASE);
    assert_eq!(tiles_of(&day, &made, "busker"), [AT]);
}

#[test]
fn what_is_left_today_or_later_stands_from_tomorrow_on() {
    for since_day in [5, 6] {
        let day = with_a_scar("busker", since_day);
        assert!(day.after(&PHASE).events().placements().is_empty());
    }
}

#[test]
fn a_silenced_mast_is_the_masts_to_stand_and_an_unknown_mark_stands_nothing() {
    for id in [SILENCED_MAST, "no_such_row"] {
        let day = with_a_scar(id, 2);
        assert!(ids(&day.after(&PHASE)).is_empty());
    }
}

#[test]
fn a_scar_that_would_lie_on_the_routes_ground_or_take_her_line_is_not_stood_today() {
    let mut day = with_a_scar("busker", 2);
    day.makes.fakes.rule.0 = vec![AT];
    assert!(ids(&day.after(&PHASE)).is_empty());
    day.makes.fakes.rule.0.clear();
    day.makes.takes_her_line = vec![AT];
    assert!(ids(&day.after(&PHASE)).is_empty());
}

#[test]
fn a_scar_spoils_no_park_she_could_settle_in() {
    let mut day = with_a_scar("busker", 2);
    let inside = day.map.calm_area_rect(PARK).center();
    day.scars[0].position = day.middle_of(inside);
    let made = day.after(&PHASE);
    assert_eq!(made.events().placements().len(), 1);
    assert!(!made.events().is_spoiled(PARK));
}

/// A mark is the row as the run's heat makes it: what hunts on a hot day hunts where it was left too.
#[test]
fn a_scar_stands_as_the_heat_makes_its_row() {
    let mut day = with_a_scar("roadblock", 2);
    day.heat = 8;
    let cold = day.rows.by_id("roadblock").expect("the row");
    let hot = day.row("roadblock");
    let words = |row: &rows::EventDef| format!("{:?}", row.redraft());
    assert_ne!(words(&cold), words(&hot));
    let made = day.after(&PHASE);
    assert_eq!(words(made.events().placements()[0].row()), words(&hot));
}
