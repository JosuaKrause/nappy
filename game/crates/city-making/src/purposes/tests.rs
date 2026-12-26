use super::*;
use crate::tests::stand_ins::sizes_named;
use crate::{PinnedLot, street_layout};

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
