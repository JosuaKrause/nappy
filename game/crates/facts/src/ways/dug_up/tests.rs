//! Where the road of a street closed for roadworks is dug up, between houses, and where the bodies of what stands
//! across a street stand.

use super::*;
use crate::map::today::drawn::{game_lattice, houses};
use base::{Rect, Vec2};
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
