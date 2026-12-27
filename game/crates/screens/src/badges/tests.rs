use super::*;
use base::{CitySizes, StreetLattice};
use rows::event_catalogue::EventCatalogue;

fn subject(row: &Rc<EventDef>, live: Option<u32>, is_shown: bool) -> Subject {
    Subject {
        live: live.map(|seat| EventId { seat, filling: 1 }),
        row: Rc::clone(row),
        logged_name: row.id().to_owned(),
        place: Vec2::new(900.0, 0.0),
        is_shown,
        seconds_left: 1.0,
    }
}

#[test]
fn a_warned_thing_keeps_its_badge_until_it_is_seen_and_then_has_none() {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows
        .all()
        .iter()
        .find(|row| row.announces_its_coming(tuning::WALK_SPEED))
        .expect("a row that announces");
    let mut model = BadgeModel::default();
    let here = Vec2::ZERO;
    model.step(here, &[subject(row, None, false)]);
    assert_eq!(model.coming().len(), 1);
    model.step(here, &[subject(row, Some(3), false)]);
    assert_eq!(model.coming().len(), 1);
    model.step(here, &[subject(row, Some(3), true)]);
    assert!(model.coming().is_empty());
    model.step(here, &[subject(row, Some(3), false)]);
    assert!(model.coming().is_empty());
}
