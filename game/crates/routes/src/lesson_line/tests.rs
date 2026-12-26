//! What a line costs, on the second walk's streets drawn by hand: the park of the day before, and the first of equals.

use super::*;
use crate::drawn::{lay_a_park, on, painted, streets};
use base::{CellRect, OrderedMap, StreetId};
use facts::{CityMap, TutorialGround};
use rows::tutorial_lessons::Layout;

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
