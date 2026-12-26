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
    assert_eq!(city.so_far().tile_at(lot.position), TileType::Building);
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

#[test]
fn a_row_longer_than_the_first_is_refused_too() {
    let long = CityDraft::drawn(&lattice(), &["..", "..."]);
    assert!(long.is_err_and(|why| why.contains("row 1")));
}

#[test]
fn her_notch_is_every_tile_drawn_as_home() {
    let city = CityDraft::drawn(&lattice(), &["#HH#", "#HH#"]).expect("it is well drawn");
    assert_eq!(city.laid().home_tile_rect(), CellRect::new(1, 0, 2, 2));
}

/// Whether a writer adds to what is there, replaces it or takes back from it, asked by the question its reader asks.
#[test]
fn a_writer_adds_replaces_or_takes_back() {
    let lattice = lattice();
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    let (one, two) = (CellRect::new(1, 1, 2, 2), CellRect::new(5, 1, 2, 2));
    city.add_building_lot(one);
    city.add_building_lots(&[two]);
    assert_eq!(city.laid().building_lots(), [one, two]);
    assert_eq!(city.laid().lot_at(two.position), two);
    city.set_building_lots(&[two]);
    assert_eq!(city.laid().building_lots(), [two]);
    city.add_front_yard(one);
    city.add_courtyard(two);
    city.add_square(one);
    city.add_alley(two);
    city.add_big_building(one);
    city.add_big_building(two);
    city.drop_last_big_building();
    let map = city.laid();
    assert_eq!(map.front_yard_lots(), [one]);
    assert_eq!(map.courtyard_lots(), [two]);
    assert_eq!(map.square_lots(), [one]);
    assert_eq!(map.alley_lots(), [two]);
    assert_eq!(map.big_building_pairs(), [one]);
    let span = PrecinctSpan {
        runs_up: true,
        corridor: 1,
        from_block: 0,
        to_block: 1,
    };
    city.add_precinct(span);
    assert_eq!(city.laid().precinct_stretches(), [span]);
    city.clear_precincts();
    assert!(city.laid().precinct_stretches().is_empty());
    let street = Segment::new(&lattice, Cell::ONE, true).key();
    city.record_built_over(street, one);
    assert!(city.laid().is_hard_blocker(street));
    assert_eq!(city.laid().streets_built_over().get(&street), Some(&one));
    city.forget_built_over(street);
    assert!(!city.laid().is_hard_blocker(street));
    let all = city.laid().street_segments().len();
    city.mark_street_absent(street);
    assert_eq!(city.laid().street_segments().len(), all - 1);
    city.restore_street(street);
    assert_eq!(city.laid().street_segments().len(), all);
}

#[test]
fn what_is_recorded_of_a_city_is_answered() {
    let lattice = lattice();
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    city.generated_from(31);
    city.record_home_block(Cell::new(2, 3));
    city.lay_home(CellRect::new(4, 5, 2, 2));
    city.record_calm_regions(&[true, false]);
    city.note_diagnostic("no room for it");
    city.record_zone(Cell::ONE, CellRect::new(1, 1, 2, 2));
    city.plan_block(Cell::ONE, BlockPlan::of(BlockPurpose::Park));
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(CellRect::new(30, 30, 2, 2));
    city.carve_block(Cell::ONE, layout);
    city.lay_tutorial(TutorialGround::for_city(1, 31, Cell::new(2, 3), &lattice));
    let map = city.laid();
    assert_eq!(map.city_seed(), 31);
    assert_eq!(map.home_block_coordinate(), Cell::new(2, 3));
    assert_eq!(map.home_tile(), Cell::new(4, 5));
    assert_eq!(map.region_has_calm(), [true, false]);
    assert_eq!(map.diagnostics(), ["no room for it"]);
    assert_eq!(map.zone_anchors(), [Cell::ONE]);
    assert_eq!(map.zone_footprint(Cell::ONE), CellRect::new(1, 1, 2, 2));
    assert_eq!(map.blocks_with_plans(), [Cell::ONE]);
    assert!(map.has_plan_for(Cell::ONE) && !map.has_plan_for(Cell::new(2, 1)));
    assert_eq!(map.blocks_with_layouts(), [Cell::ONE]);
    assert_eq!(map.plans_by_block().len(), 1);
    assert!(map.tutorial_ground().is_some());
    let house_rows = lattice.sizes().house_rows();
    assert_eq!(map.least_building_rows(), house_rows);
}

/// The paths of a park are drawn from the city's seed, so a seed recorded after they were asked for draws them again.
#[test]
fn a_new_seed_lays_the_parks_again() {
    let paths = |city: &CityDraft| {
        let park = city.laid().park_layout(Cell::ONE).expect("a park");
        (park.way_in(), park.paths().meets())
    };
    let (mut fresh, _) = with_a_park(BlockPurpose::Park);
    fresh.generated_from(5);
    let (mut asked_before, _) = with_a_park(BlockPurpose::Park);
    let before = paths(&asked_before);
    asked_before.generated_from(5);
    assert_eq!(paths(&asked_before), paths(&fresh));
    assert_ne!(paths(&fresh), before);
}

#[test]
fn a_block_planned_anew_is_asked_of_its_new_plan() {
    let (mut city, _) = with_a_park(BlockPurpose::Forest);
    city.repaint();
    assert_eq!(city.so_far().today.calm_blocks_now(), [Cell::ONE]);
    city.plan_block(Cell::ONE, BlockPlan::of(BlockPurpose::Civic));
    assert!(city.so_far().today.calm_blocks_now().is_empty());
}

/// An authored scene may bring the ground its own dawn painted.
#[test]
fn a_scenes_painted_ground_takes_the_place_of_the_laid() {
    let mut city = paved();
    let dawn_tiles = vec![TileType::Road as u8; 24];
    city.lay_a_scene(AuthoredScene {
        window: CellRect::new(0, 0, 6, 4),
        dawn_tiles,
        ..AuthoredScene::default()
    });
    assert_eq!(city.laid().laid_tile(Cell::new(5, 3)), TileType::Road);
}

/// A chalk mark is chosen by the alleys' lots, so a lot recorded after the marks were asked for chooses them again.
#[test]
fn a_new_alley_chooses_the_chalk_marks_again() {
    let rows = ["######", ".aaaa.", "######"];
    let drawn = || CityDraft::drawn(&lattice(), &rows).expect("it is well drawn");
    let marks = |city: &CityDraft| city.laid().chalk_marks().tiles().to_vec();
    let lot = CellRect::new(1, 1, 2, 1);
    let mut asked = drawn();
    let before = marks(&asked);
    asked.add_alley(lot);
    let mut fresh = drawn();
    fresh.add_alley(lot);
    assert_eq!(marks(&asked), marks(&fresh));
    assert_ne!(marks(&fresh), before);
}

/// Painting writes the ground, not what a scene shows of it: under a window and under a stretch it is there as before.
#[test]
fn painting_a_city_keeps_the_ground_a_scene_does_not_show() {
    let window = AuthoredScene {
        window: CellRect::new(1, 1, 1, 1),
        has_exterior: true,
        ..AuthoredScene::default()
    };
    let stretch = AuthoredScene {
        stretch: Some(Stretch {
            tiles: [(Cell::ONE, TileType::Road)].into_iter().collect(),
            ..Stretch::default()
        }),
        ..AuthoredScene::default()
    };
    for scene in [window, stretch] {
        let mut city = paved();
        city.lay_a_scene(scene);
        let before = city.laid().laid_tiles().to_vec();
        assert!(
            before
                .iter()
                .filter(|byte| **byte == TileType::Sidewalk as u8)
                .count()
                >= 23
        );
        city.repaint();
        assert_eq!(city.laid().laid_tiles(), before);
        let whole = city.finish().whole_city();
        assert_eq!(whole.laid_tile(Cell::new(4, 3)), TileType::Sidewalk);
    }
}

/// The ground a scene's dawn painted is put back at each repaint, with the stretch that was laid over it.
#[test]
fn a_repaint_puts_a_scenes_own_ground_back() {
    let mut city = paved();
    let on_the_stretch = Cell::new(2, 1);
    city.lay_a_scene(AuthoredScene {
        dawn_tiles: vec![TileType::Road as u8; 24],
        stretch: Some(Stretch {
            tiles: [(on_the_stretch, TileType::Crossing)].into_iter().collect(),
            ..Stretch::default()
        }),
        ..AuthoredScene::default()
    });
    city.set_tile(Cell::ZERO, TileType::Park);
    city.repaint();
    let whole = city.finish().whole_city();
    assert_eq!(whole.laid_tile(Cell::ZERO), TileType::Road);
    assert_eq!(whole.laid_tile(on_the_stretch), TileType::Crossing);
}

#[test]
fn a_scene_walks_no_tutorial() {
    let mut city = paved();
    city.lay_tutorial(TutorialGround::for_city(1, 31, Cell::new(2, 3), &lattice()));
    city.lay_a_scene(AuthoredScene::default());
    assert!(city.laid().tutorial_ground().is_none());
}
