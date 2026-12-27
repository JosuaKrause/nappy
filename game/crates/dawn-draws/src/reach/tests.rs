//! Rules of the reach from home.

use super::*;
use crate::tests::{city, rows};
use facts::CityNow;

/// A square of sidewalk with a house row across it but for a gap at x 5.
fn walled() -> Vec<(i32, i32)> {
    (0..12).filter(|x| *x != 5).map(|x| (x, 6)).collect()
}

fn blocker(city: CityNow<'_>, tile: Cell) -> EventPlan {
    let rows = rows();
    let row = rows.by_id("market_stall").expect("a row with a body");
    EventPlan::new(&row, city.tile_to_world(tile), &[])
}

#[test]
fn a_body_in_the_one_gap_takes_the_far_side_away_however_it_is_asked() {
    let draft = city(12, &walled());
    let city = draft.so_far();
    let far = Cell::new(2, 10);
    let mut searched = Reach::of(city, &[]);
    let mut ahead = Reach::of(city, &[]);
    assert!(searched.reaches(far));
    assert!(searched.would_reach(city, far, &[]));
    let plan = blocker(city, Cell::new(5, 6));
    assert!(!searched.would_reach(city, far, &[&plan]));
    searched.shut_more(city, &[&plan]);
    ahead.keep_flooded_ahead();
    ahead.shut_more(city, &[&plan]);
    assert!(ahead.work_ahead(city, &mut || false));
    assert!(!searched.reaches(far));
    assert!(!ahead.reaches(far));
    assert!(searched.way_from_home(far).is_empty());
    assert!(searched.is_shut(Cell::new(5, 6)));
    assert_eq!(searched.times_shut_more(), 1);
}

#[test]
fn a_way_from_home_is_a_tile_a_step_and_as_short_as_a_walk_can_be() {
    let draft = city(12, &walled());
    let city = draft.so_far();
    let reach = Reach::of(city, &[]);
    let tile = Cell::new(9, 9);
    let way = reach.way_from_home(tile);
    assert_eq!(way.first(), Some(&reach.home));
    assert_eq!(way.last(), Some(&tile));
    assert!(
        way.windows(2)
            .all(|pair| steps_between(pair[0], pair[1]) == 1)
    );
    let through_the_gap = Cell::new(5, 6);
    let shortest =
        steps_between(reach.home, through_the_gap) + steps_between(through_the_gap, tile);
    assert_eq!(way.len() as i32 - 1, shortest);
}
