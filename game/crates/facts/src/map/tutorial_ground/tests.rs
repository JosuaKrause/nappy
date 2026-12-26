//! The two lesson walks of a city, laid on the game's streets from the main road, the seed and home.

use super::*;
use base::{CitySizes, StreetLattice, tuning};

const HOME: Cell = Cell::new(5, 5);

fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

fn ground_of(main_road: i64, seed: i64) -> TutorialGround {
    TutorialGround::for_city(main_road, seed, HOME, &lattice())
}

/// A seed for each way the walk bends on `main_road`: `(south, north)`.
fn seeds(main_road: i64) -> (i64, i64) {
    let (mut south, mut north) = (None, None);
    for seed in 0..100 {
        let junctions = ground_of(main_road, seed).walks()[0].junctions();
        let found = if junctions[4].y > junctions[0].y {
            &mut south
        } else {
            &mut north
        };
        found.get_or_insert(seed);
        if let (Some(south), Some(north)) = (south, north) {
            return (south, north);
        }
    }
    panic!("a seed for each bend");
}

fn every_shape() -> Vec<TutorialGround> {
    (3..9)
        .flat_map(|main_road| {
            let (south, north) = seeds(main_road);
            [ground_of(main_road, south), ground_of(main_road, north)]
        })
        .collect()
}

fn cell(x: i32, y: i32) -> Cell {
    Cell::new(x, y)
}

fn key(x: i32, y: i32, runs_up: i32) -> StreetId {
    StreetId {
        junction: Cell::new(x, y),
        runs_up: runs_up == 1,
    }
}

fn beside(key: StreetId) -> [Cell; 2] {
    let other = if key.runs_up {
        key.junction - Cell::new(1, 0)
    } else {
        key.junction - Cell::new(0, 1)
    };
    [key.junction, other]
}

fn sorted(mut cells: Vec<Cell>) -> Vec<Cell> {
    cells.sort_unstable();
    cells
}

#[test]
fn the_design_table_for_the_eastern_southern_shape() {
    let ground = ground_of(4, seeds(4).0);
    let first = &ground.walks()[0];
    assert_eq!(
        first.junctions(),
        [cell(6, 6), cell(7, 6), cell(7, 7), cell(7, 8), cell(7, 9)]
    );
    assert_eq!(first.park_block(), cell(6, 9), "inside the elbow");
    assert_eq!(first.park_street_key(), key(7, 9, 1));
    assert_eq!(first.park_street_far_junction(), cell(7, 10));
    assert_eq!(first.lesson_street_keys().len(), 4);
    assert!(first.walked_before().is_none());
    assert_eq!(ground.marked_streets().len(), 22);
    let plain = vec![
        cell(6, 5),
        cell(7, 5),
        cell(6, 6),
        cell(7, 6),
        cell(6, 7),
        cell(7, 7),
        cell(6, 8),
        cell(7, 8),
        cell(7, 9),
        cell(6, 10),
        cell(7, 10),
        cell(8, 8),
        cell(9, 9),
        cell(9, 8),
    ];
    assert_eq!(sorted(ground.plain_blocks()), sorted(plain));
    assert_eq!(ground.park_blocks(), [cell(6, 9), cell(8, 9)]);
    assert!(!ground.claims(HOME));
    assert!(!ground.marks(key(5, 6, 0)), "the doorstep's street");
    for marked in [key(7, 8, 1), key(6, 6, 0), key(7, 9, 1)] {
        assert!(ground.marks(marked), "{marked:?}");
    }
    for marked in [key(7, 5, 1), key(7, 10, 0), key(7, 10, 1)] {
        assert!(
            ground.marks(marked),
            "a side street past the first junction"
        );
    }
    assert!(!ground.marks(key(6, 5, 1)) && !ground.marks(key(6, 6, 1)));
}

#[test]
fn each_shapes_second_walk_is_the_design_table() {
    // main road, bend, first park, park junction, leg end, far junction, second park, blocks newly kept plain.
    let rows = [
        (
            4,
            false,
            cell(6, 2),
            cell(7, 3),
            cell(8, 3),
            cell(9, 3),
            cell(8, 2),
            [cell(8, 3), cell(9, 3), cell(9, 2)],
        ),
        (
            4,
            true,
            cell(6, 9),
            cell(7, 9),
            cell(8, 9),
            cell(9, 9),
            cell(8, 9),
            [cell(8, 8), cell(9, 9), cell(9, 8)],
        ),
        (
            7,
            false,
            cell(4, 2),
            cell(4, 3),
            cell(3, 3),
            cell(2, 3),
            cell(2, 2),
            [cell(2, 3), cell(1, 3), cell(1, 2)],
        ),
        (
            7,
            true,
            cell(4, 9),
            cell(4, 9),
            cell(3, 9),
            cell(2, 9),
            cell(2, 9),
            [cell(2, 8), cell(1, 9), cell(1, 8)],
        ),
    ];
    for (main_road, south, first_park, park_junction, leg_end, far, second_park, newly) in rows {
        let both = seeds(main_road);
        let ground = ground_of(main_road, if south { both.0 } else { both.1 });
        let first = &ground.walks()[0];
        let second = &ground.walks()[1];
        assert_eq!(first.park_block(), first_park);
        assert_eq!(first.junctions().last().copied(), Some(park_junction));
        assert_eq!(second.junctions().len(), 6);
        assert_eq!(second.junctions()[5], leg_end);
        assert_eq!(second.park_street_far_junction(), far);
        assert_eq!(second.park_street_key(), key_between(leg_end, far));
        assert_eq!(second.park_block(), second_park);
        let plain = ground.plain_blocks();
        let inside = CellRect::at(Cell::ONE, tuning::CITY_BLOCKS - Cell::new(2, 2));
        for block in newly {
            assert!(
                plain.contains(&block) && inside.has_cell(block),
                "{block:?}"
            );
        }
        assert_eq!(plain.len(), 14);
    }
}

#[test]
fn the_second_walk_starts_with_the_first_and_adds_the_leg() {
    for ground in every_shape() {
        let first = &ground.walks()[0];
        let second = &ground.walks()[1];
        let keys = second.lesson_street_keys();
        assert_eq!(second.walked_before(), Some(first));
        assert_eq!(&second.junctions()[..5], first.junctions());
        assert_eq!(&keys[..4], first.lesson_street_keys());
        assert_eq!(keys.len(), 5);
        let leg = keys[4];
        assert!(ground.marks(leg) && !first.lesson_street_keys().contains(&leg));
        assert_ne!(leg, first.park_street_key());
        let junctions = second.junctions();
        assert_eq!(junctions[5] - junctions[4], junctions[1] - junctions[0]);
    }
}

#[test]
fn the_leg_runs_beside_neither_park_and_the_second_park_street_beside_the_second() {
    for ground in every_shape() {
        let first = &ground.walks()[0];
        let second = &ground.walks()[1];
        let beside_leg = beside(second.lesson_street_keys()[4]);
        assert!(!beside_leg.contains(&first.park_block()));
        assert!(!beside_leg.contains(&second.park_block()));
        assert!(beside(second.park_street_key()).contains(&second.park_block()));
        let corner = second.junctions()[5];
        let park = second.park_block();
        let corners = [
            park,
            park + Cell::new(1, 0),
            park + Cell::new(0, 1),
            park + Cell::ONE,
        ];
        assert!(corners.contains(&corner));
        let away = second.park_block() - first.park_block();
        assert!(
            away.y == 0 && away.x.abs() == 2,
            "two blocks apart along one row"
        );
        assert!(ground.claims(park) && !ground.plain_blocks().contains(&park));
    }
}

#[test]
fn the_first_walk_is_four_streets_and_one_bend() {
    for ground in every_shape() {
        let junctions = ground.walks()[0].junctions();
        let steps: Vec<Cell> = junctions.windows(2).map(|pair| pair[1] - pair[0]).collect();
        assert!(steps.iter().all(|step| step.x.abs() + step.y.abs() == 1));
        let turns = steps.windows(2).filter(|pair| pair[0] != pair[1]).count();
        assert_eq!(turns, 1, "{junctions:?}");
        assert_eq!(
            ground.walks()[0].lesson_street_keys().len(),
            junctions.len() - 1
        );
    }
}

#[test]
fn the_walks_leave_on_the_side_the_main_road_is_not_on() {
    for main_road in 3..9 {
        let (south, north) = seeds(main_road);
        for seed in [south, north] {
            let ground = ground_of(main_road, seed);
            let mut junctions = ground.walks()[1].junctions();
            junctions.push(ground.walks()[1].park_street_far_junction());
            let east = junctions[1].x > junctions[0].x;
            assert_eq!(east, main_road < i64::from(HOME.x) + 1);
            assert!(junctions.iter().all(|j| if east {
                i64::from(j.x) > main_road
            } else {
                i64::from(j.x) < main_road
            }));
        }
    }
}

#[test]
fn the_first_park_is_one_block_three_north_or_four_south_inside_the_elbow() {
    for ground in every_shape() {
        let first = &ground.walks()[0];
        let park = first.park_block();
        let away = (park - HOME).abs();
        // The second run starts on the doorstep's street's row: north it passes the home's own row, so the far end
        // is three rows out, and south it is four.
        assert_eq!(away.x, 1);
        assert_eq!(away.y, if park.y < HOME.y { 3 } else { 4 });
        let along = first.park_street_key();
        assert!(beside(along).contains(&park));
        let junctions = first.junctions();
        let corner = junctions[junctions.len() - 1];
        let ends = [along.junction, along.junction + Cell::new(0, 1)];
        assert!(along.runs_up && ends.contains(&corner));
        assert!(ends.contains(&first.park_street_far_junction()));
        assert_ne!(first.park_street_far_junction(), corner);
        let bend = junctions[1];
        let home_side = (junctions[0].x - bend.x).signum();
        assert_eq!((park.x * 2 + 1 - bend.x * 2).signum(), home_side);
        assert!(ground.claims(park) && !ground.plain_blocks().contains(&park));
    }
}

#[test]
fn every_street_meeting_a_walk_has_claimed_ground_beside_it() {
    let city = CellRect::at(Cell::ZERO, tuning::CITY_BLOCKS);
    for ground in every_shape() {
        for marked in ground.marked_streets() {
            for block in beside(marked) {
                assert!(
                    !city.has_cell(block) || ground.claims(block),
                    "{marked:?} {block:?}"
                );
            }
        }
        for block in ground.plain_blocks() {
            assert!(block != HOME && city.has_cell(block), "{block:?}");
        }
    }
}

#[test]
fn the_western_shapes_mirror_the_eastern() {
    let last = tuning::CITY_BLOCKS.x - 1;
    for south in [true, false] {
        let pick = |pair: (i64, i64)| if south { pair.0 } else { pair.1 };
        let east = ground_of(4, pick(seeds(4)));
        let west = ground_of(7, pick(seeds(7)));
        for index in 0..2 {
            let mirrored: Vec<Cell> = east.walks()[index]
                .junctions()
                .iter()
                .map(|j| cell(last + 1 - j.x, j.y))
                .collect();
            assert_eq!(west.walks()[index].junctions(), mirrored);
            let park = east.walks()[index].park_block();
            assert_eq!(
                west.walks()[index].park_block(),
                cell(last - park.x, park.y)
            );
        }
        let expected = east
            .plain_blocks()
            .iter()
            .map(|block| cell(last - block.x, block.y))
            .collect();
        assert_eq!(sorted(west.plain_blocks()), sorted(expected));
    }
}

#[test]
fn the_seed_picks_the_bend_and_nothing_else() {
    let (south_seed, north_seed) = seeds(4);
    let south = ground_of(4, south_seed);
    let north = ground_of(4, north_seed);
    assert_eq!(
        south.walks()[0].junctions()[..2],
        north.walks()[0].junctions()[..2]
    );
    assert!(south.walks()[0].junctions()[4].y > HOME.y + 1);
    assert!(north.walks()[0].junctions()[4].y < HOME.y + 1);
    assert_eq!(
        ground_of(4, south_seed),
        south,
        "the same numbers give the same ground"
    );
}

#[test]
fn the_paving_kept_off_is_the_marked_streets_and_both_walks_boxes() {
    let lattice = lattice();
    for ground in every_shape() {
        let kept = ground.paving_kept_off();
        for marked in ground.marked_streets() {
            let rect = lattice.street_rect(marked.junction, !marked.runs_up);
            assert!(kept.contains(&rect), "{marked:?}");
        }
        for walk in ground.walks() {
            let mut boxes = walk.junctions();
            boxes.push(walk.park_street_far_junction());
            for junction in boxes {
                assert!(kept.contains(&lattice.box_rect(junction)), "{junction:?}");
            }
        }
    }
    let ground = ground_of(4, seeds(4).0);
    let doorstep = lattice.street_rect(cell(5, 6), true);
    assert!(
        !ground.paving_kept_off().contains(&doorstep),
        "the doorstep's street"
    );
}

/// A run is saved as its seed, so which way a seed bends the walk never changes: south where the hash of the text
/// `tutorial:` and the seed is even.
#[test]
fn an_even_hash_of_the_seeds_text_bends_the_walk_south() {
    let mut bends = [0, 0];
    for seed in 0..16 {
        let even = base::hash::hash_text(&format!("tutorial:{seed}")) % 2 == 0;
        let junctions = ground_of(4, seed).walks()[0].junctions();
        assert_eq!(junctions[4].y > junctions[0].y, even, "seed {seed}");
        bends[usize::from(even)] += 1;
    }
    assert!(bends[0] > 0 && bends[1] > 0, "both ways were asked");
}

/// The eastern, southern walks: the streets as she walks them, the park street, the leg and the second park
/// street, and after those the side streets, junction by junction along the walks.
#[test]
fn the_streets_are_marked_in_the_order_they_are_walked() {
    let marked = ground_of(4, seeds(4).0).marked_streets();
    assert_eq!(
        marked[..7],
        [
            key(6, 6, 0),
            key(7, 6, 1),
            key(7, 7, 1),
            key(7, 8, 1),
            key(7, 9, 1),
            key(7, 9, 0),
            key(8, 9, 0),
        ]
    );
    let boxes = [
        cell(7, 6),
        cell(7, 7),
        cell(7, 8),
        cell(7, 9),
        cell(7, 10),
        cell(8, 9),
        cell(9, 9),
    ];
    let first_box_of = |street: StreetId| {
        let far = street.junction
            + if street.runs_up {
                cell(0, 1)
            } else {
                cell(1, 0)
            };
        boxes
            .iter()
            .position(|&at| at == street.junction || at == far)
            .expect("a side street meets one of the walks' boxes")
    };
    let found: Vec<usize> = marked[7..]
        .iter()
        .map(|&street| first_box_of(street))
        .collect();
    assert!(found.windows(2).all(|pair| pair[0] <= pair[1]), "{found:?}");
}

#[test]
fn the_plain_blocks_are_listed_street_by_street() {
    // Each marked street's own block before the one across it, the parks left out and no block twice.
    let plain = ground_of(4, seeds(4).0).plain_blocks();
    assert_eq!(
        plain[..9],
        [
            cell(6, 6),
            cell(6, 5),
            cell(7, 6),
            cell(7, 7),
            cell(6, 7),
            cell(7, 8),
            cell(6, 8),
            cell(7, 9),
            cell(8, 8),
        ]
    );
}

#[test]
fn the_paving_lists_the_streets_first_and_then_each_box_once() {
    let lattice = lattice();
    let ground = ground_of(4, seeds(4).0);
    let mut expected: Vec<CellRect> = ground
        .marked_streets()
        .iter()
        .map(|street| lattice.street_rect(street.junction, !street.runs_up))
        .collect();
    // The first walk's junctions and its park street's far one, then what the second adds.
    for (x, y) in [
        (6, 6),
        (7, 6),
        (7, 7),
        (7, 8),
        (7, 9),
        (7, 10),
        (8, 9),
        (9, 9),
    ] {
        expected.push(lattice.box_rect(cell(x, y)));
    }
    assert_eq!(ground.paving_kept_off(), expected);
}

#[test]
fn ground_at_the_citys_edge_claims_the_edge_blocks_and_none_past_it() {
    // Walks going west from a home three blocks from the western edge end at it.
    let ground = TutorialGround::new(false, true, cell(3, 5), &lattice());
    let claimed = ground.plain_blocks();
    assert!(claimed.iter().any(|block| block.x == 0));
    assert!(claimed.iter().all(|block| block.x >= 0 && block.y >= 0));
}
