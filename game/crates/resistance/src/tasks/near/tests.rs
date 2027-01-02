//! The circle her paths reach round her.

use super::*;
use crate::tasks::lending::Bench;
use crate::testing::{Siting, Stage, town, town_with};
use base::TileType;
use ports::DaysPlans;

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
    let drawn = bench.lend(&mut stage, |lent| {
        pick_near(&candidates, &row, mark, WayOnFoot::AlongARoad, lent)
    });
    assert_eq!(drawn, Some(edge[0]), "the circle's, not the nearer");
    let farther = her + Cell::new(0, 3);
    let inside = [farther, close];
    let drawn = bench.lend(&mut stage, |lent| {
        pick_near(&inside, &row, mark, WayOnFoot::AlongARoad, lent)
    });
    assert_eq!(drawn, Some(close));
    assert!(
        stage
            .said()
            .iter()
            .any(|line| line.starts_with("nothing qualifies"))
    );
}

#[test]
fn a_stand_in_is_on_open_ground_she_reaches_out_of_her_view_and_in_no_other_plan() {
    let mut stage = Stage::on(town());
    let her = stage.city.world_to_tile(stage.her.place);
    let mark = stage.her.place;
    let row = stage.rows.by_id("delivery_van").expect("a row");
    let (close, farther) = (her + Cell::new(3, 0), her + Cell::new(12, 0));
    let at = stage.city.tile_to_world(close);
    let candidates = [close, farther];
    let chosen = |stage: &mut Stage| {
        let mut bench = Bench::where_a_way(true);
        bench.lend(stage, |lent| {
            nearest_to_the_mark(&candidates, &row, mark, WayOnFoot::AlongARoad, lent)
        })
    };
    let mut siting = Siting::that_allows(StartRule::LegalGround);
    siting.by_the_view = true;
    stage.siting = Some(siting.clone());
    assert_eq!(chosen(&mut stage), Some(close));
    let mut refused = siting.clone();
    refused.refused = vec![(StartRule::LegalGround, at)];
    stage.siting = Some(refused);
    assert_eq!(chosen(&mut stage), Some(farther));
    stage.siting = Some(siting);
    stage.reach.shut = vec![close];
    assert_eq!(chosen(&mut stage), Some(farther));
    stage.reach.shut.clear();
    stage.view.picture = base::Rect::at(at - Vec2::new(8.0, 8.0), Vec2::new(16.0, 16.0));
    assert_eq!(chosen(&mut stage), Some(farther));
    stage.view.picture = base::Rect::at(Vec2::ZERO, Vec2::ZERO);
    let mut there = facts::EventPlan::new(&row, at, &[]);
    there.face(Vec2::RIGHT);
    stage.plans.add(there);
    assert_eq!(chosen(&mut stage), Some(farther));
}

#[test]
fn a_thing_of_a_task_is_put_down_with_none_of_its_drawing_in_her_picture() {
    let mut stage = Stage::on(town());
    let mut siting = Siting::that_allows(StartRule::LegalGround);
    siting.by_the_view = true;
    stage.siting = Some(siting);
    let her = stage.city.world_to_tile(stage.her.place);
    let row = stage.rows.by_id("homeless_yeller").expect("a row");
    let (near, far) = (her + Cell::new(0, 1), her + Cell::new(0, 9));
    let at = stage.city.tile_to_world(near);
    let mut bench = Bench::where_a_way(true);
    // Three tiles to each side and four up and down: just in and just out.
    let edges = [
        (Vec2::LEFT, 96.0),
        (Vec2::RIGHT, 96.0),
        (Vec2::UP, 128.0),
        (Vec2::DOWN, 128.0),
    ];
    for (side, edge) in edges {
        for (off, takes) in [(-1.0, far), (1.0, near)] {
            let seen = at + side * (edge + off);
            stage.view.picture = base::Rect::at(seen - Vec2::new(0.5, 0.5), Vec2::new(1.0, 1.0));
            let mark = stage.her.place;
            let found = bench.lend(&mut stage, |lent| {
                nearest_to_the_mark(&[near, far], &row, mark, WayOnFoot::AlongARoad, lent)
            });
            assert_eq!(found, Some(takes), "{side:?} {off}");
        }
    }
}

#[test]
fn her_paths_go_down_as_they_go_every_other_way() {
    let mut stage = Stage::on(town());
    let her = stage.city.world_to_tile(stage.her.place);
    let circle = stage.lend(|around, _| Circle::round_her(around));
    let reaches = |toward: fn(Cell) -> i32| circle.edge.iter().any(|&tile| toward(tile - her) > 0);
    assert!(reaches(|off| off.y), "down");
    assert!(reaches(|off| -off.y), "up");
    assert!(reaches(|off| off.x), "right");
    assert!(reaches(|off| -off.x), "left");
}

/// A task's thing may stand on a square as on a sidewalk.
#[test]
fn a_square_is_ground_for_a_task_where_the_step_names_it() {
    let square = base::CellRect::new(2, 2, 2, 2);
    let mut stage = Stage::on(town_with(|draft, _| {
        for y in 2..4 {
            for x in 2..4 {
                draft.set_tile(Cell::new(x, y), TileType::Square);
            }
        }
        draft.add_square(square);
    }));
    let kinds = [TileType::Sidewalk as i64, TileType::Square as i64];
    let tiles = stage.lend(|around, _| tiles_of(around, &kinds));
    assert!(tiles.contains(&Cell::new(3, 3)));
}
