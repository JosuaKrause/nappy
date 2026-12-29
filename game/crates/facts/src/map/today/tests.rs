//! The day's ground on hand-drawn maps: which used calm areas are shut, the fence round one, the streets closed,
//! what stands on the ground, and the sweeps over it.

use super::drawn::{game_lattice, houses, streets};
use super::*;
use crate::Monument;
use crate::map::marks_and_lights::ChalkMarks;
use base::{BlockCause, Vec2};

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

/// A statue is walked round and never past: across the only way in, it leaves the whole closed street shut.
#[test]
fn a_statue_across_the_way_in_leaves_the_closed_street_shut_from_mouth_to_mouth() {
    let segment = Segment::new(&game_lattice(), Cell::new(4, 4), true);
    let ground = segment.tile_rect();
    let above = game_lattice().block_rect(Cell::new(4, 3));
    let map = streets_with_a_home(|draft| {
        let column = CellRect::new(ground.center().x, above.position.y, 2, above.size.y);
        draft.fill_rect(column, TileType::Alley);
        let footing = CellRect::new(column.position.x, column.center().y, 2, 1);
        let mut layout = BlockLayout::new();
        layout.carve_monument(footing, Monument::Statue);
        draft.carve_block(Cell::new(4, 3), layout);
        draft.index_posts();
    });
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, segment);
    let mut today = Today::new(&map);
    today.close_streets(&map, std::slice::from_ref(&closure), &[]);
    assert_eq!(today.closed_tile_set().len(), closure.tiles(&map).len());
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
        now.tiles_of_type(TileType::Alley).first(),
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
    let types = now.tile_types();
    assert_eq!(types[(2 * size.x + 20) as usize], TileType::Building as u8);
}

/// Three parks in a row that are all reached, with `change` made to the draft after them.
fn three_parks_and(change: impl FnOnce(&mut CityDraft)) -> CityMap {
    let lattice = game_lattice();
    let parks = parks(&[A, B, C], true);
    let mut draft = CityDraft::of_facts(parks.facts().clone(), &lattice, lattice.ground_rule());
    change(&mut draft);
    draft.finish()
}

/// A plan of `purpose` for `block`, its whole ground open, with what `carve` cuts into it.
fn carved(
    draft: &mut CityDraft,
    block: Cell,
    purpose: BlockPurpose,
    carve: impl FnOnce(&mut BlockLayout),
) {
    draft.plan_block(block, BlockPlan::of(purpose));
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(game_lattice().block_rect(block));
    carve(&mut layout);
    draft.carve_block(block, layout);
}

fn corner_of(block: Cell, size: i32) -> CellRect {
    CellRect::at(
        game_lattice().block_rect(block).position,
        Cell::new(size, size),
    )
}

#[test]
fn a_playground_is_painted_and_listed_only_where_the_block_is_a_park_today() {
    let playground = corner_of(A, 3);
    let other = corner_of(B, 3);
    let map = three_parks_and(|draft| {
        carved(draft, A, BlockPurpose::Park, |layout| {
            layout.carve_playground(playground);
        });
        carved(draft, B, BlockPurpose::Forest, |layout| {
            layout.carve_playground(other);
        });
    });
    let (mut today, _) = dawn(&map, &wishes(&[], 1, None));
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert_eq!(now.tile_at(playground.position), TileType::Playground);
    assert_eq!(now.tile_at(other.position), TileType::Forest);
    assert_eq!(today.playground_rects(), [playground]);
    today.recompute_calm(&map, &CityState::new());
    assert_eq!(today.playground_rects(), [playground]);
    let (today, _) = dawn(&map, &wishes(&[], 3, Some((A, 3))));
    assert!(today.playground_rects().is_empty());
}

#[test]
fn an_alley_is_painted_over_the_square_it_crosses() {
    let square = corner_of(A, 4);
    let alley = corner_of(A, 2);
    let map = three_parks_and(|draft| {
        carved(draft, A, BlockPurpose::Civic, |layout| {
            layout.carve_square(square);
            layout.carve_alley(alley);
        });
    });
    let (today, _) = dawn(&map, &wishes(&[], 1, None));
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert_eq!(now.tile_at(alley.position), TileType::Alley);
    assert_eq!(now.tile_at(square.end() - Cell::ONE), TileType::Square);
}

#[test]
fn the_home_notch_stays_home_when_the_block_it_is_cut_from_is_painted() {
    let home = corner_of(B, 2);
    let map = three_parks_and(|draft| {
        draft.lay_home(home);
        draft.fill_rect(home, TileType::Home);
    });
    let (today, _) = dawn(&map, &wishes(&[], 1, None));
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert_eq!(now.tile_at(home.position), TileType::Home);
    assert_eq!(now.tile_at(home.end()), TileType::Park);
}

#[test]
fn the_park_already_fenced_is_not_asked_for_again() {
    let map = parks(&[A, B, C], true);
    let (today, lines) = dawn(&map, &wishes(&[A], 3, Some((A, 3))));
    assert_eq!(today.shut_calm(), [A]);
    assert!(lines.is_empty(), "{lines:?}");
    // A fence of an act gone by stands no more, and the area may be shut anew.
    let (today, lines) = dawn(&map, &wishes(&[A], 4, Some((A, 3))));
    assert_eq!(today.shut_calm(), [A]);
    assert_eq!(today.fenced_park_block(), None);
    assert_eq!(lines.len(), 1);
}

#[test]
fn the_park_the_days_task_sends_her_to_is_never_shut() {
    let map = three_parks_and(|draft| {
        let mut plan = BlockPlan::of(BlockPurpose::Park);
        plan.force_open_on(9);
        draft.plan_block(B, plan);
    });
    let mut state = CityState::new();
    state.begin_day(map.plans_by_block(), 9, &mut RunTrace::new());
    let mut today = Today::new(&map);
    today.recompute_calm(&map, &state);
    let mut trace = RunTrace::new();
    today.repaint(&map, &state, &wishes(&[B], 3, None), &mut trace);
    assert!(today.shut_calm().is_empty() && trace.take().is_empty());
}

#[test]
fn an_area_that_is_no_calm_ground_today_counts_for_none() {
    // The middle park is paved over by an alley: still a calm block, and no calm tile of it to reach.
    let paved = game_lattice().block_rect(B);
    let map = three_parks_and(|draft| {
        carved(draft, B, BlockPurpose::Park, |layout| {
            layout.carve_alley(paved);
        });
    });
    let (today, lines) = dawn(&map, &wishes(&[A], 1, None));
    assert!(today.shut_calm().is_empty());
    assert_eq!(
        lines,
        [
            "the calm area she used at (0,0) stays open: shutting it would leave fewer than 2 reachable"
        ]
    );
}

#[test]
fn the_calm_summary_names_the_kinds_in_the_order_of_their_words() {
    let map = three_parks_and(|draft| {
        carved(draft, B, BlockPurpose::Forest, |_| {});
    });
    let (today, _) = dawn(&map, &wishes(&[], 1, None));
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert_eq!(now.calm_summary(&CityState::new()), "1 forest, 2 park");
}

#[test]
fn a_closed_street_is_no_open_ground_and_a_new_day_opens_it() {
    let map = streets_with_a_home(|_| {});
    let segment = Segment::new(&game_lattice(), Cell::new(4, 4), true);
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, segment);
    let inside = segment.tile_rect().center();
    let mut today = Today::new(&map);
    let version = today.record_version();
    today.close_streets(&map, std::slice::from_ref(&closure), &[]);
    assert_eq!(today.record_version(), version + 1);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert!(map.is_walkable(inside) && !now.is_open(inside));
    today.repaint(
        &map,
        &CityState::new(),
        &wishes(&[], 1, None),
        &mut RunTrace::new(),
    );
    assert!(today.closed_tile_set().is_empty());
}

#[test]
fn the_tiles_of_a_trench_are_closed_though_an_alley_opens_the_street() {
    let segment = Segment::new(&game_lattice(), Cell::new(4, 4), true);
    let ground = segment.tile_rect();
    let above = game_lattice().block_rect(Cell::new(4, 3));
    let map = streets_with_a_home(|draft| {
        let column = CellRect::new(ground.center().x, above.position.y, 2, above.size.y);
        draft.fill_rect(column, TileType::Alley);
    });
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, segment);
    let dug = ground.center();
    let road = RoadDugUp::new(rows::street_filling::roadworks(false), Vec2::ZERO, &[dug]);
    let mut today = Today::new(&map);
    today.close_streets(&map, std::slice::from_ref(&closure), &[]);
    assert!(!today.is_closed(dug));
    today.close_streets(&map, std::slice::from_ref(&closure), &[road]);
    assert!(today.is_closed(dug));
}

#[test]
fn a_walk_does_not_go_round_from_one_end_of_a_row_to_the_other() {
    let lattice = game_lattice();
    let width = lattice.map_tiles().x;
    let mut draft = houses(&lattice);
    let (end, start) = (Cell::new(width - 1, 2), Cell::new(0, 3));
    draft.set_tile(end, TileType::Sidewalk);
    draft.set_tile(start, TileType::Sidewalk);
    let now = draft.so_far();
    assert!(
        !now.map
            .reaches(&now.walk_field(start, &CellSet::new()), end)
    );
    assert!(
        !now.map
            .reaches(&now.walk_field(end, &CellSet::new()), start)
    );
}

#[test]
fn a_walk_from_inside_a_house_reaches_nothing() {
    let draft = sweep_map();
    let now = draft.so_far();
    let inside = Cell::new(10, 10);
    assert!(!now.map.is_walkable(inside));
    let field = now.walk_field(inside, &CellSet::new());
    assert!(field.iter().all(|&distance| distance < 0));
}

#[test]
fn the_calm_tile_a_walk_starts_on_is_reached() {
    let draft = sweep_map();
    let now = draft.so_far();
    let blocked: CellSet = [Cell::RIGHT, Cell::LEFT, Cell::UP, Cell::DOWN]
        .into_iter()
        .map(|step| NEAR_PARK.position + step)
        .collect();
    let field = now.walk_field(NEAR_PARK.position, &blocked);
    let elsewhere = CellRect::new(NEAR_PARK.position.x + 1, 0, 40, 20);
    assert!(now.reaches_calm_outside(&field, elsewhere));
}

#[test]
fn a_body_that_gives_way_is_not_one_that_stays() {
    let map = streets_with_a_park();
    let (stays, gives) = (Cell::new(1, 1), Cell::new(2, 1));
    let mut today = Today::new(&map);
    today.obstruct_tiles(BodyOwner::Garbage(0), &[stays], false);
    today.obstruct_tiles(BodyOwner::Garbage(1), &[gives], true);
    let blocked = today.blocked();
    assert!(blocked.blocks(stays, Mover::BODIES) && blocked.blocks(gives, Mover::BODIES));
    assert!(blocked.blocks(stays, Mover::BODIES_THAT_STAY));
    assert!(!blocked.blocks(gives, Mover::BODIES_THAT_STAY));
}

#[test]
fn a_tile_in_any_of_the_walled_alleys_is_in_one() {
    let map = streets_with_a_park();
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let alleys = [CellRect::new(4, 4, 2, 8), CellRect::new(20, 4, 2, 8)];
    assert!(now.is_in_walled_alley(Cell::new(20, 4), &alleys));
    assert!(!now.is_in_walled_alley(Cell::new(20, 4), &[]));
}

/// Another dawn on the same ground, which is how the game dawns: one `Today` from the city's first day to its last.
fn dawn_again(today: &mut Today, map: &CityMap, wishes: &DawnWishes) {
    today.repaint(map, &CityState::new(), wishes, &mut RunTrace::new());
}

#[test]
fn a_dawn_lets_go_of_the_used_areas_and_the_fence_of_the_dawn_before() {
    let map = parks(&[A, B, C], true);
    let inside = map.calm_area_rect(A).center();
    let (mut today, _) = dawn(&map, &wishes(&[A], 3, None));
    assert!(today.is_shut(inside) && today.is_closed(inside));
    let version = today.record_version();
    dawn_again(&mut today, &map, &wishes(&[], 3, None));
    assert!(today.shut_calm().is_empty() && !today.is_shut(inside));
    assert!(!today.is_closed(inside) && !today.is_in_the_fenced_park(inside));
    assert_eq!(today.fenced_park_block(), None);
    assert_eq!(today.calm_blocks_now(), [A, B, C]);
    assert!(today.record_version() > version);
}

#[test]
fn a_dawn_leaves_what_the_planners_and_the_bodies_laid() {
    let map = streets_with_a_park();
    let segment = Segment::new(&game_lattice(), Cell::new(4, 4), true);
    let (soft, pit, seal_pit, body) = (
        Cell::new(3, 4),
        Cell::new(5, 5),
        Cell::new(7, 5),
        Cell::new(1, 1),
    );
    let mut today = Today::new(&map);
    today.hold_segment(segment.key(), HeldFor::Wall);
    today.seal_soft_tile(soft);
    today.set_closure_tree_pits(&[pit]);
    today.set_seal_tree_pits(&[seal_pit]);
    today.obstruct_tiles(BodyOwner::Garbage(0), &[body], false);
    dawn_again(&mut today, &map, &wishes(&[], 1, None));
    assert_eq!(today.held_streets().size(), 1);
    assert!(today.soft_sealed_tiles().has(&soft));
    assert!(today.is_tree_pit_emptied(pit) && today.is_tree_pit_emptied(seal_pit));
    assert!(today.blocked().todays_body_tiles().has(&body));
}

/// The park of the block (4, 3) lies along the north side of the street that is closed, and is the only way in
/// between that street's barriers: fenced, it is none.
#[test]
fn a_closed_street_beside_a_fenced_park_has_no_way_in_through_it() {
    let block = Cell::new(4, 3);
    let segment = Segment::new(&game_lattice(), Cell::new(4, 4), true);
    let map = streets_with_a_home(|draft| {
        draft.fill_rect(game_lattice().block_rect(block), TileType::Park);
        carved(draft, block, BlockPurpose::Park, |_| {});
    });
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, segment);
    let ground = closure.tiles(&map);
    let mouths: usize = closure
        .mouth_rects()
        .into_iter()
        .map(|mouth| map.rect_tiles(mouth).len())
        .sum();
    let (mut open, _) = dawn(&map, &wishes(&[], 3, None));
    open.close_streets(&map, std::slice::from_ref(&closure), &[]);
    assert_eq!(open.closed_tile_set().len(), mouths);
    let (mut fenced, _) = dawn(&map, &wishes(&[], 3, Some((block, 3))));
    assert_eq!(fenced.fenced_park_block(), Some(block));
    fenced.close_streets(&map, std::slice::from_ref(&closure), &[]);
    assert!(ground.iter().all(|&tile| fenced.is_closed(tile)));
}

/// Four parks in a row, and below the second and the third a sidewalk that is reached through either of them and in no
/// other way. Either may be shut; both together would cut it off.
#[test]
fn a_used_area_is_judged_with_the_areas_shut_before_it_closed() {
    let d = Cell::new(3, 0);
    let lattice = game_lattice();
    let second = lattice.block_rect(B);
    let third = lattice.block_rect(C);
    let fourth = lattice.block_rect(d);
    let below = CellRect::new(
        second.end().x - 2,
        second.end().y,
        third.position.x - second.end().x + 4,
        3,
    );
    let map = three_parks_and(|draft| {
        let top = third.position.y;
        draft.fill_rect(
            CellRect::new(third.end().x, top - 3, fourth.end().x - third.end().x, 3),
            TileType::Sidewalk,
        );
        draft.fill_rect(fourth, TileType::Park);
        carved(draft, d, BlockPurpose::Park, |_| {});
        draft.fill_rect(below, TileType::Sidewalk);
    });
    for alone in [B, C] {
        let (today, _) = dawn(&map, &wishes(&[alone], 1, None));
        assert_eq!(today.shut_calm(), [alone]);
    }
    let (today, lines) = dawn(&map, &wishes(&[B, C], 1, None));
    assert_eq!(today.shut_calm(), [B]);
    assert_eq!(
        lines[1],
        format!(
            "the calm area she used at (2,0) stays open: shutting it would cut {} tiles off from the doorstep",
            below.area()
        )
    );
}

fn escape(today: &mut Today, map: &CityMap) {
    today.repaint_for_the_escape(map, &CityState::new(), &mut RunTrace::new());
}

#[test]
fn the_escape_keeps_the_fence_the_last_day_was_handed() {
    let map = parks(&[A, B, C], true);
    let inside = map.calm_area_rect(A).center();
    let (mut today, _) = dawn(&map, &wishes(&[], 3, Some((A, 3))));
    // A section begun again dawns again, and keeps it again.
    for _ in 0..2 {
        escape(&mut today, &map);
        assert_eq!(today.fenced_park_block(), Some(A));
        assert_eq!(today.fenced_park_act(), 3);
        assert!(today.is_closed(inside));
        assert_eq!(today.day(), tuning::RUN_LENGTH_DAYS);
    }
}

#[test]
fn the_escape_has_no_fence_that_the_last_day_chose_or_that_an_act_gone_by_left() {
    let map = parks(&[A, B, C], true);
    for last_day in [wishes(&[A], 3, None), wishes(&[B], 4, Some((A, 3)))] {
        let (mut today, _) = dawn(&map, &last_day);
        assert!(!today.shut_calm().is_empty());
        escape(&mut today, &map);
        assert!(today.shut_calm().is_empty() && today.closed_tile_set().is_empty());
        assert_eq!(today.fenced_park_block(), None);
    }
}

/// A court's passage opens onto the street alone, so a mark stands at that end. Once the court is taken and is no
/// courtyard any more, the passage's inner end opens onto walked ground too and has a mark, in the passage and not in
/// what was the court, while the marks of the city as laid stay what they were. Asked of a court above its passage and
/// of one below, since a step is tried in one order.
#[test]
fn the_chalk_marks_follow_the_ground_a_dawn_repaints() {
    let lot = game_lattice().block_rect(A);
    let long = Cell::new(1, 4);
    let from_above = CellRect::at(lot.position + Cell::new(3, 0), long);
    let from_below = CellRect::at(Cell::new(lot.position.x + 3, lot.end().y - 4), long);
    let first = from_above.position;
    marks_as_a_court_is_taken(
        from_above,
        first + Cell::new(-1, 4),
        first + Cell::DOWN,
        first + Cell::new(0, 2),
    );
    let last = from_below.end() - Cell::ONE;
    marks_as_a_court_is_taken(
        from_below,
        last + Cell::new(-1, -7),
        last + Cell::UP,
        last + Cell::new(0, -2),
    );
}

/// The marks of a court at `court`, which `passage` leads to, before and after it is taken.
fn marks_as_a_court_is_taken(
    passage: CellRect,
    court: Cell,
    at_the_street: Cell,
    at_the_court: Cell,
) {
    let court = CellRect::at(court, Cell::new(4, 4));
    let map = three_parks_and(|draft| {
        carved(draft, A, BlockPurpose::Courtyard, |layout| {
            layout.carve_open_ground(court);
            layout.carve_passage(passage);
        });
        let lot = game_lattice().block_rect(A);
        let below = Cell::new(lot.position.x, lot.end().y);
        draft.fill_rect(
            CellRect::at(below, Cell::new(lot.size.x, 3)),
            TileType::Sidewalk,
        );
        draft.fill_rect(lot, TileType::Building);
        draft.fill_rect(court, TileType::Courtyard);
        draft.fill_rect(passage, TileType::Alley);
        let taken = BlockPlan::of(BlockPurpose::Courtyard);
        draft.plan_block(
            A,
            taken.then(BlockPurpose::Requisitioned, 4, BlockCause::Scheduled),
        );
    });
    let marks_on = |day: i64| {
        let mut state = CityState::new();
        state.begin_day(map.plans_by_block(), day, &mut RunTrace::new());
        let mut today = Today::new(&map);
        today.repaint(&map, &state, &wishes(&[], 1, None), &mut RunTrace::new());
        let now = CityNow {
            map: &map,
            today: &today,
        };
        ChalkMarks::of(now).tiles().to_vec()
    };
    assert_eq!(marks_on(1), [at_the_street]);
    let mut taken = marks_on(4);
    taken.sort_by_key(|tile| (*tile != at_the_street, tile.y));
    assert_eq!(taken, [at_the_street, at_the_court]);
    assert_eq!(map.chalk_marks().tiles(), [at_the_street]);
}

/// A closure is judged on the ground and the posts alone: a body in the alley onto a closed street, or a soft seal
/// across it, shuts no more of the street than its barriers do. Both are yesterday's when a dawn closes its streets.
#[test]
fn yesterdays_bodies_and_seals_close_no_more_of_a_street() {
    let segment = Segment::new(&game_lattice(), Cell::new(4, 4), true);
    let ground = segment.tile_rect();
    let above = game_lattice().block_rect(Cell::new(4, 3));
    let map = streets_with_a_home(|draft| {
        let column = CellRect::new(ground.center().x, above.position.y, 2, above.size.y);
        draft.fill_rect(column, TileType::Alley);
    });
    // The far end of the alley from the closed street, both its columns.
    let across: Vec<Cell> = CellRect::new(ground.center().x, above.position.y, 2, 1)
        .cells()
        .collect();
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, segment);
    let mouths: usize = closure
        .mouth_rects()
        .into_iter()
        .map(|mouth| map.rect_tiles(mouth).len())
        .sum();
    let mut with_a_body = Today::new(&map);
    with_a_body.obstruct_tiles(BodyOwner::Garbage(0), &across, false);
    let mut with_a_seal = Today::new(&map);
    for &tile in &across {
        with_a_seal.seal_soft_tile(tile);
    }
    for mut today in [with_a_body, with_a_seal] {
        today.close_streets(&map, std::slice::from_ref(&closure), &[]);
        assert_eq!(today.closed_tile_set().len(), mouths);
    }
}

/// A park that is taken gives its tiles as parkland no more, to whoever samples the ground by its type: over the
/// whole city and over what an authored scene shows of it, which are listed apart.
#[test]
fn a_repaint_lists_the_tiles_of_each_type_anew() {
    let lot = game_lattice().block_rect(A);
    let third = game_lattice().block_rect(C);
    let map = three_parks_and(|draft| {
        let park = BlockPlan::of(BlockPurpose::Park);
        draft.plan_block(
            A,
            park.then(BlockPurpose::Requisitioned, 4, BlockCause::Scheduled),
        );
        draft.lay_a_scene(AuthoredScene {
            window: CellRect::at(lot.position, third.end() - lot.position),
            has_exterior: true,
            ..AuthoredScene::default()
        });
    });
    let whole = map.whole_city();
    let mut today = Today::new(&map);
    let mut parkland_on = |day: i64| {
        let mut state = CityState::new();
        state.begin_day(map.plans_by_block(), day, &mut RunTrace::new());
        today.repaint(&map, &state, &wishes(&[], 1, None), &mut RunTrace::new());
        [&map, &whole].map(|map| {
            let now = CityNow { map, today: &today };
            now.tiles_of_type(TileType::Park).to_vec()
        })
    };
    let before = parkland_on(1);
    let after = parkland_on(4);
    for (before, after) in before.iter().zip(&after) {
        assert!(before.contains(&lot.position));
        assert!(!after.contains(&lot.position));
        assert!(!after.is_empty(), "the other parks are parkland still");
    }
}

/// What a block becomes moves no walkable tile and opens no yard (the old `tests/test_blocks.gd`): whatever the dawn
/// paints over a block, she walks where the city was laid to be walked, through its court, square, alley and archway.
#[test]
fn no_purpose_a_block_can_take_moves_a_walkable_tile() {
    use BlockPurpose::*;
    let lattice = game_lattice();
    let lot = lattice.block_rect(A);
    let piece = |x, y, w, h| CellRect::new(lot.position.x + x, lot.position.y + y, w, h);
    let open = piece(0, 0, 3, 3);
    let square = piece(4, 0, 2, 2);
    let alley = piece(0, 4, lot.size.x, 2);
    let archway = piece(3, 6, 1, 2);
    let yard = piece(5, 6, 2, 2);
    for purpose in [
        Park,
        Forest,
        QuietSquare,
        Courtyard,
        Residential,
        Commercial,
        Industrial,
        Civic,
        Requisitioned,
        BoardedUp,
        BurntOut,
        BigBuilding,
    ] {
        let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
        // Laid as it is walked: the carves open, everything else solid.
        draft.fill_rect(open, TileType::Spoiled);
        draft.fill_rect(square, TileType::Square);
        draft.fill_rect(alley, TileType::Alley);
        draft.fill_rect(archway, TileType::Alley);
        draft.plan_block(A, BlockPlan::of(purpose));
        let mut layout = BlockLayout::new();
        layout.carve_open_ground(open);
        layout.carve_playground(piece(0, 0, 2, 2));
        layout.carve_square(square);
        layout.carve_alley(alley);
        layout.carve_passage(archway);
        draft.carve_block(A, layout);
        draft.add_front_yard(yard);
        let map = draft.finish();
        let (today, _) = dawn(&map, &wishes(&[], 1, None));
        let now = CityNow {
            map: &map,
            today: &today,
        };
        for tile in lot.cells() {
            assert_eq!(
                Tile::is_walkable(now.tile_at(tile)),
                Tile::is_walkable(map.laid_tile(tile)),
                "{purpose:?}: {tile:?}"
            );
        }
        assert!(
            yard.cells()
                .all(|tile| !Tile::is_walkable(now.tile_at(tile))),
            "{purpose:?}: the yard is open"
        );
    }
}

/// Carried from `tests/routes_closures_rig.gd`: a court with two archways is entered from both their streets, which the
/// day's closures keep open as they keep every way into calm.
#[test]
fn a_court_with_two_archways_is_entered_from_both_their_streets() {
    let block = Cell::new(3, 3);
    let lot = game_lattice().block_rect(block);
    let court = CellRect::at(lot.position + Cell::new(4, 4), Cell::new(4, 4));
    let west = CellRect::new(lot.position.x, court.position.y + 1, 4, 1);
    let east = CellRect::new(
        court.end().x,
        court.position.y + 1,
        lot.end().x - court.end().x,
        1,
    );
    let lattice = game_lattice();
    let mut draft = streets(&lattice);
    draft.plan_block(block, BlockPlan::of(BlockPurpose::Courtyard));
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(court);
    layout.carve_passage(west);
    layout.carve_passage(east);
    draft.carve_block(block, layout);
    draft.fill_rect(lot, TileType::Building);
    draft.fill_rect(court, TileType::Courtyard);
    draft.fill_rect(west, TileType::Alley);
    draft.fill_rect(east, TileType::Alley);
    draft.repaint();
    let map = draft.finish();
    let mut today = Today::new(&map);
    today.recompute_calm(&map, &CityState::new());
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let areas = now.calm_areas();
    let court_area = areas.iter().find(|area| area.block == block);
    let access: Vec<StreetId> = court_area
        .expect("the court is calm")
        .access
        .iter()
        .map(Segment::key)
        .collect();
    let beside = |x| StreetId {
        junction: Cell::new(x, 3),
        runs_up: true,
    };
    assert_eq!(access.len(), 2, "{access:?}");
    assert!(
        access.contains(&beside(3)) && access.contains(&beside(4)),
        "{access:?}"
    );
}
