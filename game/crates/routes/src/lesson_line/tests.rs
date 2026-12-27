//! What a line costs: the park of the day before and the first of equals on the second walk's streets drawn by hand, and what
//! the crossings, the first street and the way to the end cell cost round single junctions.

use super::*;
use crate::drawn::{lay_a_park, on, painted, streets, wall_off};
use base::{CellRect, OrderedMap, StreetId};
use facts::{CityMap, TutorialGround};
use rows::tutorial_lessons::{Layout, Lesson};

const HOME: Cell = Cell::new(5, 5);

/// The ground of both walks with their parks, the second walk's streets looked up, and `each` handed its line's ground with
/// no lesson on it, once for every way the ground can lie.
fn with_the_second_walks_ground(each: impl Fn(&CityMap, &LineGround<'_>)) {
    for (east, south) in [(true, true), (true, false), (false, true), (false, false)] {
        let mut draft = streets(if east { 2 } else { 9 }, HOME);
        let ground = TutorialGround::new(east, south, HOME, draft.laid().lattice());
        for park in ground.park_blocks() {
            lay_a_park(&mut draft, CellRect::at(park, Cell::new(1, 1)));
        }
        draft.lay_tutorial(ground);
        let map = draft.finish();
        let today = painted(&map, 1, &[]);
        let walks = map.tutorial_ground().expect("the ground is laid").walks();
        let street = |key: StreetId| map.street_network().by_key(key).expect("a street");
        let lesson_streets: Vec<&Segment> = walks[1]
            .lesson_street_keys()
            .into_iter()
            .map(street)
            .collect();
        let before = walks[1].walked_before().expect("a walk before it");
        let areas = on(&map, &today).calm_areas();
        let park = areas.iter().find(|area| area.block == before.park_block());
        let none = Layout::new(&OrderedMap::new(), &[], &[]);
        let junctions = walks[1].junctions();
        let line = LineGround {
            map: &map,
            home: map.home_street(),
            streets: &lesson_streets,
            junctions: &junctions,
            layout: &none,
            remembered_park: park.expect("the park of the day before").rect,
            end_cell: CellRect::default(),
        };
        each(&map, &line);
    }
}

fn choices(count: usize) -> impl Iterator<Item = Vec<i64>> {
    (0..1_u32 << count).map(move |choice| {
        (0..count)
            .map(|street| i64::from(choice >> street & 1))
            .collect()
    })
}

/// The far side of the park of the day before wins wherever it can be walked: however few carriageways a line on the near
/// side crosses, every line that keeps to the far side costs less.
#[test]
fn a_line_on_the_near_side_of_the_old_park_costs_more_than_any_on_the_far_side() {
    with_the_second_walks_ground(|_, line| {
        let is_far = |sides: &Vec<i64>| {
            (0..sides.len()).all(|index| {
                line.far_side_of(index)
                    .is_none_or(|far| far == sides[index])
            })
        };
        let (far, near): (Vec<_>, Vec<_>) = choices(line.streets.len()).partition(is_far);
        let cost = |sides: &Vec<i64>| line.cost_of(sides).expect("no lesson forbids a side");
        let most = far.iter().map(cost).max().expect("a far line");
        let least = near.iter().map(cost).min().expect("a near line");
        assert!(most < least);
    });
}

/// Of the lines that cost the same, the first in the order they are tried is taken: the one with the lowest sides, counted
/// from the last street.
#[test]
fn of_lines_that_cost_the_same_the_first_is_taken() {
    let ties = std::cell::Cell::new(0);
    with_the_second_walks_ground(|_, line| {
        let cost = |sides: &Vec<i64>| line.cost_of(sides).expect("no lesson forbids a side");
        let all: Vec<Vec<i64>> = choices(line.streets.len()).collect();
        let least = all.iter().map(cost).min().expect("a line");
        let cheapest: Vec<&Vec<i64>> = all.iter().filter(|sides| cost(sides) == least).collect();
        ties.set(ties.get() + i64::from(cheapest.len() > 1));
        assert_eq!(&line.sides(), cheapest[0]);
    });
    assert!(ties.get() > 0, "no two lines cost the same");
}

/// Each arm of a junction by the step she takes to cross it: the corner she leaves and the corner she comes to.
const ARMS: [(Cell, Cell, Cell); 4] = [
    (Cell::UP, Cell::new(0, 0), Cell::new(1, 0)),
    (Cell::DOWN, Cell::new(0, 1), Cell::new(1, 1)),
    (Cell::LEFT, Cell::new(0, 0), Cell::new(0, 1)),
    (Cell::RIGHT, Cell::new(1, 0), Cell::new(1, 1)),
];

fn arm(map: &CityMap, junction: Cell, way: Cell) -> Segment {
    let arms = map.street_network().at_junction(junction);
    let found = arms
        .into_iter()
        .find(|street| street.other_end(junction) - junction == way);
    found.expect("a street that way")
}

/// A line on the one street that leaves `junction` downwards, with no lesson and no park remembered.
fn one_street(map: &CityMap, junction: Cell, end_cell: CellRect, each: impl Fn(&LineGround<'_>)) {
    let south = arm(map, junction, Cell::DOWN);
    let none = Layout::new(&OrderedMap::new(), &[], &[]);
    each(&LineGround {
        map,
        home: map.home_street(),
        streets: &[&south],
        junctions: &[junction, south.other_end(junction)],
        layout: &none,
        remembered_park: CellRect::default(),
        end_cell,
    });
}

/// Crossing the mouth of a street costs one, and nothing where the city has none there: at the map's edge, or where the
/// street is a dead end or gone, and she walks on over where it was. To the corner opposite she goes the cheaper way round.
#[test]
fn a_crossing_costs_one_and_a_street_that_is_not_there_nothing() {
    let junction = Cell::new(3, 3);
    for (gone, _, _) in ARMS {
        let mut draft = streets(9, HOME);
        let street = arm(draft.laid(), junction, gone);
        wall_off(&mut draft, street.key(), street.a() != junction);
        let map = draft.finish();
        one_street(&map, junction, CellRect::default(), |line| {
            for (way, from, to) in ARMS {
                let cost = i64::from(way != gone);
                assert_eq!(line.crossings(junction, from, to), cost, "{gone:?} {way:?}");
                assert_eq!(line.crossings(junction, to, from), cost, "{gone:?} {way:?}");
                assert_eq!(line.crossings(junction, from, from), 0);
            }
            // One of the two ways round goes over the street that is gone.
            assert_eq!(
                line.crossings(junction, Cell::new(0, 0), Cell::new(1, 1)),
                1
            );
            assert_eq!(
                line.crossings(junction, Cell::new(1, 0), Cell::new(0, 1)),
                1
            );
        });
    }
    let map = streets(9, HOME).finish();
    one_street(&map, Cell::ZERO, CellRect::default(), |line| {
        let corner = Cell::ZERO;
        assert_eq!(line.crossings(Cell::ZERO, corner, Cell::new(1, 0)), 0);
        assert_eq!(line.crossings(Cell::ZERO, corner, Cell::new(0, 1)), 0);
    });
}

/// Nothing tells which sidewalk of her own street she comes by, so the first street costs what it costs from the nearer
/// one: a sidewalk on the side she comes from is free, whichever side of her street her door is on.
#[test]
fn the_first_street_is_come_to_from_either_sidewalk_of_her_own() {
    let map = streets(9, HOME).finish();
    for junction in [map.home_street().a(), map.home_street().b()] {
        one_street(&map, junction, CellRect::default(), |line| {
            let mut costs = [0, 1].map(|side| line.cost_of(&[side]).expect("no lesson"));
            costs.sort_unstable();
            assert_eq!(costs, [0, 1]);
            // She comes to the western junction from the east and to the other from the west.
            let nearer = i64::from(junction == map.home_street().a());
            assert_eq!(line.sides(), [nearer]);
        });
    }
}

/// The walk ends at a corner of the last junction's box, so the carriageways between her line and that corner count too.
#[test]
fn the_way_to_the_end_cell_counts_in_the_lines_cost() {
    let map = streets(9, HOME).finish();
    let junction = map.home_street().a();
    let far = arm(&map, junction, Cell::DOWN).other_end(junction);
    let ground = map.lattice().box_rect(far);
    for (end_x, end_y) in [(0, 0), (1, 0), (0, 1), (1, 1)] {
        let at = |least: i32, past: i32, side: i32| if side == 0 { least } else { past - 1 };
        let end_cell = CellRect::new(
            at(ground.position.x, ground.end().x, end_x),
            at(ground.position.y, ground.end().y, end_y),
            1,
            1,
        );
        one_street(&map, junction, end_cell, |line| {
            let without = LineGround {
                end_cell: CellRect::default(),
                ..line.clone()
            };
            for side in [0, 1] {
                let more = line.cost_of(&[side]).expect("no lesson")
                    - without.cost_of(&[side]).expect("no lesson");
                let across = i64::from(side != i64::from(end_x));
                assert_eq!(more, i64::from(end_y) + across, "{end_x} {end_y} {side}");
            }
        });
    }
}

/// Where the first street's lesson takes the sidewalk she comes by, that side is no line, and the other costs what it
/// takes to cross over to it from the corner on her door's side of her street.
#[test]
fn a_line_that_has_to_cross_over_pays_for_it() {
    let map = streets(9, HOME).finish();
    let lessons: OrderedMap<Lesson, i64> = [(Lesson::AShutSidewalk, 0)].into_iter().collect();
    let crossing = Layout::new(&lessons, &[], &[]);
    let door_side = map.side_of_the_door(map.home_street());
    for junction in [map.home_street().a(), map.home_street().b()] {
        one_street(&map, junction, CellRect::default(), |line| {
            let line = LineGround {
                layout: &crossing,
                ..line.clone()
            };
            let arrives = map.home_street().corner_at(door_side, junction);
            let same = i64::from(arrives.x);
            assert_eq!(line.cost_of(&[same]), None);
            assert_eq!(line.cost_of(&[1 - same]), Some(2));
            assert_eq!(line.sides(), [1 - same]);
        });
    }
}
