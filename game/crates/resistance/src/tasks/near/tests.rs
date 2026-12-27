//! The circle her paths reach round her.

use super::*;
use crate::testing::{Stage, town};

#[test]
fn her_paths_end_at_the_circle_and_go_round_what_is_shut() {
    let mut stage = Stage::on(town());
    let her = stage.city.world_to_tile(stage.her.place);
    let radius = mark_reach(stage.city.map.lattice());
    let open = stage.lend(|around, _| Circle::round_her(around));
    assert!(open.inside.has(&her) && !open.edge.is_empty());
    let center = stage.city.tile_to_world(her);
    let far = |tile: &Cell| stage.city.tile_to_world(*tile).distance_to(center);
    assert!(open.edge.iter().all(|tile| far(tile) >= radius));
    assert!(open.inside.iter().all(|tile| far(tile) < radius));
    let shut = *open.edge.iter().next().expect("one");
    stage.reach.shut = vec![shut];
    let round = stage.lend(|around, _| Circle::round_her(around));
    assert!(!round.edge.has(&shut) && !round.inside.has(&shut));
}

#[test]
fn there_is_no_circle_where_she_stands_on_no_ground() {
    let mut stage = Stage::on(town());
    stage.her.place = Vec2::new(-500.0, -500.0);
    let none = stage.lend(|around, _| Circle::round_her(around));
    assert!(none.edge.is_empty() && none.inside.is_empty());
}
