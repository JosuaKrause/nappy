//! How a figure is turned and stands, from what is seen of its event.

use super::*;
use base::{CitySizes, StreetLattice};
use rows::EventCatalogue;

/// A robber who waits, as he is seen.
fn waiting_robber() -> (EventNow, EventSeen) {
    let lattice = std::rc::Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows
        .all()
        .iter()
        .find(|row| row.look().picture() == Look::Robber && row.waits_for_her());
    let mut now = EventNow::standing(row.expect("a robber"), Vec2::new(300.0, 300.0));
    now.is.waiting = true;
    now.is.telegraphing = false;
    now.is.pursuing = true;
    let mut seen = EventSeen::of(&now);
    seen.facing = Vec2::RIGHT;
    (now, seen)
}

#[test]
fn he_looks_at_her_while_he_waits_and_the_way_he_goes_afterwards() {
    let (mut now, mut seen) = waiting_robber();
    let mut figure = Figure::default();
    figure.face(Vec2::RIGHT);
    seen.looks_at_her = Some(Vec2::new(0.0, 50.0));
    figure.go_on(&now, &mut seen);
    assert_eq!(seen.way, 2, "down the screen, to her");
    now.is.waiting = false;
    figure.go_on(&now, &mut seen);
    assert_eq!(seen.way, 0, "the way he goes");
    seen.facing = Vec2::new(0.91, 0.42);
    figure.go_on(&now, &mut seen);
    assert_eq!(
        seen.way, 0,
        "a turn a little past the next view changes nothing"
    );
}

#[test]
fn he_shifts_about_only_while_he_stands_and_looks_about_only_while_he_waits() {
    let (mut now, mut seen) = waiting_robber();
    let mut figure = Figure::default();
    let (mut shifted, mut looked) = (0, 0);
    for step in 0..3600 {
        seen.clock = f64::from(step) / 60.0;
        figure.go_on(&now, &mut seen);
        shifted += usize::from(seen.stands[0].weight != ports::StandsOn::Both);
        looked += usize::from(seen.stands[0].looks != ports::LooksTo::Ahead);
    }
    assert!(
        shifted > 0 && looked > 0,
        "a minute's wait: {shifted} {looked}"
    );
    now.is.waiting = false;
    seen.is_walking = true;
    seen.facing = Vec2::RIGHT;
    let walking = {
        figure.go_on(&now, &mut seen);
        seen.stands[0]
    };
    for step in 3600..7200 {
        seen.clock = f64::from(step) / 60.0;
        figure.go_on(&now, &mut seen);
        assert_eq!(seen.stands[0], walking, "his legs carry him");
    }
}
