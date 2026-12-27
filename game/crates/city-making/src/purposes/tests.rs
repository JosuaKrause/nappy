use super::*;
use crate::tests::stand_ins::sizes_named;
use crate::{PinnedLot, street_layout};
use base::OrderedSet;

fn a_map() -> CityDraft {
    let lattice = sizes_named("even");
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    city.lay_main_road(8);
    street_layout::lay(&mut city);
    city
}

fn count(purposes: &Purposes, purpose: BlockPurpose) -> usize {
    purposes.values().filter(|other| **other == purpose).count()
}

#[test]
fn every_city_has_its_built_blocks_and_five_to_seven_calm_areas() {
    let mut calm = Vec::new();
    for seed in 0..60 {
        let purposes = assign(&mut a_map(), &mut Random::new(seed), &CityPins::default());
        assert_eq!(count(&purposes, BlockPurpose::Civic), 2);
        assert_eq!(count(&purposes, BlockPurpose::Commercial), 8);
        assert_eq!(count(&purposes, BlockPurpose::Industrial), 6);
        assert_eq!(purposes[&home_block()], BlockPurpose::Residential);
        let courts = count(&purposes, BlockPurpose::Courtyard);
        assert!(courts <= 4, "three and an apartment complex");
        calm.push(
            OPEN_CALM
                .map(|kind| count(&purposes, kind))
                .iter()
                .sum::<usize>(),
        );
    }
    assert_eq!((calm.iter().min(), calm.iter().max()), (Some(&5), Some(&7)));
}

/// A pinned lot takes the place of a drawn one of its kind, and one that breaks a rule is told and not laid.
#[test]
fn a_pinned_lot_is_laid_or_told() {
    let lot = |x: i32, y: i32, across: i32, purpose: BlockPurpose| PinnedLot {
        blocks: CellRect::new(x, y, across, across),
        purpose,
    };
    let pins = CityPins {
        lots: vec![
            lot(1, 1, 2, BlockPurpose::Forest),
            lot(1, 8, 1, BlockPurpose::Civic),
            lot(5, 5, 1, BlockPurpose::Residential),
            lot(5, 5, 1, BlockPurpose::Civic),
            lot(0, 5, 1, BlockPurpose::Park),
            lot(2, 2, 1, BlockPurpose::Commercial),
        ],
        ..CityPins::default()
    };
    let mut city = a_map();
    let purposes = assign(&mut city, &mut Random::new(1), &pins);
    assert_eq!(purposes[&Cell::new(1, 1)], BlockPurpose::Forest);
    assert_eq!(
        city.laid().zone_footprint(Cell::new(1, 1)),
        CellRect::new(1, 1, 2, 2)
    );
    assert_eq!(purposes[&Cell::new(1, 8)], BlockPurpose::Civic);
    assert_eq!(
        count(&purposes, BlockPurpose::Civic),
        2,
        "one pinned and one more"
    );
    let told = city.laid().diagnostics();
    let refused = [
        "lot.ineligible:[P: (5, 5), S: (1, 1)]",
        "lot.ineligible:[P: (0, 5), S: (1, 1)]",
        "lot.ineligible:[P: (2, 2), S: (1, 1)]",
    ];
    assert_eq!(told, refused);
}

/// Two civic, then eight commercial, then six industrial, and homes after them, down the list.
#[test]
fn the_built_kinds_are_given_in_their_order() {
    let blocks: Vec<Cell> = (0..20).map(|x| Cell::new(x, 0)).collect();
    let mut purposes = Purposes::new();
    build_on(&blocks, &mut purposes);
    let kinds: Vec<BlockPurpose> = blocks.iter().map(|at| purposes[at]).collect();
    let expected = [
        vec![BlockPurpose::Civic; 2],
        vec![BlockPurpose::Commercial; 8],
        vec![BlockPurpose::Industrial; 6],
        vec![BlockPurpose::Residential; 4],
    ];
    assert_eq!(kinds, expected.concat());
}

/// Where a kind stands is drawn: over the seeds a civic block is found in many places.
#[test]
fn the_blocks_are_taken_in_a_drawn_order() {
    let mut civic = OrderedSet::new();
    for seed in 0..20 {
        let purposes = assign(&mut a_map(), &mut Random::new(seed), &CityPins::default());
        for (block, purpose) in purposes.iter() {
            if *purpose == BlockPurpose::Civic {
                civic.insert(*block);
            }
        }
    }
    assert!(civic.len() > 20);
}

/// The tutorial's parks are two of the calm areas of the city and not two more.
#[test]
fn the_tutorials_parks_count_among_the_calm_areas() {
    let calm = |purposes: &Purposes| {
        OPEN_CALM
            .map(|kind| count(purposes, kind))
            .iter()
            .sum::<usize>()
    };
    let mut least = usize::MAX;
    for seed in 0..60 {
        let mut city = a_map();
        let ground = facts::TutorialGround::for_city(8, seed, home_block(), city.laid().lattice());
        city.lay_tutorial(ground);
        let purposes = assign(&mut city, &mut Random::new(seed), &CityPins::default());
        // A zone is one area of several blocks, and here it is one entry.
        assert!(calm(&purposes) <= 7, "{seed}");
        least = least.min(calm(&purposes));
    }
    assert_eq!(least, 5);
}

fn pinned(lots: &[(i32, i32, i32, i32, BlockPurpose)]) -> CityPins {
    let lots = lots
        .iter()
        .map(|(x, y, across, down, purpose)| PinnedLot {
            blocks: CellRect::new(*x, *y, *across, *down),
            purpose: *purpose,
        })
        .collect();
    CityPins {
        lots,
        ..CityPins::default()
    }
}

/// With more calm pinned than a city draws, no single block of calm is added.
#[test]
fn pinned_calm_counts_among_the_areas() {
    let at = [(1, 1), (3, 1), (5, 1), (1, 3), (9, 1), (9, 3), (1, 7)];
    let pins = pinned(&at.map(|(x, y)| (x, y, 1, 1, BlockPurpose::Park)));
    for seed in 0..10 {
        let mut city = a_map();
        let purposes = assign(&mut city, &mut Random::new(seed), &pins);
        assert!(city.laid().diagnostics().is_empty());
        let zones = city.laid().zone_anchors();
        for (block, purpose) in purposes.iter() {
            let is_drawn = !at.contains(&(block.x, block.y)) && !zones.contains(block);
            assert!(!(is_drawn && OPEN_CALM.contains(purpose)), "{seed}");
        }
    }
}

/// Calm beside calm, and a zone by her home.
#[test]
fn a_pinned_calm_lot_is_held_to_where_calm_may_lie() {
    for lots in [
        vec![
            (1, 1, 1, 1, BlockPurpose::Park),
            (2, 1, 1, 1, BlockPurpose::Forest),
        ],
        vec![(3, 4, 2, 1, BlockPurpose::Forest)],
        vec![(4, 5, 1, 1, BlockPurpose::Park)],
    ] {
        let mut city = a_map();
        assign(&mut city, &mut Random::new(1), &pinned(&lots));
        let refused = lots.last().unwrap();
        let told = format!(
            "lot.ineligible:[P: ({}, {}), S: ({}, {})]",
            refused.0, refused.1, refused.2, refused.3
        );
        assert_eq!(city.laid().diagnostics(), [told]);
    }
}

/// The zones, the complex and the courtyards a scene pins are of those the city has, not more.
#[test]
fn pinned_zones_complexes_and_courtyards_are_not_drawn_again() {
    let zones = pinned(&[
        (1, 1, 2, 2, BlockPurpose::Park),
        (1, 7, 2, 2, BlockPurpose::Forest),
    ]);
    let complex = pinned(&[(1, 1, 2, 2, BlockPurpose::Courtyard)]);
    let courts =
        pinned(&[(1, 1), (3, 1), (1, 3)].map(|(x, y)| (x, y, 1, 1, BlockPurpose::Courtyard)));
    for seed in 0..20 {
        let laid = |pins: &CityPins| {
            let mut city = a_map();
            let purposes = assign(&mut city, &mut Random::new(seed), pins);
            (city, purposes)
        };
        let lots = |of: &(CityDraft, Purposes), is_court: bool| {
            let zones = of.0.laid().zone_anchors().into_iter();
            zones
                .filter(|at| (of.1[at] == BlockPurpose::Courtyard) == is_court)
                .count()
        };
        assert_eq!(lots(&laid(&zones), false), 2, "{seed}");
        assert_eq!(lots(&laid(&complex), true), 1, "{seed}");
        let with_courts = laid(&courts);
        let single = count(&with_courts.1, BlockPurpose::Courtyard) - lots(&with_courts, true);
        assert_eq!(single, 3, "{seed}");
    }
}

/// A zone that is not square, pinned, leaves the square to be drawn: it is the first that is drawn after it.
#[test]
fn a_pinned_zone_that_is_not_square_leaves_the_square_to_draw() {
    let pins = pinned(&[(1, 1, 2, 1, BlockPurpose::Park)]);
    let mut drawn = 0;
    for seed in 0..20 {
        let mut city = a_map();
        let purposes = assign(&mut city, &mut Random::new(seed), &pins);
        let map = city.laid();
        let others: Vec<Cell> = map
            .zone_anchors()
            .into_iter()
            .filter(|at| *at != Cell::ONE && purposes[at] != BlockPurpose::Courtyard)
            .collect();
        if let [other] = others[..] {
            assert_eq!(map.zone_footprint(other).size, Cell::new(2, 2), "{seed}");
            drawn += 1;
        }
    }
    assert!(drawn > 0);
}

/// A block draws for its court only where it may have one, and gets it on a draw under 0.35, until the city has three.
#[test]
fn a_court_is_drawn_only_for_a_block_that_may_have_one() {
    let city = a_map();
    let blocks: Vec<Cell> = [
        (0, 0),
        (1, 1),
        (3, 1),
        (5, 5),
        (5, 1),
        (7, 1),
        (1, 3),
        (3, 3),
    ]
    .map(|(x, y)| Cell::new(x, y))
    .to_vec();
    for seed in 0..40 {
        let mut purposes: Purposes = blocks
            .iter()
            .map(|at| (*at, BlockPurpose::Residential))
            .collect();
        let mut draws = Random::new(seed);
        cut_the_courtyards(&blocks, &mut purposes, &mut draws, city.laid(), 0);
        let mut beside = Random::new(seed);
        let mut cut: Vec<Cell> = Vec::new();
        for block in &blocks {
            let is_beside_one = cut.iter().any(|court| {
                let away = (*court - *block).abs();
                away.x <= 1 && away.y <= 1
            });
            if cut.len() < 3
                && calm_may_lie_here(single(*block), city.laid())
                && !is_beside_one
                && beside.randf() < 0.35
            {
                cut.push(*block);
            }
        }
        let courts: Vec<Cell> = blocks
            .iter()
            .copied()
            .filter(|at| purposes[at] == BlockPurpose::Courtyard)
            .collect();
        assert_eq!(courts, cut, "{seed}");
        assert_eq!(draws.state(), beside.state(), "{seed}");
    }
}
