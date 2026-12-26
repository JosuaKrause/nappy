//! The cars of an opening camera's way: enough of them in the picture the whole way, put down out of sight, each handed
//! out once and at its moment, none over what is shut. Carried from `tests/test_pan_timetable.gd`; the streets and the
//! camera are the comparison's fakes.

use super::old_game::{Places, Way};
use super::*;
use base::CitySizes;
use facts::map::city_draft::CityDraft;
use facts::map::today::Today;

const ROOM: f64 = 300.0;
const SECONDS: f64 = 6.0;

/// Up the screen at the opening shot's pace.
fn way() -> Way {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    // Beside the second street, whose lanes the fake leaves open whole.
    let middle = lattice.streets(true).middle_px(1);
    Way {
        start: Vec2::new(middle, 3600.0),
        pace: Vec2::new(0.0, -220.0),
        lasts: SECONDS,
        is_full: false,
    }
}

fn laid_out(way: &Way, seed: i64) -> PanTimetable {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let map = CityDraft::drawn(&lattice, &["."])
        .expect("a map of one tile")
        .finish();
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let mut timetable = PanTimetable::default();
    timetable.plan(city, way, &Places, ROOM, &mut Random::new(seed));
    timetable
}

/// Every entry as it is handed out, asked every step of the way, with the second it came at.
fn all_of(timetable: &mut PanTimetable) -> Vec<(f64, PannedCar)> {
    let mut found = Vec::new();
    for tick in 0..(SECONDS * 30.0) as u32 {
        let now = f64::from(tick) / 30.0;
        while let Some(entry) = timetable.next(now) {
            found.push((now, entry));
        }
    }
    found
}

#[test]
fn there_is_a_car_in_the_picture_the_whole_way_and_each_comes_in_from_outside() {
    let timetable = laid_out(&way(), 1);
    let (mut fewest, mut sum) = (usize::MAX, 0);
    let moments = (SECONDS / MOMENT) as u32;
    for moment in 0..moments {
        let seconds = f64::from(moment) * MOMENT;
        let shown = timetable
            .entries
            .iter()
            .filter(|entry| {
                entry.since <= seconds
                    && timetable
                        .picture_at(seconds)
                        .has_point(entry.point_at(seconds))
            })
            .count();
        fewest = fewest.min(shown);
        sum += shown;
    }
    assert!(
        fewest >= 1 && sum >= 2 * moments as usize,
        "{fewest}, {sum}"
    );
    for entry in &timetable.entries {
        assert!(
            entry.since == 0.0 || timetable.is_unseen(entry.point_at(entry.since), entry.since),
            "{entry:?}"
        );
    }
}

#[test]
fn a_place_is_unseen_only_from_80_px_outside_the_picture() {
    let timetable = laid_out(&way(), 1);
    let picture = timetable.picture_at(1.0);
    let beside = |out: f64| Vec2::new(picture.end().x() + out, picture.position.y() + 1.0);
    assert!(!timetable.is_unseen(beside(79.0), 1.0));
    assert!(timetable.is_unseen(beside(81.0), 1.0));
}

#[test]
fn each_entry_is_handed_out_once_and_at_its_moment() {
    let mut timetable = laid_out(&way(), 1);
    let given = all_of(&mut timetable);
    assert!(given.len() > 4, "{}", given.len());
    for (at, (now, entry)) in given.iter().enumerate() {
        assert!(entry.since <= *now && entry.since > now - 1.0 / 30.0 - 1e-9);
        assert!(given[at + 1..].iter().all(|other| other.1 != *entry));
    }
}

#[test]
fn with_the_clock_at_the_ways_end_none_is_handed_out() {
    assert_eq!(laid_out(&way(), 1).next(SECONDS), None);
}

#[test]
fn one_seed_lays_out_one_way_and_another_seed_another() {
    let entries = |seed| laid_out(&way(), seed).entries;
    assert_eq!(entries(1), entries(1));
    assert_ne!(entries(1), entries(2));
}

#[test]
fn no_cars_way_goes_over_what_is_shut() {
    // Of the fake's lanes every even corridor has a band dug up, from 2000 to 2300 px.
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut beside_it = way();
    beside_it.start = Vec2::new(lattice.streets(true).middle_px(2), 3600.0);
    let timetable = laid_out(&beside_it, 1);
    let up: Vec<_> = timetable
        .entries
        .iter()
        .filter(|entry| entry.lane.vertical && entry.lane.corridor % 2 == 0)
        .collect();
    assert!(!up.is_empty());
    for entry in up {
        let one = entry.along_at(entry.since);
        let other = entry.along_at(entry.leaves);
        assert!(
            one.max(other) <= 2000.0 || one.min(other) >= 2300.0,
            "{entry:?}"
        );
    }
    assert!(
        timetable
            .entries
            .iter()
            .all(|entry| entry.lane.corridor % 5 != 3)
    );
}

#[test]
fn a_shot_with_no_room_has_no_cars_and_one_before_its_plan_no_picture() {
    let mut full = way();
    full.is_full = true;
    assert_eq!(all_of(&mut laid_out(&full, 1)), []);
    assert_eq!(PanTimetable::default().picture_at(1.0), Rect::default());
}
