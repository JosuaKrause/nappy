//! Two lesson walks laid by hand on a map of streets with two parks, one walked for the first time and one that passes the
//! park of the first: what each says of its streets, its line and the ground it is made of.
//!
//! What laying a walk finds (its sides, its mouths, the ground kept for it) is the part `routes`'; here it is written down.

use super::*;
use crate::map::today::drawn::{game_lattice, streets};

/// The block of the first walk's park, whose north-west corner is the walk's last junction.
const PARK: Cell = Cell::new(3, 3);
/// The block of the second walk's park.
const SECOND_PARK: Cell = Cell::new(4, 4);
/// The block with her door, on its north side.
const HOME: Cell = Cell::new(1, 2);

fn key(x: i32, y: i32, runs_up: bool) -> StreetId {
    StreetId {
        junction: Cell::new(x, y),
        runs_up,
    }
}

fn lay_a_park(draft: &mut CityDraft, block: Cell) {
    let ground = game_lattice().block_rect(block);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(ground);
    draft.plan_block(block, BlockPlan::of(BlockPurpose::Park));
    draft.carve_block(block, layout);
    draft.fill_rect(ground, TileType::Park);
}

/// The streets with both parks and her door.
fn draft() -> CityDraft {
    let mut draft = streets(&game_lattice());
    let home = game_lattice().block_rect(HOME).position + Cell::new(4, 0);
    let notch = CellRect::at(home, Cell::new(2, 2));
    draft.fill_rect(notch, TileType::Home);
    draft.lay_home(notch);
    lay_a_park(&mut draft, PARK);
    lay_a_park(&mut draft, SECOND_PARK);
    draft
}

fn street(map: &CityMap, key: StreetId) -> Segment {
    *map.street_network().by_key(key).expect("a street")
}

/// The units of a walk along `junctions` and `streets` to the cell `end`: her front step, the doorstep's street, then each
/// box with the street after it.
fn units(map: &CityMap, junctions: &[Cell], streets: &[StreetId], end: CellRect) -> Vec<WalkUnit> {
    let mut found: Vec<WalkUnit> = Vec::new();
    let mut add = |rect: CellRect, step: Cell, is_street: bool| {
        let starts_after = match found.last() {
            Some(last) if found.len() > 1 => last.end_steps(),
            _ => 0,
        };
        found.push(WalkUnit {
            rect,
            step,
            starts_after,
            is_street,
        });
    };
    add(map.home_tile_rect(), Cell::UP, false);
    add(street(map, key(1, 2, false)).tile_rect(), Cell::RIGHT, true);
    for (index, junction) in junctions.iter().enumerate() {
        let box_rect = map.lattice().box_rect(*junction);
        let Some(next) = streets.get(index).map(|key| street(map, *key)) else {
            add(box_rect, Cell::ZERO, false);
            break;
        };
        let step = next.other_end(*junction) - *junction;
        add(box_rect, step, false);
        add(next.tile_rect(), step, true);
    }
    add(end, Cell::ZERO, false);
    found
}

/// The cell of `on` nearest the junction `last` where the walk ends beside the park.
fn end_cell(map: &CityMap, park: Cell, last: Cell, on: StreetId) -> CellRect {
    let edge = map.calm_edge(park).expect("a park has an edge");
    edge.end_cells_at(last)
        .into_iter()
        .map(|cell| map.route_cells().rect_of(cell))
        .find(|rect| street(map, on).tile_rect().has_cell(rect.position))
        .expect("the park's street leads beside it")
}

/// Down from her street to the park's corner, one street down and one east.
fn first_walk(map: &CityMap) -> LaidLessonWalk {
    let junctions = vec![Cell::new(2, 2), Cell::new(2, 3), Cell::new(3, 3)];
    let lesson_streets = vec![key(2, 2, true), key(2, 3, false)];
    let park_street = key(3, 3, true);
    let end = end_cell(map, PARK, Cell::new(3, 3), park_street);
    LaidLessonWalk {
        doorstep_street: key(1, 2, false),
        units: units(map, &junctions, &lesson_streets, end),
        junctions,
        lesson_streets,
        lessons: [
            (Lesson::NoiseWithLessRoom, 0),
            (Lesson::CrossingWithCars, 1),
            (Lesson::TimingTheYeller, 7),
        ]
        .into_iter()
        .collect(),
        sides: vec![1, 0],
        also_open: Vec::new(),
        left_open: vec![street(map, park_street).tile_rect()],
        park_block: PARK,
        park_rect: map.lattice().block_rect(PARK),
        park_street: Some(park_street),
        remembered_park: CellRect::default(),
        slots: Vec::new(),
        bend: None,
        side_street_mouths: vec![LessonMouth {
            street: key(2, 3, true),
            opens_at_a: true,
        }],
        alley_mouths: Vec::new(),
        named_mouths: OrderedMap::new(),
        kept_ground: map.lattice().block_rect(PARK).cells().collect(),
        shut_across: Default::default(),
        roads_out: Default::default(),
    }
}

/// The first walk's way on past its park and round its corner to the second park.
fn second_walk(map: &CityMap) -> LaidLessonWalk {
    let mut laid = first_walk(map);
    laid.junctions.extend([Cell::new(4, 3), Cell::new(4, 4)]);
    laid.lesson_streets
        .extend([key(3, 3, false), key(4, 3, true)]);
    laid.sides = vec![1, 0, 0, 1];
    laid.lessons = [(Lesson::CrossingInTraffic, 2)].into_iter().collect();
    laid.remembered_park = laid.park_rect;
    laid.also_open = vec![key(3, 3, true)];
    laid.park_block = SECOND_PARK;
    laid.park_rect = map.lattice().block_rect(SECOND_PARK);
    laid.park_street = Some(key(4, 4, true));
    let end = end_cell(map, SECOND_PARK, Cell::new(4, 4), key(4, 4, true));
    laid.units = units(map, &laid.junctions, &laid.lesson_streets, end);
    laid
}

fn all_tiles(map: &CityMap) -> impl Iterator<Item = Cell> {
    CellRect::at(Cell::ZERO, map.size_in_tiles()).cells()
}

/// The tiles of the map for which `is_so`.
fn where_it_is(map: &CityMap, is_so: impl Fn(Cell) -> bool) -> CellSet {
    let mut found: Vec<Cell> = all_tiles(map).filter(|tile| is_so(*tile)).collect();
    found.sort_unstable();
    found.into_iter().collect()
}

fn sorted(tiles: impl IntoIterator<Item = Cell>) -> CellSet {
    let mut found: Vec<Cell> = tiles.into_iter().collect();
    found.sort_unstable();
    found.dedup();
    found.into_iter().collect()
}

fn tiles_in(rects: &[CellRect]) -> CellSet {
    sorted(rects.iter().flat_map(|rect| rect.cells()))
}

// ---------------------------------------------------------------------------------------------- the way along it ---

#[test]
fn the_steps_never_fall_and_are_flat_across_a_street_and_in_a_box() {
    let map = draft().finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    let doorstep = street(&map, key(1, 2, false)).tile_rect();
    let down = street(&map, key(2, 2, true)).tile_rect();
    let east = street(&map, key(2, 3, false)).tile_rect();
    let mut before = doorstep.size.x;
    for y in doorstep.position.y..doorstep.end().y {
        for x in doorstep.position.x..doorstep.end().x {
            let steps = route.steps_along(Cell::new(x, y));
            assert_eq!(steps, i64::from(x - doorstep.position.x));
        }
    }
    let first_box = map.lattice().box_rect(Cell::new(2, 2));
    assert!(
        first_box
            .cells()
            .all(|tile| route.steps_along(tile) == i64::from(before))
    );
    before += 1;
    for tile in down.cells() {
        assert_eq!(
            route.steps_along(tile),
            i64::from(before + tile.y - down.position.y)
        );
    }
    before += down.size.y + 1;
    for tile in east.cells() {
        assert_eq!(
            route.steps_along(tile),
            i64::from(before + tile.x - east.position.x)
        );
    }
    assert_eq!(route.steps_along(map.home_tile_rect().position), 0);
}

/// The same walk taken from the other side, so that a street is walked toward its low end.
#[test]
fn a_street_walked_toward_its_low_end_counts_the_other_way() {
    let unit = |step: Cell| WalkUnit {
        rect: CellRect::new(10, 20, 8, 6),
        step,
        starts_after: 5,
        is_street: true,
    };
    let at = Cell::new(11, 21);
    assert_eq!(unit(Cell::RIGHT).steps_at(at), 6);
    assert_eq!(unit(Cell::LEFT).steps_at(at), 11);
    assert_eq!(unit(Cell::DOWN).steps_at(at), 6);
    assert_eq!(unit(Cell::UP).steps_at(at), 9);
    assert_eq!(unit(Cell::LEFT).end_steps(), 13);
    assert_eq!(unit(Cell::UP).end_steps(), 11);
    let in_a_box = WalkUnit {
        is_street: false,
        ..unit(Cell::UP)
    };
    assert_eq!((in_a_box.steps_at(at), in_a_box.end_steps()), (5, 6));
}

#[test]
fn the_ground_is_what_the_route_runs_over_and_nothing_else() {
    let map = draft().finish();
    let laid = first_walk(&map);
    let rects: Vec<CellRect> = laid.units.iter().map(|unit| unit.rect).collect();
    let route = TutorialRoute::laid(laid, &map);
    assert_eq!(sorted(route.ground().iter().copied()), tiles_in(&rects));
    assert_eq!(
        where_it_is(&map, |tile| route.runs_over(tile)),
        tiles_in(&rects)
    );
    assert_eq!(route.steps_along(Cell::new(-1, -1)), -1);
}

#[test]
fn the_way_on_is_along_each_street_and_ends_in_the_last_box() {
    let map = draft().finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    let on = |key| route.way_on(street(&map, key).tile_rect().center());
    assert_eq!(on(key(1, 2, false)), Cell::RIGHT);
    assert_eq!(on(key(2, 2, true)), Cell::DOWN);
    assert_eq!(on(key(2, 3, false)), Cell::RIGHT);
    assert_eq!(route.way_on(map.home_tile_rect().position), Cell::UP);
    let in_the_box = |x, y| route.way_on(map.lattice().box_rect(Cell::new(x, y)).position);
    assert_eq!(in_the_box(2, 2), Cell::DOWN);
    assert_eq!(in_the_box(2, 3), Cell::RIGHT);
    assert_eq!(in_the_box(3, 3), Cell::ZERO);
    assert_eq!(
        route.way_on(street(&map, key(5, 5, false)).tile_rect().position),
        Cell::ZERO
    );
}

/// In the last box she is sent across until she stands beside the end cell, then out to it, and from it into the park.
#[test]
fn the_last_box_and_the_end_cell_lead_into_the_park() {
    let map = draft().finish();
    let laid = first_walk(&map);
    let end = laid.units.last().expect("it has units").rect;
    let route = TutorialRoute::laid(laid, &map);
    let last_box = map.lattice().box_rect(Cell::new(3, 3));
    for tile in last_box.cells() {
        let toward = match tile.x {
            x if x < end.position.x => Cell::RIGHT,
            x if x >= end.end().x => Cell::LEFT,
            _ => Cell::DOWN,
        };
        assert_eq!(route.way_to_park(tile), toward, "{tile:?}");
    }
    for tile in end.cells() {
        assert_eq!(route.way_to_park(tile), Cell::RIGHT, "{tile:?}");
    }
    // Before the last box it is the way on, and off the walk there is none.
    assert_eq!(
        route.way_to_park(street(&map, key(2, 2, true)).tile_rect().center()),
        Cell::DOWN
    );
    assert_eq!(
        route.way_to_park(street(&map, key(5, 5, false)).tile_rect().center()),
        Cell::ZERO
    );
}

/// The end cell on the box's side and not under it: the way across the box is up or down the screen.
#[test]
fn an_end_cell_beside_the_last_box_is_stepped_out_to_across_it() {
    let map = draft().finish();
    let mut laid = first_walk(&map);
    let last_box = map.lattice().box_rect(Cell::new(3, 3));
    let end = CellRect::new(last_box.end().x, last_box.position.y + 2, 2, 2);
    laid.units.last_mut().expect("it has units").rect = end;
    let route = TutorialRoute::laid(laid, &map);
    for tile in last_box.cells() {
        let toward = match tile.y {
            y if y < end.position.y => Cell::DOWN,
            y if y >= end.end().y => Cell::UP,
            _ => Cell::RIGHT,
        };
        assert_eq!(route.way_to_park(tile), toward, "{tile:?}");
    }
}

/// The end cell under the middle of the box, with ground of the box past it on both sides.
#[test]
fn an_end_cell_under_the_last_box_is_stepped_out_to_along_it() {
    let map = draft().finish();
    let mut laid = first_walk(&map);
    let last_box = map.lattice().box_rect(Cell::new(3, 3));
    let end = CellRect::new(last_box.position.x + 2, last_box.end().y, 2, 2);
    laid.units.last_mut().expect("it has units").rect = end;
    let route = TutorialRoute::laid(laid, &map);
    assert!(end.end().x < last_box.end().x);
    for tile in last_box.cells() {
        let toward = match tile.x {
            x if x < end.position.x => Cell::RIGHT,
            x if x >= end.end().x => Cell::LEFT,
            _ => Cell::DOWN,
        };
        assert_eq!(route.way_to_park(tile), toward, "{tile:?}");
    }
}

#[test]
fn a_walk_with_no_end_cell_stops_in_its_last_box() {
    let map = draft().finish();
    let mut laid = first_walk(&map);
    laid.units.pop();
    let route = TutorialRoute::laid(laid, &map);
    let last_box = map.lattice().box_rect(Cell::new(3, 3));
    assert!(
        last_box
            .cells()
            .all(|tile| route.way_to_park(tile) == Cell::ZERO)
    );
}

#[test]
fn a_step_across_needs_a_shared_edge() {
    let from = CellRect::new(10, 10, 4, 4);
    let to = |x, y| step_across(CellRect::new(x, y, 2, 2), from);
    assert_eq!(to(11, 14), Cell::DOWN);
    assert_eq!(to(11, 8), Cell::UP);
    assert_eq!(to(14, 11), Cell::RIGHT);
    assert_eq!(to(8, 11), Cell::LEFT);
    // Corner to corner, a tile apart, and one over the other.
    for (x, y) in [
        (14, 14),
        (8, 8),
        (11, 15),
        (11, 7),
        (15, 11),
        (7, 11),
        (11, 11),
    ] {
        assert_eq!(to(x, y), Cell::ZERO, "{x} {y}");
    }
}

#[test]
fn she_faces_the_first_junction_from_her_door() {
    let map = draft().finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    let first = map
        .grid()
        .rect_of(map.lattice().box_rect(Cell::new(2, 2)))
        .center();
    assert_eq!(
        route.facing_from(first + Vec2::new(-40.0, 90.0)),
        Vec2::RIGHT
    );
    assert_eq!(route.facing_from(first + Vec2::new(40.0, 90.0)), Vec2::LEFT);
    let mut laid = first_walk(&map);
    laid.doorstep_street = key(2, 1, true);
    let from_above = TutorialRoute::laid(laid, &map);
    assert_eq!(
        from_above.facing_from(first + Vec2::new(90.0, -40.0)),
        Vec2::DOWN
    );
    assert_eq!(
        from_above.facing_from(first + Vec2::new(90.0, 40.0)),
        Vec2::UP
    );
}

// ------------------------------------------------------------------------------------------------- its streets ---

#[test]
fn what_was_laid_is_answered_as_it_was_laid() {
    let map = draft().finish();
    let laid = first_walk(&map);
    let route = TutorialRoute::laid(laid.clone(), &map);
    assert_eq!(route.park_block(), PARK);
    assert_eq!(route.doorstep_street(), key(1, 2, false));
    assert_eq!(route.junctions(), laid.junctions);
    assert_eq!(route.lesson_streets(), laid.lesson_streets);
    assert_eq!(route.kept_ground(), &laid.kept_ground);
    assert_eq!(route.side_street_mouths(), laid.side_street_mouths);
    assert_eq!(route.left_open_units(), laid.left_open);
    assert_eq!(route.found().sides, laid.sides);
    assert!(route.bend().is_none() && route.alley_mouths().is_empty());
    assert!(route.named_mouths().is_empty() && route.lesson_slots().is_empty());
    let mouth = street(&map, key(2, 3, true));
    assert_eq!(
        TutorialRoute::mouth_key(&mouth, true),
        (key(2, 3, true), true)
    );
}

#[test]
fn the_units_past_the_first_block_are_its_streets_and_then_its_boxes() {
    let map = draft().finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    let boxes = [(2, 2), (2, 3), (3, 3)].map(|(x, y)| map.lattice().box_rect(Cell::new(x, y)));
    let mut wanted = vec![
        street(&map, key(2, 2, true)).tile_rect(),
        street(&map, key(2, 3, false)).tile_rect(),
    ];
    wanted.extend(boxes);
    assert_eq!(route.units_past_the_first_block(), wanted);
}

#[test]
fn it_leaves_open_the_streets_of_its_parks_alone() {
    let map = draft().finish();
    let first = TutorialRoute::laid(first_walk(&map), &map);
    let second = TutorialRoute::laid(second_walk(&map), &map);
    for segment in map.street_network().segments() {
        let of_the_first = segment.key() == key(3, 3, true);
        assert_eq!(first.leaves_open(segment), of_the_first);
        let of_the_second = of_the_first || segment.key() == key(4, 4, true);
        assert_eq!(second.leaves_open(segment), of_the_second);
    }
}

#[test]
fn a_street_of_the_walk_is_come_onto_at_the_junction_before_it() {
    let map = draft().finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    let arrives = |key| route.arrives_at(&street(&map, key));
    assert_eq!(arrives(key(2, 2, true)), Cell::new(2, 2));
    assert_eq!(arrives(key(2, 3, false)), Cell::new(2, 3));
    assert_eq!(arrives(key(1, 2, false)), TutorialRoute::NO_JUNCTION);
}

// ------------------------------------------------------------------------------------------------- its lessons ---

#[test]
fn a_lesson_is_on_the_street_it_was_laid_on() {
    let map = draft().finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    let on = |lesson: Lesson| where_it_is(&map, |tile| route.is_on_lesson(&lesson, tile));
    let tiles = |key| tiles_in(&[street(&map, key).tile_rect()]);
    assert_eq!(on(Lesson::NoiseWithLessRoom), tiles(key(2, 2, true)));
    assert_eq!(on(Lesson::CrossingWithCars), tiles(key(2, 3, false)));
    // One the walk has not, and one on a street past the walk's last.
    assert!(on(Lesson::CrossingWithNoVan).is_empty());
    assert!(on(Lesson::TimingTheYeller).is_empty());
    assert!(!route.lies_toward_the_park(&Lesson::TimingTheYeller, Cell::ZERO));
}

#[test]
fn she_comes_to_a_lesson_from_her_door_and_walking_home_from_the_park() {
    let map = draft().finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    let coming = |lesson: Lesson, homeward| {
        where_it_is(&map, |tile| {
            route.is_coming_to_lesson(&lesson, tile, homeward)
        })
    };
    let box_at = |x, y| map.lattice().box_rect(Cell::new(x, y));
    let of = |key| street(&map, key).tile_rect();
    let so_far = [
        map.home_tile_rect(),
        of(key(1, 2, false)),
        box_at(2, 2),
        of(key(2, 2, true)),
    ];
    assert_eq!(coming(Lesson::NoiseWithLessRoom, false), tiles_in(&so_far));
    let from_the_park = [of(key(2, 2, true)), box_at(2, 3), of(key(2, 3, false))];
    assert_eq!(
        coming(Lesson::NoiseWithLessRoom, true),
        tiles_in(&from_the_park)
    );
    // The last street has no street behind it to come home by, only the box.
    let last = [of(key(2, 3, false)), box_at(3, 3)];
    assert_eq!(coming(Lesson::CrossingWithCars, true), tiles_in(&last));
    assert!(coming(Lesson::CrossingWithNoVan, true).is_empty());
}

/// In the box she has turned once she heads within a turn of the street, and on the street whichever way she heads.
#[test]
fn she_has_turned_onto_a_lesson_once_she_heads_down_it() {
    let map = draft().finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    let turned =
        |tile, heading| route.has_turned_onto_lesson(&Lesson::NoiseWithLessRoom, tile, heading);
    let in_the_box = map.lattice().box_rect(Cell::new(2, 2)).center();
    assert!(turned(in_the_box, Vec2::DOWN));
    assert!(turned(in_the_box, Vec2::new(0.6, 0.71)));
    assert!(!turned(in_the_box, Vec2::new(0.75, 0.69)));
    assert!(!turned(in_the_box, Vec2::RIGHT) && !turned(in_the_box, Vec2::UP));
    assert!(turned(
        street(&map, key(2, 2, true)).tile_rect().center(),
        Vec2::UP
    ));
    assert!(!turned(
        street(&map, key(1, 2, false)).tile_rect().center(),
        Vec2::DOWN
    ));
    let other_box = map.lattice().box_rect(Cell::new(2, 3)).center();
    assert!(!turned(other_box, Vec2::DOWN));
}

#[test]
fn from_a_lesson_on_the_streets_and_boxes_lie_toward_the_park() {
    let map = draft().finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    let toward =
        |lesson: Lesson| where_it_is(&map, |tile| route.lies_toward_the_park(&lesson, tile));
    let box_at = |x, y| map.lattice().box_rect(Cell::new(x, y));
    let of = |key| street(&map, key).tile_rect();
    let past_the_second = [of(key(2, 3, false)), box_at(2, 3), box_at(3, 3)];
    assert_eq!(toward(Lesson::CrossingWithCars), tiles_in(&past_the_second));
    let past_the_first = [&past_the_second[..], &[of(key(2, 2, true)), box_at(2, 2)]].concat();
    assert_eq!(toward(Lesson::NoiseWithLessRoom), tiles_in(&past_the_first));
}

#[test]
fn the_quiet_ground_is_the_loud_lessons_street_with_the_box_at_each_end() {
    let map = draft().finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    let box_at = |x, y| map.lattice().box_rect(Cell::new(x, y));
    assert_eq!(
        route.quiet_ground(),
        [
            street(&map, key(2, 2, true)).tile_rect(),
            box_at(2, 2),
            box_at(2, 3)
        ]
    );
    assert!(
        TutorialRoute::laid(second_walk(&map), &map)
            .quiet_ground()
            .is_empty()
    );
}

/// The second walk with its crossing with cars on the lesson street `on`: down, east, east, down.
fn crossing_with_cars_on(map: &CityMap, on: i64) -> TutorialRoute {
    let mut laid = second_walk(map);
    laid.lessons = [(Lesson::CrossingWithCars, on)].into_iter().collect();
    TutorialRoute::laid(laid, map)
}

/// The van's street is hers alone: the thought on it sends her over the road where no crosswalk is.
#[test]
fn the_cars_come_in_past_the_street_she_crosses_with_cars_about() {
    let map = draft().finish();
    let route = crossing_with_cars_on(&map, 1);
    let of = |key| street(&map, key).tile_rect();
    let box_at = |x, y| map.lattice().box_rect(Cell::new(x, y));
    assert_eq!(route.street_crossed_with_cars(), Some(key(2, 3, false)));
    let after = [of(key(3, 3, false)), of(key(4, 3, true))];
    let boxes_after = [box_at(3, 3), box_at(4, 3), box_at(4, 4)];
    assert_eq!(
        route.ground_where_the_cars_come_in(),
        [after.as_slice(), &boxes_after].concat()
    );
    // Off the curb she is on the box she crosses in and on the street itself, too.
    assert_eq!(
        route.ground_over_the_crossing_with_cars(),
        [
            &[of(key(2, 3, false))],
            after.as_slice(),
            &[box_at(2, 3)],
            &boxes_after
        ]
        .concat()
    );
    // One waits from when she comes onto the street before it.
    let waits = route.ground_where_a_car_waits_for_her();
    assert_eq!(waits[0], of(key(2, 2, true)));
    assert_eq!(waits[4], box_at(2, 2));
    assert_eq!(waits.len(), 9);
}

/// Each way a street can lead to the crossing: the third nearer it, and of the box the side across from the line, which is
/// the curb she steps off.
#[test]
fn before_the_crossing_are_the_nearer_third_of_the_street_and_the_curb_she_steps_off() {
    let map = draft().finish();
    for (on, before, crossed) in [
        (1, key(2, 2, true), key(2, 3, false)),
        (3, key(3, 3, false), key(4, 3, true)),
    ] {
        let route = crossing_with_cars_on(&map, on);
        let (before, crossed) = (street(&map, before), street(&map, crossed));
        let ground = route.ground_before_the_crossing_with_cars();
        let (third, curb) = (ground[0], ground[1]);
        assert_eq!(ground.len(), 2);
        let whole = before.tile_rect();
        // She comes down or from the west, so the nearer third is the last one.
        assert_eq!(third.end(), whole.end());
        if before.is_horizontal() {
            assert_eq!(
                (third.size.x, third.size.y),
                (whole.size.x / 3, whole.size.y)
            );
        } else {
            assert_eq!(
                (third.size.x, third.size.y),
                (whole.size.x, whole.size.y / 3)
            );
        }
        let junction = map.lattice().box_rect(route.arrives_at(&crossed));
        let van = route.far_sidewalk(&crossed);
        for tile in junction.cells() {
            let on_the_vans_side = if crossed.is_horizontal() {
                (van.position.y..van.end().y).contains(&tile.y)
            } else {
                (van.position.x..van.end().x).contains(&tile.x)
            };
            assert_eq!(curb.has_cell(tile), on_the_vans_side, "{tile:?}");
        }
        assert!(curb.cells().all(|tile| junction.has_cell(tile)));
    }
}

/// A street that leads up or to the west has its nearer third at its beginning.
#[test]
fn coming_the_other_way_the_nearer_third_is_the_first() {
    let map = draft().finish();
    let mut laid = first_walk(&map);
    laid.junctions = vec![Cell::new(2, 3), Cell::new(2, 2), Cell::new(3, 2)];
    laid.lesson_streets = vec![key(2, 2, true), key(2, 2, false)];
    laid.lessons = [(Lesson::CrossingWithCars, 1)].into_iter().collect();
    let route = TutorialRoute::laid(laid, &map);
    let whole = street(&map, key(2, 2, true)).tile_rect();
    let third = route.ground_before_the_crossing_with_cars()[0];
    assert_eq!(third.position, whole.position);
    assert_eq!(third.size, Cell::new(whole.size.x, whole.size.y / 3));
}

#[test]
fn a_walk_without_the_crossing_brings_no_car_to_it() {
    let map = draft().finish();
    let without = TutorialRoute::laid(second_walk(&map), &map);
    // A layout may name a street the walk is too short for.
    for route in [without, crossing_with_cars_on(&map, 4)] {
        assert!(route.ground_where_the_cars_come_in().is_empty());
        assert!(route.ground_where_a_car_waits_for_her().is_empty());
        assert!(route.ground_before_the_crossing_with_cars().is_empty());
        assert!(route.ground_over_the_crossing_with_cars().is_empty());
        assert_eq!(route.street_crossed_with_cars(), None);
    }
    // On the first street none has a place to wait on her way there.
    let at_once = crossing_with_cars_on(&map, 0);
    assert!(at_once.ground_where_a_car_waits_for_her().is_empty());
    assert!(at_once.ground_before_the_crossing_with_cars().is_empty());
    assert!(!at_once.ground_over_the_crossing_with_cars().is_empty());
}

// ------------------------------------------------------------------------------------------------------ its line ---

#[test]
fn the_line_is_on_the_side_it_was_laid_and_the_far_sidewalk_across_from_it() {
    let map = draft().finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    for (key, side) in [(key(2, 2, true), 1), (key(2, 3, false), 0)] {
        let segment = street(&map, key);
        let bands = map
            .lattice()
            .sidewalk_bands(segment.tile_rect(), segment.is_horizontal());
        assert_eq!(route.line_sidewalk(&segment), bands[side]);
        assert_eq!(route.far_sidewalk(&segment), bands[1 - side]);
    }
    let off_it = street(&map, key(1, 2, false));
    assert_eq!(route.line_sidewalk(&off_it), CellRect::default());
    assert_eq!(route.far_sidewalk(&off_it), CellRect::default());
}

#[test]
fn the_lines_ground_is_its_sidewalks_its_boxes_and_the_end_cell() {
    let map = draft().finish();
    let laid = first_walk(&map);
    let end = laid.units.last().expect("it has units").rect;
    let route = TutorialRoute::laid(laid, &map);
    let mut rects = vec![
        route.line_sidewalk(&street(&map, key(2, 2, true))),
        route.line_sidewalk(&street(&map, key(2, 3, false))),
        end,
    ];
    rects.extend([(2, 2), (2, 3), (3, 3)].map(|(x, y)| map.lattice().box_rect(Cell::new(x, y))));
    assert_eq!(
        sorted(route.line_ground().iter().copied()),
        tiles_in(&rects)
    );
}

/// Her door is on the south side of its street, the line goes down the second sidewalk of the first street and along the
/// first of the second, and the walk ends below the last box.
#[test]
fn the_line_turns_round_the_corners_its_sidewalks_meet_at() {
    let map = draft().finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    let corner = |x, y, at: (i32, i32)| {
        map.lattice()
            .corner_rect(Cell::new(x, y), Cell::new(at.0, at.1))
    };
    let wanted = [
        // From the west on the south sidewalk, and down on the east one.
        corner(2, 2, (0, 1)),
        corner(2, 2, (1, 1)),
        // From above on the east sidewalk, and east on the north one.
        corner(2, 3, (1, 0)),
        // From the west on the north sidewalk, and into the park's street on its east side.
        corner(3, 3, (0, 0)),
        corner(3, 3, (1, 1)),
    ];
    assert_eq!(
        sorted(route.corners_of_the_line().iter().copied()),
        tiles_in(&wanted)
    );
}

/// The nearer of the two sidewalks, from its far end to the end she comes onto it at, and the other way round going home.
#[test]
fn the_way_toward_her_is_on_the_sidewalk_nearer_her() {
    let map = draft().finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    let half = tuning::TILE_SIZE as f64 / 2.0;
    for (lesson, key) in [
        (Lesson::NoiseWithLessRoom, key(2, 2, true)),
        (Lesson::CrossingWithCars, key(2, 3, false)),
    ] {
        let segment = street(&map, key);
        let bands = map
            .lattice()
            .sidewalk_bands(segment.tile_rect(), segment.is_horizontal());
        for band in &bands {
            let ground = map.grid().rect_of(*band);
            let middle = ground.center();
            let (first, last) = if segment.is_horizontal() {
                (
                    Vec2::new(ground.position.x() + half, middle.y()),
                    Vec2::new(ground.end().x() - half, middle.y()),
                )
            } else {
                (
                    Vec2::new(middle.x(), ground.position.y() + half),
                    Vec2::new(middle.x(), ground.end().y() - half),
                )
            };
            assert_eq!(
                route.way_toward_her_along(&lesson, middle, false),
                [last, first]
            );
            assert_eq!(
                route.way_toward_her_along(&lesson, middle, true),
                [first, last]
            );
        }
        // As far from one as from the other, it is the first.
        let between = map.grid().rect_of(segment.tile_rect()).center();
        let first = map.grid().rect_of(bands[0]);
        assert!(first.has_point(route.way_toward_her_along(&lesson, between, false)[0]));
    }
    assert!(
        route
            .way_toward_her_along(&Lesson::CrossingWithNoVan, Vec2::ZERO, false)
            .is_empty()
    );
}

// ------------------------------------------------------------------------------------------------------ its parks ---

#[test]
fn the_park_is_its_ground_while_it_is_calm() {
    let mut draft = draft();
    let park = game_lattice().block_rect(PARK);
    draft.set_tile(park.position, TileType::Building);
    let map = draft.finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert!(!route.has_in_its_park(now, park.position));
    assert!(route.has_in_its_park(now, park.position + Cell::RIGHT));
    let other_park = map.lattice().block_rect(SECOND_PARK).center();
    assert!(!route.has_in_its_park(now, other_park));
    assert_eq!(route.place_at(now, park.center()), WalkPlace::Park);
    assert_eq!(route.place_at(now, park.position), WalkPlace::None);
}

#[test]
fn beside_the_park_is_the_park_and_a_street_round_it() {
    let map = draft().finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    let around = map
        .lattice()
        .with_the_streets_round(map.lattice().block_rect(PARK));
    assert_eq!(
        where_it_is(&map, |tile| route.is_beside_its_park(tile)),
        tiles_in(&[around])
    );
    // It is touched from the sidewalk along it and from nowhere else.
    let park = map.lattice().block_rect(PARK);
    assert!(route.touches_its_park(park.position + Cell::LEFT));
    assert!(!route.touches_its_park(around.position));
}

#[test]
fn a_park_she_settled_in_is_known_by_any_block_of_it() {
    let mut draft = draft();
    let zone = CellRect::at(PARK, Cell::new(2, 1));
    draft.record_zone(PARK, zone);
    draft.record_zone_member(PARK + Cell::RIGHT, PARK);
    let map = draft.finish();
    let route = TutorialRoute::laid(first_walk(&map), &map);
    assert!(route.has_its_park_among(&[Cell::new(7, 7), PARK]));
    assert!(route.has_its_park_among(&[PARK + Cell::RIGHT]));
    assert!(!route.has_its_park_among(&[SECOND_PARK, PARK + Cell::DOWN]));
    assert!(!route.has_its_park_among(&[]));
}

/// The box where the first walk came to its park, that park, and the box where the park's street ends, which goes nowhere.
#[test]
fn a_walk_past_a_park_she_knows_counts_its_places() {
    let map = draft().finish();
    let route = TutorialRoute::laid(second_walk(&map), &map);
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let place = |tile| route.place_at(now, tile);
    let box_at = |x, y| map.lattice().box_rect(Cell::new(x, y));
    assert!(
        box_at(3, 3)
            .cells()
            .all(|tile| place(tile) == WalkPlace::RememberedParkJunction)
    );
    assert_eq!(
        place(map.lattice().block_rect(PARK).center()),
        WalkPlace::RememberedPark
    );
    assert_eq!(
        place(map.lattice().block_rect(SECOND_PARK).center()),
        WalkPlace::Park
    );
    assert!(
        box_at(3, 4)
            .cells()
            .all(|tile| place(tile) == WalkPlace::DeadEnd)
    );
    for (x, y) in [(2, 2), (2, 3), (4, 3), (4, 4)] {
        assert_eq!(place(box_at(x, y).position), WalkPlace::None, "{x} {y}");
    }
    assert!(route.is_walked_again());
    assert_eq!(route.remembered_park(), map.lattice().block_rect(PARK));
    assert_eq!(
        route.remembered_park_junction(),
        box_at(3, 3).cells().collect::<Vec<_>>()
    );
    let first = TutorialRoute::laid(first_walk(&map), &map);
    assert!(!first.is_walked_again() && first.remembered_park_junction().is_empty());
    assert_eq!(first.place_at(now, box_at(3, 3).position), WalkPlace::None);
}

/// A park she knows that lies at her own first junction is come to at the next one: the first is where she sets out.
#[test]
fn the_junction_of_the_park_she_knows_is_past_the_first() {
    let map = draft().finish();
    let mut laid = second_walk(&map);
    laid.remembered_park = map.lattice().block_rect(Cell::new(2, 2));
    let route = TutorialRoute::laid(laid, &map);
    let next = map.lattice().box_rect(Cell::new(2, 3));
    assert_eq!(
        route.remembered_park_junction(),
        next.cells().collect::<Vec<_>>()
    );
}

/// Whether she could come to another calm area than the walk's own, past what is kept for the walk and the park she knows,
/// and over roads only where there is a crossing.
#[test]
fn a_second_area_is_reached_only_past_what_is_kept() {
    let ask = |draft: CityDraft, change: &dyn Fn(&CityMap, &mut LaidLessonWalk)| {
        let map = draft.finish();
        let mut laid = first_walk(&map);
        change(&map, &mut laid);
        let mut state = CityState::new();
        state.begin_day(map.plans_by_block(), 1, &mut RunTrace::new());
        let mut today = Today::new(&map);
        today.repaint(&map, &state, &DawnWishes::default(), &mut RunTrace::new());
        TutorialRoute::laid(laid, &map).reaches_a_second_area(CityNow {
            map: &map,
            today: &today,
        })
    };
    // The second park lies open round the first.
    assert!(ask(draft(), &|_, _| ()));
    // It is the one she remembers, so its ground is no way.
    assert!(!ask(draft(), &|map, laid| {
        laid.remembered_park = map.lattice().block_rect(SECOND_PARK);
    }));
    // Everything round her street is kept.
    assert!(!ask(draft(), &|map, laid| {
        let round_her_street = CellRect::new(0, 1, 4, 3);
        for junction in round_her_street.cells() {
            for tile in map.lattice().box_rect(junction).cells() {
                laid.kept_ground.insert(tile);
            }
        }
    }));
    // A park beside the first lesson street, with nothing open but the way to it: not where that street is the main road,
    // which no walk goes along, and not where its sidewalks are road, which is crossed at a junction alone.
    let beside_the_street = |main_road: bool, all_road: bool, lets_out: bool| {
        let mut draft = draft();
        lay_a_park(&mut draft, Cell::new(2, 2));
        let down = Segment::new(&game_lattice(), Cell::new(2, 2), false);
        if all_road {
            draft.fill_rect(down.tile_rect(), TileType::Road);
        }
        if main_road {
            draft.lay_main_road(2);
        }
        ask(draft, &|map, laid| {
            let lattice = map.lattice();
            let open = [
                street(map, key(1, 2, false)).tile_rect(),
                lattice.box_rect(Cell::new(1, 2)),
                lattice.box_rect(Cell::new(2, 2)),
                down.tile_rect(),
                lattice.block_rect(Cell::new(2, 2)),
            ];
            let shut = all_tiles(map).filter(|tile| !open.iter().any(|rect| rect.has_cell(*tile)));
            laid.kept_ground = shut.collect();
            if lets_out {
                laid.roads_out = down.tile_rect().cells().collect();
            }
        })
    };
    assert!(beside_the_street(false, false, false));
    assert!(!beside_the_street(true, false, false));
    assert!(!beside_the_street(false, true, false));
    // But by a road the walk lets others out by.
    assert!(beside_the_street(false, true, true));
    // The walk's own park is no second one, and the ground of the first is kept.
    assert!(!ask(draft(), &|_, laid| laid.park_block = SECOND_PARK));
}

// ------------------------------------------------------------------------------------------------------- the bend ---

#[test]
fn the_bend_knows_its_corners_and_what_lies_past_it() {
    let one = CellRect::new(0, 0, 2, 2);
    let other = CellRect::new(4, 0, 2, 2);
    let ground = CellRect::new(0, 0, 10, 10);
    let beyond = CellRect::new(10, 0, 5, 10);
    let bend = Bend {
        came: Cell::DOWN,
        way_on: Cell::RIGHT,
        corners: vec![one, other],
        ahead: vec![CellRect::new(0, 10, 2, 5)],
        ground: vec![ground],
        beyond: vec![beyond],
    };
    assert_eq!((bend.came_by(), bend.way_on()), (Cell::DOWN, Cell::RIGHT));
    assert_eq!(bend.corner_at(Cell::new(1, 1)), 0);
    assert_eq!(bend.corner_at(Cell::new(4, 1)), 1);
    assert_eq!(bend.corner_at(Cell::new(3, 1)), -1);
    assert!(bend.is_past(Cell::new(10, 9)) && !bend.is_past(Cell::new(9, 9)));
    assert!(bend.has_the_way_on_from(Cell::new(9, 9)));
    assert!(!bend.has_the_way_on_from(Cell::new(10, 9)));
    assert_eq!(bend.sidewalks_ahead(), [CellRect::new(0, 10, 2, 5)]);
}
