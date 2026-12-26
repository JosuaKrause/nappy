//! Which ground a field that outruns its crowd is owed walkers on, over streets drawn by hand. Nobody walks here.

use super::*;
use crate::keeper::tests::bare_streets;
use base::{Vec2, tuning};
use facts::{CityMap, Today};

const WALKERS: usize = 200;
/// The px the field is carried between two asks.
const STEP: f64 = 16.0;

struct City {
    map: CityMap,
    today: Today,
    field: Field,
}

impl City {
    fn new() -> Self {
        let map = bare_streets().1;
        Self {
            today: Today::new(&map),
            field: Field::new(&map),
            map,
        }
    }
    fn middle(&self) -> Vec2 {
        self.now().world_size() * 0.5
    }
    fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }
    fn look_at(&mut self, at: Vec2) {
        let city = CityNow {
            map: &self.map,
            today: &self.today,
        };
        self.field.center_on(city, at);
    }
    fn owed(&self, streets: &mut StreetsComingIn) -> Vec<Seat> {
        streets.owed(self.now(), &self.field)
    }
}

fn streets() -> StreetsComingIn {
    StreetsComingIn::new(WALKERS as i64, Random::new(7))
}

#[test]
fn a_field_that_stands_is_owed_its_crowd_once() {
    let mut city = City::new();
    city.look_at(city.middle());
    let mut streets = streets();
    let owed = city.owed(&mut streets).len();
    assert!(owed > WALKERS / 2 && owed <= WALKERS, "{owed}");
    assert_eq!(city.owed(&mut streets), []);
}

/// Each walker is owed to a street of the field, to a stretch of it the field did not cover at the last ask.
#[test]
fn every_stretch_owed_is_ground_the_field_has_just_come_to() {
    let mut city = City::new();
    let from = city.middle() - Vec2::new(700.0, 0.0);
    city.look_at(from);
    let mut streets = streets();
    city.owed(&mut streets);
    let mut owed = 0;
    for tick in 1..=60 {
        let had = [false, true].map(|runs_up| {
            let field = &city.field;
            (
                field.corridors_in_the_box(runs_up),
                field.along_bounds(runs_up),
            )
        });
        city.look_at(from + Vec2::new(STEP * f64::from(tick), 0.0));
        for seat in city.owed(&mut streets) {
            owed += 1;
            let (corridors, bounds) = had[usize::from(seat.runs_up)];
            let had_it = seat.corridor >= corridors.0 && seat.corridor <= corridors.1;
            // Ends are kept in 32 bits.
            let covers = seat.along.0 < bounds.1 - 0.01 && seat.along.1 > bounds.0 + 0.01;
            assert!(!(had_it && covers), "{seat:?} of {bounds:?}");
            let now = city.field.corridors_in_the_box(seat.runs_up);
            assert!(seat.corridor >= now.0 && seat.corridor <= now.1, "{seat:?}");
        }
    }
    assert!(owed > 0);
}

/// Carried its own length the field meets as much street as it holds, so it is owed about the crowd it held, and the
/// streets are as full when it has moved on as when it stood.
#[test]
fn a_field_carried_its_own_length_is_owed_about_a_crowd() {
    let length = tuning::CROWD_FIELD_RADIUS * 2.0;
    for way in [Vec2::RIGHT, Vec2::DOWN] {
        let mut city = City::new();
        let from = city.middle() - way * (length * 0.5);
        city.look_at(from);
        let mut streets = streets();
        let held = city.owed(&mut streets).len();
        let mut owed = 0;
        for tick in 1..=(length / STEP).ceil() as i32 {
            city.look_at(from + way * (STEP * f64::from(tick)));
            owed += city.owed(&mut streets).len();
        }
        let share = owed as f64 / held as f64;
        assert!((share - 1.0).abs() < 1.0 / 3.0, "{way:?}: {owed} of {held}");
    }
}
