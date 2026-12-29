//! What a seal or a fallen front is refused: ground that is closed, walled or taken, a way in, the main road, and the
//! road the engine drives.

use super::*;
use base::OrderedMap;
use facts::plan::barriers::sealed_variant;
use facts::plan::placing::ends_at_its_corners;
use facts::{BodyStance, CityFixtures, LaidLessonWalk, LessonMouth};
use rows::fixture::Fixture;

/// The rows a soft pair is made of.
pub(super) const SOFT_ROWS: [&str; 7] = [
    "construction",
    "cafe_tables",
    "market_stall",
    "delivery_van",
    "scaffolding",
    "skip",
    "moving_van",
];

fn every_street(city: &City) -> Vec<Segment> {
    city.map().street_network().segments().to_vec()
}

fn across_streets(city: &City) -> Vec<Segment> {
    every_street(city)
        .into_iter()
        .filter(Segment::is_horizontal)
        .collect()
}

fn middle_of(city: &City, segment: &Segment) -> Vec2 {
    city.now().tile_rect_to_world(segment.tile_rect()).center()
}

/// A day on which a front may fall and no wall stands.
fn fall_day() -> i64 {
    a_day_where(|spec| {
        crate::has_a_fall_on(&rows(), spec.day_number())
            && !spec.region_wall_stands()
            && spec.seal_pictures() == rows::day_spec::SealPictures::Day
    })
}

/// A front that can fall into the middle of each street running across, off the house above it.
fn a_front_over_every_street(city: &City) -> FallPlaces {
    let mut falls = FallPlaces::default();
    for (segment, house) in across_streets(city).iter().zip(1..) {
        let lot = CellRect::new(house * 10, 0, 8, 9);
        let south = rows::wall_fall::Wall::South;
        falls.add(
            segment.key(),
            WallFall::new(lot, south, middle_of(city, segment), 2, 1),
        );
    }
    falls
}

/// How many fronts fell over `seeds` days of the city.
fn fronts_fallen(city: &City, case: &Case) -> usize {
    (0..8)
        .map(|seed| {
            let mut falls = a_front_over_every_street(city);
            planned(city, fall_day(), seed, case, Some(&mut falls));
            falls.fallen().len()
        })
        .sum()
}

/// A body of the region's wall or door standing at `at`.
fn a_hut(at: Vec2) -> EventPlan {
    let hut = rows().by_id("checkpoint_hut").expect("the door's row");
    EventPlan::new(&sealed_variant(&hut, true), at, &[])
}

/// Bodies of the region standing on both sidewalks of each of `streets`, every `tiles` tiles from `from` to `to`.
fn huts_along(city: &City, streets: &[Segment], from: i32, to: i32, step: usize) -> Vec<EventPlan> {
    let mut huts = Vec::new();
    for segment in streets {
        for along in (from..=to).step_by(step) {
            for side in 0..2 {
                let middle = city.now().tile_to_world(
                    segment.tile_rect().position
                        + if segment.is_horizontal() {
                            Cell::new(along, 0)
                        } else {
                            Cell::new(0, along)
                        },
                );
                let along_px = if segment.is_horizontal() {
                    middle.x()
                } else {
                    middle.y()
                };
                huts.push(a_hut(crate::place::soft_place(
                    city.now(),
                    segment,
                    side,
                    along_px,
                )));
            }
        }
    }
    huts
}

/// The tiles a street is long.
fn long_of(segment: &Segment) -> i32 {
    let size = segment.tile_rect().size;
    if segment.is_horizontal() {
        size.x
    } else {
        size.y
    }
}

#[test]
fn nothing_is_sealed_on_a_street_the_day_has_closed() {
    let city = city();
    let closed: Vec<StreetId> = every_street(&city).iter().map(Segment::key).collect();
    let case = Case {
        closed,
        tutorial: Some(mouths_of_the_walk(&city)),
        ..Case::default()
    };
    for seed in 0..8 {
        let mut falls = a_front_over_every_street(&city);
        let sealed = planned(&city, fall_day(), seed, &case, Some(&mut falls));
        assert!(by_street(&city, &sealed.bodies).is_empty(), "seed {seed}");
        assert!(falls.fallen().is_empty(), "seed {seed}");
        assert!(sealed.today.soft_sealed_tiles().is_empty(), "seed {seed}");
    }
}

/// A first walk with one side street's mouth, for the refusals that hold there too.
fn mouths_of_the_walk(city: &City) -> TutorialRoute {
    TutorialRoute::laid(
        LaidLessonWalk {
            doorstep_street: city.map().home_street().key(),
            junctions: Vec::new(),
            lesson_streets: Vec::new(),
            lessons: OrderedMap::new(),
            sides: Vec::new(),
            also_open: Vec::new(),
            left_open: Vec::new(),
            park_block: Cell::default(),
            park_rect: CellRect::default(),
            park_street: None,
            remembered_park: CellRect::default(),
            units: Vec::new(),
            slots: Vec::new(),
            bend: None,
            side_street_mouths: vec![LessonMouth {
                street: key(3, 5, true),
                opens_at_a: true,
            }],
            alley_mouths: Vec::new(),
            named_mouths: OrderedMap::new(),
            kept_ground: OrderedSet::new(),
            shut_across: Default::default(),
            roads_out: Default::default(),
        },
        city.map(),
    )
}

#[test]
fn an_alley_the_region_walls_gets_no_seal_besides() {
    let lots: Vec<CellRect> = (0..11).map(|x| alley_in(Cell::new(x, 8))).collect();
    let city = city_with(|draft| {
        for &lot in &lots {
            draft.fill_rect(lot, TileType::Alley);
            draft.add_alley(lot);
        }
    });
    let case = Case {
        skip_alleys: lots[..5].iter().map(|lot| lot.position).collect(),
        ..Case::default()
    };
    let mut shut = 0;
    for seed in 0..20 {
        let sealed = planned(&city, plain_day(), seed, &case, None);
        for &lot in &lots[..5] {
            assert!(bodies_in(&city, &sealed.bodies, lot).is_empty(), "{lot:?}");
        }
        shut += lots[5..]
            .iter()
            .filter(|&&lot| !bodies_in(&city, &sealed.bodies, lot).is_empty())
            .count();
    }
    assert!(shut > 0);
}

#[test]
fn a_seal_on_a_sidewalk_stands_clear_of_the_bodies_of_the_regions_walls_and_doors() {
    let city = city();
    let streets = every_street(&city);
    let middle = long_of(&streets[0]) / 2;
    let huts = huts_along(&city, &streets, middle, middle, 1);
    let cases = [
        Case {
            wall: huts.clone(),
            ..Case::default()
        },
        Case {
            region_doors: huts.clone(),
            ..Case::default()
        },
    ];
    let is_in_a_hut = |body: &EventPlan| huts.iter().any(|hut| body.shares_ground_with(hut));
    let (mut soft, mut would_be) = (0, 0);
    for (seed, case) in (0..6).flat_map(|seed| cases.iter().map(move |case| (seed, case))) {
        for body in &planned(&city, plain_day(), seed, case, None).bodies {
            if !SOFT_ROWS.contains(&body.row_id().as_str()) {
                continue;
            }
            soft += 1;
            assert!(!is_in_a_hut(body), "seed {seed}: {}", body.row_id());
        }
        let without = planned(&city, plain_day(), seed, &Case::default(), None);
        would_be += without
            .bodies
            .iter()
            .filter(|body| is_in_a_hut(body))
            .count();
    }
    assert!(
        soft > 50 && would_be > 50,
        "{soft} soft, {would_be} without"
    );
}

#[test]
fn a_street_kept_open_for_the_engine_is_left_alone_where_no_soft_pair_has_a_place() {
    let city = city();
    let streets: Vec<Segment> = across_streets(&city).into_iter().take(40).collect();
    let mut fires = FireStreets::default();
    for segment in &streets {
        fires.kept_open.insert(segment.key());
    }
    let case = Case {
        fires: Some(fires),
        wall: huts_along(&city, &streets, 0, long_of(&streets[0]) - 1, 1),
        ..Case::default()
    };
    for seed in 0..3 {
        let sealed = planned(&city, plain_day(), seed, &case, None);
        for segment in &streets {
            let at = named(segment.key());
            // Nothing that would take the road: no hard seal, and nothing at all in a sidewalk that is full.
            assert!(
                !by_street(&city, &sealed.bodies).contains_key(&at),
                "seed {seed}: {:?}",
                by_street(&city, &sealed.bodies)[&at][0].row_id()
            );
        }
    }
}

/// The door tiles of a power station in front of the houses over `segment`, at its middle.
fn a_door_at_the_middle_of(segment: &Segment) -> CellRect {
    let rect = segment.tile_rect();
    CellRect::new(rect.position.x + rect.size.x / 2 - 1, rect.position.y, 2, 1)
}

#[test]
fn no_seal_shuts_the_power_stations_door() {
    let bare = city();
    let street = bare.street(6, 8, false);
    let door = a_door_at_the_middle_of(&street);
    let station = city_with(|draft| {
        draft.record_power_station(CellRect::new(0, 0, 2, 1), street.key(), door);
    });
    let tiles: Vec<Vec2> = door
        .cells()
        .map(|tile| station.now().tile_to_world(tile))
        .collect();
    let shuts_it = |body: &EventPlan| {
        body.shuts_a_rectangle()
            && tiles
                .iter()
                .all(|&at| body.shut_ground().is_within(at, PLAYER_BODY_RADIUS))
    };
    let mut would_be = 0;
    for seed in 0..40 {
        let sealed = planned(&station, plain_day(), seed, &Case::default(), None);
        let streets = by_street(&station, &sealed.bodies);
        let bodies = streets.get(&named(street.key())).expect("it is sealed");
        for body in bodies {
            assert!(!shuts_it(body), "seed {seed}: {}", body.row_id());
        }
        let without = planned(&bare, plain_day(), seed, &Case::default(), None);
        let there = by_street(&bare, &without.bodies);
        would_be += there[&named(street.key())]
            .iter()
            .filter(|body| shuts_it(body))
            .count();
    }
    assert!(would_be > 0, "no seal ever stands where the door is");
}

#[test]
fn a_scaffold_stands_only_against_a_house() {
    let open = city_with(|draft| {
        for block in CellRect::at(Cell::ZERO, Cell::new(11, 11)).cells() {
            let lot = lattice().block_rect(block);
            if block != crate::drawn::HOME {
                draft.fill_rect(lot, TileType::Park);
            }
        }
    });
    let built = city();
    let scaffolds = |city: &City| -> usize {
        (0..12)
            .map(|seed| {
                let sealed = planned(city, plain_day(), seed, &Case::default(), None);
                by_street(city, &sealed.bodies)
                    .into_iter()
                    // It leans on a house on the sidewalks of a street running up. Her block is the one house left,
                    // and past the map's two edges counts as built.
                    .filter(|((x, y, runs_up), _)| {
                        let home = crate::drawn::HOME;
                        let beside_her_block = *y == home.y && (*x == home.x || *x == home.x + 1);
                        *runs_up && *x > 0 && *x < 11 && !beside_her_block
                    })
                    .flat_map(|(_, bodies)| bodies)
                    .filter(|body| body.row_id() == "scaffolding")
                    .count()
            })
            .sum()
    };
    assert_eq!(scaffolds(&open), 0);
    assert!(scaffolds(&built) > 0);
}

/// A window over every street running across, `aside` px along from its middle.
fn windows_aside(city: &City, aside: f64) -> (FrontPlaces, Vec<f64>) {
    let mut windows = FrontPlaces::default();
    let mut at = Vec::new();
    for segment in across_streets(city) {
        let street = city.now().tile_rect_to_world(segment.tile_rect());
        let x = street.center().x() + aside;
        windows.add(Vec2::new(x, street.position.y()));
        at.push(x);
    }
    (windows, at)
}

#[test]
fn a_thing_that_hangs_from_a_window_hangs_from_one() {
    let city = city();
    let (windows, at) = windows_aside(&city, 40.0);
    let case = Case {
        windows: Some(windows),
        ..Case::default()
    };
    let mut hung = 0;
    for seed in 0..8 {
        for body in &planned(&city, plain_day(), seed, &case, None).bodies {
            let stance = BodyStance::of_plan(&city.now(), body);
            if !stance
                .filling_picture()
                .is_some_and(|picture| picture.hangs_from_a_window())
            {
                continue;
            }
            hung += 1;
            let middle = stance.center().x();
            assert!(
                at.iter().any(|x| (x - middle).abs() < 0.01),
                "seed {seed}: {} at {middle}",
                body.row_id()
            );
        }
    }
    assert!(hung > 0);
}

#[test]
fn no_pair_runs_past_its_houses_corner() {
    let city = city();
    // Some streets of each way, since every body of a day is asked against every one that stands.
    let streets: Vec<Segment> = every_street(&city).into_iter().step_by(5).collect();
    let middle = long_of(&streets[0]) / 2;
    // The middle of every sidewalk is taken for most of its length, so the pairs look for room at the corners.
    let case = Case {
        wall: huts_along(&city, &streets, middle - 3, middle + 2, 1),
        ..Case::default()
    };
    let blocked: Vec<(i32, i32, bool)> = streets.iter().map(|street| named(street.key())).collect();
    let mut aside = 0;
    for seed in 0..6 {
        let sealed = planned(&city, plain_day(), seed, &case, None);
        for (at, bodies) in by_street(&city, &sealed.bodies) {
            if !blocked.contains(&at) {
                continue;
            }
            for body in bodies {
                if !SOFT_ROWS.contains(&body.row_id().as_str()) {
                    continue;
                }
                aside += 1;
                assert!(
                    ends_at_its_corners(city.map(), body.row().body(), body.placed_at()),
                    "seed {seed}: {} at {:?}",
                    body.row_id(),
                    body.placed_at()
                );
            }
        }
    }
    assert!(aside > 20, "{aside}");
}

#[test]
fn no_front_falls_before_a_houses_door() {
    let city = city();
    assert!(fronts_fallen(&city, &Case::default()) > 0);
    let mut doors = FrontPlaces::default();
    for segment in across_streets(&city) {
        let street = city.now().tile_rect_to_world(segment.tile_rect());
        doors.add(Vec2::new(street.center().x(), street.position.y()));
    }
    let case = Case {
        doors: Some(doors),
        ..Case::default()
    };
    assert_eq!(fronts_fallen(&city, &case), 0);
}

/// The city with a thing made by `stood` on every street running across, on the tile a row in from its upper houses and
/// in the middle of its length.
fn city_with_a_thing_on_every_street(stood: impl Fn(Vec2, Cell, StreetId) -> Fixture) -> City {
    let bare = city();
    let standing: Vec<Fixture> = across_streets(&bare)
        .iter()
        .map(|segment| {
            let rect = segment.tile_rect();
            let tile = rect.position + Cell::new(rect.size.x / 2, 1);
            stood(bare.map().grid().middle_of(tile), tile, segment.key())
        })
        .collect();
    let fixtures = CityFixtures::new(&standing, bare.map().grid());
    city_with(|draft| draft.lay_fixtures(fixtures))
}

#[test]
fn no_front_falls_on_a_tree_or_on_the_foot_of_a_lamp() {
    // A tree's ground is its pit, a lamp's is its foot.
    let tree = city_with_a_thing_on_every_street(|at, tile, street| {
        Fixture::new(FixtureKind::StreetTree, at, tile, street, Vec2::ZERO)
    });
    assert_eq!(fronts_fallen(&tree, &Case::default()), 0, "on a tree");
    let lamp = city_with_a_thing_on_every_street(|at, tile, _| {
        Fixture::in_a_crossing(FixtureKind::StreetLamp, at, tile, Cell::DOWN)
    });
    assert_eq!(fronts_fallen(&lamp, &Case::default()), 0, "on a lamp");
}

#[test]
fn no_front_falls_on_her_walk() {
    let city = city();
    let tiles = long_of(&across_streets(&city)[0]);
    // A walk that clips one end of the heap, and one that runs through where it falls.
    for column in [tiles / 2 - 2, tiles / 2] {
        let DayWalk::Escape(mut walk) = city.walk(&walked()) else {
            unreachable!("the plain walk");
        };
        for segment in across_streets(&city) {
            let tile = segment.tile_rect().position + Cell::new(column, 1);
            walk.tiles.insert(tile);
        }
        let case = Case {
            walk: Some(DayWalk::Escape(walk)),
            ..Case::default()
        };
        assert_eq!(fronts_fallen(&city, &case), 0, "column {column}");
    }
}

#[test]
fn a_street_shut_by_a_loud_thing_is_held_for_its_noise_too() {
    let city = city();
    let (mut loud, mut quiet) = (0, 0);
    for seed in 0..6 {
        let sealed = planned(&city, plain_day(), seed, &Case::default(), None);
        for (at, bodies) in by_street(&city, &sealed.bodies) {
            let street = city.street(at.0, at.1, at.2).key();
            let is_loud = bodies.iter().any(|body| body.row_id() == "car_accident");
            assert_eq!(
                sealed.today.held_streets().is_for(street, HeldFor::Noise),
                is_loud,
                "seed {seed}: {street:?}"
            );
            loud += usize::from(is_loud);
            quiet += usize::from(!is_loud);
        }
    }
    assert!(loud > 0 && quiet > 0, "{loud} loud, {quiet} quiet");
}

/// An alley running across `block` at its middle, opening onto the middle of the streets that run up on either side.
fn alley_across_the_middle_of(block: Cell) -> CellRect {
    let rect = lattice().block_rect(block);
    CellRect::new(
        rect.position.x,
        rect.position.y + rect.size.y / 2,
        rect.size.x,
        2,
    )
}

#[test]
fn the_people_round_a_crash_leave_her_a_way_into_every_alley() {
    let city = city_with(|draft| {
        for block in CellRect::at(Cell::ZERO, Cell::new(11, 11)).cells() {
            if block == crate::drawn::HOME {
                continue;
            }
            let lot = alley_across_the_middle_of(block);
            draft.fill_rect(lot, TileType::Alley);
            draft.add_alley(lot);
        }
    });
    let mut crashes = 0;
    for seed in 0..12 {
        let sealed = planned(&city, plain_day(), seed, &Case::default(), None);
        for (at, bodies) in by_street(&city, &sealed.bodies) {
            let segment = city.street(at.0, at.1, at.2);
            let axis = axis_of(&segment);
            for body in bodies.iter().filter(|body| body.row_id() == "car_accident") {
                crashes += 1;
                for mouth in mouths_onto(city.now(), &segment) {
                    let first = mouth[0];
                    let last = *mouth.last().expect("a mouth has a tile");
                    let strip = city
                        .now()
                        .tile_rect_to_world(CellRect::at(first, last - first + Cell::ONE));
                    let way = body.body_ground().widest_way_through(strip, axis);
                    assert!(
                        way >= PLAYER_BODY_RADIUS * 2.0,
                        "seed {seed}: {at:?} leaves {way}"
                    );
                }
            }
        }
    }
    assert!(crashes > 0);
}

/// The city with one tree on each street that ends at the main road, `in_from_it` tiles along from that end.
fn trees_by_the_main_road(in_from_it: i32) -> City {
    let bare = city();
    let trees: Vec<Fixture> = across_streets(&bare)
        .iter()
        .filter_map(|segment| {
            let x = i64::from(segment.key().junction.x);
            let at_its_far_end = x + 1 == crate::drawn::MAIN_ROAD;
            if !at_its_far_end && x != crate::drawn::MAIN_ROAD {
                return None;
            }
            let long = segment.tile_rect().size.x;
            let column = if at_its_far_end {
                long - 1 - in_from_it
            } else {
                in_from_it
            };
            let tile = segment.tile_rect().position + Cell::new(column, 1);
            let at = bare.map().grid().middle_of(tile);
            Some(Fixture::new(
                FixtureKind::StreetTree,
                at,
                tile,
                segment.key(),
                Vec2::ZERO,
            ))
        })
        .collect();
    let fixtures = CityFixtures::new(&trees, bare.map().grid());
    city_with(|draft| draft.lay_fixtures(fixtures))
}

#[test]
fn no_tree_is_felled_onto_the_main_road() {
    let tree = crate::candidate_named(FALLEN_TREE_SEAL_ID)
        .expect("a picture")
        .def_ids[0];
    let felled = |city: &City| -> usize {
        let mut felled = 0;
        for seed in 0..20 {
            let sealed = planned(city, plain_day(), seed, &Case::default(), None);
            for body in &sealed.bodies {
                let under = body.shut_ground().tiles_within(city.map().grid(), 0.0);
                assert!(
                    !city.map().main_road_has_any_of(&under),
                    "seed {seed}: {}",
                    body.row_id()
                );
                felled += usize::from(body.row_id() == tree);
            }
        }
        felled
    };
    // The one tree of its street would fall on the main road, so no tree falls in that street at all.
    assert_eq!(felled(&trees_by_the_main_road(0)), 0);
    // From farther along the same streets trees do fall.
    assert!(felled(&trees_by_the_main_road(5)) > 0);
}

#[test]
fn an_alleys_mouth_is_shut_clear_of_a_door_that_stands_before_it() {
    let lot = alley_in(Cell::new(6, 8));
    let city = city_with(|draft| {
        draft.fill_rect(lot, TileType::Alley);
        draft.add_alley(lot);
    });
    let rect = city.now().tile_rect_to_world(lot);
    // On the sidewalk before its upper mouth, reaching a little way into it.
    let door = a_hut(Vec2::new(rect.center().x(), rect.position.y() - 16.0));
    let case = Case {
        region_doors: vec![door.clone()],
        ..Case::default()
    };
    let (mut shut, mut would_be) = (0, 0);
    for seed in 0..40 {
        let sealed = planned(&city, plain_day(), seed, &case, None);
        for body in bodies_in(&city, &sealed.bodies, lot) {
            shut += 1;
            assert!(!body.shares_ground_with(&door), "seed {seed}");
        }
        let without = planned(&city, plain_day(), seed, &Case::default(), None);
        would_be += bodies_in(&city, &without.bodies, lot)
            .iter()
            .filter(|body| body.shares_ground_with(&door))
            .count();
    }
    assert!(shut > 0 && would_be > 0, "{shut} shut, {would_be} without");
}

#[test]
fn nothing_is_sealed_on_a_street_or_an_alley_a_park_grew_over() {
    let gone: Vec<StreetId> = (0..11).map(|x| key(x, 8, false)).collect();
    let alleys: Vec<CellRect> = (0..11).map(|x| alley_in(Cell::new(x, 2))).collect();
    let city = city_with(|draft| {
        for &street in &gone {
            let network = draft.laid().street_network();
            let ground = network.by_key(street).expect("a street").tile_rect();
            draft.mark_street_absent(street);
            draft.fill_rect(ground, TileType::Park);
        }
        for &lot in &alleys {
            draft.add_alley(lot);
            draft.fill_rect(lot, TileType::Park);
        }
    });
    for seed in 0..8 {
        for spec in [
            DaySpec::for_day(plain_day(), DAY_LENGTH_SECONDS),
            the_escape(),
        ] {
            let sealed = planned_on(&city, &spec, true, seed, &Case::default(), None);
            assert!(!sealed.bodies.is_empty());
            for body in &sealed.bodies {
                let tile = city.map().grid().tile_at(body.body_at());
                assert_ne!(
                    city.now().tile_at(tile),
                    TileType::Park,
                    "seed {seed}: {} in the park",
                    body.row_id()
                );
            }
        }
    }
}
