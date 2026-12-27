//! Who is after her already, which way he is looked for first and which walk sends nobody.

use super::*;
use crate::sent_to_her::testing::{Street, at};
use base::Cell;
use rows::day_spec::DEFAULT_ESCAPE_BAG;

fn start(street: &mut Street) -> Start {
    let start = Start {
        at: at(Cell::new(20, 2)),
        clear: true,
        beside: false,
        across: false,
    };
    street.ways.start = Some(start);
    start
}

/// Asks for one and lets his badge go up.
fn asked(street: &mut Street, pursuer: &mut PosterPursuer) -> Sent {
    let spec = DaySpec::for_day(9, 300.0);
    pursuer.ask_for_one(&spec, &mut street.around())
}

fn the_warning(street: &Street) -> Warned {
    let [badge] = &street.warnings.badges()[..] else {
        panic!("one badge: {}", street.warnings.badges().len());
    };
    street.warnings.get(badge.id).expect("it is up").clone()
}

#[test]
fn his_badge_keeps_the_way_from_her_to_where_he_starts() {
    let mut street = Street::new();
    let start = start(&mut street);
    asked(&mut street, &mut PosterPursuer::default());
    let ComesBy::OutOfSight { bearing, .. } = the_warning(&street).way else {
        panic!("sent from out of her sight");
    };
    assert_eq!(bearing, (start.at - street.her.place).normalized());
}

#[test]
fn another_is_sent_once_the_last_is_leaving() {
    let mut street = Street::new();
    start(&mut street);
    let mut pursuer = PosterPursuer::default();
    asked(&mut street, &mut pursuer);
    let warning = the_warning(&street);
    let ComesBy::OutOfSight { start, bearing } = warning.way else {
        panic!("sent from out of her sight");
    };
    street.warnings.clear();
    let came = pursuer.comes(&warning, start, bearing, &mut street.around());
    let Comes::Came(events) = came else {
        panic!("he came");
    };
    assert_eq!(asked(&mut street, &mut pursuer), Sent::Nothing);
    let mut around = street.around();
    let word = ports::EventWord::Retire;
    around.events.tell(&mut around.on, None, events[0], word);
    assert_eq!(asked(&mut street, &mut pursuer), Sent::Owed);
}

#[test]
fn a_walk_that_sends_nobody_for_a_torn_poster_sends_nobody() {
    let mut street = Street::new();
    start(&mut street);
    let escape = DaySpec::for_section(2, 60.0, "", DEFAULT_ESCAPE_BAG);
    assert!(!escape.sends_a_pursuer_for_a_torn_poster());
    let answer = PosterPursuer::default().ask_for_one(&escape, &mut street.around());
    assert_eq!(answer, Sent::Nothing);
    assert!(street.warnings.badges().is_empty());
}

#[test]
fn which_way_up_her_street_he_is_looked_for_first_is_drawn_for_each_run() {
    let first_look = |seed: i64| {
        let mut street = Street::new();
        street.run.header_mut().use_seed(seed);
        asked(&mut street, &mut PosterPursuer::default());
        street.ways.looked_along.borrow()[0][0]
    };
    let looks: Vec<Vec2> = (0..16).map(first_look).collect();
    assert!(
        looks.contains(&Vec2::UP) && looks.contains(&Vec2::DOWN),
        "{looks:?}"
    );
}

#[test]
fn with_no_place_as_his_badge_ends_he_is_waited_for() {
    let mut street = Street::new();
    start(&mut street);
    let mut pursuer = PosterPursuer::default();
    asked(&mut street, &mut pursuer);
    let warning = the_warning(&street);
    let ComesBy::OutOfSight { start, bearing } = warning.way else {
        panic!("sent from out of her sight");
    };
    street.ways.start = None;
    street.ways.refused.push(start.at);
    let came = pursuer.comes(&warning, start, bearing, &mut street.around());
    assert_eq!(came, Comes::NotYet);
}
