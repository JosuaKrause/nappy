use super::*;
use crate::tests::stand_ins::sizes_named;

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
