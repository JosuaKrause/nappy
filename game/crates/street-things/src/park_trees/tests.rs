//! Which trees a lot is planted with: how many by what the block is, where they keep clear, and that the city's seed and
//! the block say which every morning.

use super::*;
use crate::tests::{city, tree_sizes};
use base::{Cell, CellRect, Json, Rect, RunTrace, TileType};
use facts::{BlockLayout, BlockPlan, CityDraft, CityState, DawnWishes, Monument, Today};

const BLOCK: Cell = Cell::ONE;
/// Open ground large enough for every tree a forest asks for.
const OPEN: CellRect = CellRect::new(20, 20, 27, 26);
/// The widest canopy of [`tree_sizes`], 50 px, at the largest scale a tree is rolled.
const SPACING: f64 = 62.5;

/// A city with one block of open ground, after `carve` has had its layout.
fn a_lot(open: CellRect, carve: impl FnOnce(&mut BlockLayout)) -> CityDraft {
    let mut draft = city(&[]);
    draft.generated_from(7);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(open);
    carve(&mut layout);
    draft.fill_rect(open, TileType::Park);
    draft.carve_block(BLOCK, layout);
    draft.plan_block(BLOCK, BlockPlan::of(BlockPurpose::Forest));
    draft
}

fn trees(draft: &CityDraft, purpose: BlockPurpose) -> Vec<Planted> {
    planted(draft.so_far(), BLOCK, purpose, &tree_sizes())
}

#[test]
fn a_blocks_worth_of_open_ground_has_trees_by_what_the_block_is() {
    let draft = a_lot(OPEN, |_| {});
    let block = draft.laid().lattice().block_size();
    let lots = f64::from(OPEN.size.x * OPEN.size.y) / f64::from(block.x * block.y);
    let wanted = |per_block: f64| (per_block * lots.max(1.0)).round() as usize;
    // Little ground: the trees of one block all the same.
    let court = a_lot(CellRect::new(20, 20, 8, 8), |_| {});
    for (purpose, per_block) in [
        (BlockPurpose::QuietSquare, 4_u8),
        (BlockPurpose::Courtyard, 3),
    ] {
        assert_eq!(trees(&draft, purpose).len(), wanted(f64::from(per_block)));
        let in_little = trees(&court, purpose).len();
        assert_eq!(in_little, usize::from(per_block), "{purpose:?}");
    }
    let forest = trees(&draft, BlockPurpose::Forest).len();
    assert!(forest > trees(&draft, BlockPurpose::QuietSquare).len() * 3);
    assert!(forest <= wanted(22.0));
    // A park's own trees are its furniture's, and the rest have none.
    for purpose in [
        BlockPurpose::Park,
        BlockPurpose::Residential,
        BlockPurpose::Commercial,
        BlockPurpose::Industrial,
        BlockPurpose::Civic,
        BlockPurpose::Requisitioned,
        BlockPurpose::BoardedUp,
        BlockPurpose::BurntOut,
        BlockPurpose::BigBuilding,
    ] {
        assert!(trees(&draft, purpose).is_empty(), "{purpose:?}");
    }
}

#[test]
fn a_forest_gets_all_its_trees_where_there_is_room_for_them() {
    // Trees of 4 px, whose canopies find room for every one of them.
    let text = r#"{"pictures": {"props/tree_a": [4, 6, 0, 0, 4, 6],
        "props/tree_b": [4, 8, 0, 0, 4, 8]}, "figures": {}}"#;
    let small = PictureSizes::read(&Json::parse(text).expect("JSON")).expect("a whole table");
    let open = CellRect::new(20, 20, 40, 36);
    let draft = a_lot(open, |_| {});
    let block = draft.laid().lattice().block_size();
    let lots = f64::from(open.size.x * open.size.y) / f64::from(block.x * block.y);
    let found = planted(draft.so_far(), BLOCK, BlockPurpose::Forest, &small);
    assert_eq!(found.len(), (22.0 * lots.max(1.0)).round() as usize);
}

#[test]
fn trees_stand_on_calm_ground_apart_from_each_other_and_from_the_monument() {
    let footing = CellRect::new(32, 32, 2, 2);
    // A strip of road across the open ground: nothing grows on it.
    let road = CellRect::new(20, 40, 27, 2);
    let mut draft = a_lot(OPEN, |layout| {
        layout.carve_monument(footing, Monument::Statue);
    });
    draft.fill_rect(road, TileType::Road);
    let map = draft.laid();
    let grid = map.grid();
    let lot: Rect = grid.rect_of(OPEN);
    let monument = grid.rect_of(footing).center();
    let found = trees(&draft, BlockPurpose::Forest);
    assert!(found.len() > 10);
    let mut variants = Vec::new();
    for (place, tree) in found.iter().enumerate() {
        let (at, scale) = (tree.at, tree.scale);
        assert!(at.x() >= lot.position.x() + 16.0 && at.x() <= lot.end().x() - 16.0);
        assert!(at.y() >= lot.position.y() + 16.0 && at.y() <= lot.end().y() - 16.0);
        assert!(!road.has_cell(grid.tile_at(at)), "{at:?}");
        assert!(at.distance_to(monument) >= MONUMENT_FOOTING_RADIUS + SPACING);
        for other in &found[..place] {
            assert!(at.distance_to(other.at) >= SPACING, "{at:?}");
        }
        assert!((0.75..=1.25).contains(&scale), "{scale}");
        variants.push(tree.variant.unsigned_abs() % 2);
    }
    assert!(
        variants.contains(&0) && variants.contains(&1),
        "both pictures"
    );
}

/// The same trees every morning; the seed of the city and the block say which. The first one is drawn from the text a
/// city of seed 7 and the block (2, 1) make, in the order place, picture, size: what the old game drew for a city a
/// player knows.
#[test]
fn the_citys_seed_and_the_block_say_where_the_trees_stand() {
    let block = Cell::new(2, 1);
    let lot_of = |seed: i64| {
        let mut draft = a_lot(OPEN, |_| {});
        draft.generated_from(seed);
        let mut layout = BlockLayout::new();
        layout.carve_open_ground(OPEN);
        draft.carve_block(block, layout);
        draft
    };
    let trees_of =
        |draft: &CityDraft| planted(draft.so_far(), block, BlockPurpose::Forest, &tree_sizes());
    let draft = lot_of(7);
    let first = trees_of(&draft);
    assert_eq!(trees_of(&draft), first);
    let lot = draft.laid().grid().rect_of(OPEN);
    let mut rng = Random::new(hash_text("props:7:2:1"));
    let x = rng.randf_range(lot.position.x() + 16.0, lot.end().x() - 16.0);
    let y = rng.randf_range(lot.position.y() + 16.0, lot.end().y() - 16.0);
    let variant = rng.randi();
    let scale = rng.randf_range(0.75, 1.25);
    let at = Vec2::new(x, y);
    assert_eq!(first[0], Planted { at, variant, scale });
    assert_ne!(trees_of(&lot_of(8)), first);
}

#[test]
fn a_lot_without_open_ground_is_not_planted() {
    let draft = city(&[]);
    assert!(trees(&draft, BlockPurpose::Forest).is_empty());
    // A layout with no open ground of its own, though the tiles at its corner are calm.
    let mut draft = a_lot(CellRect::new(21, 21, 0, 0), |_| {});
    draft.fill_rect(CellRect::new(18, 18, 8, 8), TileType::Park);
    assert!(trees(&draft, BlockPurpose::Forest).is_empty());
}

/// In the park this run fences, no tree stands on the line of the fence.
#[test]
fn a_fenced_lot_keeps_its_trees_the_barriers_depth_further_in() {
    let mut draft = a_lot(OPEN, |_| {});
    draft.plan_block(BLOCK, BlockPlan::of(BlockPurpose::Park));
    let map = draft.laid();
    assert_eq!(map.calm_area_rect(BLOCK), OPEN);
    let mut today = Today::new(map);
    let wishes = DawnWishes {
        fenced: Some((BLOCK, 3)),
        act: 3,
        day: 9,
        ..DawnWishes::default()
    };
    today.repaint(map, &CityState::new(), &wishes, &mut RunTrace::new());
    assert_eq!(today.fenced_park_block(), Some(BLOCK));
    let lot = map.grid().rect_of(OPEN);
    let inside = |found: &[Planted], margin: f64| {
        found.iter().all(|tree| {
            let at = tree.at;
            at.x() >= lot.position.x() + margin
                && at.x() <= lot.end().x() - margin
                && at.y() >= lot.position.y() + margin
                && at.y() <= lot.end().y() - margin
        })
    };
    let now = CityNow { map, today: &today };
    let fenced = planted(now, BLOCK, BlockPurpose::Forest, &tree_sizes());
    assert!(!fenced.is_empty());
    assert!(inside(&fenced, 16.0 + 24.0));
    // Over enough seeds, an open lot's trees come nearer to its edge than that.
    let near = (0..40).any(|seed| {
        let mut draft = a_lot(OPEN, |_| {});
        draft.generated_from(seed);
        let found = trees(&draft, BlockPurpose::Forest);
        !inside(&found, 16.0 + 24.0) && inside(&found, 16.0)
    });
    assert!(near);
}

/// Each tree asked for has several tries, so that a lot most of whose ground is road still gets all of them.
#[test]
fn a_lot_mostly_under_road_still_gets_its_trees() {
    let text = r#"{"pictures": {"props/tree_a": [4, 6, 0, 0, 4, 6],
        "props/tree_b": [4, 8, 0, 0, 4, 8]}, "figures": {}}"#;
    let small = PictureSizes::read(&Json::parse(text).expect("JSON")).expect("a whole table");
    let mut draft = a_lot(OPEN, |_| {});
    // Two thirds of it: four tries in ten find calm ground.
    draft.fill_rect(CellRect::new(20, 20, 18, 26), TileType::Road);
    for seed in 0..5 {
        draft.generated_from(seed);
        let found = planted(draft.so_far(), BLOCK, BlockPurpose::QuietSquare, &small);
        let court = planted(draft.so_far(), BLOCK, BlockPurpose::Forest, &small);
        let block = draft.laid().lattice().block_size();
        let lots = f64::from(OPEN.size.x * OPEN.size.y) / f64::from(block.x * block.y);
        assert_eq!(
            found.len(),
            (4.0 * lots.max(1.0)).round() as usize,
            "seed {seed}"
        );
        assert_eq!(
            court.len(),
            (22.0 * lots.max(1.0)).round() as usize,
            "seed {seed}"
        );
    }
}
