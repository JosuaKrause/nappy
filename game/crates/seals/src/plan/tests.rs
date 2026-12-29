//! What a player meets of a day's seals, on the drawn city: the rules of the old `tests/test_seals.gd` and
//! `tests/test_seals_fallen_fronts.gd`.

use super::*;
use crate::drawn::{City, city, city_with, city_with_trees, key, lattice, rows};
use crate::ground::axis_of;
use crate::pictures::FALLEN_TREE_SEAL_ID;
use base::tuning::{DAY_LENGTH_SECONDS, PLAYER_BODY_RADIUS, RUN_LENGTH_DAYS};
use base::{CellRect, TileType, Vec2};
use facts::{PrecinctSpan, WorldMap};
use std::collections::BTreeMap;

mod first_walk;
mod met;
mod refusals;

/// The streets a plain walk runs: the one before her door and two more.
fn walked() -> [StreetId; 3] {
    [key(2, 5, false), key(3, 5, false), key(4, 2, true)]
}

fn a_day_where(wanted: impl Fn(&DaySpec) -> bool) -> i64 {
    (1..=RUN_LENGTH_DAYS)
        .find(|&day| wanted(&DaySpec::for_day(day, DAY_LENGTH_SECONDS)))
        .expect("there is such a day")
}

/// An ordinary day of the city: no wall, the main road open.
fn plain_day() -> i64 {
    a_day_where(|spec| {
        spec.day_number() > 2
            && !spec.region_wall_stands()
            && !spec.seals_off_the_main_road()
            && !spec.seals_off_every_other_street()
            && spec.seal_pictures() == rows::day_spec::SealPictures::Day
    })
}

#[derive(Default)]
struct Case {
    skip: OrderedSet<StreetId>,
    /// The alleys the region walls.
    skip_alleys: OrderedSet<Cell>,
    /// The streets the day has closed before the seals.
    closed: Vec<StreetId>,
    fires: Option<FireStreets>,
    /// The houses' front doors.
    doors: Option<FrontPlaces>,
    windows: Option<FrontPlaces>,
    /// The bodies of the region's doors, and those of its walls.
    region_doors: Vec<EventPlan>,
    wall: Vec<EventPlan>,
    tutorial: Option<TutorialRoute>,
    walk: Option<DayWalk>,
}

struct Planned {
    bodies: Vec<EventPlan>,
    today: Today,
}

/// The seals of `spec`, whose streets are held where `holds_streets`: every day's are but the escape's.
fn planned_on(
    city: &City,
    spec: &DaySpec,
    holds_streets: bool,
    seed: i64,
    case: &Case,
    falls: Option<&mut FallPlaces>,
) -> Planned {
    let walk = case.walk.clone().unwrap_or_else(|| city.walk(&walked()));
    let mut today = city.today();
    for &street in &case.closed {
        today.hold_segment(street, HeldFor::Closure);
    }
    let bodies = plan_day(
        DayToSeal {
            spec,
            walk: &walk,
            skip_streets: &case.skip,
            skip_alleys: &case.skip_alleys,
            tutorial: case.tutorial.as_ref(),
            doors: &case.region_doors,
            wall: &case.wall,
            windows: case.windows.as_ref(),
            house_doors: case.doors.as_ref(),
            fires: case.fires.as_ref(),
            holds_streets,
        },
        &rows(),
        city.map(),
        &mut today,
        &mut Random::new(seed),
        falls,
    );
    Planned { bodies, today }
}

fn planned(
    city: &City,
    day: i64,
    seed: i64,
    case: &Case,
    falls: Option<&mut FallPlaces>,
) -> Planned {
    let spec = DaySpec::for_day(day, DAY_LENGTH_SECONDS);
    planned_on(city, &spec, true, seed, case, falls)
}

/// The bodies on each street that has any.
fn by_street<'a>(
    city: &City,
    bodies: &'a [EventPlan],
) -> BTreeMap<(i32, i32, bool), Vec<&'a EventPlan>> {
    let mut found: BTreeMap<_, Vec<_>> = BTreeMap::new();
    for body in bodies {
        let tile = city.map().grid().tile_at(body.placed_at());
        if let Some(segment) = city.map().street_network().segment_containing(tile) {
            let key = segment.key();
            found
                .entry((key.junction.x, key.junction.y, key.runs_up))
                .or_default()
                .push(body);
        }
    }
    found
}

fn named(street: StreetId) -> (i32, i32, bool) {
    (street.junction.x, street.junction.y, street.runs_up)
}

#[test]
fn every_street_off_her_routes_is_shut_and_her_own_her_door_and_the_main_road_are_not() {
    let city = city();
    let mut case = Case::default();
    case.skip.insert(key(9, 9, false));
    for seed in 0..4 {
        let sealed = planned(&city, plain_day(), seed, &case, None);
        let streets = by_street(&city, &sealed.bodies);
        for segment in city.map().street_network().segments() {
            let street = segment.key();
            let is_open = walked().contains(&street)
                || city.map().home_street().key() == street
                || city.map().is_main_road_segment(segment)
                || case.skip.has(&street);
            assert_eq!(streets.contains_key(&named(street)), !is_open, "{street:?}");
        }
    }
}

/// Whether a body keeps her off `at`.
fn keeps_off(bodies: &[&EventPlan], at: Vec2) -> bool {
    bodies
        .iter()
        .any(|body| body.body_ground().is_within(at, PLAYER_BODY_RADIUS))
}

/// The places across `segment` at `along_px` her middle may be at without touching a house, four px apart.
fn across(city: &City, segment: &Segment, along_px: f64) -> Vec<Vec2> {
    let street = city.now().tile_rect_to_world(segment.tile_rect());
    let (from, to) = if segment.is_horizontal() {
        (street.position.y(), street.end().y())
    } else {
        (street.position.x(), street.end().x())
    };
    let mut at = from + PLAYER_BODY_RADIUS;
    let mut places = Vec::new();
    while at <= to - PLAYER_BODY_RADIUS {
        places.push(if segment.is_horizontal() {
            Vec2::new(along_px, at)
        } else {
            Vec2::new(at, along_px)
        });
        at += 4.0;
    }
    places
}

#[test]
fn a_hard_seal_leaves_no_way_past_and_a_soft_one_takes_each_sidewalk_and_leaves_the_road() {
    let city = city();
    let (mut hard, mut soft, mut single) = (0, 0, 0);
    for seed in 0..6 {
        let sealed = planned(&city, plain_day(), seed, &Case::default(), None);
        for (at, bodies) in by_street(&city, &sealed.bodies) {
            let segment = city.street(at.0, at.1, at.2);
            let why = sealed.today.held_streets();
            let is_held = why.is_for(segment.key(), HeldFor::Seal);
            if is_held {
                hard += 1;
                let along = bodies[0].body_at();
                let along = if segment.is_horizontal() {
                    along.x()
                } else {
                    along.y()
                };
                for place in across(&city, &segment, along) {
                    let shuts = bodies.iter().any(|body| {
                        let row = body.row();
                        row.is_solid_in_parts()
                            || body.body_ground().is_within(place, PLAYER_BODY_RADIUS)
                    });
                    assert!(shuts, "a way past {:?} at {place:?}", bodies[0].row_id());
                }
                continue;
            }
            soft += 1;
            single += i32::from(bodies.len() == 1);
            assert!(bodies.len() <= 2, "{at:?}");
            for body in &bodies {
                let tile = city.map().grid().tile_at(body.placed_at());
                assert_eq!(city.now().tile_at(tile), TileType::Sidewalk);
                assert!(
                    sealed.today.soft_sealed_tiles().has(&tile),
                    "the sidewalk a body stands on is taken"
                );
            }
            let street = city.now().tile_rect_to_world(segment.tile_rect()).center();
            let on_the_road = if segment.is_horizontal() {
                Vec2::new(bodies[0].body_at().x(), street.y())
            } else {
                Vec2::new(street.x(), bodies[0].body_at().y())
            };
            assert!(!keeps_off(&bodies, on_the_road), "{}", bodies[0].row_id());
        }
    }
    let sealed = planned(&city, plain_day(), 0, &Case::default(), None);
    for &tile in sealed.today.soft_sealed_tiles().iter() {
        assert_eq!(city.now().tile_at(tile), TileType::Sidewalk, "{tile:?}");
    }
    assert!(hard > 50 && soft > 50, "{hard} hard, {soft} soft");
    // A few pairs lose one of their two, so that the walls do not read as rails.
    assert!(single > 0 && single * 5 < soft, "{single} of {soft}");
}

/// The last night's city: the second part of the escape.
fn the_escape() -> DaySpec {
    DaySpec::for_section(2, 60.0, "", "E")
}

#[test]
fn the_last_night_shuts_every_street_off_her_walk_and_every_alley_with_what_no_city_at_work_has() {
    let alleys: Vec<CellRect> = (0..11).map(|x| alley_in(Cell::new(x, 8))).collect();
    let city = city_with(|draft| {
        for &lot in &alleys {
            draft.fill_rect(lot, TileType::Alley);
            draft.add_alley(lot);
        }
    });
    let ruins = [
        "burnt_out_car",
        "barricade",
        "collapsed_frontage",
        "impact_crater",
    ];
    let mut seen = OrderedSet::new();
    for seed in 0..4 {
        let sealed = planned_on(&city, &the_escape(), false, seed, &Case::default(), None);
        let streets = by_street(&city, &sealed.bodies);
        let mut main_road = 0;
        for segment in city.map().street_network().segments() {
            let street = segment.key();
            let is_open = walked().contains(&street) || city.map().home_street().key() == street;
            assert_eq!(streets.contains_key(&named(street)), !is_open, "{street:?}");
            main_road += usize::from(!is_open && city.map().is_main_road_segment(segment));
            // No street is written down as held: the escape keeps its own record of them.
            assert!(!sealed.today.held_streets().is_for(street, HeldFor::Seal));
        }
        assert!(main_road > 0, "the main road is shut with the rest");
        // Nothing with a sidewalk left open beside it.
        assert!(sealed.today.soft_sealed_tiles().is_empty());
        for bodies in streets.values() {
            for body in bodies {
                assert!(ruins.contains(&body.row_id().as_str()), "{}", body.row_id());
                seen.insert(body.row_id().to_string());
            }
        }
        for &lot in &alleys {
            let mouths = bodies_in(&city, &sealed.bodies, lot);
            assert_eq!(mouths.len(), 2, "{lot:?}");
            let width = city.now().tile_rect_to_world(lot).size.x();
            for body in mouths {
                let wide = body.body_ground().bounds(0.0).size.x();
                assert!(wide <= width, "{} is {wide} in {width}", body.row_id());
            }
        }
    }
    assert_eq!(seen.len(), ruins.len(), "every ruin is met: {seen:?}");
}

/// The bodies that stand in `lot`.
fn bodies_in<'a>(city: &City, bodies: &'a [EventPlan], lot: CellRect) -> Vec<&'a EventPlan> {
    bodies
        .iter()
        .filter(|body| lot.has_cell(city.map().grid().tile_at(body.body_at())))
        .collect()
}

#[test]
fn a_day_with_a_region_wall_shuts_about_half_as_many_streets() {
    let city = city();
    let walled =
        a_day_where(|spec| spec.region_wall_stands() && !spec.seals_off_every_other_street());
    let shut = |day| -> usize {
        (0..4)
            .map(|seed| {
                by_street(
                    &city,
                    &planned(&city, day, seed, &Case::default(), None).bodies,
                )
                .len()
            })
            .sum()
    };
    let (plain, fewer) = (shut(plain_day()), shut(walled));
    assert!(
        fewer * 3 > plain && fewer * 3 < plain * 2,
        "{fewer} against {plain}"
    );
}

#[test]
fn a_pedestrian_street_is_shut_from_wall_to_wall_by_more_than_one_picture() {
    let city = city_with(|draft| {
        draft.add_precinct(PrecinctSpan {
            runs_up: false,
            corridor: 8,
            from_block: 0,
            to_block: 10,
        });
    });
    let mut pictures = OrderedSet::new();
    for seed in 0..6 {
        let sealed = planned(&city, plain_day(), seed, &Case::default(), None);
        for (at, bodies) in by_street(&city, &sealed.bodies) {
            let segment = city.street(at.0, at.1, at.2);
            if city.map().is_a_precinct(&segment) {
                pictures.insert(bodies[0].row_id().to_string());
                assert!(
                    sealed
                        .today
                        .held_streets()
                        .is_for(segment.key(), HeldFor::Seal)
                );
                assert!(!bodies.iter().any(|body| body.row().is_solid_in_parts()));
            }
        }
    }
    assert!(pictures.len() > 1, "{pictures:?}");
}

#[test]
fn a_street_kept_open_for_the_engine_keeps_its_road() {
    let city = city();
    let mut fires = FireStreets::default();
    for segment in city.map().street_network().segments() {
        fires.kept_open.insert(segment.key());
    }
    let case = Case {
        fires: Some(fires),
        ..Case::default()
    };
    let sealed = planned(&city, plain_day(), 2, &case, None);
    assert!(!sealed.bodies.is_empty());
    for segment in city.map().street_network().segments() {
        assert!(
            !sealed
                .today
                .held_streets()
                .is_for(segment.key(), HeldFor::Seal)
        );
    }
}

#[test]
fn a_tree_falls_only_in_a_street_that_has_one_and_leaves_its_own_pit_empty() {
    let tree = crate::candidate_named(FALLEN_TREE_SEAL_ID)
        .expect("a picture")
        .def_ids[0];
    let bare = city();
    let lined_streets: Vec<StreetId> = (0..11).map(|x| key(x, 8, false)).collect();
    let lined = city_with_trees(&lined_streets);
    let mut fell = 0;
    for seed in 0..12 {
        let sealed = planned(&bare, plain_day(), seed, &Case::default(), None);
        assert!(sealed.bodies.iter().all(|body| body.row_id() != tree));
        let sealed = planned(&lined, plain_day(), seed, &Case::default(), None);
        let mut felled = Vec::new();
        for (at, bodies) in by_street(&lined, &sealed.bodies) {
            if bodies.iter().all(|body| body.row_id() != tree) {
                continue;
            }
            fell += 1;
            let street = lined.street(at.0, at.1, at.2).key();
            assert!(lined_streets.contains(&street), "{street:?}");
            felled.push(street);
        }
        // The pit of the tree that fell is empty, and every other tree stands.
        for pit in lined.map().fixtures().of_kind(FixtureKind::StreetTree) {
            assert_eq!(
                sealed.today.is_tree_pit_emptied(pit.tile()),
                felled.contains(&pit.street()),
                "seed {seed}: {:?}",
                pit.street()
            );
        }
    }
    assert!(fell > 0);
}

#[test]
fn a_front_falls_only_off_a_house_once_and_its_street_is_shut_all_the_same_without_one() {
    let city = city();
    let day = a_day_where(|spec| {
        crate::has_a_fall_on(&rows(), spec.day_number())
            && !spec.region_wall_stands()
            && spec.seal_pictures() == rows::day_spec::SealPictures::Day
    });
    let walls = |one_house: bool| {
        let mut falls = FallPlaces::default();
        for (segment, house) in city.map().street_network().segments().iter().zip(1..) {
            let side = if segment.is_horizontal() {
                rows::wall_fall::Wall::South
            } else {
                rows::wall_fall::Wall::East
            };
            let lot = CellRect::new(if one_house { 10 } else { house * 10 }, 0, 8, 9);
            let middle = city.now().tile_rect_to_world(segment.tile_rect()).center();
            falls.add(segment.key(), WallFall::new(lot, side, middle, 2, 1));
        }
        falls
    };
    let mut heaps = 0;
    for seed in 0..8 {
        let mut falls = walls(false);
        let with = planned(&city, day, seed, &Case::default(), Some(&mut falls));
        for fall in falls.fallen() {
            heaps += 1;
            assert!(
                with.bodies
                    .iter()
                    .any(|body| body.placed_at() == fall.middle())
            );
        }
        let mut one = walls(true);
        planned(&city, day, seed, &Case::default(), Some(&mut one));
        assert!(one.fallen().len() <= 1, "a house loses one wall");
        let mut none = FallPlaces::default();
        let without = planned(&city, day, seed, &Case::default(), Some(&mut none));
        let streets = |sealed: &Planned| -> Vec<(i32, i32, bool)> {
            by_street(&city, &sealed.bodies).into_keys().collect()
        };
        assert_eq!(streets(&without), streets(&with), "seed {seed}");
    }
    assert!(heaps > 0);
}

/// An alley running up through the middle of `block`, from street to street.
fn alley_in(block: Cell) -> CellRect {
    let rect = lattice().block_rect(block);
    CellRect::new(rect.position.x + 2, rect.position.y, 2, rect.size.y)
}

#[test]
fn an_alley_is_shut_at_both_mouths_or_not_at_all_and_never_one_her_routes_reach() {
    // One block beside her walk along row 5, and many far from it.
    let near = alley_in(Cell::new(2, 5));
    let far: Vec<CellRect> = (0..11).map(|x| alley_in(Cell::new(x, 8))).collect();
    let city = city_with(|draft| {
        for &lot in far.iter().chain([&near]) {
            draft.fill_rect(lot, TileType::Alley);
            draft.add_alley(lot);
        }
    });
    let mouths_of = |bodies: &[EventPlan], lot: CellRect| -> usize {
        bodies
            .iter()
            .filter(|body| lot.has_cell(city.map().grid().tile_at(body.body_at())))
            .count()
    };
    let mut shut = 0;
    for seed in 0..20 {
        let sealed = planned(&city, plain_day(), seed, &Case::default(), None);
        for &lot in &far {
            let mouths = mouths_of(&sealed.bodies, lot);
            assert!(mouths == 0 || mouths == 2, "{mouths}");
            shut += usize::from(mouths == 2);
        }
    }
    // Drawn for each alley, so some and by far not all.
    assert!(shut > 0 && shut * 3 < 20 * far.len(), "{shut}");
}

#[test]
fn the_street_she_sets_off_in_is_never_shut() {
    let city = city();
    let case = Case {
        walk: Some(city.walk(&[key(3, 5, false)])),
        ..Case::default()
    };
    let sealed = planned(&city, plain_day(), 1, &case, None);
    let her_own = city.map().home_street().key();
    assert!(!by_street(&city, &sealed.bodies).contains_key(&named(her_own)));
}

#[test]
fn an_alley_her_routes_reach_is_never_shut() {
    let near = alley_in(Cell::new(2, 5));
    let city = city_with(|draft| {
        draft.fill_rect(near, TileType::Alley);
        draft.add_alley(near);
    });
    let case = Case {
        walk: Some(city.routes(&[key(2, 5, false)])),
        ..Case::default()
    };
    for seed in 0..40 {
        let sealed = planned(&city, plain_day(), seed, &case, None);
        assert!(
            !sealed
                .bodies
                .iter()
                .any(|body| near.has_cell(city.map().grid().tile_at(body.body_at())))
        );
    }
}

#[test]
fn a_seal_stands_clear_of_the_end_of_a_route() {
    let city = city();
    let street = city.street(8, 2, false);
    let rect = street.tile_rect();
    let middle = rect.position.x + rect.size.x / 2;
    let ends = CellRect::new(middle - 1, rect.position.y, 3, rect.size.y);
    let DayWalk::Escape(mut walk) = city.walk(&walked()) else {
        unreachable!("the plain walk");
    };
    walk.end_tiles = ends.cells().collect();
    // Carried, but beside the middle row of tiles that says a street is walked.
    let carried = CellRect::new(middle - 1, rect.position.y, 1, rect.size.y);
    for tile in carried.cells() {
        walk.tiles.insert(tile);
    }
    let case = Case {
        walk: Some(DayWalk::Escape(walk)),
        ..Case::default()
    };
    let ground = city.now().tile_rect_to_world(ends);
    for seed in 0..12 {
        let sealed = planned(&city, plain_day(), seed, &case, None);
        let streets = by_street(&city, &sealed.bodies);
        let bodies = streets.get(&named(street.key())).expect("it is sealed");
        for body in bodies {
            assert!(
                !ground.has_point(body.body_at()),
                "seed {seed}: {}",
                body.row_id()
            );
        }
    }
}

#[test]
fn no_seal_stands_in_a_tree_pit_and_the_burst_main_before_no_door() {
    let all: Vec<StreetId> = city()
        .map()
        .street_network()
        .segments()
        .iter()
        .map(Segment::key)
        .collect();
    let lined = city_with_trees(&all);
    let tree = crate::candidate_named(FALLEN_TREE_SEAL_ID)
        .expect("a picture")
        .def_ids[0];
    let mut doors = FrontPlaces::default();
    for segment in lined.map().street_network().segments() {
        let street = lined.now().tile_rect_to_world(segment.tile_rect());
        if segment.is_horizontal() {
            doors.add(Vec2::new(street.center().x(), street.position.y()));
        }
    }
    let case = Case {
        doors: Some(doors.clone()),
        ..Case::default()
    };
    let mut looping = 0;
    for seed in 0..6 {
        let sealed = planned(&lined, plain_day(), seed, &case, None);
        let pits = lined.map().fixtures().refused_tiles();
        for body in &sealed.bodies {
            let tile = lined.map().grid().tile_at(body.placed_at());
            assert!(
                body.row_id() == tree || !pits.has(&tile),
                "{}",
                body.row_id()
            );
        }
        for (at, bodies) in by_street(&lined, &sealed.bodies) {
            let segment = lined.street(at.0, at.1, at.2);
            let mouths = mouths_onto(lined.now(), &segment);
            for body in bodies {
                if body.row().body().loops_as().is_empty() {
                    continue;
                }
                looping += 1;
                assert!(
                    !shuts_a_way_in(lined.now(), &segment, body, Some(&doors), &mouths),
                    "{} of {at:?}",
                    body.row_id()
                );
            }
        }
    }
    assert!(looping > 0);
}

/// Now and then a soft pair stands with one body only, and most stand whole: the walls do not read as guardrails.
#[test]
fn a_walled_days_thinning_takes_a_body_from_few_pairs_and_leaves_most_whole() {
    let city = city();
    let segment = city.street(3, 2, true);
    let candidate = crate::pictures::candidates()
        .iter()
        .copied()
        .find(|candidate| candidate.strength == Strength::Soft)
        .expect("a soft picture");
    let row = rows().by_id(candidate.def_ids[0]).expect("a row");
    let count = 200;
    let pairs = (0..count)
        .map(|_| {
            let bodies = vec![EventPlan::new(&row, Vec2::ZERO, &[]); 2];
            SitedSeal::new(segment, candidate, bodies)
        })
        .collect();
    let mut sealed = Sealed {
        bodies: Vec::new(),
        marks: SealMarks::default(),
        emptied: Vec::new(),
    };
    thin_soft_pairs(city.now(), pairs, &mut Random::new(1), &mut sealed);
    let taken = count * 2 - sealed.bodies.len();
    assert!(taken > 0 && taken * 2 < count, "{taken} of {count}");
}

/// A van parked for a seal is headed the way of the lane beside it, on every side of a street.
#[test]
fn a_soft_pairs_vans_head_with_their_lanes() {
    let city = city();
    let walk = city.walk(&[]);
    let rows = rows();
    let ground = SealGround {
        rows: &rows,
        city: city.now(),
        walk: &walk,
        trees: city.map().fixtures().refused_tiles(),
    };
    let candidate = crate::candidate_named("delivery_pair").expect("a picture");
    let mut headings = Vec::new();
    for runs_up in [true, false] {
        let segment = city.street(3, 2, runs_up);
        let (seal, _) = crate::seal_street(ground, &segment, &candidate, true, &[]);
        for body in seal.bodies() {
            let tile = city.map().grid().tile_at(body.placed_at());
            let way = facts::CrowdLanes::way_beside(&city.now(), tile);
            assert_ne!(way, Vec2::ZERO);
            assert_eq!(body.faces(), way, "{tile:?}");
            headings.push((way.x(), way.y()));
        }
    }
    headings.sort_by(|a, b| a.partial_cmp(b).expect("finite"));
    headings.dedup();
    assert_eq!(headings.len(), 4);
}
