//! The circle her paths reach round her.

use super::*;
use crate::tasks::lending::Bench;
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

#[test]
fn a_thing_near_the_mark_is_drawn_on_the_circle_out_of_her_view_and_else_the_nearest_stands_in() {
    let mut stage = Stage::on(town());
    let her = stage.city.world_to_tile(stage.her.place);
    let mark = stage.her.place;
    let circle = stage.lend(|around, _| Circle::round_her(around));
    let row = stage.rows.by_id("homeless_yeller").expect("a row");
    let edge: Vec<Cell> = circle.edge.iter().copied().collect();
    let close = her + Cell::new(0, 1);
    let candidates = [close, edge[0]];
    let mut bench = Bench::where_a_way(true);
    let drawn = bench.lend(&mut stage, |lent| pick_near(&candidates, &row, mark, lent));
    assert_eq!(drawn, Some(edge[0]), "the circle's, not the nearer");
    let farther = her + Cell::new(0, 3);
    let inside = [farther, close];
    let drawn = bench.lend(&mut stage, |lent| pick_near(&inside, &row, mark, lent));
    assert_eq!(drawn, Some(close));
    assert!(
        stage
            .said()
            .iter()
            .any(|line| line.starts_with("nothing qualifies"))
    );
}
