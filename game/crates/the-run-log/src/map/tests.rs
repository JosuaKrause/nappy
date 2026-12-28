//! The picture of a grid, on a small city drawn by hand.

use super::*;
use crate::testing::{Rig, Routes, at};
use crate::{Book, Observer, session};
use base::BlockPurpose;
use base::{DayResult, StreetId, TileType};
use facts::{BlockPlan, CityDraft, CityState, EventPlan, RoadClosure};
use ports::FakePage;

fn rect(x: i32, y: i32, width: i32, height: i32) -> CellRect {
    CellRect::new(x, y, width, height)
}

fn mark(tiles: CellRect, color: Color, share: f64) -> MapMark {
    MapMark {
        tiles,
        color,
        share,
    }
}

fn drawn(rig: &Rig, trail: &[(Vec2, bool)], met: &[PlanId]) -> MapDrawing {
    let now = rig.now();
    let streets = rig.streets();
    let met = met.iter().copied().collect();
    of(&rig.walk(&now, &streets), trail, &met).expect("a city")
}

/// Those of the marks that are of this color.
fn of_color(map: &MapDrawing, color: Color) -> Vec<(CellRect, f64)> {
    let marks = map.marks.iter().filter(|mark| mark.color == color);
    marks.map(|mark| (mark.tiles, mark.share)).collect()
}

#[test]
fn the_ground_is_a_color_a_tile_row_by_row() {
    let rig = Rig::new();
    let map = drawn(&rig, &[], &[]);
    assert_eq!(map.size, Cell::new(14, 10));
    assert_eq!(map.ground.len(), 140);
    let tile = |x: usize, y: usize| map.ground[y * 14 + x];
    assert_eq!(tile(0, 0), palette::SIDEWALK);
    assert_eq!(tile(2, 0), palette::ASPHALT);
    assert_eq!(tile(2, 3), palette::ASPHALT);
    assert_eq!(tile(6, 0), BUILDING_GROUND);
    assert_eq!(tile(10, 1), palette::GRASS);
    assert_eq!(tile(8, 2), palette::HOME_STOOP);
    assert_eq!(tile(13, 9), BUILDING_GROUND);
}

#[test]
fn each_kind_of_ground_has_its_color() {
    let kinds = [
        (TileType::Building, BUILDING_GROUND),
        (TileType::Road, palette::ASPHALT),
        (TileType::Crossing, palette::ASPHALT),
        (TileType::Sidewalk, palette::SIDEWALK),
        (TileType::Park, palette::GRASS),
        (TileType::Playground, palette::PLAYGROUND),
        (TileType::Square, palette::SQUARE_STONE),
        (TileType::Alley, palette::ALLEY_FLOOR),
        (TileType::Home, palette::HOME_STOOP),
        (TileType::Forest, palette::FOREST_FLOOR),
        (TileType::QuietSquare, palette::QUIET_STONE),
        (TileType::Courtyard, palette::COURTYARD_STONE),
        (TileType::Spoiled, palette::SPOILED_GROUND),
    ];
    for (kind, color) in kinds {
        assert_eq!(ground_color(kind), color, "{kind:?}");
    }
}

#[test]
fn a_closed_tile_is_its_ground_darkened() {
    let mut rig = Rig::new();
    let closed = [Cell::new(0, 0), Cell::new(2, 1)];
    let set = closed.into_iter().collect();
    rig.today.shut_as_recorded(set, Default::default());
    let map = drawn(&rig, &[], &[]);
    assert_eq!(map.ground[0], palette::SIDEWALK.darkened(0.55));
    assert_eq!(map.ground[14 + 2], palette::ASPHALT.darkened(0.55));
    assert_eq!(map.ground[1], palette::SIDEWALK);
}

#[test]
fn the_fixed_points_lie_over_all_else() {
    let mut rig = Rig::new();
    let trail = [(at(8, 3), false)];
    rig.routes = Some(Routes {
        cells: vec![Cell::new(0, 0)],
        ..Routes::default()
    });
    let map = drawn(&rig, &trail, &[]);
    let home = map.marks.last().expect("a mark");
    assert_eq!(home, &mark(rect(8, 2, 2, 1), HOME, 1.0));
    let order: Vec<Color> = map.marks.iter().map(|mark| mark.color).collect();
    assert_eq!(order, [CORRIDOR, TRAIL, HOME]);
}

#[test]
fn a_route_cell_is_mixed_in_at_its_share() {
    let mut rig = Rig::new();
    rig.routes = Some(Routes {
        cells: vec![Cell::new(0, 0), Cell::new(1, 0)],
        ..Routes::default()
    });
    let map = drawn(&rig, &[], &[]);
    let cells = RouteCells::new(rig.map.lattice(), rig.map.size_in_tiles());
    let expected = vec![
        (cells.rect_of(Cell::new(0, 0)), 0.55),
        (cells.rect_of(Cell::new(1, 0)), 0.55),
    ];
    assert_eq!(of_color(&map, CORRIDOR), expected);
}

#[test]
fn she_is_drawn_where_she_walked_and_hotter_where_she_ran() {
    let rig = Rig::new();
    let map = drawn(&rig, &[(at(8, 3), false), (at(9, 4), true)], &[]);
    assert_eq!(of_color(&map, TRAIL), [(rect(8, 3, 1, 1), 0.45)]);
    assert_eq!(of_color(&map, TRAIL_RUNNING), [(rect(9, 4, 1, 1), 0.45)]);
}

#[test]
fn a_placed_thing_is_a_cross_of_its_role_and_a_deadly_one_a_square() {
    let mut rig = Rig::new();
    let row = |ends: bool| {
        let all = rig.rows.all().iter();
        let mut wanted = all.filter(|def| def.ends_the_day() == ends);
        wanted.next().expect("a row").clone()
    };
    let (harmless, deadly) = (row(false), row(true));
    let mut cross = EventPlan::new(&harmless, at(8, 4), &[]);
    cross.give_role(BlockerRole::Wall);
    let square = EventPlan::new(&deadly, at(10, 5), &[]);
    let unplaced = EventPlan::new(&harmless, Vec2::INF, &[]);
    rig.plans.add(cross);
    rig.plans.add(square);
    rig.plans.add(unplaced);
    let map = drawn(&rig, &[], &[]);
    assert_eq!(
        of_color(&map, WALL),
        [(rect(7, 4, 3, 1), 1.0), (rect(8, 3, 1, 3), 1.0)]
    );
    assert_eq!(of_color(&map, NO_ROLE), [(rect(9, 4, 3, 3), 1.0)]);
    assert!(of_color(&map, MET).is_empty());
}

#[test]
fn each_role_has_its_color() {
    assert_eq!(role_color(BlockerRole::Wall), WALL);
    assert_eq!(role_color(BlockerRole::Friction), FRICTION);
    assert_eq!(role_color(BlockerRole::SetPiece), SET_PIECE);
    assert_eq!(role_color(BlockerRole::None), NO_ROLE);
}

#[test]
fn a_thing_she_met_has_a_white_tile_in_its_middle() {
    let mut rig = Rig::new();
    let def = rig.rows.all()[0].clone();
    let first = rig.plans.add(EventPlan::new(&def, at(3, 4), &[]));
    let second = rig.plans.add(EventPlan::new(&def, at(9, 5), &[]));
    assert!(first != second);
    let map = drawn(&rig, &[], &[second]);
    assert_eq!(of_color(&map, MET), [(rect(9, 5, 1, 1), 1.0)]);
}

#[test]
fn what_goes_along_a_way_lies_over_a_band_between_its_ends_whichever_way_it_goes() {
    let mut rig = Rig::new();
    let def = rig.rows.all()[0].clone();
    rig.plans
        .add(EventPlan::new(&def, at(11, 5), &[at(11, 5), at(8, 5)]));
    let map = drawn(&rig, &[], &[]);
    let band = map.marks[0];
    assert_eq!(band, mark(rect(8, 5, 4, 1), NO_ROLE, 0.18));
    // The mark stands where it was placed, over its band.
    assert_eq!(map.marks[1].tiles, rect(10, 5, 3, 1));
}

#[test]
fn what_stands_still_has_no_band() {
    let mut rig = Rig::new();
    let def = rig.rows.all()[0].clone();
    rig.plans.add(EventPlan::new(&def, at(11, 5), &[at(8, 5)]));
    let map = drawn(&rig, &[], &[]);
    assert!(map.marks.iter().all(|mark| mark.share == 1.0));
}

#[test]
fn a_built_over_street_is_filled_and_a_closed_one_marked_at_both_mouths() {
    let lattice = crate::testing::lattice();
    let mut draft = CityDraft::drawn(&lattice, &crate::testing::ROWS).expect("a drawn city");
    let key = StreetId {
        junction: Cell::new(1, 0),
        runs_up: true,
    };
    draft.record_built_over(key, rect(0, 6, 6, 2));
    let mut rig = Rig::new();
    rig.map = draft.finish();
    let street = *rig.map.street_network().by_key(key).expect("a street");
    let closure = RoadClosure::of_a_street(facts::ClosureKind::Roadworks, street);
    let mouths = closure.mouth_rects();
    rig.closures = vec![closure];
    let map = drawn(&rig, &[], &[]);
    assert_eq!(of_color(&map, DEAD_END), [(rect(0, 6, 6, 2), 1.0)]);
    let expected: Vec<(CellRect, f64)> = mouths.into_iter().map(|at| (at, 1.0)).collect();
    assert_eq!(expected.len(), 2);
    assert_eq!(of_color(&map, CLOSURE), expected);
}

#[test]
fn the_main_road_is_a_line_down_each_of_its_sidewalks() {
    let lattice = crate::testing::lattice();
    let mut draft = CityDraft::drawn(&lattice, &crate::testing::ROWS).expect("a drawn city");
    draft.lay_main_road(0);
    let mut rig = Rig::new();
    rig.map = draft.finish();
    let map = drawn(&rig, &[], &[]);
    let width = rig.map.lattice().up().width() as i32;
    assert_eq!(
        of_color(&map, SPINE),
        [(rect(0, 0, 1, 10), 1.0), (rect(width - 1, 0, 1, 10), 1.0)]
    );
    assert!(of_color(&drawn(&Rig::new(), &[], &[]), SPINE).is_empty());
}

#[test]
fn every_calm_block_is_outlined_at_its_lot() {
    let lattice = crate::testing::lattice();
    let mut draft = CityDraft::drawn(&lattice, &crate::testing::ROWS).expect("a drawn city");
    let block = Cell::new(3, 2);
    draft.plan_block(block, BlockPlan::of(BlockPurpose::Park));
    let mut rig = Rig::new();
    rig.map = draft.finish();
    rig.today.recompute_calm(&rig.map, &CityState::default());
    assert_eq!(rig.today.calm_blocks_now(), [block]);
    let mut marks = Marks(Vec::new());
    marks.outline(rig.map.lot_rect(block), CALM);
    let map = drawn(&rig, &[], &[]);
    let outlined: Vec<&MapMark> = map.marks.iter().filter(|mark| mark.color == CALM).collect();
    assert_eq!(outlined, marks.0.iter().collect::<Vec<_>>());
    assert_eq!(outlined.len(), 4);
}

#[test]
fn an_outline_is_one_tile_thick_on_all_four_sides() {
    let mut marks = Marks(Vec::new());
    marks.outline(rect(2, 3, 5, 4), CALM);
    let tiles: Vec<CellRect> = marks.0.iter().map(|mark| mark.tiles).collect();
    assert_eq!(
        tiles,
        [
            rect(2, 3, 5, 1),
            rect(2, 6, 5, 1),
            rect(2, 3, 1, 4),
            rect(6, 3, 1, 4)
        ]
    );
}

#[test]
fn a_day_is_drawn_at_dawn_and_again_at_dusk_under_its_own_names() {
    let mut rig = Rig::new();
    rig.day.day = 3;
    let (mut book, mut observer, mut page) =
        (Book::default(), Observer::new(), FakePage::default());
    book.open(true, "STAMP", "VERSION", &[]);
    let heading = session::Heading::Day {
        day: 3,
        act: 1,
        run_seed: 1,
        city_seed: 2,
        length: 180.0,
    };
    for attempt in [1, 2] {
        session::world_stands(&mut book, heading, false);
        let now = rig.now();
        let streets = rig.streets();
        let walk = rig.walk(&now, &streets);
        session::day_planned(&mut book, &mut observer, &walk, false, false, &mut page);
        observer.step(&mut book, &walk, &[], 0.1, &mut page);
        let how = (DayResult::Won, "", "");
        session::day_ended(&mut book, &mut observer, &walk, how, &mut page);
        let names: Vec<&str> = page.maps.iter().map(|(name, _)| name.as_str()).collect();
        assert_eq!(
            names[names.len() - 2..],
            [
                format!("day03-attempt{attempt}"),
                format!("day03-attempt{attempt}-dusk")
            ]
        );
    }
    // The dawn's has nothing walked, though a walk went before it; the dusk's has where she went.
    let trail = |at: usize| of_color(&page.maps[at].1, TRAIL).len();
    assert_eq!((trail(0), trail(1), trail(2), trail(3)), (0, 1, 0, 1));
}

#[test]
fn the_building_has_no_picture() {
    let rig = Rig::new();
    let now = rig.now();
    let streets = rig.streets();
    let walk = Walk {
        city: None,
        ..rig.walk(&now, &streets)
    };
    assert!(of(&walk, &[], &OrderedSet::new()).is_none());
}
