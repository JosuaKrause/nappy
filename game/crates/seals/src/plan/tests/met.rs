//! Which seals a player meets: every picture somewhere, what stands in the place of one that cannot, and how the
//! crowd and the street's houses meet what stands.

use super::refusals::SOFT_ROWS;
use super::*;
use facts::BodyStance;
use facts::plan::barriers::{mouths_onto, shuts_a_way_in};

/// The rows a street can be sealed with, and so what a player meets shutting one.
const MET: [&str; 14] = [
    "barricade",
    "construction",
    "cafe_tables",
    "market_stall",
    "delivery_van",
    "fallen_tree",
    "car_accident",
    "scaffolding",
    "skip",
    "burst_water_main",
    "works_fence",
    "moving_van",
    "burnt_out_car",
    "collapsed_frontage",
];

fn every_key(city: &City) -> Vec<StreetId> {
    city.map()
        .street_network()
        .segments()
        .iter()
        .map(Segment::key)
        .collect()
}

/// A city whose row of streets eight is a pedestrian one.
fn paved() -> City {
    city_with(|draft| {
        draft.add_precinct(PrecinctSpan {
            runs_up: false,
            corridor: 8,
            from_block: 0,
            to_block: 10,
        });
    })
}

#[test]
fn every_picture_of_a_seal_is_met_in_some_street() {
    let lined = city_with_trees(&every_key(&city()));
    let paved = paved();
    let mut seen = OrderedSet::new();
    for city in [&lined, &paved] {
        // An early day and the last: some pictures begin late.
        for (day, seed) in [plain_day(), RUN_LENGTH_DAYS]
            .into_iter()
            .flat_map(|day| (0..6).map(move |seed| (day, seed)))
        {
            let sealed = planned(city, day, seed, &Case::default(), None);
            for body in &sealed.bodies {
                seen.insert(body.row_id().to_string());
            }
        }
    }
    for row in MET {
        assert!(seen.has(&row.to_owned()), "no {row} in {seen:?}");
    }
}

#[test]
fn an_alley_of_a_day_in_the_city_is_shut_by_a_thing_of_a_sidewalk_that_has_begun() {
    let lots: Vec<CellRect> = (0..11).map(|x| alley_in(Cell::new(x, 8))).collect();
    let city = city_with(|draft| {
        for &lot in &lots {
            draft.fill_rect(lot, TileType::Alley);
            draft.add_alley(lot);
        }
    });
    let rows = rows();
    let mut shut = 0;
    for day in 1..=RUN_LENGTH_DAYS {
        let spec = DaySpec::for_day(day, DAY_LENGTH_SECONDS);
        if spec.seal_pictures() != rows::day_spec::SealPictures::Day {
            continue;
        }
        for seed in 0..3 {
            let sealed = planned(&city, day, seed, &Case::default(), None);
            for &lot in &lots {
                for body in bodies_in(&city, &sealed.bodies, lot) {
                    shut += 1;
                    let id = body.row_id();
                    assert!(SOFT_ROWS.contains(&id.as_str()), "day {day}: {id}");
                    let row = rows.by_id(&id).expect("a row");
                    assert!(day >= row.own_first_day(), "day {day}: {id}");
                    // It is what walkers go round and a car behind does not wait for.
                    assert!(body.row().body().is_walked_round(), "{id}");
                    assert!(body.row().body().parks(), "{id}");
                }
            }
        }
    }
    assert!(shut > 0);
}

#[test]
fn what_is_left_in_a_street_by_a_fallen_front_is_walked_round_and_stands_there_for_good() {
    let city = city();
    let day = a_day_where(|spec| {
        crate::has_a_fall_on(&rows(), spec.day_number()) && !spec.region_wall_stands()
    });
    let mut heaps = 0;
    for seed in 0..8 {
        let mut falls = FallPlaces::default();
        for (segment, house) in city.map().street_network().segments().iter().zip(1..) {
            if !segment.is_horizontal() {
                continue;
            }
            let lot = CellRect::new(house * 10, 0, 8, 9);
            let middle = city.now().tile_rect_to_world(segment.tile_rect()).center();
            let south = rows::wall_fall::Wall::South;
            falls.add(segment.key(), WallFall::new(lot, south, middle, 2, 1));
        }
        let sealed = planned(&city, day, seed, &Case::default(), Some(&mut falls));
        let fallen: Vec<Vec2> = falls.fallen().iter().map(|fall| fall.middle()).collect();
        for body in &sealed.bodies {
            if body.row_id() != "collapsed_frontage" {
                continue;
            }
            // No rubble stands anywhere but under a front that fell, where the houses are asked.
            assert!(fallen.contains(&body.placed_at()), "seed {seed}");
            assert!(body.row().body().is_walked_round());
            assert!(body.row().body().parks());
            heaps += 1;
        }
    }
    assert!(heaps > 0);
}

#[test]
fn where_no_front_can_fall_a_quiet_thing_shuts_the_street_in_its_place() {
    let city = city();
    let day = a_day_where(|spec| {
        crate::has_a_fall_on(&rows(), spec.day_number()) && !spec.region_wall_stands()
    });
    let mut instead = 0;
    for seed in 0..12 {
        // Unasked, the rubble stands as any picture does; so its streets are the ones that drew a front.
        let drawn = planned(&city, day, seed, &Case::default(), None);
        let mut none = FallPlaces::default();
        let sealed = planned(&city, day, seed, &Case::default(), Some(&mut none));
        let streets = by_street(&city, &sealed.bodies);
        for (at, bodies) in by_street(&city, &drawn.bodies) {
            // The first such street of the day: every draw before it is the same in both.
            if bodies[0].row_id() != "collapsed_frontage" {
                continue;
            }
            let street = city.street(at.0, at.1, at.2).key();
            assert!(streets.contains_key(&at), "seed {seed}: {street:?} is open");
            let held = sealed.today.held_streets();
            assert!(held.is_for(street, HeldFor::Seal), "seed {seed}");
            assert!(!held.is_for(street, HeldFor::Noise), "seed {seed}");
            instead += 1;
        }
    }
    assert!(instead > 0);
}

#[test]
fn a_row_of_burnt_cars_is_not_one_car_over_and_over() {
    let city = city();
    let mut rows_seen = 0;
    for seed in 0..4 {
        let sealed = planned_on(&city, &the_escape(), false, seed, &Case::default(), None);
        for bodies in by_street(&city, &sealed.bodies).values() {
            if bodies[0].row_id() != "burnt_out_car" || bodies.len() < 2 {
                continue;
            }
            rows_seen += 1;
            let first = bodies[0].row().body().vehicles().to_vec();
            assert!(
                bodies
                    .iter()
                    .any(|body| body.row().body().vehicles() != first),
                "seed {seed}: {first:?}"
            );
        }
    }
    assert!(rows_seen > 0);
}

#[test]
fn what_was_taken_of_the_sidewalks_before_is_free_again() {
    let city = city();
    let her_own = city.map().home_street().tile_rect().position;
    let mut today = city.today();
    today.seal_soft_tile(her_own);
    let walk = city.walk(&walked());
    let spec = DaySpec::for_day(plain_day(), DAY_LENGTH_SECONDS);
    let skip = OrderedSet::new();
    let skip_alleys = OrderedSet::new();
    plan_day(
        DayToSeal {
            spec: &spec,
            walk: &walk,
            skip_streets: &skip,
            skip_alleys: &skip_alleys,
            tutorial: None,
            doors: &[],
            wall: &[],
            windows: None,
            house_doors: None,
            fires: None,
            holds_streets: true,
        },
        &rows(),
        city.map(),
        &mut today,
        &mut Random::new(1),
        None,
    );
    assert!(!today.soft_sealed_tiles().is_empty());
    assert!(!today.soft_sealed_tiles().has(&her_own));
}

#[test]
fn a_window_moves_only_what_hangs_from_one() {
    let city = city();
    let mut windows = FrontPlaces::default();
    for segment in city.map().street_network().segments() {
        let street = city.now().tile_rect_to_world(segment.tile_rect());
        windows.add(Vec2::new(street.center().x() + 40.0, street.position.y()));
    }
    let case = Case {
        windows: Some(windows),
        ..Case::default()
    };
    let stays = |sealed: &Planned| -> Vec<(String, f64, f64)> {
        sealed
            .bodies
            .iter()
            .filter(|body| {
                !BodyStance::of_plan(&city.now(), body)
                    .filling_picture()
                    .is_some_and(|picture| picture.hangs_from_a_window())
            })
            .map(|body| {
                let at = body.placed_at();
                (body.row_id().to_string(), at.x(), at.y())
            })
            .collect()
    };
    for seed in 0..4 {
        let with = planned(&city, plain_day(), seed, &case, None);
        let without = planned(&city, plain_day(), seed, &Case::default(), None);
        for one in stays(&with) {
            // A thing that faces the house above it is another body; its place is asked alone.
            assert!(stays(&without).contains(&one), "seed {seed}: {one:?}");
        }
    }
}

/// A pedestrian row of streets with a house's door every `apart` px, `from` px into each of them.
fn shut_by_no_seal_where_another_stands(apart: f64, from: f64) {
    let city = paved();
    let mut doors = FrontPlaces::default();
    for segment in city.map().street_network().segments() {
        let street = city.now().tile_rect_to_world(segment.tile_rect());
        if !city.map().is_a_precinct(segment) {
            continue;
        }
        let mut x = street.position.x() + from;
        while x < street.end().x() {
            doors.add(Vec2::new(x, street.position.y()));
            x += apart;
        }
    }
    let case = Case {
        doors: Some(doors.clone()),
        ..Case::default()
    };
    for seed in 0..6 {
        let sealed = planned(&city, plain_day(), seed, &case, None);
        for (at, bodies) in by_street(&city, &sealed.bodies) {
            let segment = city.street(at.0, at.1, at.2);
            if !city.map().is_a_precinct(&segment) {
                continue;
            }
            let street = city.now().tile_rect_to_world(segment.tile_rect());
            let mouths = mouths_onto(city.now(), &segment);
            for body in bodies {
                let ground = body.shut_ground().bounds(0.0);
                assert!(
                    ground.position.x() - street.position.x() >= PLAYER_BODY_RADIUS
                        && street.end().x() - ground.end().x() >= PLAYER_BODY_RADIUS,
                    "seed {seed}: {} reaches into a junction of {at:?}",
                    body.row_id()
                );
                assert!(
                    !shuts_a_way_in(city.now(), &segment, body, Some(&doors), &mouths),
                    "seed {seed}: {} before a door of {at:?}",
                    body.row_id()
                );
            }
        }
    }
}

#[test]
fn a_picture_that_would_stand_before_a_door_gives_way_to_one_that_does_not() {
    shut_by_no_seal_where_another_stands(192.0, 16.0);
}

/// Pedestrian streets with houses' doors every 16 px from `from` px into each on: what loops along the ground and
/// cannot stand before a door has to be moved toward the street's first end.
fn moved_off_doors(city: &City, from: f64) -> FrontPlaces {
    let mut doors = FrontPlaces::default();
    for segment in city.map().street_network().segments() {
        let street = city.now().tile_rect_to_world(segment.tile_rect());
        if !city.map().is_a_precinct(segment) {
            continue;
        }
        let mut x = street.position.x() + from;
        while x < street.end().x() {
            doors.add(Vec2::new(x, street.position.y()));
            x += 16.0;
        }
    }
    doors
}

#[test]
fn a_seal_moved_off_a_door_keeps_her_width_clear_of_the_junction() {
    let city = paved();
    for from in [160.0, 168.0, 248.0] {
        let case = Case {
            doors: Some(moved_off_doors(&city, from)),
            ..Case::default()
        };
        for seed in 0..3 {
            let sealed = planned(&city, plain_day(), seed, &case, None);
            for (at, bodies) in by_street(&city, &sealed.bodies) {
                let segment = city.street(at.0, at.1, at.2);
                if !city.map().is_a_precinct(&segment) {
                    continue;
                }
                let street = city.now().tile_rect_to_world(segment.tile_rect());
                for body in bodies {
                    let ground = body.shut_ground().bounds(0.0);
                    let near = base::floats::minf(
                        ground.position.x() - street.position.x(),
                        street.end().x() - ground.end().x(),
                    );
                    assert!(
                        near >= PLAYER_BODY_RADIUS,
                        "seed {seed}: {} of {at:?} is {near} from a junction",
                        body.row_id()
                    );
                }
            }
        }
    }
}

#[test]
fn a_seal_moved_off_a_door_does_not_come_to_shut_the_power_stations() {
    let street = paved().street(6, 8, false);
    let rect = street.tile_rect();
    let door = CellRect::new(rect.position.x + rect.size.x / 2 - 1, rect.position.y, 2, 1);
    let station = city_with(|draft| {
        draft.add_precinct(PrecinctSpan {
            runs_up: false,
            corridor: 8,
            from_block: 0,
            to_block: 10,
        });
        draft.record_power_station(CellRect::new(0, 0, 2, 1), street.key(), door);
    });
    let tiles: Vec<Vec2> = door
        .cells()
        .map(|tile| station.now().tile_to_world(tile))
        .collect();
    for from in [200.0, 240.0, 280.0] {
        let case = Case {
            doors: Some(moved_off_doors(&station, from)),
            ..Case::default()
        };
        for seed in 0..3 {
            let sealed = planned(&station, plain_day(), seed, &case, None);
            let streets = by_street(&station, &sealed.bodies);
            for body in streets.get(&named(street.key())).expect("it is sealed") {
                let shuts = body.shuts_a_rectangle()
                    && tiles
                        .iter()
                        .all(|&at| body.shut_ground().is_within(at, PLAYER_BODY_RADIUS));
                assert!(!shuts, "seed {seed}: {}", body.row_id());
            }
        }
    }
}
