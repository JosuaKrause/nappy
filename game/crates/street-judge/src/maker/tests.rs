//! The judge as it is put together for a day holds each rule of the street: each place here is refused by one rule alone,
//! so the rule left out of the list would let it through. The rules that need something handed to a day, such as the doors
//! or the engine's road, are asked of the whole judge beside it in [`crate::tests`].

use crate::drawn::{Street, a_street, a_street_with, key};
use base::{BlockPurpose, Cell, CellRect, TileType, Vec2};
use facts::{BlockLayout, BlockPlan, CityDraft, EventPlan, WorldMap};
use ports::RulesAsk;

/// The tile `along` her route's street from the west corner of its upper front and `across` it; a number below nothing
/// along is in the box before it.
fn on_the_route(street: &Street, along: i32, across: i32) -> Cell {
    street.tile(key(3, 3), along, across)
}

fn refused(street: &Street, plan: &EventPlan, asked: &RulesAsk<'_>, among: &[&EventPlan]) -> bool {
    street.left(plan, asked, among).room == f64::NEG_INFINITY
}

/// A man who paces from the middle of `tile` a tile along the street, or back and forth over `tiles` of it.
fn pacer(street: &Street, tile: Cell, tiles: f64) -> EventPlan {
    let at = street.city().tile_to_world(tile);
    let end = at + Vec2::new(32.0 * tiles, 0.0);
    EventPlan::new(&street.row("homeless_yeller"), at, &[at, end])
}

#[test]
fn a_day_puts_nobody_against_a_bench() {
    const PARK: Cell = Cell::new(9, 9);
    let street = a_street_with(|draft: &mut CityDraft| {
        let rect = draft.so_far().map.lattice().block_rect(PARK);
        let mut layout = BlockLayout::new();
        layout.carve_open_ground(rect);
        draft.plan_block(PARK, BlockPlan::of(BlockPurpose::Park));
        draft.carve_block(PARK, layout);
        draft.fill_rect(rect, TileType::Park);
    });
    let furniture = street.map.park_furniture(PARK).expect("its things");
    let reach = street.row("food_cart").obstructs_within();
    let against = |passes: bool| {
        let rect = street.map.lattice().block_rect(PARK);
        let mut tiles = rect.cells();
        let found = tiles.find(|tile| {
            let at = street.city().tile_to_world(*tile);
            furniture.leaves_her_way(at, reach) == passes
                && furniture.share_hidden(at, Vec2::new(16.0, 46.0)) == 0.0
        });
        street.plan("food_cart", found.expect("a tile of the park"))
    };
    let nothing = RulesAsk::default();
    assert!(refused(&street, &against(false), &nothing, &[]));
    assert!(!refused(&street, &against(true), &nothing, &[]));
}

#[test]
fn a_day_puts_nothing_on_a_routes_way_off_the_street() {
    let way = CellRect::new(70, 62, 2, 2);
    let street = a_street_with(|draft| draft.fill_rect(way, TileType::Forest));
    let beside = street.plan("cafe_tables", way.position + Cell::new(-1, -1));
    assert!(refused(&street, &beside, &street.routes(), &[]));
    assert!(!refused(&street, &beside, &RulesAsk::default(), &[]));
}

#[test]
fn a_day_keeps_her_line_past_the_box_where_her_route_turns_in() {
    let street = a_street();
    let man = pacer(&street, on_the_route(&street, -5, 0), 1.0);
    assert!(refused(&street, &man, &street.routes(), &[]));
    let further = pacer(&street, on_the_route(&street, -25, 0), 1.0);
    assert!(!refused(&street, &further, &street.routes(), &[]));
}

#[test]
fn a_day_keeps_a_way_across_the_street_at_the_box() {
    let street = a_street();
    // Her own side stays free past him; he takes the tiles against the buildings across the road.
    let man = pacer(&street, on_the_route(&street, -5, 3), 1.0);
    assert!(refused(&street, &man, &street.routes(), &[]));
    assert!(!refused(&street, &man, &RulesAsk::default(), &[]));
}

#[test]
fn a_day_puts_nothing_across_the_sidewalk_her_route_is_walked_along() {
    let street = a_street();
    let crew = street.plan("poster_crew_square", on_the_route(&street, 0, 0));
    assert!(refused(&street, &crew, &street.routes(), &[]));
    assert!(!refused(&street, &crew, &RulesAsk::default(), &[]));
}

#[test]
fn a_day_puts_nothing_in_the_end_a_pacing_man_leaves_open() {
    let street = a_street();
    let man = pacer(&street, on_the_route(&street, 3, 1), 6.0);
    let stall = street.plan("market_stall", on_the_route(&street, 9, 6));
    assert!(!refused(&street, &stall, &street.routes(), &[]));
    assert!(refused(&street, &stall, &street.routes(), &[&man]));
}
