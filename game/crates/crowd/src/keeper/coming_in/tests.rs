//! Which ground a field that outruns its crowd is owed walkers on, over streets drawn by hand. Nobody walks here.

use super::*;
use crate::keeper::tests::bare_streets;
use base::{CellRect, Vec2, tuning};
use facts::{CityDraft, CityMap, PrecinctSpan, Today};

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

/// The bare streets with the tiles `change` names drawn over.
fn drawn_over(change: &[(Cell, TileType)], precinct: bool) -> City {
    let (lattice, bare) = bare_streets();
    let bare_day = Today::new(&bare);
    let laid = CityNow {
        map: &bare,
        today: &bare_day,
    };
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
        draft.set_tile(tile, laid.tile_at(tile));
    }
    for &(tile, kind) in change {
        draft.set_tile(tile, kind);
    }
    if precinct {
        draft.add_precinct(PrecinctSpan {
            runs_up: false,
            corridor: 5,
            from_block: 3,
            to_block: 5,
        });
    }
    let map = draft.finish();
    City {
        today: Today::new(&map),
        field: Field::new(&map),
        map,
    }
}

/// How many tiles of a street a walker may stand on, up to the tile `before`, read off the map: a tile is one where any
/// of its walkable lanes is a street's ground that is no road.
fn open_before_tile(city: &City, (runs_up, corridor): (bool, i64), before: i64) -> f64 {
    let now = city.now();
    let start = city.map.lattice().streets(runs_up).start_of(corridor);
    let is_open = |tile: &i64| {
        let lanes = CrowdLanes::walkable_offsets(&city.map, runs_up, corridor, *tile);
        lanes.iter().any(|lane| {
            let (across, along) = ((start + lane) as i32, *tile as i32);
            let at = if runs_up {
                Cell::new(across, along)
            } else {
                Cell::new(along, across)
            };
            now.is_street(at) && now.tile_at(at) != TileType::Road
        })
    };
    (0..before).filter(is_open).count() as f64
}

/// The tiles of a street a walker may stand on are counted off its own lanes, a part of a tile as that part, and none
/// before the street or past its end.
#[test]
fn a_streets_open_tiles_are_those_a_walker_may_stand_on() {
    let lattice = bare_streets().0;
    let (up, across) = (lattice.streets(true), lattice.streets(false));
    let lane = |street: &base::StreetSection, corridor: i64, number: usize| {
        (street.start_of(corridor) + street.sidewalk_lanes()[number]) as i32
    };
    // In the street up corridor 3 one tile has a building on one lane and another on every lane; a street across is
    // built over whole.
    let mut change = vec![(Cell::new(lane(up, 3, 0), 10), TileType::Building)];
    for number in 0..up.sidewalk_lanes().len() {
        change.push((Cell::new(lane(up, 3, number), 11), TileType::Building));
    }
    let tiles = lattice.map_tiles();
    for x in 0..tiles.x {
        for number in 0..across.sidewalk_lanes().len() {
            change.push((Cell::new(x, lane(across, 8, number)), TileType::Building));
        }
    }
    let city = drawn_over(&change, false);
    let mut streets = streets();
    for street in [(true, 3), (true, 0), (false, 2)] {
        let crossing = city.map.lattice().cross_streets(street.0);
        let length = i64::from(if street.0 { tiles.y } else { tiles.x });
        let mut open = |along: (f64, f64)| streets.open_tiles(city.now(), street, along);
        let all = open_before_tile(&city, street, length);
        let end = crossing.px_of(length);
        assert_eq!(open((0.0, end)), all, "{street:?}");
        assert_eq!(open((-500.0, end + 500.0)), all, "{street:?}");
        for tile in [9, 10, 11, 12, length - 1] {
            let (from, to) = (crossing.px_of(tile), crossing.px_of(tile + 1));
            let it =
                open_before_tile(&city, street, tile + 1) - open_before_tile(&city, street, tile);
            assert_eq!(open((from, to)), it, "{street:?} {tile}");
            assert_eq!(
                open((from, (from + to) * 0.5)),
                it * 0.5,
                "{street:?} {tile}"
            );
        }
    }
    let (from, to) = (
        city.map.lattice().cross_streets(true).px_of(10),
        city.map.lattice().cross_streets(true).px_of(12),
    );
    assert_eq!(streets.open_tiles(city.now(), (true, 3), (from, to)), 1.0);
    assert_eq!(
        streets.open_tiles(city.now(), (false, 8), (0.0, 900.0)),
        0.0
    );
}

/// What a tile of a street has is half the day's number, by how busy the street is among those the field would have
/// round it, over the open tiles from a field's half before a place to a field's half after it: all of them places of
/// 32 bits. A street nowhere open has nobody.
#[test]
fn what_a_tile_has_is_the_streets_share_of_half_the_crowd() {
    let mut city = drawn_over(&[], true);
    let size = city.now().world_size();
    let mut streets = streets();
    // By the edge of the city a field is grown, and its half is no round number.
    for focus in [
        size * 0.5,
        Vec2::new(333.0, 4111.1),
        Vec2::new(5000.7, 222.2),
        size - Vec2::new(90.1, 130.3),
    ] {
        city.look_at(focus);
        for street in [(false, 5), (true, 5), (false, 3), (true, 2)] {
            for around in [777.77, 2649.0001, 3000.0001, 4095.9999] {
                let reach = f64::from(city.field.half_extent() as f32);
                let kept = f64::from(around as f32);
                let ends = (
                    f64::from((kept - reach) as f32),
                    f64::from((kept + reach) as f32),
                );
                let open = streets.open_tiles(city.now(), street, ends);
                let lattice = city.map.lattice();
                let middle = lattice.streets(street.0).middle_px(street.1);
                let (first, last) = city.field.corridors(street.0, Some(middle));
                let busy = |other: i64| CrowdLanes::busyness_for(&city.map, street.0, other, false);
                let all: f64 = (first..=last).map(busy).sum();
                let want = 0.5 * WALKERS as f64 * busy(street.1) / all / open;
                let got = streets.walkers_a_tile(city.now(), &city.field, street, around);
                assert_eq!(
                    got.to_bits(),
                    want.to_bits(),
                    "{focus:?} {street:?} {around}"
                );
            }
        }
    }
    let lanes = bare_streets().0.streets(false).clone();
    let tiles = city.map.lattice().map_tiles();
    let built: Vec<(Cell, TileType)> = (0..tiles.x)
        .flat_map(|x| {
            let lanes = &lanes;
            lanes.sidewalk_lanes().iter().map(move |lane| {
                let y = (lanes.start_of(5) + lane) as i32;
                (Cell::new(x, y), TileType::Building)
            })
        })
        .collect();
    let mut city = drawn_over(&built, false);
    city.look_at(size * 0.5);
    let none =
        streets_of(WALKERS).walkers_a_tile(city.now(), &city.field, (false, 5), size.x() * 0.5);
    assert_eq!(none, 0.0);
}

fn streets_of(walkers: usize) -> StreetsComingIn {
    StreetsComingIn::new(walkers as i64, Random::new(7))
}

/// The first ask of a field owes each of its streets, across first and each in turn, its stretch of the field whole: as
/// many as the stretch's tiles have round its middle, whole walkers and one more by a chance of what is over.
#[test]
fn each_street_of_a_field_is_owed_by_its_tiles_and_one_more_by_chance() {
    for focus_share in [Vec2::new(0.5, 0.5), Vec2::new(0.02, 0.97)] {
        let mut city = drawn_over(&[], true);
        let size = city.now().world_size();
        city.look_at(Vec2::new(
            size.x() * focus_share.x(),
            size.y() * focus_share.y(),
        ));
        let owed = city.owed(&mut streets());
        let mut reference = streets();
        let mut draws = Random::new(7);
        let mut want = Vec::new();
        for runs_up in [false, true] {
            let bounds = city.field.along_bounds(runs_up);
            let along = (f64::from(bounds.0 as f32), f64::from(bounds.1 as f32));
            let (first, last) = city.field.corridors_in_the_box(runs_up);
            for corridor in first..=last {
                let street = (runs_up, corridor);
                let middle = (along.0 + along.1) * 0.5;
                let count = reference.walkers_a_tile(city.now(), &city.field, street, middle)
                    * reference.open_tiles(city.now(), street, along);
                let one_more = i64::from(draws.randf() < count % 1.0);
                for _ in 0..(count.floor() as i64 + one_more) {
                    want.push(Seat {
                        runs_up,
                        corridor,
                        along,
                        is_under_a_cut: false,
                    });
                }
            }
        }
        assert_eq!(owed, want, "{focus_share:?}");
        assert!(want.len() > 20);
    }
}

/// A walker more that has to be made is seeded by the next draw of the same stream.
#[test]
fn a_seed_is_the_next_draw_of_the_shots_stream() {
    let mut streets = streets();
    let mut draws = Random::new(7);
    assert_eq!(streets.roll_a_seed(), draws.randi());
    assert_eq!(streets.roll_a_seed(), draws.randi());
}

/// Carried back the way it came, and jumping clear of where it was, a field is owed only ground it covers now.
#[test]
fn a_field_that_moves_either_way_or_jumps_is_owed_only_ground_it_covers() {
    let length = tuning::CROWD_FIELD_RADIUS * 2.0;
    for way in [Vec2::LEFT, Vec2::UP] {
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
    for way in [
        Vec2::new(1.0, 0.0),
        Vec2::new(-1.0, 0.0),
        Vec2::new(0.0, 1.0),
        Vec2::new(0.0, -1.0),
    ] {
        let mut city = City::new();
        city.look_at(city.middle());
        let mut streets = streets();
        city.owed(&mut streets);
        city.look_at(city.middle() + way * (length * 1.5));
        let seats = city.owed(&mut streets);
        assert!(seats.len() > 20);
        for seat in seats {
            let bounds = city.field.along_bounds(seat.runs_up);
            let within = seat.along.0 >= bounds.0 - 0.01 && seat.along.1 <= bounds.1 + 0.01;
            assert!(within, "{way:?}: {seat:?} of {bounds:?}");
        }
    }
}
