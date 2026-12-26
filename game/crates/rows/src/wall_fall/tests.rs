use super::*;
use crate::StreetLoop;
use base::palette;

/// A house says the number of its bricks' color, and the heap before it is asked for by that number.
#[test]
fn every_wall_has_a_heap_of_its_own_in_every_color_of_brick() {
    let mut names = Vec::new();
    for wall in Wall::ALL {
        assert_eq!(
            HEAPS[wall as usize].len() as i64,
            palette::colors_of_brick()
        );
        for bricks in 0..palette::colors_of_brick() {
            let fall = WallFall::new(CellRect::default(), wall, Vec2::ZERO, 2, bricks);
            let name = fall.heap();
            assert_eq!(name, format!("fallen_front_{}_{bricks}", wall.word()));
            assert!(StreetLoop::has(name), "{name}");
            assert!(!names.contains(&name), "{name}");
            names.push(name);
        }
    }
}

/// A heap lies in its street and never on the crossing at the end of it.
#[test]
fn a_heap_keeps_off_the_crossings_and_takes_the_street_from_wall_to_wall() {
    let across = Rect::new(100.0, 40.0, 400.0, 240.0);
    let on_it = ground_for_a_heap(across, false);
    assert_eq!(on_it, Rect::new(180.0, 40.0, 240.0, 240.0));
    let up = Rect::new(40.0, 100.0, 288.0, 400.0);
    let on_it = ground_for_a_heap(up, true);
    assert_eq!(on_it, Rect::new(40.0, 180.0, 288.0, 240.0));
    // One too short for both crossings has no ground for one.
    assert!(!ground_for_a_heap(Rect::new(0.0, 0.0, 150.0, 240.0), false).has_area());
}
