//! The rules of where a front burns.

use super::*;

fn front(open_wall: Vec<(f64, f64)>, roof_rows: u32) -> FrontParts {
    FrontParts {
        head: -96.0,
        open_wall,
        roof_rows,
        ..FrontParts::default()
    }
}

#[test]
fn the_hole_burns_in_the_widest_stretch_of_a_roof_wide_and_high_enough() {
    let wide = front(vec![(0.0, 40.0), (100.0, 300.0)], 2);
    let at = hole_in(&wide).expect("a hole");
    assert_eq!(at, Vec2::new(194.0, -96.0 - kit_fire::HOLE_OVER_THE_HEAD));
    assert!(hole_in(&front(vec![(0.0, 95.0)], 2)).is_none());
    assert!(hole_in(&front(vec![(0.0, 300.0)], 1)).is_none());
}

#[test]
fn the_hole_steps_round_what_stands_on_the_roof() {
    let mut wide = front(vec![(0.0, 300.0)], 2);
    wide.roof_units = vec![(HOLE_ROW, 150.0)];
    let at = hole_in(&wide).expect("a hole");
    assert!(wide.roof_is_free(HOLE_ROW, at.x() - HOLE_WEST, at.x() + HOLE_EAST));
}

#[test]
fn the_windows_burn_from_the_top_floor_down_and_leave_out_what_is_kept() {
    let mut house = front(Vec::new(), 0);
    let window = |x: i32, y: i32| (Cell::new(x, y), Vec2::new(f64::from(x), f64::from(y)));
    house.windows = vec![window(0, 0), window(1, 1), window(0, 1)];
    house.kept_from_fire = vec![Cell::new(0, 0)];
    house.shops = vec![Vec2::new(9.0, 9.0)];
    let order: Vec<Vec2> = lay_out(&house).iter().map(|piece| piece.at).collect();
    assert_eq!(
        order,
        [
            Vec2::new(9.0, 9.0),
            Vec2::new(1.0, 1.0),
            Vec2::new(0.0, 1.0)
        ]
    );
}
