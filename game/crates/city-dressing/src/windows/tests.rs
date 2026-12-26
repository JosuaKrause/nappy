use super::*;

fn ask(columns: u32, floors: u32) -> WindowsAsk {
    let windows = (0..floors as i32)
        .flat_map(|y| (0..columns as i32).map(move |x| (Cell::new(x, y), WindowPlace::Open)))
        .collect();
    WindowsAsk {
        columns,
        floors,
        windows,
        to_the_west: Vec::new(),
        has_rooms: true,
    }
}

/// A window with a cooling machine stands over its like, floor by floor.
#[test]
fn every_window_shows_a_look_unlike_the_one_left_of_it_and_the_one_under_it() {
    let cooled = window_rooms::rooms(Kind::Cooled, false)[0].looks()[0].dark();
    for seed in 0..200 {
        let mut deals = WindowDeals::new();
        deals.deal(0, &ask(6, 4), &mut Random::new(seed));
        for y in 0..4 {
            for x in 0..6 {
                let at = Cell::new(x, y);
                let own = deals
                    .look_at(0, at, false)
                    .expect("an open window is dealt");
                for beside in [at + Cell::LEFT, at + Cell::UP] {
                    if let Some(there) = deals.look_at(0, beside, false) {
                        let shared = deals.lights_with(0, at) == deals.lights_with(0, beside);
                        assert!(
                            there != own || shared || own == cooled,
                            "seed {seed} at {at:?}"
                        );
                    }
                }
            }
        }
    }
}

#[test]
fn a_house_moves_in_some_rooms_and_the_column_says_which() {
    let mut moving = 0;
    for seed in 0..50 {
        let mut deals = WindowDeals::new();
        deals.deal(7, &ask(6, 4), &mut Random::new(seed));
        for window in deals.moving_windows(7) {
            moving += 1;
            let in_column = deals.moving_in_column(7, window.x);
            assert!(in_column.iter().any(|&(floor, _)| floor == window.y));
        }
    }
    assert!(moving > 0);
}
