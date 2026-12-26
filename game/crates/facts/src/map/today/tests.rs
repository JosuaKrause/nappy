//! The day's ground on hand-drawn maps: which used calm areas are shut, the fence round one, the streets closed,
//! what stands on the ground, and the sweeps over it.

use super::drawn::{game_lattice, houses, streets};
use super::*;
use base::Vec2;

const A: Cell = Cell::new(0, 0);
const B: Cell = Cell::new(1, 0);
const C: Cell = Cell::new(2, 0);

/// A strip of sidewalk above the blocks of the first row, the home at its west end, and a park filling each of the
/// blocks named in `calm`. The strip stops before the third block unless `third_joined`, which leaves that park
/// walled in by buildings.
fn parks(calm: &[Cell], third_joined: bool) -> CityMap {
    let lattice = game_lattice();
    let mut draft = houses(&lattice);
    let third = lattice.block_rect(C);
    let top = lattice.block_rect(A).position.y;
    let width = if third_joined {
        third.end().x
    } else {
        third.position.x - 4
    };
    draft.fill_rect(CellRect::new(0, top - 3, width, 3), TileType::Sidewalk);
    for block in [A, B, C] {
        draft.fill_rect(lattice.block_rect(block), TileType::Park);
    }
    for &block in calm {
        draft.plan_block(block, BlockPlan::of(BlockPurpose::Park));
        let mut layout = BlockLayout::new();
        layout.carve_open_ground(lattice.block_rect(block));
        draft.carve_block(block, layout);
    }
    let home = CellRect::new(0, top - 4, 1, 1);
    draft.lay_home(home);
    draft.set_tile(home.position, TileType::Home);
    draft.finish()
}

fn wishes(spent: &[Cell], act: i64, fenced: Option<(Cell, i64)>) -> DawnWishes {
    DawnWishes {
        spent_calm: spent.to_vec(),
        fenced,
        act,
        day: act * 3,
    }
}

fn dawn(map: &CityMap, wishes: &DawnWishes) -> (Today, Vec<String>) {
    let mut today = Today::new(map);
    let mut trace = RunTrace::new();
    today.repaint(map, &CityState::new(), wishes, &mut trace);
    let lines = trace.take();
    assert!(lines.iter().all(|line| line.kind == "plan"));
    (today, lines.into_iter().map(|line| line.text).collect())
}

#[test]
fn with_two_calm_areas_neither_can_be_shut() {
    let map = parks(&[A, B], true);
    let (today, lines) = dawn(&map, &wishes(&[A], 1, None));
    assert!(today.shut_calm().is_empty());
    assert_eq!(
        lines,
        ["the calm area she used at (0,0) stays open: shutting it would leave fewer than 2 open"]
    );
}

#[test]
fn with_three_reachable_areas_the_one_she_used_is_shut() {
    let map = parks(&[A, B, C], true);
    let (today, lines) = dawn(&map, &wishes(&[A], 1, None));
    assert_eq!(today.shut_calm(), [A]);
    assert_eq!(lines, ["the calm area she used at (0,0) is shut today"]);
    let inside = map.calm_area_rect(A).center();
    assert!(today.is_shut(inside) && !today.is_closed(inside));
    assert_eq!(today.day(), 3);
}

#[test]
fn an_area_that_leaves_one_reachable_stays_open() {
    let map = parks(&[A, B, C], false);
    let (today, _) = dawn(&map, &wishes(&[A], 1, None));
    assert!(today.shut_calm().is_empty());
}

#[test]
fn a_park_that_is_the_only_way_on_stays_open() {
    let lattice = game_lattice();
    let walled = parks(&[A, B, C], false);
    let second = lattice.block_rect(B);
    let third = lattice.block_rect(C);
    let top = lattice.block_rect(A).position.y;
    // A stretch of sidewalk beyond the second park, reached from the doorstep only across it.
    let beyond = CellRect::new(
        second.end().x - 2,
        top - 3,
        third.end().x - second.end().x + 2,
        3,
    );
    let map = {
        let mut draft =
            CityDraft::of_facts(walled.facts().clone(), &lattice, lattice.ground_rule());
        // The strip above the second park is gone, so what lies beyond it hangs on the park.
        draft.fill_rect(
            CellRect::new(second.position.x + 2, top - 3, second.size.x - 4, 3),
            TileType::Building,
        );
        draft.fill_rect(beyond, TileType::Sidewalk);
        draft.finish()
    };
    let (today, lines) = dawn(&map, &wishes(&[B], 1, None));
    assert!(today.shut_calm().is_empty());
    assert_eq!(lines.len(), 1);
    assert!(lines[0].contains("would cut"), "{lines:?}");
}

#[test]
fn of_two_used_areas_only_the_first_is_shut() {
    let map = parks(&[A, B, C], true);
    let (today, _) = dawn(&map, &wishes(&[A, B], 1, None));
    assert_eq!(today.shut_calm(), [A]);
}

#[test]
fn from_act_three_the_first_shut_area_is_fenced_and_stays_fenced_for_that_act() {
    let map = parks(&[A, B, C], true);
    let inside = map.calm_area_rect(A).center();
    let (today, _) = dawn(&map, &wishes(&[A], 2, None));
    assert_eq!(today.fenced_park_block(), None);
    let (today, _) = dawn(&map, &wishes(&[A], 3, None));
    assert_eq!(today.fenced_park_block(), Some(A));
    assert_eq!(today.fenced_park_act(), 3);
    assert!(today.is_in_the_fenced_park(inside) && today.is_closed(inside));
    assert_eq!(today.calm_blocks_now(), [B, C]);
    let (today, _) = dawn(&map, &wishes(&[], 3, Some((A, 3))));
    assert_eq!(today.shut_calm(), [A]);
    assert!(today.is_closed(inside));
    let (today, _) = dawn(&map, &wishes(&[], 4, Some((A, 3))));
    assert!(today.shut_calm().is_empty() && today.fenced_park_block().is_none());
    assert_eq!(today.calm_blocks_now(), [A, B, C]);
}

#[test]
fn a_park_fenced_by_hand_is_closed_and_no_longer_calm() {
    let map = parks(&[A, B, C], true);
    let (mut today, _) = dawn(&map, &wishes(&[], 1, None));
    let version = today.record_version();
    today.fence_the_park(&map, B, 1);
    let inside = map.calm_area_rect(B).center();
    assert!(today.is_closed(inside) && today.is_shut(inside));
    assert_eq!(today.calm_blocks_now(), [A, C]);
    assert_eq!(today.fenced_park_block(), Some(B));
    assert!(today.record_version() > version);
}

#[test]
fn the_calm_summary_counts_the_blocks_by_what_they_are() {
    let map = parks(&[A, B, C], true);
    let (today, _) = dawn(&map, &wishes(&[], 1, None));
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert_eq!(now.calm_summary(&CityState::new()), "3 park");
    let none = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &none,
    };
    assert_eq!(now.calm_summary(&CityState::new()), "none");
}

#[test]
fn the_calm_areas_of_today_are_each_entered_from_the_street_beside_them() {
    let map = streets_with_a_park();
    let (today, _) = dawn(&map, &wishes(&[], 1, None));
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let areas = now.calm_areas();
    assert_eq!(areas.len(), 1);
    assert_eq!(areas[0].block, Cell::new(3, 3));
    assert_eq!(areas[0].rect, map.calm_area_rect(Cell::new(3, 3)));
    assert_eq!(areas[0].access.len(), 4);
}

fn streets_with_a_park() -> CityMap {
    let lattice = game_lattice();
    let mut draft = streets(&lattice);
    let block = Cell::new(3, 3);
    draft.plan_block(block, BlockPlan::of(BlockPurpose::Park));
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(lattice.block_rect(block));
    draft.carve_block(block, layout);
    draft.repaint();
    draft.finish()
}

/// The streets with her home notched into the block (0, 0), so that a flood from the doorstep has somewhere to start.
fn streets_with_a_home(mut change: impl FnMut(&mut CityDraft)) -> CityMap {
    let lattice = game_lattice();
    let mut draft = streets(&lattice);
    let block = lattice.block_rect(A);
    let home = CellRect::new(block.position.x + 2, block.end().y - 2, 2, 2);
    draft.lay_home(home);
    draft.fill_rect(home, TileType::Home);
    change(&mut draft);
    draft.finish()
}

#[test]
fn a_closed_street_is_shut_from_mouth_to_mouth() {
    let map = streets_with_a_home(|_| {});
    let segment = Segment::new(&game_lattice(), Cell::new(4, 4), true);
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, segment);
    let mut today = Today::new(&map);
    today.close_streets(&map, std::slice::from_ref(&closure), &[]);
    let ground = closure.tiles(&map);
    assert!(ground.iter().all(|&tile| today.is_closed(tile)));
    assert_eq!(today.closed_tile_set().len(), ground.len());
    today.close_streets(&map, &[], &[]);
    assert!(today.closed_tile_set().is_empty());
}

#[test]
fn a_way_in_from_an_alley_keeps_the_middle_of_a_closed_street_open() {
    let segment = Segment::new(&game_lattice(), Cell::new(4, 4), true);
    let ground = segment.tile_rect();
    // An alley up through the block above, from the street above to this one.
    let above = game_lattice().block_rect(Cell::new(4, 3));
    let map = streets_with_a_home(|draft| {
        let column = CellRect::new(ground.center().x, above.position.y, 2, above.size.y);
        draft.fill_rect(column, TileType::Alley);
    });
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, segment);
    let mut today = Today::new(&map);
    today.close_streets(&map, std::slice::from_ref(&closure), &[]);
    let mouths: Vec<Cell> = closure
        .mouth_rects()
        .into_iter()
        .flat_map(|mouth| map.rect_tiles(mouth))
        .collect();
    assert_eq!(today.closed_tile_set().len(), mouths.len());
    assert!(mouths.iter().all(|&tile| today.is_closed(tile)));
}

#[test]
fn a_dug_up_road_is_barrier_as_well() {
    let segment = Segment::new(&game_lattice(), Cell::new(4, 4), true);
    let map = streets_with_a_home(|_| {});
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, segment);
    let road = RoadDugUp::new(
        rows::street_filling::roadworks(false),
        Vec2::ZERO,
        &[Cell::new(1, 1)],
    );
    let mut today = Today::new(&map);
    today.close_streets(&map, std::slice::from_ref(&closure), &[road]);
    assert_eq!(today.closed_tile_set().len(), closure.tiles(&map).len());
}

#[test]
fn a_held_street_is_held_at_its_tiles_until_the_day_lets_go() {
    let map = streets_with_a_park();
    let segment = Segment::new(&game_lattice(), Cell::new(4, 4), true);
    let tile = segment.tile_rect().center();
    let mut today = Today::new(&map);
    let version = today.record_version();
    today.hold_segment(segment.key(), HeldFor::Door);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert!(now.is_held_at(tile) && !now.is_barred_at(tile));
    today.hold_segment(segment.key(), HeldFor::Wall);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert!(now.is_barred_at(tile));
    assert!(!now.is_held_at(Cell::new(0, 0)));
    today.clear_day_holds();
    assert_eq!(today.held_streets().size(), 0);
    assert_eq!(today.record_version(), version + 3);
}

#[test]
fn a_soft_seal_and_an_emptied_tree_pit_last_until_they_are_cleared_or_replaced() {
    let map = streets_with_a_park();
    let tile = Cell::new(3, 4);
    let mut today = Today::new(&map);
    today.seal_soft_tile(tile);
    assert!(today.soft_sealed_tiles().has(&tile));
    today.clear_day_soft_seals();
    assert!(today.soft_sealed_tiles().is_empty());
    today.set_closure_tree_pits(&[tile]);
    today.set_seal_tree_pits(&[Cell::new(5, 5)]);
    assert!(today.is_tree_pit_emptied(tile) && today.is_tree_pit_emptied(Cell::new(5, 5)));
    today.set_closure_tree_pits(&[]);
    assert!(!today.is_tree_pit_emptied(tile) && today.is_tree_pit_emptied(Cell::new(5, 5)));
}

#[test]
fn a_body_is_stood_and_given_back() {
    let map = streets_with_a_park();
    let tile = Cell::new(1, 1);
    let owner = BodyOwner::Garbage(0);
    let mut today = Today::new(&map);
    today.obstruct_tiles(owner, &[tile], false);
    assert!(today.blocked().todays_body_tiles().has(&tile));
    today.release_obstruction(owner);
    assert!(!today.blocked().todays_body_tiles().has(&tile));
    today.obstruct_tiles(owner, &[tile], false);
    today.clear_day_obstructions();
    assert!(today.blocked().todays_body_tiles().is_empty());
}

#[test]
fn a_body_given_with_its_lanes_is_stood_and_a_walled_alley_is_its_rect() {
    let map = streets_with_a_park();
    let tile = Cell::new(1, 1);
    let owner = BodyOwner::Garbage(1);
    let mut today = Today::new(&map);
    let shut = ShutLanes::under(map.lattice(), &[tile]);
    today.obstruct_body(owner, &[tile], &shut);
    assert!(today.blocked().todays_body_tiles().has(&tile));
    today.release_obstruction(owner);
    assert!(!today.blocked().todays_body_tiles().has(&tile));
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let alleys = [CellRect::new(4, 4, 2, 8)];
    assert!(now.is_in_walled_alley(Cell::new(5, 11), &alleys));
    assert!(!now.is_in_walled_alley(Cell::new(6, 11), &alleys));
}

#[test]
fn a_route_search_is_handed_the_absent_streets_with_todays_closed_ones() {
    let lattice = game_lattice();
    let absent = Segment::new(&lattice, Cell::new(3, 3), true).key();
    let closed = Segment::new(&lattice, Cell::new(5, 2), false).key();
    let mut draft = houses(&lattice);
    draft.mark_street_absent(absent);
    let now = draft.so_far();
    let none = now.blocked_segments(&StreetSet::new());
    assert_eq!(none.iter().copied().collect::<Vec<_>>(), [absent]);
    let shut: StreetSet = [closed].into_iter().collect();
    let both = now.blocked_segments(&shut);
    assert_eq!(both.iter().copied().collect::<Vec<_>>(), [absent, closed]);
}

/// Sidewalk along two rows and one column joining them, a park off each end and one walled off by buildings, home at
/// the west end of the upper row.
fn sweep_map() -> CityDraft {
    let lattice = game_lattice();
    let mut draft = houses(&lattice);
    draft.fill_rect(CellRect::new(0, 2, 30, 1), TileType::Sidewalk);
    draft.fill_rect(CellRect::new(0, 6, 30, 1), TileType::Sidewalk);
    draft.fill_rect(CellRect::new(3, 2, 1, 5), TileType::Sidewalk);
    for park in [NEAR_PARK, FAR_PARK, WALLED_PARK] {
        draft.fill_rect(park, TileType::Park);
    }
    draft.lay_home(CellRect::new(0, 1, 1, 1));
    draft
}

const NEAR_PARK: CellRect = CellRect::new(4, 3, 3, 3);
const FAR_PARK: CellRect = CellRect::new(22, 3, 3, 3);
const WALLED_PARK: CellRect = CellRect::new(12, 8, 3, 3);

#[test]
fn a_sweep_reached_calm_outside_a_rect_answers_as_asking_each_calm_tile() {
    let draft = sweep_map();
    let now = draft.so_far();
    let map = now.map;
    let start = map.grid().tile_at(map.doorstep_world_position());
    let field = now.walk_field(start, &CellSet::new());
    assert!(!map.reaches(&field, WALLED_PARK.position));
    assert!(map.reaches(&field, NEAR_PARK.position) && map.reaches(&field, FAR_PARK.position));
    let whole = CellRect::new(0, 0, 40, 20);
    for besides in [
        CellRect::default(),
        NEAR_PARK,
        FAR_PARK,
        WALLED_PARK,
        whole,
        CellRect::new(5, 2, 20, 2),
        NEAR_PARK.merge(FAR_PARK),
    ] {
        let asked = now
            .calm_tiles()
            .into_iter()
            .any(|tile| !besides.has_cell(tile) && map.reaches(&field, tile));
        assert_eq!(
            now.reaches_calm_outside(&field, besides),
            asked,
            "{besides:?}"
        );
    }
    assert!(!now.reaches_calm_outside(&field, NEAR_PARK.merge(FAR_PARK)));
    assert!(now.reaches_calm_outside(&field, NEAR_PARK));
}

#[test]
fn a_blocked_tile_is_walked_round_and_never_into() {
    let draft = sweep_map();
    let now = draft.so_far();
    let blocked: CellSet = [Cell::new(3, 4)].into_iter().collect();
    let field = now.walk_field(Cell::new(0, 2), &blocked);
    let map = now.map;
    let open = now.walk_field(Cell::new(0, 2), &CellSet::new());
    assert!(!map.reaches(&field, Cell::new(3, 4)));
    // Round the blocked tile through the park beside the column.
    assert_eq!(map.distance_at(&open, Cell::new(3, 6)), 7);
    assert_eq!(map.distance_at(&field, Cell::new(3, 6)), 9);
}

#[test]
fn a_scene_shows_its_window_as_alley_outside_and_its_stretch_as_void() {
    let mut draft = sweep_map();
    let outside = Cell::new(20, 2);
    draft.lay_a_scene(AuthoredScene {
        window: CellRect::new(0, 0, 10, 10),
        has_exterior: true,
        ..AuthoredScene::default()
    });
    let now = draft.so_far();
    assert_eq!(now.tile_at(outside), TileType::Alley);
    assert_eq!(now.tile_at(Cell::new(0, 2)), TileType::Sidewalk);
    assert_eq!(
        now.today.tiles_of_type(TileType::Alley).first(),
        Some(&Cell::new(10, 0))
    );
    let mut stretch = Stretch::default();
    stretch.tiles.insert(Cell::new(0, 2), TileType::Sidewalk);
    draft.lay_a_scene(AuthoredScene {
        stretch: Some(stretch),
        ..AuthoredScene::default()
    });
    let now = draft.so_far();
    assert_eq!(now.tile_at(outside), TileType::Building);
    assert!(now.is_cut_off(outside));
    assert!(!now.is_cut_off(Cell::new(0, 2)) && !now.is_cut_off(Cell::new(1, 5)));
    let size = now.map.size_in_tiles();
    let types = now.today.tile_types();
    assert_eq!(types[(2 * size.x + 20) as usize], TileType::Building as u8);
}
