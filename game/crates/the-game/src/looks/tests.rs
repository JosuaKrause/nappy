//! Every row of the catalogue has a look here that draws something of it, on the days of each force.

use super::*;
use crate::Made;
use crate::tried::table;
use base::{CitySizes, Rect, StreetLattice, Vec2};
use facts::BodyStance;
use paint::PictureNow;
use ports::{BirdSeen, EventNow};
use rows::EventCatalogue;
use std::rc::Rc;

mod men_at_a_row;

/// The rows with nothing of their own in the street.
const PLAIN: [LookFamily; 1] = [LookFamily::Plain];

fn list() -> DrawList {
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: Rect::new(0.0, 0.0, 4000.0, 4000.0),
        ..PictureNow::default()
    });
    list
}

#[test]
fn every_row_that_shows_in_the_street_is_drawn() {
    let made = Made::of(&table()).expect("the table is read");
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let at = Vec2::new(2000.0, 2000.0);
    for day in [3, 14] {
        let looks = EventLooks::of(&DaySpec::for_day(day, 210.0), &made.sizes);
        for row in rows.all() {
            let mut seen = EventSeen::of(&EventNow::standing(row, at));
            // A flock is its birds.
            seen.flock = vec![BirdSeen::default()];
            seen.stance = Some(Rc::new(BodyStance::by_the_lattice(row, at, Vec2::RIGHT)));
            let mut drawn = list();
            looks.draw(&seen, 1.0, made.pictures(), &mut drawn);
            let is_plain = PLAIN.contains(&look_family(row.look().picture()));
            assert_eq!(
                drawn.drawn().is_empty(),
                is_plain,
                "{} on day {day}",
                row.id()
            );
        }
    }
}
