//! The escape's walk stays joined past what stands.

use super::WalkGround;
use crate::drawn::{Street, a_street_with, an_escape};
use base::{Cell, CellRect, TileType};
use facts::{CityDraft, EventPlan, WorldMap};

/// The block south of the street the walk goes along, with an alley one tile wide down into it.
const BLOCK: Cell = Cell::new(7, 7);

fn alley(draft: &CityDraft) -> CellRect {
    let block = draft.so_far().map.lattice().block_rect(BLOCK);
    CellRect::new(block.position.x + 4, block.position.y, 1, block.size.y)
}

fn down_the_alley(street: &Street, along: i32) -> Cell {
    let block = street.map.lattice().block_rect(BLOCK);
    Cell::new(block.position.x + 4, block.position.y + along)
}

fn accepts(street: &Street, walk: &facts::DayWalk, along: i32) -> bool {
    let candidate = street.plan("skip", down_the_alley(street, along));
    let standing: [EventPlan; 0] = [];
    WalkGround::new(street.city(), &standing, walk).accepts(street.city(), &candidate)
}

#[test]
fn nothing_cuts_a_way_that_was_there_though_every_sidewalk_stays_open() {
    let through = a_street_with(|draft| {
        let way = alley(draft);
        draft.fill_rect(way, TileType::Alley);
    });
    let walk = an_escape(&through);
    assert!(
        !accepts(&through, &walk, 5),
        "the alley is the only way past"
    );
    let shut = a_street_with(|_| {});
    assert!(shut.city().tile_at(down_the_alley(&shut, 5)) != TileType::Alley);
}

#[test]
fn an_end_of_the_walk_is_not_shut_into_a_pocket() {
    let street = a_street_with(|draft| {
        let way = alley(draft);
        let pocket = CellRect::new(way.position.x, way.position.y, 1, 8);
        draft.fill_rect(pocket, TileType::Alley);
    });
    let mut walk = an_escape(&street);
    assert!(accepts(&street, &walk, 5), "a dead end nobody has to reach");
    let at = street.city().tile_to_world(down_the_alley(&street, 7));
    if let facts::DayWalk::Escape(escape) = &mut walk {
        escape.ends.push(at);
    }
    assert!(!accepts(&street, &walk, 5));
}
