//! The first walk's side streets, alleys and park street, on a walk laid by hand on the drawn city.

use super::*;
use base::OrderedMap;
use facts::plan::placing::ends_at_its_corners;
use facts::{AlleyMouth, CityFixtures, LaidLessonWalk, LessonMouth, PrecinctSpan};
use rows::fixture::Fixture;

/// How far the body begins inside its street from the end at `opens_at_a`, and how far its far end lies from there.
fn from_the_mouth(
    city: &City,
    segment: &Segment,
    opens_at_a: bool,
    body: &EventPlan,
) -> (f64, f64) {
    let street = city.now().tile_rect_to_world(segment.tile_rect());
    let ground = body.shut_ground().bounds(0.0);
    let axis = axis_of(segment);
    let from_a = axis.dot(ground.position - street.position);
    let long = axis.dot(street.size);
    let size = axis.dot(ground.size);
    if opens_at_a {
        (from_a, from_a + size)
    } else {
        (long - from_a - size, long - from_a)
    }
}

/// The bodies of each side street of the walk, with the end that opens onto it.
fn mouths<'a>(city: &City, bodies: &'a [EventPlan]) -> [(Segment, bool, Vec<&'a EventPlan>); 2] {
    let streets = by_street(city, bodies);
    [(AT_ITS_FIRST_END, true), (AT_ITS_SECOND_END, false)].map(|(at, opens_at_a)| {
        let found = streets.get(&at).cloned().unwrap_or_default();
        (city.street(at.0, at.1, at.2), opens_at_a, found)
    })
}

fn walking_the_lesson(city: &City) -> Case {
    Case {
        tutorial: Some(lesson(city)),
        ..Case::default()
    }
}

#[test]
fn a_side_street_of_the_first_walk_is_shut_on_both_sidewalks_at_the_mouth_she_passes() {
    let city = city();
    let case = walking_the_lesson(&city);
    for day in [1, plain_day()] {
        for seed in 0..12 {
            let sealed = planned(&city, day, seed, &case, None);
            for (segment, opens_at_a, bodies) in mouths(&city, &sealed.bodies) {
                let at = segment.key();
                assert_eq!(bodies.len(), 2, "day {day} seed {seed}: {at:?}");
                let street = city.now().tile_rect_to_world(segment.tile_rect());
                let half = axis_of(&segment).dot(street.size) * 0.5;
                let sides: Vec<bool> = bodies
                    .iter()
                    .map(|body| body.body_at().x() < street.center().x())
                    .collect();
                assert_ne!(sides[0], sides[1], "one on each sidewalk of {at:?}");
                let mut nearest = f64::INFINITY;
                for body in &bodies {
                    let (from, to) = from_the_mouth(&city, &segment, opens_at_a, body);
                    let id = body.row_id();
                    // Inside the street, out of the junction by her own width, and in the half she passes.
                    assert!(
                        from >= PLAYER_BODY_RADIUS,
                        "{id} of {at:?} begins at {from}"
                    );
                    assert!(
                        ends_at_its_corners(city.map(), body.row().body(), body.placed_at()),
                        "{id} of {at:?} runs past its house's corner"
                    );
                    assert!((from + to) * 0.5 < half, "{id} of {at:?} is at {from}");
                    nearest = base::floats::minf(nearest, from);
                }
                assert!(nearest < half * 0.25, "{at:?} is sealed {nearest} in");
            }
        }
    }
}

#[test]
fn a_mouth_takes_no_row_of_a_lesson_and_none_that_reaches_across_to_her_lane() {
    let city = city();
    let case = walking_the_lesson(&city);
    let far_lane = lattice().nearest_far_lane_px();
    let mut pictures = OrderedSet::new();
    for seed in 0..30 {
        let sealed = planned(&city, plain_day(), seed, &case, None);
        for (_, _, bodies) in mouths(&city, &sealed.bodies) {
            for body in bodies {
                let id = body.row_id();
                assert!(
                    !["moving_van", "delivery_van"].contains(&id.as_str()),
                    "{id}"
                );
                assert!(body.row().line_reach() <= far_lane, "{id} reaches across");
                pictures.insert(id);
            }
        }
    }
    assert!(pictures.len() > 1, "a drawn pair: {pictures:?}");
}

#[test]
fn the_crash_the_walk_names_for_a_mouth_stands_there_and_is_not_heard_in_the_junction() {
    let city = city();
    let mut tutorial = lesson(&city);
    let (x, y, runs_up) = AT_ITS_SECOND_END;
    let mut laid = tutorial.found().clone();
    laid.named_mouths
        .insert((key(x, y, runs_up), false), "car_accident_seal".to_owned());
    tutorial = TutorialRoute::laid(laid, city.map());
    let case = Case {
        tutorial: Some(tutorial),
        ..Case::default()
    };
    for seed in 0..6 {
        let sealed = planned(&city, plain_day(), seed, &case, None);
        let [_, (segment, opens_at_a, bodies)] = mouths(&city, &sealed.bodies);
        assert!(!bodies.is_empty(), "seed {seed}");
        for body in &bodies {
            assert_eq!(body.row_id(), "car_accident");
            let street = city.now().tile_rect_to_world(segment.tile_rect());
            let axis = axis_of(&segment);
            let from_a = axis.dot(body.body_at() - street.position);
            let from = if opens_at_a {
                from_a
            } else {
                axis.dot(street.size) - from_a
            };
            assert!(
                from >= body.row().heard_within(),
                "heard in the box: {from}"
            );
            assert!(from < axis.dot(street.size) * 0.5, "at the far end: {from}");
        }
        assert!(
            sealed
                .today
                .held_streets()
                .is_for(segment.key(), HeldFor::Seal)
        );
    }
}

#[test]
fn the_streets_the_first_walk_leaves_open_are_not_shut() {
    let city = city();
    let left_open = [(4, 5, false), (4, 4, true)];
    for seed in 0..6 {
        let with = planned(&city, plain_day(), seed, &walking_the_lesson(&city), None);
        let without = planned(&city, plain_day(), seed, &Case::default(), None);
        let (with, without) = (
            by_street(&city, &with.bodies),
            by_street(&city, &without.bodies),
        );
        for at in left_open {
            assert!(!with.contains_key(&at), "seed {seed}: {at:?}");
            assert!(without.contains_key(&at), "seed {seed}: {at:?}");
        }
    }
}

#[test]
fn an_alley_of_the_first_walk_is_shut_at_the_mouth_it_names_and_at_no_other() {
    // One alley named at its upper mouth and one at its lower, both off her walk and so drawn for otherwise.
    let upper = alley_in(Cell::new(2, 5));
    let lower = alley_in(Cell::new(6, 8));
    let city = city_with(|draft| {
        for lot in [upper, lower] {
            draft.fill_rect(lot, TileType::Alley);
            draft.add_alley(lot);
        }
    });
    let mut laid = lesson(&city).found().clone();
    laid.alley_mouths = vec![
        AlleyMouth {
            alley: upper,
            at_start: true,
        },
        AlleyMouth {
            alley: lower,
            at_start: false,
        },
    ];
    let case = Case {
        tutorial: Some(TutorialRoute::laid(laid, city.map())),
        ..Case::default()
    };
    for seed in 0..12 {
        let sealed = planned(&city, plain_day(), seed, &case, None);
        for (lot, at_start) in [(upper, true), (lower, false)] {
            let bodies = bodies_in(&city, &sealed.bodies, lot);
            assert_eq!(bodies.len(), 1, "seed {seed}: {lot:?}");
            let middle = city.now().tile_rect_to_world(lot).center();
            assert_eq!(
                bodies[0].body_at().y() < middle.y(),
                at_start,
                "seed {seed}"
            );
        }
    }
}

#[test]
fn the_sidewalks_a_mouth_is_shut_on_are_taken_across_their_whole_width() {
    let city = city();
    let case = walking_the_lesson(&city);
    for seed in 0..6 {
        let sealed = planned(&city, plain_day(), seed, &case, None);
        for (segment, _, bodies) in mouths(&city, &sealed.bodies) {
            assert!(!bodies.is_empty());
            for body in bodies {
                let tile = city.map().grid().tile_at(body.placed_at());
                let rect = segment.tile_rect();
                let near = tile.x < rect.position.x + rect.size.x / 2;
                let section = segment.section(city.map().lattice());
                let columns = if near {
                    0..section.road_start() as i32
                } else {
                    section.road_end() as i32..rect.size.x
                };
                for column in columns {
                    let across = Cell::new(rect.position.x + column, tile.y);
                    assert!(
                        sealed.today.soft_sealed_tiles().has(&across),
                        "seed {seed}: {across:?} beside {}",
                        body.row_id()
                    );
                }
            }
        }
    }
}

/// The side street that opens onto the walk at its first end, and the one that does at its second.
const AT_ITS_FIRST_END: (i32, i32, bool) = (3, 5, true);
const AT_ITS_SECOND_END: (i32, i32, bool) = (3, 4, true);

fn lesson(city: &City) -> TutorialRoute {
    let mouth = |(x, y, up): (i32, i32, bool), opens_at_a| LessonMouth {
        street: key(x, y, up),
        opens_at_a,
    };
    TutorialRoute::laid(
        LaidLessonWalk {
            doorstep_street: city.map().home_street().key(),
            junctions: Vec::new(),
            lesson_streets: Vec::new(),
            lessons: OrderedMap::new(),
            sides: Vec::new(),
            also_open: vec![key(4, 4, true)],
            left_open: Vec::new(),
            park_block: Cell::default(),
            park_rect: CellRect::default(),
            park_street: Some(key(4, 5, false)),
            remembered_park: CellRect::default(),
            units: Vec::new(),
            slots: Vec::new(),
            bend: None,
            side_street_mouths: vec![
                mouth(AT_ITS_FIRST_END, true),
                mouth(AT_ITS_SECOND_END, false),
            ],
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
fn a_mouth_where_no_whole_pair_has_room_keeps_what_fits() {
    let city = city();
    let (x, y, runs_up) = AT_ITS_FIRST_END;
    let street = city.street(x, y, runs_up);
    let rect = street.tile_rect();
    let far_sidewalk = street.section(city.map().lattice()).road_end() as i32;
    let DayWalk::Escape(mut walk) = city.walk(&walked()) else {
        unreachable!("the plain walk");
    };
    // A route runs the whole of the street's far sidewalk, so nothing may stand there.
    for column in far_sidewalk..rect.size.x {
        for row in 0..rect.size.y {
            walk.tiles.insert(rect.position + Cell::new(column, row));
        }
    }
    let case = Case {
        walk: Some(DayWalk::Escape(walk)),
        ..walking_the_lesson(&city)
    };
    let middle = city.now().tile_rect_to_world(rect).center();
    for seed in 0..12 {
        let sealed = planned(&city, plain_day(), seed, &case, None);
        let [(_, _, bodies), _] = mouths(&city, &sealed.bodies);
        assert_eq!(bodies.len(), 1, "seed {seed}: the mouth is left bare");
        assert!(bodies[0].body_at().x() < middle.x(), "seed {seed}");
    }
}

#[test]
fn the_crash_the_walk_names_does_not_stand_on_a_tree_and_a_drawn_pair_shuts_its_mouth() {
    let (x, y, runs_up) = AT_ITS_SECOND_END;
    let naming_the_crash = |city: &City| {
        let mut laid = lesson(city).found().clone();
        laid.named_mouths
            .insert((key(x, y, runs_up), false), "car_accident_seal".to_owned());
        Case {
            tutorial: Some(TutorialRoute::laid(laid, city.map())),
            ..Case::default()
        }
    };
    let bare = city();
    let sealed = planned(&bare, plain_day(), 0, &naming_the_crash(&bare), None);
    let [_, (segment, _, crash)] = mouths(&bare, &sealed.bodies);
    assert_eq!(crash[0].row_id(), "car_accident");
    // A tree at the curb, on the row of tiles the crash stands on.
    let row = bare.map().grid().tile_at(crash[0].placed_at()).y;
    let tile = Cell::new(segment.tile_rect().position.x + 1, row);
    let at = bare.map().grid().middle_of(tile);
    let tree = Fixture::new(FixtureKind::StreetTree, at, tile, segment.key(), Vec2::ZERO);
    let fixtures = CityFixtures::new(&[tree], bare.map().grid());
    let lined = city_with(|draft| draft.lay_fixtures(fixtures));
    for seed in 0..6 {
        let sealed = planned(&lined, plain_day(), seed, &naming_the_crash(&lined), None);
        let [_, (_, _, bodies)] = mouths(&lined, &sealed.bodies);
        assert_eq!(bodies.len(), 2, "seed {seed}");
        assert!(bodies.iter().all(|body| body.row_id() != "car_accident"));
    }
}

#[test]
fn the_crash_does_not_stand_in_a_side_street_that_is_a_pedestrian_one() {
    // The second side street runs up, in the corridor 3, beside the blocks of row 4.
    let city = city_with(|draft| {
        draft.add_precinct(PrecinctSpan {
            runs_up: true,
            corridor: 3,
            from_block: 4,
            to_block: 4,
        });
    });
    let (x, y, runs_up) = AT_ITS_SECOND_END;
    assert!(city.map().is_a_precinct(&city.street(x, y, runs_up)));
    let mut laid = lesson(&city).found().clone();
    laid.named_mouths
        .insert((key(x, y, runs_up), false), "car_accident_seal".to_owned());
    let case = Case {
        tutorial: Some(TutorialRoute::laid(laid, city.map())),
        ..Case::default()
    };
    for seed in 0..6 {
        let sealed = planned(&city, plain_day(), seed, &case, None);
        let [_, (_, _, bodies)] = mouths(&city, &sealed.bodies);
        assert!(!bodies.is_empty());
        assert!(bodies.iter().all(|body| body.row_id() != "car_accident"));
    }
}

/// The pictures a mouth of the walk is shut across with here.
const ACROSS: &[&str] = &["fallen_tree_seal", "burst_main_seal", "works_fence_seal"];

/// The walk with its second side street, which opens onto it at its far end, shut from house to house.
fn shut_across(city: &City) -> Case {
    let (x, y, runs_up) = AT_ITS_SECOND_END;
    let mut laid = lesson(city).found().clone();
    laid.shut_across.insert((key(x, y, runs_up), false), ACROSS);
    Case {
        tutorial: Some(TutorialRoute::laid(laid, city.map())),
        ..Case::default()
    }
}

/// The drawn city with a tree in the street of that mouth, `steps_in` tiles from the walk's end of it. Gives its tile too.
fn with_a_tree_in(steps_in: i32) -> (City, Cell) {
    let (x, y, runs_up) = AT_ITS_SECOND_END;
    let bare = city();
    let street = bare.street(x, y, runs_up);
    let rect = street.tile_rect();
    let tile = Cell::new(rect.position.x + 1, rect.end().y - 1 - steps_in);
    let at = bare.map().grid().middle_of(tile);
    let tree = Fixture::new(FixtureKind::StreetTree, at, tile, street.key(), Vec2::ZERO);
    let fixtures = CityFixtures::new(&[tree], bare.map().grid());
    (city_with(|draft| draft.lay_fixtures(fixtures)), tile)
}

/// The water main stands from house to house, clear of the junction by her own width and no more than a tile and a half
/// farther, so that she sees it from the corner. Nothing is drawn for it, the street is held, and its road leads nowhere.
#[test]
fn a_mouth_shut_across_has_the_water_main_near_the_corner_and_no_way_past() {
    let city = city();
    for day in [1, plain_day()] {
        for seed in 0..6 {
            let sealed = planned(&city, day, seed, &shut_across(&city), None);
            let [_, (segment, opens_at_a, bodies)] = mouths(&city, &sealed.bodies);
            assert!(!bodies.is_empty(), "seed {seed}");
            let along = bodies[0].body_at().y();
            for body in &bodies {
                assert_eq!(body.row_id(), "burst_water_main");
                let (from, _) = from_the_mouth(&city, &segment, opens_at_a, body);
                assert!(
                    (PLAYER_BODY_RADIUS..48.0 + PLAYER_BODY_RADIUS).contains(&from),
                    "{from}"
                );
            }
            for place in across(&city, &segment, along) {
                assert!(
                    keeps_off(&bodies, place),
                    "seed {seed}: a way past at {place:?}"
                );
            }
            let held = sealed.today.held_streets();
            assert!(held.is_for(segment.key(), HeldFor::Seal));
        }
    }
}

#[test]
fn a_tree_near_the_corner_falls_across_and_leaves_its_pit_and_one_farther_in_stays_up() {
    let (_, y, _) = AT_ITS_SECOND_END;
    let half = lattice().street_rect(Cell::new(3, y), false).size.y / 2;
    for (steps_in, falls) in [(1, true), (half - 1, true), (half + 1, false)] {
        let (city, pit) = with_a_tree_in(steps_in);
        for seed in 0..4 {
            let sealed = planned(&city, 1, seed, &shut_across(&city), None);
            let [_, (_, _, bodies)] = mouths(&city, &sealed.bodies);
            let row = if falls {
                "fallen_tree"
            } else {
                "burst_water_main"
            };
            assert!(!bodies.is_empty());
            for body in &bodies {
                assert_eq!(body.row_id(), row, "{steps_in} in");
                let at = city.map().grid().tile_at(body.placed_at());
                assert_eq!(at.y == pit.y, falls);
            }
            assert_eq!(
                sealed.today.is_tree_pit_emptied(pit),
                falls,
                "{steps_in} in"
            );
        }
    }
}

/// The street that goes on along the park is left open and has a mouth all the same: a thing on each sidewalk, none of them
/// on the cell where the walk ends.
#[test]
fn a_street_left_open_with_a_mouth_is_shut_on_its_sidewalks_past_the_walks_end() {
    let city = city();
    let park_street = city.street(4, 5, false);
    let ends_on = CellRect::at(park_street.tile_rect().position, Cell::new(2, 2));
    let mut laid = lesson(&city).found().clone();
    laid.side_street_mouths.push(LessonMouth {
        street: park_street.key(),
        opens_at_a: true,
    });
    let DayWalk::Escape(mut walk) = city.walk(&walked()) else {
        unreachable!("the plain walk");
    };
    for tile in ends_on.cells() {
        walk.tiles.insert(tile);
    }
    let case = Case {
        walk: Some(DayWalk::Escape(walk)),
        tutorial: Some(TutorialRoute::laid(laid, city.map())),
        ..Case::default()
    };
    for seed in 0..12 {
        let sealed = planned(&city, 1, seed, &case, None);
        let streets = by_street(&city, &sealed.bodies);
        let bodies = &streets[&(4, 5, false)];
        assert_eq!(bodies.len(), 2, "seed {seed}");
        for body in bodies {
            let ground = body.shut_ground();
            let end = ends_on.cells().map(|tile| city.now().tile_to_world(tile));
            for tile in end {
                assert!(
                    !ground.is_within(tile, PLAYER_BODY_RADIUS),
                    "seed {seed}: {tile:?}"
                );
            }
        }
    }
}

/// A route that leaves the walk by the road of a mouth goes between the things on its sidewalks: they leave it free, and it
/// keeps them from nothing.
#[test]
fn the_things_of_a_mouth_stand_beside_the_road_a_route_leaves_by() {
    let city = city();
    let (x, y, runs_up) = AT_ITS_FIRST_END;
    let street = city.street(x, y, runs_up);
    let section = street.section(city.map().lattice());
    let rect = street.tile_rect();
    let DayWalk::Escape(mut walk) = city.walk(&walked()) else {
        unreachable!("the plain walk");
    };
    for tile in rect.cells() {
        if section.is_road(i64::from(tile.x - rect.position.x)) {
            walk.tiles.insert(tile);
        }
    }
    let case = Case {
        walk: Some(DayWalk::Escape(walk)),
        ..walking_the_lesson(&city)
    };
    let middle = city.now().tile_rect_to_world(rect).center();
    for seed in 0..12 {
        let sealed = planned(&city, 1, seed, &case, None);
        let [(_, _, bodies), _] = mouths(&city, &sealed.bodies);
        assert_eq!(bodies.len(), 2, "seed {seed}");
        for body in &bodies {
            let on_the_road = Vec2::new(middle.x(), body.body_at().y());
            assert!(!keeps_off(&bodies, on_the_road), "seed {seed}");
        }
    }
}

/// A dead end is no street of the city, and yet its mouth is an opening.
#[test]
fn a_dead_end_is_shut_at_the_mouth_the_walk_names() {
    let (x, y, runs_up) = AT_ITS_FIRST_END;
    let city = city_with(|draft| draft.mark_street_absent(key(x, y, runs_up)));
    let sealed = planned(&city, 1, 0, &walking_the_lesson(&city), None);
    let [(_, _, bodies), _] = mouths(&city, &sealed.bodies);
    assert_eq!(bodies.len(), 2);
}
