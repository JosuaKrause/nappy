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
    let mut play = behind_the_title("day=5");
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

/// Behind the title the first day opens on the way from the park to her door. Lost and begun again it opens at her door.
#[test]
fn the_way_to_the_park_is_shown_behind_the_title_alone() {
    let mut play = behind_the_title("daylight=0.002");
    assert!(play.leave_the_title());
    while !play.advance_the_fade(STEP) {}
    let mut shown_for = 0;
    while !play.is_the_evening_due() {
        shown_for += u32::from(play.day().flow().shot().is_some());
        play.step(STEP, HerKeys::default());
    }
    assert!(shown_for > 60, "{shown_for} steps");
    let step = play.go_on_from(play.flow().mode().number());
    assert_eq!((step, play.run().day()), (day_flow::Step::NextDay, 1));
    let door = play.city().map.stepping_out_position();
    while !play.is_she_walked() {
        assert!(play.day().flow().shot().is_none());
        assert!(play.looks_at().distance_to(door) < 100.0);
        play.step(STEP, HerKeys::default());
    }
}

/// Day 1 has no car on its lesson's way, and none comes in from her first step on; the street behind the title has them all
/// until then. The same day begun again, with no title before it, has none from the start.
#[test]
fn the_cars_of_the_first_day_drive_behind_the_title_and_stay_away_from_her_walk() {
    let query = "daylight=0.002";
    let mut play = behind_the_title(query);
    let cars = |play: &Play| play.counted()[0].cars as i64;
    let all = tuning::crowd_cars(tuning::act_for_day(1));
    assert_eq!(cars(&play), all);
    walk(&mut play, Vec2::ZERO, 60);
    assert_eq!(cars(&play), all, "they are not held there");
    play.leave_the_title();
    while !play.advance_the_fade(STEP) {}
    play.press();
    play.press();
    while !play.is_she_walked() {
        play.step(STEP, HerKeys::default());
    }
    let driving = |play: &Play| {
        let bodies = play.people().crowd().bodies();
        let on_its_way = |place: Vec2| place.distance_to(play.day().her().now().place) < 700.0;
        let near = bodies.iter().filter(|body| on_its_way(body.place));
        near.filter(|body| matches!(body.id, ports::CrowdId::Car(_)))
            .count()
    };
    while !play.is_the_evening_due() {
        play.step(STEP, HerKeys::default());
    }
    assert_eq!(driving(&play), 0);
    play.go_on_from(play.flow().mode().number());
    assert_eq!(cars(&play), 0, "begun again");
}
