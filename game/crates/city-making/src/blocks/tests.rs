use super::*;
use crate::tests::stand_ins::sizes_named;
use base::OrderedSet;

const LOT: CellRect = CellRect::new(7, 6, 10, 12);

#[test]
fn an_archway_goes_from_the_courts_middle_to_the_lots_edge() {
    let court = CellRect::new(10, 10, 4, 4);
    let ways = [0, 1, 2, 3].map(|side| archway_rect(LOT, court, side, 1));
    let expected = [
        CellRect::new(12, 6, 1, 4),
        CellRect::new(12, 14, 1, 4),
        CellRect::new(7, 12, 3, 1),
        CellRect::new(14, 12, 3, 1),
    ];
    assert_eq!(ways, expected);
    assert_eq!(archway_rect(LOT, court, 0, 2), CellRect::new(11, 6, 2, 4));
    assert_eq!(archway_sides(2, 1), [2]);
    assert_eq!(
        [0, 1, 2, 3].map(|first| archway_sides(first, 2)[1]),
        [1, 0, 3, 2]
    );
}

/// 32 px is her body and two on each side; a tile of 28 is too narrow for it.
#[test]
fn an_archway_is_two_tiles_wide_where_one_is_too_narrow() {
    let wide = |sizes: &str, runs_up: bool| archway_tiles(sizes_named(sizes).sizes(), runs_up);
    assert_eq!((wide("even", true), wide("even", false)), (1, 1));
    assert_eq!((wide("wide", true), wide("wide", false)), (2, 1));
    assert_eq!((wide("narrow", true), wide("narrow", false)), (1, 2));
}

/// Where only one number is left nothing is drawn, and both ends come up.
#[test]
fn an_even_number_is_drawn_between_even_ends() {
    let mut draws = Random::new(3);
    let before = draws.state();
    assert_eq!(
        (draw_even(2, 2, &mut draws), draw_even(3, 5, &mut draws)),
        (2, 4)
    );
    assert_eq!(draws.state(), before);
    let mut found: Vec<i64> = (0..60).map(|_| draw_even(1, 7, &mut draws)).collect();
    found.sort_unstable();
    found.dedup();
    assert_eq!(found, [2, 4, 6]);
}

#[test]
fn an_alley_across_leaves_the_rows_a_building_needs() {
    let mut draws = Random::new(5);
    let mut across = Vec::new();
    for _ in 0..100 {
        let alley = draw_an_alley(LOT, 4, &mut draws);
        if alley.size.x == 2 {
            assert_eq!((alley.position.y, alley.size.y), (6, 12));
            assert!([2, 4, 6].contains(&(alley.position.x - 7)));
        } else {
            assert_eq!((alley.position.x, alley.size), (7, Cell::new(10, 2)));
            across.push(alley.position.y - 6);
        }
    }
    across.sort_unstable();
    across.dedup();
    assert_eq!(across, [4, 6]);
}

#[test]
fn a_court_leaves_the_rows_there_are_and_a_complexs_lies_on_half_of_the_least() {
    let mut draws = Random::new(9);
    for _ in 0..50 {
        let court = court_rect(
            CellRect::new(0, 0, 10, 10),
            Cell::new(4, 4),
            true,
            4,
            &mut draws,
        );
        assert_eq!(court.position.y, 3);
        assert!((1..=4).contains(&court.position.x));
        let court = court_rect(
            CellRect::new(0, 0, 27, 30),
            Cell::new(12, 14),
            false,
            4,
            &mut draws,
        );
        assert!((4..=12).contains(&court.position.y) && court.position.y % 2 == 0);
    }
}

/// A footing keeps off the ring at the lot's edge and may not cut the square in two.
#[test]
fn a_monument_stands_only_where_the_square_stays_one() {
    let lattice = sizes_named("even");
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    let lot = CellRect::new(7, 6, 10, 6);
    city.fill_rect(lot, TileType::QuietSquare);
    let footing = CellRect::new(11, 8, 2, 2);
    assert!(stays_crossable(city.laid(), lot, footing));
    assert!(!stays_crossable(
        city.laid(),
        lot,
        CellRect::new(7, 8, 2, 2)
    ));
    let walled = [CellRect::new(11, 6, 2, 2), CellRect::new(11, 10, 2, 2)];
    city.fill_rect(walled[0], TileType::Building);
    assert!(stays_crossable(city.laid(), lot, footing), "round one side");
    city.fill_rect(walled[1], TileType::Building);
    assert!(!stays_crossable(city.laid(), lot, footing), "round neither");
    city.fill_rect(lot, TileType::Building);
    assert!(
        !stays_crossable(city.laid(), lot, footing),
        "nothing to stand on"
    );
}

/// The chance is asked for a block of every purpose, so a draw is made even where none can come of it.
#[test]
fn only_homes_and_industry_have_alleys() {
    let chances = [
        BlockPurpose::Residential,
        BlockPurpose::Industrial,
        BlockPurpose::Commercial,
        BlockPurpose::Civic,
        BlockPurpose::Courtyard,
    ]
    .map(alley_chance);
    assert_eq!(chances, [0.25, 0.5, 0.0, 0.0, 0.0]);
}

/// No alley runs through her block, and its draw is made all the same, so that the blocks after it are what they were.
#[test]
fn her_block_draws_for_an_alley_it_never_has() {
    let lattice = sizes_named("even");
    for (seed, block) in (0..20).flat_map(|seed| [(seed, home_block()), (seed, Cell::new(1, 1))]) {
        let mut city = CityDraft::new(&lattice, lattice.ground_rule());
        let (mut draws, mut beside) = (Random::new(seed), Random::new(seed));
        build_one(&mut city, block, BlockPurpose::Residential, &mut draws);
        let has_one = city.laid().layout_of(block).unwrap().has_alley();
        let wants_one = beside.randf() < 0.25;
        assert_eq!(has_one, wants_one && block != home_block(), "{seed}");
        assert_eq!(has_one, draws.state() != beside.state(), "{seed}");
    }
}

#[test]
fn a_place_in_a_lot_is_drawn_across_and_then_down() {
    let (mut draws, mut beside) = (Random::new(11), Random::new(11));
    let found = draw_inside(LOT, Cell::new(3, 3), &mut draws);
    let across = beside.randi_range(1, 5) as i32;
    let down = beside.randi_range(1, 7) as i32;
    assert_eq!(found, CellRect::new(7 + across, 6 + down, 3, 3));
}

/// A lot of one block at `block`, carved from the draws of `seed`, and the draws as they are after it.
fn carved(sizes: &str, block: Cell, purpose: BlockPurpose, seed: i64) -> (CityDraft, Random) {
    let lattice = sizes_named(sizes);
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    let mut draws = Random::new(seed);
    build_one(&mut city, block, purpose, &mut draws);
    (city, draws)
}

/// The plaza is 4 tiles a side in a corner drawn east or west first and then north or south.
#[test]
fn a_commercial_block_has_a_plaza_in_a_drawn_corner() {
    let block = Cell::new(1, 1);
    let mut corners = OrderedSet::new();
    for seed in 0..20 {
        let (city, _) = carved("even", block, BlockPurpose::Commercial, seed);
        let lot = city.laid().lattice().block_rect(block);
        let mut draws = Random::new(seed);
        let (is_east, is_south) = (draws.randf() < 0.5, draws.randf() < 0.5);
        let x = if is_east {
            lot.end().x - 4
        } else {
            lot.position.x
        };
        let y = if is_south {
            lot.end().y - 4
        } else {
            lot.position.y
        };
        let plaza = CellRect::new(x, y, 4, 4);
        assert_eq!(city.laid().square_lots(), [plaza], "{seed}");
        assert!(
            plaza
                .cells()
                .all(|at| city.laid().laid_tile(at) == TileType::Square)
        );
        corners.insert((is_east, is_south));
    }
    assert_eq!(corners.len(), 4);
}

/// Each hole is listed with the city as well as carved into its block.
#[test]
fn an_alley_and_a_court_are_listed_with_the_city() {
    let block = Cell::new(1, 1);
    let mut alleys = 0;
    for seed in 0..30 {
        let (city, _) = carved("even", block, BlockPurpose::Industrial, seed);
        let layout = city.laid().layout_of(block).unwrap();
        let listed = city.laid().alley_lots();
        assert_eq!(listed.len(), usize::from(layout.has_alley()), "{seed}");
        assert!(!layout.has_alley() || listed[0] == layout.alley_rect());
        alleys += listed.len();
    }
    assert!(alleys > 0);
    let (city, _) = carved("even", block, BlockPurpose::Courtyard, 1);
    let court = city.laid().layout_of(block).unwrap().open_ground();
    assert_eq!(city.laid().courtyard_lots(), [court]);
}

/// The playground lies where the park's own layout says, painted, and the two numbers of a drawn place are drawn all the
/// same before the block asks for an alley.
#[test]
fn a_park_draws_a_place_and_takes_its_layouts_playground() {
    let block = Cell::new(1, 1);
    let (city, draws) = carved("even", block, BlockPurpose::Park, 6);
    let mut beside = Random::new(6);
    let lot = city.laid().lattice().block_rect(block);
    draw_inside(lot, ParkLayout::SMALL, &mut beside);
    assert_eq!(draws.state(), beside.state());
    let playground = city.laid().park_layout(block).unwrap().playground();
    assert!(playground.has_area());
    assert!(
        playground
            .cells()
            .all(|at| city.laid().laid_tile(at) == TileType::Playground)
    );
}

/// From the scene's own stream, so that the draws of the city go on as if the block had not been there.
#[test]
fn a_block_with_a_pinned_layout_is_drawn_from_its_own_seed() {
    let lattice = sizes_named("even");
    let block = Cell::new(1, 1);
    let purposes: Purposes = [(block, BlockPurpose::Commercial)].into_iter().collect();
    for seed in 0..12 {
        let pins = CityPins {
            layouts: vec![(block, seed)],
            ..CityPins::default()
        };
        let mut city = CityDraft::new(&lattice, lattice.ground_rule());
        let mut draws = Random::new(99);
        build(&mut city, &purposes, &mut draws, &pins);
        assert_eq!(draws.state(), Random::new(99).state());
        let (expected, _) = carved("even", block, BlockPurpose::Commercial, seed);
        assert_eq!(city.laid().square_lots(), expected.laid().square_lots());
    }
}

/// The first archway may be on any side, and each is as wide as the tiles it runs along ask.
#[test]
fn an_archway_may_be_on_any_side_and_is_wide_where_its_tiles_are_narrow() {
    let lattice = sizes_named("wide");
    let city = CityDraft::new(&lattice, lattice.ground_rule());
    let lot = lattice.block_rect(Cell::new(1, 1));
    let mut sides = OrderedSet::new();
    for seed in 0..40 {
        let (court, ways) = draw_a_court(city.laid(), lot, true, &mut Random::new(seed));
        let first = ways[0];
        let runs_up = first.end().y == court.position.y || first.position.y == court.end().y;
        // On these sizes a tile is 28 px wide and 48 high.
        let wide = if runs_up { first.size.x } else { first.size.y };
        assert_eq!(wide, if runs_up { 2 } else { 1 }, "{seed}");
        sides.insert((
            runs_up,
            first.position.x < court.position.x || first.position.y < court.position.y,
        ));
    }
    assert_eq!(sides.len(), 4);
}

/// With two rows at the least a court of a complex may lie on any row, and with five no rounding takes it closer to the
/// north edge than that.
#[test]
fn a_complexs_court_is_rounded_by_half_of_the_least_rows_and_kept_off_the_edge() {
    let mut draws = Random::new(2);
    let lot = CellRect::new(0, 0, 27, 30);
    let mut rows_of = |least: i64| -> OrderedSet<i32> {
        (0..200)
            .map(|_| {
                court_rect(lot, Cell::new(12, 14), false, least, &mut draws)
                    .position
                    .y
            })
            .collect()
    };
    let two = rows_of(2);
    assert!(two.iter().any(|y| y % 2 == 1) && two.iter().all(|y| *y >= 2));
    let five = rows_of(5);
    assert_eq!(five.iter().min(), Some(&5));
}

/// A lot too small to draw a place in has it one tile in, and draws it all the same.
#[test]
fn a_place_that_has_no_room_is_one_tile_in() {
    for seed in 0..10 {
        let lot = CellRect::new(0, 0, 5, 5);
        let found = draw_inside(lot, Cell::new(3, 3), &mut Random::new(seed));
        assert_eq!(found.position, Cell::ONE, "{seed}");
    }
}

/// In a lot of odd width the last even place would leave one tile of building beside the alley. It is drawn first, then
/// whether it runs up, and one that runs across lies on a multiple of half of the least rows.
#[test]
fn an_alley_is_placed_evenly_and_then_turned() {
    let lot = CellRect::new(0, 0, 11, 20);
    for seed in 0..60 {
        let found = draw_an_alley(lot, 6, &mut Random::new(seed));
        let mut draws = Random::new(seed);
        let offset = draw_even(2, 7, &mut draws) as i32;
        assert!(offset <= 6, "{seed}");
        if draws.randf() < 0.5 {
            assert_eq!(found, CellRect::new(offset, 0, 2, 20), "{seed}");
        } else {
            let row = offset.max(6) / 3 * 3;
            assert_eq!(found, CellRect::new(0, row, 11, 2), "{seed}");
        }
    }
}

/// A statue or a fountain by a stream of the block's own, and none on a lot so narrow that its footing meets the edge.
#[test]
fn a_squares_monument_is_drawn_from_the_blocks_own_stream() {
    let lattice = sizes_named("even");
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    city.generated_from(8);
    let lot = CellRect::new(7, 6, 10, 9);
    city.fill_rect(lot, TileType::QuietSquare);
    let mut found = OrderedSet::new();
    for (x, y) in (1..6).flat_map(|x| (1..4).map(move |y| (x, y))) {
        let (footing, monument) =
            draw_the_monument(city.laid(), Cell::new(x, y), lot).expect("room for it");
        assert_eq!(footing, CellRect::new(11, 9, 2, 2));
        let stream = hash_text(&format!("monument:8:{x}:{y}"));
        let is_a_fountain = Random::new(stream).randf() < 0.5;
        assert_eq!(monument == Monument::Fountain, is_a_fountain, "{x}, {y}");
        found.insert(is_a_fountain);
    }
    assert_eq!(found.len(), 2);
    let narrow = CellRect::new(7, 6, 10, 3);
    assert_eq!(draw_the_monument(city.laid(), Cell::ONE, narrow), None);
}

/// Every way round is walked: to the west as well as the east, and never off one end of a row onto the next.
#[test]
fn a_square_is_crossable_only_where_the_ground_joins() {
    let lattice = sizes_named("even");
    let lot = CellRect::new(7, 6, 10, 6);
    let footing = CellRect::new(9, 8, 2, 2);
    let square = |walls: &[CellRect]| {
        let mut city = CityDraft::new(&lattice, lattice.ground_rule());
        city.fill_rect(lot, TileType::QuietSquare);
        for wall in walls {
            city.fill_rect(*wall, TileType::Building);
        }
        stays_crossable(city.laid(), lot, footing)
    };
    // A wall from the west edge, with the way round it at its east end.
    assert!(square(&[CellRect::new(7, 8, 9, 1)]));
    // Two grounds, one to the east above and one to the west below, that do not touch.
    assert!(!square(&[
        CellRect::new(7, 6, 5, 3),
        CellRect::new(12, 9, 5, 3),
    ]));
}

/// With six rows at the least an alley across lies on every third row.
#[test]
fn an_alley_across_lies_on_half_of_the_least_rows() {
    let lot = CellRect::new(0, 0, 20, 30);
    let mut draws = Random::new(1);
    let rows: OrderedSet<i32> = (0..300)
        .map(|_| draw_an_alley(lot, 6, &mut draws))
        .filter(|alley| alley.size.y == 2)
        .map(|alley| alley.position.y)
        .collect();
    assert!(
        rows.len() > 2 && rows.iter().all(|row| row % 3 == 0),
        "{rows:?}"
    );
}
