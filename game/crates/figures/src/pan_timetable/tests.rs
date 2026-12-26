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

/// The streets of the game and a day with nothing shut but what the fake of the lanes says.
fn in_the_city<T>(ask: impl FnOnce(CityNow<'_>) -> T) -> T {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let map = CityDraft::drawn(&lattice, &["."])
        .expect("a map of one tile")
        .finish();
    let today = Today::new(&map);
    ask(CityNow {
        map: &map,
        today: &today,
    })
}

/// Many ways: up past what is dug up, over several seeds.
fn many_shots() -> Vec<PanTimetable> {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut beside_it = way();
    beside_it.start = Vec2::new(lattice.streets(true).middle_px(2), 3600.0);
    (0..6)
        .flat_map(|seed| [laid_out(&way(), seed), laid_out(&beside_it, seed)])
        .collect()
}

fn shows_at(timetable: &PanTimetable, entry: &PannedCar, moment: usize) -> bool {
    let picture = timetable.picture_at(moment as f64 * 0.2);
    picture
        .grow(-20.0)
        .has_point(entry.point_at(moment as f64 * 0.2))
}

#[test]
fn the_way_is_looked_at_five_times_a_second_in_the_cameras_own_picture() {
    let mut short = way();
    short.lasts = 1.1;
    let timetable = laid_out(&short, 1);
    assert_eq!(timetable.pictures.len(), 6);
    assert_eq!(moment_of(0.6), 3);
    for (at, picture) in timetable.pictures.iter().enumerate() {
        assert_eq!(*picture, timetable.picture_at(at as f64 * 0.2));
        assert_eq!(picture.size, tuning::VIEW_HALF_EXTENT * 2.0);
        let middle = short.point_at(at as f64 * 0.2);
        assert!(picture.center().distance_to(middle) < 0.01, "{at}");
    }
}

/// The fake's lanes, noting where a place was asked for.
struct Noted(std::cell::RefCell<Vec<(LaneRun, (f64, f64))>>);

impl LanePlaces for Noted {
    fn stretches_within(
        &self,
        city: CityNow<'_>,
        lane: LaneRun,
        bounds: (f64, f64),
    ) -> Vec<(f64, f64)> {
        self.0.borrow_mut().push((lane, bounds));
        Places.stretches_within(city, lane, bounds)
    }
    fn place_within(
        &self,
        city: CityNow<'_>,
        lane: LaneRun,
        bounds: (f64, f64),
        roll: f64,
    ) -> Option<f64> {
        self.0.borrow_mut().push((lane, bounds));
        Places.place_within(city, lane, bounds, roll)
    }
}

/// A shot of one moment, and what `ask` sees of laying it out.
fn at_the_first_moment<T>(
    places: &dyn LanePlaces,
    ask: impl FnOnce(&PanTimetable, &Laying<'_, '_>) -> T,
) -> T {
    at_the_first_moment_of(way(), places, ask)
}

fn at_the_first_moment_of<T>(
    way: Way,
    places: &dyn LanePlaces,
    ask: impl FnOnce(&PanTimetable, &Laying<'_, '_>) -> T,
) -> T {
    in_the_city(|city| {
        let timetable = PanTimetable {
            pictures: vec![picture_of(&way, 0.0)],
            planned: vec![0],
            ..PanTimetable::default()
        };
        let laying = Laying {
            city,
            way: &way,
            places,
            room_in_a_lane: ROOM,
            lattice: city.map.lattice(),
            footprint: VehicleFootprint::of(vehicle_footprint::CROWD_CAR),
        };
        ask(&timetable, &laying)
    })
}

#[test]
fn three_cars_are_tried_on_each_lane_that_crosses_the_picture_less_20_px_up_and_down_first() {
    let noted = Noted(Default::default());
    // Where a street crosses the way up the screen, so that lanes of both ways are in the picture.
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut crossing = way();
    crossing.start = Vec2::new(crossing.start.x(), lattice.streets(false).middle_px(2));
    let shown = picture_of(&crossing, 0.0).grow(-20.0);
    at_the_first_moment_of(crossing, &noted, |timetable, laying| {
        timetable.longest_in_view_at(laying, 0, &mut Random::new(1));
    });
    // A place is asked with the whole of the picture's length along the lane.
    let along_y = (shown.position.y(), shown.end().y());
    let along_x = (shown.position.x(), shown.end().x());
    let tries: Vec<LaneRun> = noted
        .0
        .borrow()
        .iter()
        .filter(|(_, bounds)| *bounds == along_y || *bounds == along_x)
        .map(|(lane, _)| *lane)
        .collect();
    assert!(tries.first().expect("a lane").vertical);
    assert!(!tries.last().expect("a lane").vertical);
    let mut lanes = Vec::new();
    for lane in &tries {
        if lanes.last() != Some(lane) {
            lanes.push(*lane);
        }
    }
    for lane in lanes {
        let times = tries.iter().filter(|&&one| one == lane).count();
        // Of a lane with no place one try says so.
        let expected = if lane.corridor % 5 == 3 { 1 } else { 3 };
        assert_eq!(times, expected, "{lane:?}");
    }
}

#[test]
fn which_of_two_cars_as_good_is_taken_is_left_to_chance() {
    let mut taken = Vec::new();
    at_the_first_moment(&Places, |timetable, laying| {
        for seed in 0..20 {
            let entry = timetable
                .longest_in_view_at(laying, 0, &mut Random::new(seed))
                .expect("a car");
            let lane = (entry.lane.vertical, entry.lane.corridor, entry.lane.offset);
            if !taken.contains(&lane) {
                taken.push(lane);
            }
        }
    });
    assert!(taken.len() > 1, "{taken:?}");
}

#[test]
fn a_car_is_worth_the_moments_it_shows_at_that_are_short_of_cars() {
    let timetable = PanTimetable {
        planned: vec![5, 4, 0, 0, 5, 0],
        ..PanTimetable::default()
    };
    let entry = PannedCar {
        enters: 0.0,
        leaves: 0.8,
        ..some_entry()
    };
    // From the first moment to the fifth, the one it leaves at counted: the second, third and fourth are short.
    assert_eq!(timetable.worth_of(&entry), 3.0);
}

#[test]
fn five_cars_are_planned_for_a_moment() {
    let timetable = in_the_city(|city| {
        let mut timetable = PanTimetable::default();
        // With no room kept between them every one finds a place.
        timetable.plan(city, &way(), &Places, 0.0, &mut Random::new(1));
        timetable
    });
    assert_eq!(timetable.planned.iter().min(), Some(&5));
}

#[test]
fn a_car_is_put_down_120_px_out_of_the_picture_or_under_the_cut() {
    for timetable in many_shots() {
        for entry in &timetable.entries {
            let picture = timetable.picture_at(entry.since);
            assert!(
                entry.since == 0.0 || !picture.grow(119.9).has_point(entry.point_at(entry.since)),
                "{entry:?}"
            );
        }
    }
}

#[test]
fn a_car_enters_with_the_first_moment_it_shows_and_leaves_with_the_last() {
    let mut to_the_end = 0;
    for timetable in many_shots() {
        let last = timetable.pictures.len() - 1;
        for entry in &timetable.entries {
            let (enters, leaves) = (moment_of(entry.enters), moment_of(entry.leaves));
            assert!(shows_at(&timetable, entry, enters), "{entry:?}");
            assert!(shows_at(&timetable, entry, leaves), "{entry:?}");
            if enters > moment_of(entry.since) {
                assert!(!shows_at(&timetable, entry, enters - 1), "{entry:?}");
            }
            to_the_end += usize::from(leaves == last);
        }
    }
    assert!(to_the_end > 0);
}

#[test]
fn a_car_whose_street_is_shut_further_on_has_left_before_it_gets_there() {
    for timetable in many_shots() {
        for entry in timetable
            .entries
            .iter()
            .filter(|e| e.lane.corridor % 2 == 0)
        {
            let (one, other) = (entry.along_at(entry.since), entry.along_at(entry.leaves));
            assert!(
                one.max(other) <= 2000.0 || one.min(other) >= 2300.0,
                "{entry:?}"
            );
        }
    }
}

#[test]
fn the_open_stretch_is_looked_for_a_px_past_what_the_car_covers() {
    let noted = Noted(Default::default());
    at_the_first_moment(&noted, |_, laying| {
        let lane = some_entry().lane;
        open_round(laying, lane, 100.0, 40.0, 300.0);
        open_round(laying, lane, 500.0, 600.0, 450.0);
    });
    let asked: Vec<(f64, f64)> = noted.0.borrow().iter().map(|one| one.1).collect();
    assert_eq!(asked, [(39.0, 301.0), (449.0, 601.0)]);
}

fn some_entry() -> PannedCar {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    PannedCar {
        lane: lanes_of_the_cars(&lattice, true, 0.0, 2000.0)[0],
        across: 0.0,
        speed: 100.0,
        along: 1000.0,
        since: 0.0,
        enters: 0.0,
        leaves: 6.0,
    }
}

#[test]
fn no_two_cars_of_a_lane_are_within_its_room_when_the_later_is_put_down() {
    let first = some_entry();
    let mut timetable = PanTimetable::default();
    timetable.entries.push(first);
    at_the_first_moment(&Places, |_, laying| {
        // Twice as fast and put down two seconds on: what counts is where both are then.
        let beside = |gap: f64| PannedCar {
            speed: 200.0,
            along: first.along_at(2.0) + gap,
            since: 2.0,
            ..first
        };
        for side in [1.0, -1.0] {
            assert!(!timetable.has_its_place(laying, &beside(side * (ROOM - 1.0))));
            assert!(timetable.has_its_place(laying, &beside(side * ROOM)));
        }
        let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
        let elsewhere = PannedCar {
            lane: lanes_of_the_cars(&lattice, true, 0.0, 2000.0)[1],
            ..beside(0.0)
        };
        assert!(timetable.has_its_place(laying, &elsewhere));
    });
}

#[test]
fn a_car_put_down_stands_in_no_junction_and_can_stop_before_the_next() {
    at_the_first_moment(&Places, |_, laying| {
        let lane = some_entry().lane;
        let forward = lane.direction;
        let crossing = laying.lattice.cross_streets(lane.vertical);
        let in_a_box = |px: f64| crossing.street_at(crossing.coordinate_at(px)) >= 0;
        // The first px past the third crossing street, and the first of the next.
        let mut past = crossing.middle_px(2);
        while in_a_box(past) {
            past += forward;
        }
        let mut next = past;
        while !in_a_box(next) {
            next += forward;
        }
        let nose = laying.footprint.half_length(lane.vertical);
        let stands = |along: f64, speed: f64| stops_before_a_junction(laying, lane, along, speed);
        // Its tail still in the box it came over, and then just clear of it.
        assert!(!stands(past + forward * (nose - 2.0), 20.0));
        assert!(stands(past + forward * (nose + 2.0), 20.0));
        let speed = tuning::CAR_SPEED.y();
        let short = crowd_numbers::braking_distance(speed);
        assert!(stands(next - forward * (nose + short + 3.0), speed));
        assert!(!stands(next - forward * (nose + short - 3.0), speed));
    });
}

#[test]
fn a_new_plan_forgets_the_one_before() {
    let mut timetable = laid_out(&way(), 1);
    let fresh = timetable.entries.clone();
    assert!(!all_of(&mut timetable).is_empty());
    in_the_city(|city| {
        timetable.plan(city, &way(), &Places, ROOM, &mut Random::new(1));
    });
    assert_eq!(timetable.entries, fresh);
    assert_eq!(all_of(&mut timetable).len(), fresh.len());
}

#[test]
fn the_cars_stand_in_the_order_they_are_put_down() {
    for timetable in many_shots() {
        assert!(
            timetable
                .entries
                .windows(2)
                .all(|two| two[0].since <= two[1].since)
        );
    }
}

#[test]
fn a_car_is_handed_out_from_its_moment_on_and_not_once_its_time_in_the_picture_is_over() {
    let entry = |since: f64, leaves: f64| PannedCar {
        since,
        leaves,
        ..some_entry()
    };
    let mut timetable = PanTimetable {
        entries: vec![entry(1.0, 2.0), entry(3.0, 4.0), entry(5.0, 6.0)],
        ..PanTimetable::default()
    };
    assert_eq!(timetable.next(0.9), None);
    assert_eq!(timetable.next(1.0), Some(entry(1.0, 2.0)));
    // The second is over at its own last moment, and the third's time has not come.
    assert_eq!(timetable.next(4.0), None);
    assert_eq!(timetable.next(5.5), Some(entry(5.0, 6.0)));
}

#[test]
fn every_car_of_a_laid_out_way_keeps_the_rules_of_where_it_is_put_down() {
    let mut left_early = 0;
    for timetable in many_shots() {
        let last = timetable.pictures.len() - 1;
        in_the_city(|city| {
            let lattice = city.map.lattice();
            let way = way();
            let laying = Laying {
                city,
                way: &way,
                places: &Places,
                room_in_a_lane: ROOM,
                lattice,
                footprint: VehicleFootprint::of(vehicle_footprint::CROWD_CAR),
            };
            for (at, entry) in timetable.entries.iter().enumerate() {
                let since = entry.along_at(entry.since);
                assert!(
                    entry.since == 0.0
                        || stops_before_a_junction(&laying, entry.lane, since, entry.speed),
                    "{entry:?}"
                );
                // Where its whole lane is open, it has left only where it is out of the picture.
                let leaves = moment_of(entry.leaves);
                if leaves < last && entry.lane.corridor % 2 == 1 {
                    assert!(!shows_at(&timetable, entry, leaves + 1), "{entry:?}");
                    left_early += 1;
                }
                for other in &timetable.entries[at + 1..] {
                    if LaneKey::of(other.lane) == LaneKey::of(entry.lane) {
                        let both = entry.since.max(other.since);
                        let apart = (entry.along_at(both) - other.along_at(both)).abs();
                        assert!(apart >= ROOM, "{apart}: {entry:?} and {other:?}");
                    }
                }
            }
        });
    }
    assert!(left_early > 0);
}
