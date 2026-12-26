//! What stands on a roof: rolled from the house's place, or written by a recipe.

use super::{Furniture, TILE, Unit, authored, rolled};
use base::{BlockPurpose, Cell, CellRect, OrderedMap, Random};
use rows::PictureSizes;
use rows::city_kit::drawn_art;
use rows::picture_sizes::PictureSize;

/// The sizes of the roof equipment, from the pictures themselves.
fn sizes() -> PictureSizes {
    let mut pictures = OrderedMap::new();
    for kind in Furniture::ALL {
        let art = drawn_art::picture(kind.picture());
        let native = Cell::new(art.width() as i32, art.height() as i32);
        let size = PictureSize {
            native,
            drawn: CellRect::new(0, 0, native.x, native.y),
        };
        pictures.insert(kind.picture().to_owned(), size);
    }
    PictureSizes::new(pictures, OrderedMap::new())
}

fn interior(wide: i32, deep: i32) -> Vec<Cell> {
    let rows = (0..deep).flat_map(|y| (0..wide).map(move |x| Cell::new(x + 1, y + 1)));
    rows.collect()
}

fn on(district: BlockPurpose, free: &[Cell], seed: i64) -> Vec<Unit> {
    rolled(district, free.to_vec(), &mut Random::new(seed), &sizes())
}

#[test]
fn units_stand_on_free_cells_none_on_another_farthest_first() {
    let districts = [
        BlockPurpose::Residential,
        BlockPurpose::Commercial,
        BlockPurpose::Industrial,
        BlockPurpose::Civic,
    ];
    for district in districts {
        for (wide, deep) in [(10, 5), (1, 8), (3, 4), (8, 1)] {
            let free = interior(wide, deep);
            for seed in 0..60 {
                let units = on(district, &free, seed);
                assert!(!units.is_empty());
                let mut taken = Vec::new();
                for unit in &units {
                    assert_eq!(unit.cells[0], unit.cell);
                    assert!(
                        unit.cells
                            .windows(2)
                            .all(|it| it[1] - it[0] == Cell::new(1, 0))
                    );
                    for cell in &unit.cells {
                        assert!(free.contains(cell) && !taken.contains(cell));
                        taken.push(*cell);
                    }
                }
                assert!(
                    units
                        .windows(2)
                        .all(|pair| pair[0].cell.y >= pair[1].cell.y)
                );
                assert_eq!(
                    units,
                    on(district, &free, seed),
                    "the same seed, the same roof"
                );
            }
            assert!((1..20).any(|seed| on(district, &free, seed) != on(district, &free, 0)));
        }
    }
    for district in [
        BlockPurpose::Park,
        BlockPurpose::BigBuilding,
        BlockPurpose::BoardedUp,
    ] {
        assert!(on(district, &interior(10, 5), 1).is_empty());
    }
    assert!(on(BlockPurpose::Residential, &[], 1).is_empty());
}

/// Each thing's base fits the cells that are kept for it.
#[test]
fn every_base_fits_the_cells_reserved_for_it() {
    let mut wide = 0;
    for district in [BlockPurpose::Residential, BlockPurpose::Industrial] {
        for seed in 0..200 {
            for unit in on(district, &interior(9, 6), seed) {
                if unit.links.is_some() {
                    assert_eq!(unit.cells.len(), 1);
                    continue;
                }
                let base = drawn_art::picture(unit.kind.picture()).width() as f64;
                let room = unit.cells.len() as f64 * TILE;
                assert!(base * unit.kind.scale() <= room, "{:?}", unit.kind);
                assert!(base * unit.kind.scale() > room - TILE, "{:?}", unit.kind);
                wide += usize::from(unit.cells.len() == 2);
            }
        }
    }
    assert!(wide > 0);
}

/// As many things as a share of the free cells, whatever shape they make: a wide thing with no room beside it is rolled
/// again from the narrow ones.
#[test]
fn a_narrow_roof_keeps_its_count_of_units() {
    for seed in 0..100 {
        let count = |free: &[Cell]| on(BlockPurpose::Residential, free, seed).len();
        assert_eq!(count(&interior(20, 1)), 3);
        assert_eq!(count(&interior(1, 20)), 3);
        assert_eq!(count(&interior(10, 4)), 6);
        assert_eq!(count(&interior(2, 2)), 1);
    }
    let civic = on(BlockPurpose::Civic, &interior(10, 5), 1).len();
    assert_eq!(civic, 11);
}

/// An industrial roof with room for it has one network of ducts, each linked to what really lies beside it, and room left
/// for equipment.
#[test]
fn a_duct_network_is_connected_and_links_what_lies_beside_it() {
    let (mut met, mut junctions, mut upright) = (0, 0, 0);
    for (wide, deep) in [(9, 6), (1, 12)] {
        let free = interior(wide, deep);
        for seed in 0..100 {
            let units = on(BlockPurpose::Industrial, &free, seed);
            let ducts: Vec<&Unit> = units.iter().filter(|unit| unit.links.is_some()).collect();
            if ducts.is_empty() {
                continue;
            }
            met += 1;
            assert!(ducts.len() >= 3 && ducts.len() < units.len());
            let is_duct = |cell: Cell| ducts.iter().any(|unit| unit.cell == cell);
            let ways = [(-1, 0), (1, 0), (0, -1), (0, 1)].map(|(x, y)| Cell::new(x, y));
            for unit in &ducts {
                assert_eq!(unit.kind, Furniture::DuctRun);
                let links = (0..4)
                    .filter(|bit| is_duct(unit.cell + ways[*bit]))
                    .fold(0, |links, bit| links | 1 << bit);
                assert_eq!(unit.links, Some(links));
                junctions += usize::from(links.count_ones() > 2);
                upright += usize::from(wide == 1 && links & 3 == 0);
            }
            let mut reached = vec![ducts[0].cell];
            let mut at = 0;
            while at < reached.len() {
                for way in ways {
                    let next = reached[at] + way;
                    if is_duct(next) && !reached.contains(&next) {
                        reached.push(next);
                    }
                }
                at += 1;
            }
            assert_eq!(reached.len(), ducts.len());
        }
    }
    assert!(
        met > 100 && junctions > 0 && upright > 0,
        "{met} {junctions} {upright}"
    );
}

fn written(
    district: BlockPurpose,
    entries: &[(&str, i32, i32)],
) -> Result<Vec<Unit>, Vec<&'static str>> {
    let entries: Vec<(String, Cell)> = entries
        .iter()
        .map(|(name, x, y)| ((*name).to_owned(), Cell::new(*x, *y)))
        .collect();
    authored(district, &interior(6, 4), &entries, &sizes())
}

#[test]
fn a_recipes_fixtures_are_placed_where_written_back_to_front() {
    let entries = [("skylight_a", 1, 1), ("SERVICE_BULKHEAD", 3, 3)];
    let units = written(BlockPurpose::Civic, &entries).expect("good ones");
    let found: Vec<(Furniture, Cell, usize)> = units
        .iter()
        .map(|unit| (unit.kind, unit.cell, unit.cells.len()))
        .collect();
    assert_eq!(
        found,
        [
            (Furniture::ServiceBulkhead, Cell::new(3, 3), 2),
            (Furniture::SkylightA, Cell::new(1, 1), 2),
        ]
    );
    let ducts = [("DUCT_STRAIGHT", 1, 2), ("DUCT_CORNER", 3, 2)];
    let units = written(BlockPurpose::Industrial, &ducts).expect("good ones");
    let links: Vec<(Cell, Option<u32>)> = units.iter().map(|it| (it.cell, it.links)).collect();
    assert_eq!(
        links,
        [
            (Cell::new(1, 2), Some(3)),
            (Cell::new(2, 2), Some(3)),
            (Cell::new(3, 2), Some(9)),
        ]
    );
    assert_eq!(written(BlockPurpose::Civic, &[]), Ok(Vec::new()));
}

/// One wrong fixture refuses the whole list, with what is wrong of each.
#[test]
fn a_wrong_fixture_refuses_the_whole_list() {
    let outside = "roof_fixtures.cell: outside the roof interior or overlapping another fixture";
    let elsewhere = "roof_fixtures.kind: fixture is not available on this production roof";
    let unknown = "roof_fixtures.kind: unknown fixture kind";
    let refused = |district, entries: &[(&str, i32, i32)]| written(district, entries).err();
    let civic = BlockPurpose::Civic;
    let good = ("skylight_b", 1, 1);
    assert_eq!(refused(civic, &[good, ("flag", 3, 3)]), Some(vec![unknown]));
    assert_eq!(
        refused(civic, &[good, ("water_tank", 3, 3)]),
        Some(vec![elsewhere])
    );
    assert_eq!(
        refused(civic, &[good, ("duct_straight", 3, 3)]),
        Some(vec![elsewhere])
    );
    assert_eq!(
        refused(civic, &[good, ("skylight_b", 7, 1)]),
        Some(vec![outside])
    );
    assert_eq!(refused(civic, &[("skylight_a", 6, 1)]), Some(vec![outside]));
    assert_eq!(
        refused(civic, &[("skylight_a", 1, 1), ("skylight_b", 2, 1)]),
        Some(vec![outside])
    );
    assert_eq!(refused(BlockPurpose::Park, &[good]), Some(vec![elsewhere]));
}
