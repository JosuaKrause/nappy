//! The beginning of a day as the root joins it: her door, and what stands before her walk.

use super::*;
use facts::WorldMap;
use ports::Crowd;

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
    let (mut shown_for, mut glides, mut glides_at_the_loss) = (0, 0, 0);
    while !play.is_the_evening_due() {
        shown_for += u32::from(play.day().flow().shot().is_some());
        let seen = [0.0, 0.5, 1.0].map(|between| play.view(between).center);
        assert!(seen[1].distance_to(seen[0].lerp(seen[2], 0.5)) < 0.01);
        let is_gliding = u32::from(seen[0] != seen[2]);
        if play.day().flow().shot().is_some() {
            glides += is_gliding;
        } else if play.end().is_some() {
            glides_at_the_loss += is_gliding;
        }
        play.step(STEP, HerKeys::default());
    }
    assert!(shown_for > 60, "{shown_for} steps");
    let both = (glides, glides_at_the_loss);
    assert!(
        glides > 60 && glides_at_the_loss > 5,
        "{both:?} are drawn between two steps"
    );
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

/// The sidewalk below her door is anybody's behind the title, kept free of them from when her door is to open, and theirs again
/// once she is off it: a day with a lesson begins on it, and any other above it.
#[test]
fn nobody_walks_where_she_comes_out_until_she_is_off_it() {
    for (query, stands_on_it) in [("day=1", true), ("day=5", false)] {
        let mut play = behind_the_title(query);
        let ground = play.city().map.doorstep_tiles();
        let grid = play.city().map.grid().clone();
        let is_kept = |play: &Play| {
            let now = play.city().now();
            ground.iter().all(|tile| now.is_obstructed(*tile))
        };
        assert!(!is_kept(&play), "{query}: behind the title");
        if play.leave_the_title() {
            while !play.advance_the_fade(STEP) {}
        }
        assert!(is_kept(&play), "{query}: her door is to open");
        play.press();
        play.press();
        while !play.is_she_walked() {
            play.step(STEP, HerKeys::default());
        }
        walk(&mut play, Vec2::ZERO, 60);
        assert_eq!(is_kept(&play), stands_on_it, "{query}: she stands there");
        if stands_on_it {
            let out = play.people().crowd().bodies();
            assert!(
                out.iter()
                    .all(|body| !ground.contains(&grid.tile_at(body.place)))
            );
        }
        play.put_her(play.day().her().now().place + Vec2::new(200.0, 0.0));
        walk(&mut play, Vec2::ZERO, 1);
        assert!(!is_kept(&play), "{query}: she is gone");
    }
}

/// Nobody presses anything: the first day's view goes to the park and home again, and her door opens for her as it comes
/// there, before she can be walked.
#[test]
fn her_door_opens_as_the_first_days_view_comes_home() {
    let mut play = behind_the_title("");
    play.leave_the_title();
    while !play.advance_the_fade(STEP) {}
    assert!(play.day().flow().shot().is_some());
    let door = play.city().map.stepping_out_position();
    let is_open = |play: &mut Play| {
        let list = picture(play, 1.0);
        !places_of(play, &list, "illustrated/house-fronts/her_door_open").is_empty()
    };
    let mut farthest = 0.0_f64;
    for _ in 0..1_800 {
        walk(&mut play, Vec2::ZERO, 1);
        let off = play.looks_at().distance_to(door);
        if is_open(&mut play) {
            assert!(farthest > 400.0, "the view has been away: {farthest}");
            assert!(off < 100.0, "it opens where nobody sees it: {off}");
            assert!(!play.is_she_walked());
            return;
        }
        farthest = farthest.max(off);
    }
    panic!("her door never opened");
}

/// How many units of the streets are still to be drawn in the dawn that is under way, `None` where it has no events yet.
fn still_to_be_drawn(play: &Play) -> Option<usize> {
    match play.dawning.as_ref()? {
        Dawning::Draws(both) | Dawning::DrawsAhead(both) => {
            Some(both.1.undrawn_within(Vec2::ZERO, f64::INFINITY))
        }
        Dawning::Painted(_)
        | Dawning::Begun(_)
        | Dawning::Planned(_)
        | Dawning::Happens(_)
        | Dawning::Heaped(_)
        | Dawning::Peopled(_)
        | Dawning::Laid(_)
        | Dawning::Done(_) => None,
    }
}

/// The next day dawns behind the evening's screen a piece a picture, and no piece draws more than a few of its streets.
#[test]
fn no_picture_of_the_evening_waits_for_all_that_stands_round_her() {
    let mut play = play("day=8");
    win(&mut play);
    let (mut before, mut drawing) = (None, 0);
    while play.dawn_behind_the_evening() {
        let now = still_to_be_drawn(&play);
        if let (Some(before), Some(now)) = (before, now) {
            assert!(before - now <= 16, "{before} to {now} in one piece");
            drawing += usize::from(before > now);
        }
        before = now;
    }
    assert!(drawing > 2, "all of it in {drawing} pieces");
}

/// Who passes her door as she comes out is named once she walks, where they are by then: the log looks at nothing before.
#[test]
fn the_log_looks_round_her_from_her_first_step_on() {
    let mut run = run_of(4242, &words::run_config(""));
    run.header_mut().set_day(2);
    let mut play = play_that(Opens::AtHerDoor, run, "");
    let is_near = |line: &String| line.contains(" near ");
    while !play.is_she_walked() {
        assert!(!play.take_lines().iter().any(is_near));
        play.step(STEP, HerKeys::default());
    }
    walk(&mut play, Vec2::DOWN, 5);
    assert!(play.take_lines().iter().any(is_near), "the neighbor");
}
