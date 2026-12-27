//! The beginning of a day as the root joins it: her door, and what stands before her walk.

use super::*;

fn is_her_door_open(play: &mut Play) -> bool {
    let list = picture(play, 1.0);
    let shut = places_of(play, &list, "illustrated/house-fronts/her_door_shut");
    let open = places_of(play, &list, "illustrated/house-fronts/her_door_open");
    assert_eq!(shut.len() + open.len(), 1, "her door is in the picture");
    !open.is_empty()
}

/// It opens for her, stands open as long as she is drawn over it, and is shut from then on. The day after it too.
#[test]
fn her_street_door_shuts_behind_her() {
    let mut play = play("day=5");
    play.wait_behind_the_title();
    assert!(!is_her_door_open(&mut play), "behind the title");
    play.leave_the_title();
    for day in [5, 6] {
        assert_eq!(play.run().day(), day);
        assert!(is_her_door_open(&mut play), "she comes out, day {day}");
        while !play.is_she_walked() {
            play.step(STEP, HerKeys::default());
            let doorway = play.city().houses.home_doorway();
            let is_before_it = doorway.has_point(play.day().her().now().place);
            assert!(is_her_door_open(&mut play) || !is_before_it);
        }
        walk(&mut play, Vec2::DOWN, 30);
        assert!(!is_her_door_open(&mut play), "she is gone, day {day}");
        win(&mut play);
        while play.dawn_behind_the_evening() {}
        play.go_on_from(play.flow().mode().number());
    }
}
