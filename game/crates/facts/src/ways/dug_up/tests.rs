//! Where the road of a street closed for roadworks is dug up, between houses, and where the bodies of what stands
//! across a street stand.

use super::*;
use crate::map::today::drawn::{game_lattice, houses};
use base::{GroundShape, Rect, Vec2};
use rows::BodySpec;
use std::collections::BTreeMap;

const UP: Cell = Cell::new(3, 4);

fn closed(runs_up: bool) -> RoadClosure {
    RoadClosure::of_a_street(
        ClosureKind::Roadworks,
        Segment::new(&game_lattice(), UP, !runs_up),
    )
}

/// The rows of `tiles` along the street, each with how many of them it holds.
fn rows(tiles: &[Cell], runs_up: bool) -> BTreeMap<i32, i64> {
    let mut found = BTreeMap::new();
    for tile in tiles {
        *found
            .entry(if runs_up { tile.y } else { tile.x })
            .or_insert(0) += 1;
    }
    found
}

fn plant(draft: &mut CityDraft, at: &[Vec2]) {
    let lattice = game_lattice();
    let key = closed(true).street_key().expect("a street");
    let trees: Vec<Fixture> = at
        .iter()
        .map(|&at| {
            Fixture::new(
                FixtureKind::StreetTree,
                at,
                lattice.grid().tile_at(at),
                key,
                Vec2::ZERO,
            )
        })
        .collect();
    draft.lay_fixtures(CityFixtures::new(&trees, lattice.grid()));
}

#[test]
fn a_trench_lies_between_the_barriers_from_wall_to_wall() {
    let draft = houses(&game_lattice());
    for runs_up in [true, false] {
        let map = draft.laid();
        let closure = closed(runs_up);
        let road = RoadDugUp::in_the_street(&closure, map, &[]).expect("a street between houses");
        let wide = closure.mouth_rects()[0].area();
        assert!(rows(road.tiles(), runs_up).values().all(|&row| row == wide));
        let ends = closure.mouth_centers(map);
        let ground = road.filling().ground();
        let from = road.middle() + ground.position;
        let to = road.middle() + ground.end();
        if runs_up {
            assert!(from.y > ends[0].y && to.y < ends[1].y);
        } else {
            assert!(from.x > ends[0].x && to.x < ends[1].x);
        }
    }
}

/// An alley two tiles wide is opened at each place along the street in turn, and at two places at once. A street
/// running across is hardly longer than the trench, so one with an opening may have no room for it at all.
#[test]
fn a_trench_keeps_off_what_opens_on_the_street() {
    for runs_up in [true, false] {
        let closure = closed(runs_up);
        let mut draft = houses(&game_lattice());
        let street = closure.tiles(draft.laid());
        let first = street[0];
        let last = street[street.len() - 1];
        let length = if runs_up {
            last.y - first.y + 1
        } else {
            last.x - first.x + 1
        };
        let mut dug = 0;
        for at in 1..length - 2 {
            for second in at..length - 2 {
                let open = [at, at + 1, second, second + 1];
                let beside = |row: i32| {
                    if runs_up {
                        Cell::new(last.x + 1, first.y + row)
                    } else {
                        Cell::new(first.x + row, last.y + 1)
                    }
                };
                for row in open {
                    draft.set_tile(beside(row), TileType::Alley);
                }
                if let Some(road) = RoadDugUp::in_the_street(&closure, draft.laid(), &[]) {
                    dug += 1;
                    let start = if runs_up { first.y } else { first.x };
                    let taken: Vec<i32> = rows(road.tiles(), runs_up)
                        .keys()
                        .map(|row| row - start)
                        .collect();
                    let least = *taken.first().expect("it takes rows");
                    let most = *taken.last().expect("it takes rows");
                    let before = open.iter().all(|&row| row < least);
                    let after = open.iter().all(|&row| row > most);
                    assert!(before || after, "openings {open:?}, trench {taken:?}");
                }
                for row in open {
                    draft.set_tile(beside(row), TileType::Building);
                }
            }
        }
        assert!(dug > 0 || !runs_up);
    }
}

#[test]
fn a_pedestrian_street_is_not_dug_up() {
    for runs_up in [true, false] {
        let mut draft = houses(&game_lattice());
        let (corridor, from) = if runs_up { (UP.x, UP.y) } else { (UP.y, UP.x) };
        draft.add_precinct(PrecinctSpan {
            runs_up,
            corridor: corridor.into(),
            from_block: from.into(),
            to_block: from.into(),
        });
        assert!(RoadDugUp::in_the_street(&closed(runs_up), draft.laid(), &[]).is_none());
    }
}

#[test]
fn a_trench_moves_off_a_door_above_it_where_it_can() {
    let draft = houses(&game_lattice());
    let map = draft.laid();
    let closure = closed(false);
    let free = RoadDugUp::in_the_street(&closure, map, &[])
        .expect("a street between houses")
        .middle()
        .x();
    let moved = (-56..57)
        .step_by(8)
        .filter(|&aside| {
            let door = free + f64::from(aside);
            let road = RoadDugUp::in_the_street(&closure, map, &[door]).expect("it is dug up");
            (road.middle().x() - door).abs() >= 60.0
        })
        .count();
    assert!(moved > 0);
    let doors: Vec<f64> = (0..24)
        .map(|n| free - 384.0 + f64::from(n) * 32.0)
        .collect();
    assert!(RoadDugUp::in_the_street(&closure, map, &doors).is_some());
}

#[test]
fn a_trench_is_not_dug_under_a_tree() {
    let mut draft = houses(&game_lattice());
    let closure = closed(true);
    let free = RoadDugUp::in_the_street(&closure, draft.laid(), &[]).expect("dug up");
    plant(&mut draft, &[free.middle()]);
    let moved = RoadDugUp::in_the_street(&closure, draft.laid(), &[]).expect("beside another");
    assert!(!moved.middle().is_equal_approx(free.middle()));
    let grid = game_lattice().grid().clone();
    let trees: Vec<Vec2> = closure
        .tiles(draft.laid())
        .into_iter()
        .map(|tile| grid.middle_of(tile))
        .collect();
    plant(&mut draft, &trees);
    assert!(RoadDugUp::in_the_street(&closure, draft.laid(), &[]).is_none());
}

#[test]
fn a_door_s_three_bodies_stand_on_the_middle_of_each_band_of_the_street() {
    let lattice = game_lattice();
    let segment = Segment::new(&lattice, UP, true);
    let street = segment.section(&lattice);
    let world: Rect = lattice.grid().rect_of(segment.tile_rect());
    let bodies = StreetSpread::by_bands(world, true, street);
    assert_eq!(bodies.len(), 3);
    let along = world.position.x + world.size.x * 0.5;
    assert!(bodies.iter().all(|body| body.x == along));
    assert!(bodies[0].y < bodies[1].y && bodies[1].y < bodies[2].y);
    assert_eq!(bodies[StreetSpread::ROAD as usize].y(), world.center().y());
}

/// Where the trench of the street across the screen lies with `doors` above it.
fn dug_past(doors: &[f64]) -> f64 {
    let draft = houses(&game_lattice());
    RoadDugUp::in_the_street(&closed(false), draft.laid(), doors)
        .expect("a street between houses")
        .middle()
        .x()
}

/// A street across the screen leaves 28 px for the trench's middle: from 90 px right of the left barrier to 170 px
/// left of the right one, tried every 8 px, the place nearest the middle of the street first.
#[test]
fn a_trench_moves_for_a_door_nearer_than_sixty_to_the_next_place_that_is_clear() {
    let draft = houses(&game_lattice());
    let mouths = closed(false).mouth_centers(draft.laid());
    let (left, right) = (mouths[0].x() + 90.0, mouths[1].x() - 170.0);
    assert_eq!(right - left, 28.0);
    assert_eq!(dug_past(&[]), right);
    assert_eq!(dug_past(&[right + 60.0]), right);
    assert_eq!(dug_past(&[right + 59.5]), left + 24.0);
    assert_eq!(dug_past(&[left + 67.5]), left);
}

#[test]
fn a_trench_on_a_street_up_the_screen_lies_beside_the_lower_barrier_or_else_the_upper() {
    let mut draft = houses(&game_lattice());
    let closure = closed(true);
    let mouths = closure.mouth_centers(draft.laid());
    let free = RoadDugUp::in_the_street(&closure, draft.laid(), &[]).expect("dug up");
    assert_eq!(free.middle().y(), mouths[1].y() - 64.0);
    plant(&mut draft, &[free.middle()]);
    let moved = RoadDugUp::in_the_street(&closure, draft.laid(), &[]).expect("beside the upper");
    assert_eq!(moved.middle().y(), mouths[0].y() + 100.0);
}

#[test]
fn a_trench_with_something_opening_on_both_sides_of_it_is_not_dug() {
    let mut draft = houses(&game_lattice());
    let closure = closed(true);
    let street = closure.tiles(draft.laid());
    let first = street[0];
    let last = street[street.len() - 1];
    for row in [first.y, last.y] {
        draft.set_tile(Cell::new(last.x + 1, row), TileType::Alley);
    }
    assert!(RoadDugUp::in_the_street(&closure, draft.laid(), &[]).is_none());
}

/// A street across the screen 100 px wide, from (32, 64).
const WIDE: Rect = Rect::new(32.0, 64.0, 96.0, 100.0);

fn across(body: &BodySpec) -> Vec<f64> {
    StreetSpread::of_a_row(WIDE, true, body)
        .iter()
        .map(|place| {
            assert_eq!(place.x(), WIDE.center().x());
            place.y() - WIDE.position.y()
        })
        .collect()
}

#[test]
fn small_bodies_stand_flush_with_both_walls_and_no_further_apart_than_they_reach() {
    // Circles of 20 px radius reach across 100 px three at a time.
    assert_eq!(
        across(&BodySpec::solid(GroundShape::point(20.0))),
        [20.0, 50.0, 80.0]
    );
    assert_eq!(across(&BodySpec::solid(GroundShape::point(50.0))), [50.0]);
    assert_eq!(across(&BodySpec::solid(GroundShape::point(70.0))), [50.0]);
}

#[test]
fn a_body_of_no_reach_is_stood_as_one_of_one_pixel() {
    let places = across(&BodySpec::solid(GroundShape::point(0.0)));
    assert_eq!(places.len(), 50);
    assert_eq!((places[0], places[49]), (1.0, 99.0));
}

#[test]
fn what_fills_the_street_stands_once_in_its_middle() {
    let body = BodySpec::filling_a_street("burst_water_main", 160.0, 192.0);
    assert_eq!(across(&body), [50.0]);
    // However wide the street, where small bodies would stand in a long row.
    let wide = Rect::new(0.0, 0.0, 96.0, 2000.0);
    assert_eq!(StreetSpread::of_a_row(wide, true, &body), [wide.center()]);
    let up = Rect::new(32.0, 64.0, 100.0, 96.0);
    assert_eq!(
        StreetSpread::of_a_row(up, false, &body),
        [Vec2::new(82.0, 112.0)]
    );
}

#[test]
fn vehicles_across_stand_end_to_end_and_one_too_long_in_the_middle() {
    let van = BodySpec::vehicle(&["delivery_van"]).across_its_street();
    let length = 2.0 * van.half_of_a_place_in_a_row(false);
    let row = |wide: f64| StreetSpread::of_a_row(Rect::new(0.0, 0.0, 96.0, wide), true, &van);
    let narrow = row(length * 0.5);
    assert_eq!(narrow.len(), 1);
    assert!((narrow[0].y() - length * 0.25).abs() < 1e-3);
    let two = row(length * 2.5);
    assert_eq!(two.len(), 2);
    // A place is 32 bits, so the sums are near and not exact.
    assert!((two[1].y() - two[0].y() - length).abs() < 1e-3);
    assert!((two[0].y() + two[1].y() - length * 2.5).abs() < 1e-3);
}

#[test]
fn the_sidewalks_bodies_stand_as_far_from_their_wall_as_each_other() {
    let lattice = game_lattice();
    let segment = Segment::new(&lattice, UP, true);
    let world = lattice.grid().rect_of(segment.tile_rect());
    let bodies = StreetSpread::by_bands(world, true, segment.section(&lattice));
    assert_eq!(
        bodies[0].y() - world.position.y(),
        world.end().y() - bodies[2].y()
    );
}
