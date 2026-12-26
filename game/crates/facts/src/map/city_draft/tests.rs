//! A city while it is made: what it answers is never from before a write.

use super::*;

fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

#[test]
fn a_drawn_map_is_what_its_letters_say() {
    let rows = ["#.=x,:s", "caHfq~|"];
    let city = CityDraft::drawn(&lattice(), &rows).expect("it is well drawn");
    let map = city.laid();
    assert_eq!(map.size_in_tiles(), Cell::new(7, 2));
    let kinds: Vec<TileType> = CellRect::new(0, 0, 7, 2)
        .cells()
        .map(|tile| map.laid_tile(tile))
        .collect();
    let first = [
        TileType::Building,
        TileType::Sidewalk,
        TileType::Road,
        TileType::Crossing,
        TileType::Park,
        TileType::Playground,
        TileType::Square,
    ];
    let second = [
        TileType::Courtyard,
        TileType::Alley,
        TileType::Home,
        TileType::Forest,
        TileType::QuietSquare,
        TileType::Spoiled,
        TileType::Sidewalk,
    ];
    assert_eq!(kinds, [first, second].concat());
    assert_eq!(map.home_tile_rect(), CellRect::new(2, 1, 1, 1));
}

#[test]
fn a_map_drawn_badly_names_the_row() {
    let unknown = CityDraft::drawn(&lattice(), &["..", ".?"]);
    assert!(unknown.is_err_and(|why| why.contains("row 1") && why.contains('?')));
    let short = CityDraft::drawn(&lattice(), &["..", "."]);
    assert!(short.is_err_and(|why| why.contains("row 1")));
}

/// A block with a park on it, planned and carved.
fn with_a_park(purpose: BlockPurpose) -> (CityDraft, CellRect) {
    let lattice = lattice();
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    let lot = lattice.block_rect(Cell::ONE);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(lot);
    city.carve_block(Cell::ONE, layout);
    city.plan_block(Cell::ONE, BlockPlan::of(purpose));
    (city, lot)
}

#[test]
fn the_day_a_draft_answers_with_sees_every_write() {
    let (mut city, lot) = with_a_park(BlockPurpose::Forest);
    let tile = lot.position;
    assert_eq!(city.so_far().tile_at(tile), TileType::Building);
    city.repaint();
    assert_eq!(city.so_far().tile_at(tile), TileType::Forest);
    assert_eq!(city.so_far().today.calm_blocks_now(), [Cell::ONE]);
    city.set_tile(tile, TileType::Road);
    assert_eq!(city.so_far().tile_at(tile), TileType::Road);
    let is_calm_still = city.so_far().today.calm_blocks_now() == [Cell::ONE];
    assert!(is_calm_still, "a tile written later does not lose the calm");
}

#[test]
fn a_snapshot_puts_the_ground_back() {
    let (mut city, lot) = with_a_park(BlockPurpose::Park);
    city.repaint();
    let kept = city.tiles_snapshot();
    city.fill_rect(lot, TileType::Building);
    assert!(!city.laid().is_walkable(lot.position));
    city.restore_tiles(&kept);
    assert!(city.laid().is_walkable(lot.position));
    assert_eq!(city.so_far().tile_at(lot.position), TileType::Park);
}

/// She walks round a statue as she walks round a post.
#[test]
fn the_footing_of_a_statue_stands_among_the_posts() {
    let (mut city, lot) = with_a_park(BlockPurpose::QuietSquare);
    let footing = CellRect::at(lot.position + Cell::new(3, 3), Cell::new(2, 1));
    let mut layout = city
        .laid()
        .layout_of(Cell::ONE)
        .expect("it is carved")
        .copy();
    layout.carve_monument(footing, Monument::Statue);
    city.carve_block(Cell::ONE, layout);
    city.repaint();
    assert!(city.laid().is_walkable(footing.position));
    city.index_posts();
    let posts: Vec<Cell> = city.laid().post_tiles().iter().copied().collect();
    assert_eq!(posts, footing.cells().collect::<Vec<_>>());
    assert!(!city.laid().is_walkable(footing.position));
}

/// The generator asks where a park's playground lies and then carves it there: that must not lay the paths anew, along
/// the playground as if somebody had put it there.
#[test]
fn a_park_keeps_its_paths_when_its_own_playground_is_carved() {
    for seed in 0..20 {
        let (mut city, _) = with_a_park(BlockPurpose::Park);
        city.generated_from(seed);
        let before = city.laid().park_layout(Cell::ONE).expect("a park").clone();
        assert!(before.playground().has_area());
        let mut layout = city
            .laid()
            .layout_of(Cell::ONE)
            .expect("it is carved")
            .copy();
        layout.carve_playground(before.playground());
        city.carve_block(Cell::ONE, layout);
        let after = city.laid().park_layout(Cell::ONE).expect("a park");
        assert_eq!(after.way_in(), before.way_in());
        assert_eq!(after.paths().meets(), before.paths().meets());
        assert_eq!(after.middle(), before.middle());
    }
}

#[test]
fn a_playground_put_elsewhere_stays_where_it_was_put() {
    let (mut city, lot) = with_a_park(BlockPurpose::Park);
    let mut layout = city
        .laid()
        .layout_of(Cell::ONE)
        .expect("it is carved")
        .copy();
    let put = CellRect::at(lot.position, Cell::new(3, 3));
    layout.carve_playground(put);
    city.carve_block(Cell::ONE, layout);
    let park = city.laid().park_layout(Cell::ONE).expect("a park");
    assert_eq!(park.playground(), put);
}

/// Six tiles across and four down of sidewalk.
fn paved() -> CityDraft {
    CityDraft::drawn(&lattice(), &["......"; 4]).expect("it is well drawn")
}

#[test]
fn outside_a_scenes_window_the_ground_is_an_alley_nobody_drives_down() {
    let mut city = paved();
    city.lay_a_scene(AuthoredScene {
        window: CellRect::new(1, 1, 3, 2),
        has_exterior: true,
        ..AuthoredScene::default()
    });
    let map = city.finish();
    let (inside, outside, beyond) = (Cell::new(1, 1), Cell::new(0, 0), Cell::new(-5, 0));
    assert!(map.is_street(inside));
    assert!(!map.is_street(outside) && map.is_walkable(outside) && map.is_walkable(beyond));
    assert_eq!(map.laid_tile(outside), TileType::Alley);
}

#[test]
fn outside_a_scenes_stretch_there_is_nothing_to_stand_on() {
    let mut city = paved();
    let (road, outside) = (Cell::new(2, 1), Cell::new(3, 1));
    let stretch = Stretch {
        tiles: [(road, TileType::Road)].into_iter().collect(),
        ..Stretch::default()
    };
    city.lay_a_scene(AuthoredScene {
        stretch: Some(stretch),
        ..AuthoredScene::default()
    });
    let map = city.finish();
    assert!(map.has_stretch() && map.in_stretch(road) && !map.in_stretch(outside));
    assert_eq!(map.laid_tile(road), TileType::Road);
    assert!(!map.is_walkable(outside) && !map.is_open_to_sight(3, 1));
    assert!(!map.ground_lets(outside, Mover::GROUND));
}
