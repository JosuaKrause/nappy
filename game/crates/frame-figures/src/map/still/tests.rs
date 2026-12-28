//! The grid and the marks that do not move, on a small city drawn by hand.

use super::*;
use crate::map::testing::{Rig, drawn_city, rows};
use base::{BlockPurpose, StreetId};
use facts::{BlockPlan, CityState, ClosureKind, EventPlan, RoadClosure};

fn rect(x: i32, y: i32, width: i32, height: i32) -> CellRect {
    CellRect::new(x, y, width, height)
}

/// Those of the marks that are of this color, whatever their strength.
fn of_color(marks: &[(CellRect, Color)], color: Color) -> Vec<CellRect> {
    let same = |one: Color| (one.r, one.g, one.b) == (color.r, color.g, color.b);
    let of = marks.iter().filter(|mark| same(mark.1));
    of.map(|mark| mark.0).collect()
}

fn under(rig: &Rig) -> Vec<(CellRect, Color)> {
    rig.lent(under_her_way)
}

fn over(rig: &Rig) -> Vec<(CellRect, Color)> {
    rig.lent(over_her_way)
}

#[test]
fn the_ground_is_a_color_a_tile_row_by_row() {
    let rig = Rig::new();
    let colors = rig.lent(|now| ground_colors(now.city));
    assert_eq!(colors.len(), 140);
    let tile = |x: usize, y: usize| colors[y * 14 + x];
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
    let colors = rig.lent(|now| ground_colors(now.city));
    assert_eq!(colors[0], palette::SIDEWALK.darkened(0.55));
    assert_eq!(colors[14 + 2], palette::ASPHALT.darkened(0.55));
    assert_eq!(colors[1], palette::SIDEWALK);
}

#[test]
fn the_rectangles_cover_every_tile_once_in_its_own_color() {
    let (a, b) = (CALM, HOME);
    // Three rows of four: a run that goes on downward, one that changes width, one that changes color.
    let colors = [a, a, b, b, a, a, b, a, a, a, a, a];
    let rects = merged(&colors, Cell::new(4, 3));
    let mut seen = [None; 12];
    for (tiles, color) in &rects {
        for y in tiles.position.y..tiles.end().y {
            for x in tiles.position.x..tiles.end().x {
                let at = (y * 4 + x) as usize;
                assert_eq!(seen[at], None, "laid twice at {x},{y}");
                seen[at] = Some(*color);
            }
        }
    }
    assert_eq!(seen.to_vec(), colors.map(Some).to_vec());
    assert_eq!(rects[0], (rect(0, 0, 2, 2), a));
    assert_eq!(rects.len(), 5);
}

#[test]
fn a_run_of_one_color_under_another_of_that_color_but_wider_is_its_own() {
    let colors = [HOME, CALM, CALM, CALM];
    let rects = merged(&colors, Cell::new(2, 2));
    assert_eq!(
        rects,
        [
            (rect(0, 0, 1, 1), HOME),
            (rect(1, 0, 1, 1), CALM),
            (rect(0, 1, 2, 1), CALM),
        ]
    );
}

#[test]
fn the_main_road_is_a_line_down_each_of_its_sidewalks() {
    let mut draft = drawn_city();
    draft.lay_main_road(0);
    let rig = Rig::on(draft.finish());
    let width = rig.map.lattice().up().width() as i32;
    assert_eq!(
        of_color(&under(&rig), SPINE),
        [rect(0, 0, 1, 10), rect(width - 1, 0, 1, 10)]
    );
    assert!(of_color(&under(&Rig::new()), SPINE).is_empty());
}

#[test]
fn a_route_cell_is_mixed_in_at_its_share_under_what_is_placed() {
    let mut rig = Rig::new();
    rig.cells = vec![Cell::new(0, 0), Cell::new(1, 0)];
    let def = rows().all()[0].clone();
    let at = rig.middle(8, 4);
    rig.plans.add(EventPlan::new(&def, at, &[]));
    let marks = under(&rig);
    let cells = RouteCells::new(rig.map.lattice(), rig.map.size_in_tiles());
    let expected = [
        (cells.rect_of(Cell::new(0, 0)), CORRIDOR.faded_to(0.55)),
        (cells.rect_of(Cell::new(1, 0)), CORRIDOR.faded_to(0.55)),
    ];
    assert_eq!(marks[..2], expected);
    assert!(marks.len() > 2);
}

#[test]
fn a_placed_thing_is_a_cross_of_its_role_and_a_deadly_one_a_square() {
    let mut rig = Rig::new();
    let all = rows();
    let row = |ends: bool| {
        let mut wanted = all.all().iter().filter(|def| def.ends_the_day() == ends);
        wanted.next().expect("a row").clone()
    };
    let (harmless, deadly) = (row(false), row(true));
    let mut cross = EventPlan::new(&harmless, rig.middle(8, 4), &[]);
    cross.give_role(BlockerRole::Wall);
    let square = EventPlan::new(&deadly, rig.middle(10, 5), &[]);
    let unplaced = EventPlan::new(&harmless, Vec2::INF, &[]);
    rig.plans.add(cross);
    rig.plans.add(square);
    rig.plans.add(unplaced);
    let marks = under(&rig);
    assert_eq!(of_color(&marks, WALL), [rect(7, 4, 3, 1), rect(8, 3, 1, 3)]);
    assert_eq!(of_color(&marks, NO_ROLE), [rect(9, 4, 3, 3)]);
    assert_eq!(marks.len(), 3);
}

#[test]
fn each_role_has_its_color() {
    assert_eq!(role_color(BlockerRole::Wall), WALL);
    assert_eq!(role_color(BlockerRole::Friction), FRICTION);
    assert_eq!(role_color(BlockerRole::SetPiece), SET_PIECE);
    assert_eq!(role_color(BlockerRole::None), NO_ROLE);
}

#[test]
fn what_goes_along_a_way_lies_over_a_band_between_its_ends_whichever_way_it_goes() {
    let mut rig = Rig::new();
    let def = rows().all()[0].clone();
    let (from, to) = (rig.middle(11, 5), rig.middle(8, 5));
    rig.plans.add(EventPlan::new(&def, from, &[from, to]));
    let marks = under(&rig);
    assert_eq!(marks[0], (rect(8, 5, 4, 1), NO_ROLE.faded_to(0.18)));
    // The mark stands where it was placed, over its band.
    assert_eq!(marks[1].0, rect(10, 5, 3, 1));
}

#[test]
fn what_stands_still_has_no_band() {
    let mut rig = Rig::new();
    let def = rows().all()[0].clone();
    let (from, to) = (rig.middle(11, 5), rig.middle(8, 5));
    rig.plans.add(EventPlan::new(&def, from, &[to]));
    assert!(under(&rig).iter().all(|mark| mark.1.a == 1.0));
}

#[test]
fn a_built_over_street_is_filled_and_a_closed_one_marked_at_both_mouths_an_open_one_not() {
    let mut draft = drawn_city();
    let key = StreetId {
        junction: Cell::new(1, 0),
        runs_up: true,
    };
    draft.record_built_over(key, rect(0, 6, 6, 2));
    let mut rig = Rig::on(draft.finish());
    assert!(of_color(&over(&rig), CLOSURE).is_empty());
    let street = *rig.map.street_network().by_key(key).expect("a street");
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, street);
    let mouths = closure.mouth_rects();
    rig.closures = vec![closure];
    assert_eq!(of_color(&over(&rig), DEAD_END), [rect(0, 6, 6, 2)]);
    assert_eq!(mouths.len(), 2);
    assert_eq!(of_color(&over(&rig), CLOSURE), mouths);
}

#[test]
fn every_calm_block_is_outlined_at_its_lot() {
    let mut draft = drawn_city();
    let block = Cell::new(3, 2);
    draft.plan_block(block, BlockPlan::of(BlockPurpose::Park));
    let mut rig = Rig::on(draft.finish());
    rig.today.recompute_calm(&rig.map, &CityState::default());
    assert_eq!(rig.today.calm_blocks_now(), [block]);
    let mut outline = Marks::default();
    outline.outline(rig.map.lot_rect(block), CALM);
    assert_eq!(of_color(&over(&rig), CALM), of_color(&outline.0, CALM));
}

#[test]
fn an_outline_is_one_tile_thick_on_all_four_sides() {
    let mut marks = Marks::default();
    marks.outline(rect(2, 3, 5, 4), CALM);
    assert_eq!(
        of_color(&marks.0, CALM),
        [
            rect(2, 3, 5, 1),
            rect(2, 6, 5, 1),
            rect(2, 3, 1, 4),
            rect(6, 3, 1, 4)
        ]
    );
}

#[test]
fn home_is_on_top_and_grown_about_its_own_tiles_to_be_seen() {
    let rig = Rig::new();
    let marks = over(&rig);
    // Her door is two tiles wide and one high: 4 by 4 about them.
    assert_eq!(marks.last(), Some(&(rect(7, 1, 4, 4), HOME)));
    assert_eq!(home_mark(rect(10, 10, 6, 5)), rect(10, 10, 6, 5));
}

#[test]
fn a_mark_past_the_edge_is_cut_to_the_map_and_one_wholly_past_is_none() {
    let size = Cell::new(14, 10);
    assert_eq!(on_the_map(rect(-1, -1, 3, 3), size), Some(rect(0, 0, 2, 2)));
    assert_eq!(on_the_map(rect(13, 9, 3, 3), size), Some(rect(13, 9, 1, 1)));
    assert_eq!(on_the_map(rect(14, 0, 3, 3), size), None);
    assert_eq!(on_the_map(rect(0, 10, 3, 3), size), None);
}
