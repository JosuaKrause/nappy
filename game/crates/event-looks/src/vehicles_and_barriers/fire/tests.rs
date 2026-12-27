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

#[test]
fn the_hole_stays_in_its_stretch_of_wall_stepping_west_first_to_get_clear() {
    let unit = |at: f64| (HOLE_ROW, at);
    let tile = base::tuning::TILE_SIZE as f64;
    let mut wide = front(vec![(0.0, 300.0)], 2);
    let free = hole_in(&wide).expect("a hole").x();
    // What stands in its middle pushes it to the nearer side, and west where both are as near.
    wide.roof_units = vec![unit(free - tile * 0.5)];
    let moved = hole_in(&wide).expect("beside").x();
    assert!(moved < free, "{moved} {free}");
    // It reaches no farther than its picture's foot from either end of the stretch.
    let (west, east) = (HOLE_WEST, 300.0 - HOLE_EAST);
    for blocked in 0..60 {
        let mut one = front(vec![(0.0, 300.0)], 2);
        one.roof_units = vec![unit(f64::from(blocked) * 5.0), unit(free - tile * 0.5)];
        if let Some(at) = hole_in(&one) {
            assert!((west..=east).contains(&at.x()), "{blocked}: {}", at.x());
            assert!(one.roof_is_free(HOLE_ROW, at.x() - HOLE_WEST, at.x() + HOLE_EAST));
        }
    }
    // With only the last place at either end free, it burns there.
    let narrow = front(vec![(0.0, 96.0)], 2);
    let middle = 48.0 + HOLE_ASIDE;
    let mut to_the_west = narrow.clone();
    to_the_west.roof_units = vec![unit(middle + HOLE_EAST)];
    let at = hole_in(&to_the_west).expect("in the west").x();
    assert!(at <= middle && at >= HOLE_WEST, "{at}");
    let mut exactly = front(vec![(0.0, 100.0)], 2);
    // The middle is 44, and the west end 33: a unit from 72 on leaves every place up to 41.
    exactly.roof_units = vec![unit(72.0)];
    assert_eq!(hole_in(&exactly).expect("a hole").x(), 36.0);
}

#[test]
fn the_hole_burns_up_to_either_end_of_its_wall_and_goes_west_where_both_ways_are_as_near() {
    // A unit on the roof covers 32 px from where it stands.
    let hole = |width: f64, at: f64| {
        let mut one = front(vec![(0.0, width)], 2);
        one.roof_units = vec![(HOLE_ROW, at)];
        hole_in(&one).map(|hole| hole.x())
    };
    // The picture's foot reaches 33 px west and 31 px east of its middle, which is what is left at each end.
    assert_eq!(hole(110.0, 64.0), Some(33.0));
    assert_eq!(hole(130.0, 34.0), Some(99.0));
    // Six px west of the wall's middle is where it would burn. With what stands there, 48 px west and 48 px
    // east are both free.
    let middle = 200.0 - 6.0;
    assert_eq!(hole(400.0, middle - 17.0), Some(middle - 48.0));
}

#[test]
fn the_hole_stands_over_the_head_of_its_own_wall() {
    for head in [-64.0, -96.0, -160.0] {
        let mut one = front(vec![(0.0, 300.0)], 2);
        one.head = head;
        let at = hole_in(&one).expect("a hole");
        assert_eq!(at.y(), head - kit_fire::HOLE_OVER_THE_HEAD);
    }
}
