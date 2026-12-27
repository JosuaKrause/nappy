//! What the root joins the people and the cars with: each rule is one joint, tried on the old game's city with every part in it.

use super::*;
use crate::tried::{read, table};
use crate::{City, Play, run_config, run_of};
use base::{Color, DrawKind};
use facts::WorldMap;
use paint::{Layer, Pictures, Shape};
use ports::{HerKeys, LaneBodyNow};

const STEP: f64 = 1.0 / 30.0;
/// The main road's first junction west of her home, on whose crosswalk and lanes something always goes on.
const CROSSING: &str = "at=4790,3240";

fn play(query: &str) -> Play {
    let made = Rc::new(Made::of(&table()).expect("the table is read"));
    let config = run_config(query);
    let text = read("facts/tests/old_game/answers/city-4242.json");
    let city = City::of_a_file(&text, &config, &made).expect("the city is read");
    let run = run_of(4242, &config);
    Play::begin(crate::play::tests::plays(), config, made, run, city, query)
}

fn stand(play: &mut Play, steps: u32) {
    let keys = HerKeys {
        way: Vec2::ZERO,
        runs: false,
    };
    for _ in 0..steps {
        play.step(STEP, keys);
    }
}

fn bodies(play: &Play) -> Vec<LaneBodyNow> {
    let bodies = play.people().crowd().bodies();
    bodies.into_iter().cloned().collect()
}

fn is_a_car(body: &LaneBodyNow) -> bool {
    matches!(body.id, CrowdId::Car(_))
}

/// The day says how many there are; the first begins with no car in the streets, any other with all of them, the
/// second too, which walks a lesson as the first does.
#[test]
fn a_day_has_its_people_and_the_first_begins_without_cars() {
    for day in [1, 2, 5] {
        let act = tuning::act_for_day(day);
        let play = play(&format!("day={day}"));
        let [out, _] = play.counted();
        assert_eq!(out.walkers as i64, tuning::crowd_pedestrians(act), "{day}");
        let cars = if day == 1 { 0 } else { tuning::crowd_cars(act) };
        assert_eq!(out.cars as i64, cars, "{day}");
    }
}

/// Everybody is set down round her and stays round her: the field is hers and the camera's is the picture.
#[test]
fn they_are_where_she_is() {
    let mut play = play(&format!("day=5&{CROSSING}"));
    stand(&mut play, 30);
    let her = play.day().her().now().place;
    // The city is five times as wide; how far round her they are is the crowd's own rule.
    let far = 1400.0;
    for body in bodies(&play) {
        let off = body.place - her;
        assert!(off.x().abs() < far && off.y().abs() < far, "{off:?}");
    }
    let [out, seen] = play.counted();
    assert!(
        seen.walkers > 3 && seen.walkers < out.walkers / 2,
        "{seen:?}"
    );
}

#[test]
fn what_is_seen_is_the_picture_with_its_margin_and_the_square_it_turns_in() {
    let view = seen_from(Vec2::new(1000.0, 2000.0));
    assert_eq!(view.shown, Rect::new(840.0 - 160.0, 1820.0, 640.0, 360.0));
    assert_eq!(view.drawn, view.shown.grow(64.0));
    assert_eq!(view.square, Rect::new(680.0, 1680.0, 640.0, 640.0));
}

/// A step as long as the page's own, and the lights with it: a walker goes his pace.
#[test]
fn a_step_is_as_long_as_it_is() {
    let mut play = play(&format!("day=5&{CROSSING}"));
    let before = bodies(&play);
    stand(&mut play, 1);
    let after = bodies(&play);
    let went = before.iter().zip(&after).filter(|(old, new)| {
        let pace = new.place.distance_to(old.place) / STEP;
        !is_a_car(old) && new.speed > 20.0 && (pace - new.speed).abs() < 1.0
    });
    assert!(went.count() > 60);
}

/// Puts her in the way of the nearest who walks, and lets one step go by. Where that was, and who he is.
fn walk_into_somebody(play: &mut Play) -> (Vec2, CrowdId) {
    stand(play, 1);
    let her = play.day().her().now().place;
    let walkers = bodies(play).into_iter();
    let near = walkers
        .filter(|body| !is_a_car(body) && body.speed > 20.0)
        .filter(|body| body.place.distance_to(her) > 60.0)
        .min_by(|a, b| {
            a.place
                .distance_to(her)
                .total_cmp(&b.place.distance_to(her))
        })
        .expect("somebody walks near her");
    let onto = near.place + near.heading * 6.0;
    play.put_her(onto);
    stand(play, 1);
    (onto, near.id)
}

/// A walker who comes over her is put beside her and shoves her, and the shove moves her in her next step.
#[test]
fn whoever_walks_into_her_is_moved_and_shoves_her() {
    let mut play = play(&format!("day=5&{CROSSING}"));
    let (onto, who) = walk_into_somebody(&mut play);
    let there = bodies(&play);
    let he = there.iter().find(|body| body.id == who);
    let apart = he.expect("he is there").place.distance_to(onto);
    assert!((6.0..40.0).contains(&apart), "he is {apart} px off");
    let put = play.day().her().now().place;
    stand(&mut play, 1);
    assert!(play.day().her().now().place.distance_to(put) > 0.3);
}

/// Who bumps into her upsets the baby from the next step on, for a second and more.
#[test]
fn the_baby_feels_them() {
    let mut play = play(&format!("day=5&{CROSSING}"));
    walk_into_somebody(&mut play);
    let felt = play.day().baby.now().excitement;
    stand(&mut play, 20);
    let upset = play.day().baby.now().excitement;
    assert!(upset > felt + 0.5, "{felt} and then {upset}");
    // And what the picture finds coming to her counts them too, which a car's amber caret is reckoned with.
    play.draw(1.0);
    assert!(play.lands.is_some_and(|lands| lands.total > 0.5));
}

/// A look at what the crowd's pictures cost: they are left out, and everybody goes on as ever.
#[test]
fn the_address_can_leave_their_pictures_out() {
    let drawn = |query: &str| {
        let mut play = play(&format!("day=5&{CROSSING}{query}"));
        stand(&mut play, 1);
        let counts = play.draw(1.0).counts();
        let crowd = counts.iter().find(|(kind, _)| *kind == DrawKind::Crowd);
        (crowd.is_some_and(|crowd| crowd.1 > 0), bodies(&play).len())
    };
    let (with, without) = (drawn(""), drawn("&debug=&skip=crowd"));
    assert_eq!((with.0, without.0), (true, false));
    assert_eq!(with.1, without.1);
}

/// Who is in the picture is drawn there, each over a shadow, and between the last two steps.
#[test]
fn they_are_drawn_where_they_are() {
    let mut play = play(&format!("day=5&{CROSSING}"));
    stand(&mut play, 20);
    let before = bodies(&play);
    stand(&mut play, 1);
    let after = bodies(&play);
    let [_, seen] = play.counted();
    let made = Rc::clone(&play.made);
    let mut places = |between: f64| {
        let list = play.draw(between);
        let mut found = [Vec::new(), Vec::new()];
        for drawn in list.drawn() {
            let Shape::Picture { picture, on, .. } = drawn.what else {
                continue;
            };
            let name = made.pictures.name(picture);
            if name.starts_with("illustrated/crowd-walkers/") && name.contains("_body_") {
                assert_eq!(drawn.layer, Layer::Entities);
                assert_ne!(drawn.tint, Color::WHITE, "a coat of their own");
                found[0].push(drawn.feet);
            } else if name.starts_with("illustrated/long-shadows/walker_") {
                assert_eq!(drawn.layer, Layer::Shadows);
                found[1].push(on.position.y());
            }
        }
        found
    };
    let [bodies_seen, shadows] = places(1.0);
    assert!(bodies_seen.len() >= seen.walkers && !shadows.is_empty());
    assert_eq!(bodies_seen.len(), shadows.len());
    let is_at = |list: &[f64], y: f64| list.iter().any(|feet| (feet - y).abs() < 0.01);
    let half = places(0.5)[0].clone();
    let view = seen_from(play.day().her().camera().place())
        .shown
        .grow(-40.0);
    let mut moved = 0;
    for (old, new) in before.iter().zip(&after) {
        if is_a_car(new) || old.id != new.id || !view.has_point(new.place) {
            continue;
        }
        assert!(is_at(&bodies_seen, new.place.y()), "{:?}", new.id);
        assert!(is_at(&half, (old.place.y() + new.place.y()) * 0.5));
        moved += i32::from(old.place.y() != new.place.y());
    }
    assert!(moved > 0, "somebody walks up or down the picture");
}

/// Puts her before the nearest car that drives, and steps until it has struck her or `most` steps are over.
pub(crate) fn before_a_car(play: &mut Play, off: f64) -> LaneBodyNow {
    stand(play, 1);
    let her = play.day().her().now().place;
    let cars = bodies(play).into_iter();
    let car = cars
        .filter(|car| is_a_car(car) && car.speed > 100.0 && car.turn.is_none())
        .min_by(|a, b| {
            a.place
                .distance_to(her)
                .total_cmp(&b.place.distance_to(her))
        })
        .expect("a car drives on day 5");
    play.put_her(car.place + car.heading * (car.nose + off));
    car
}

/// The day is over there. Begun anew she stands at her door again and the crowd is the morning's.
#[test]
fn a_car_that_strikes_her_ends_the_day_and_the_same_day_dawns_again_at_her_door() {
    let mut play = play(&format!("day=5&{CROSSING}"));
    let door = self::play("day=5").day().her().now().place;
    let morning = bodies(&self::play("day=5"));
    before_a_car(&mut play, 2.0);
    play.draw(1.0);
    let mut steps = 0;
    while play.end().is_none() && steps < 30 {
        stand(&mut play, 1);
        steps += 1;
    }
    let end = play.end().expect("it struck her");
    assert_eq!(end.result, base::DayResult::LostHardFail);
    let nerves = play.run().header().nerves();
    assert_eq!(
        play.go_on_from(play.flow().mode().number()),
        day_flow::Step::NextDay
    );
    assert_eq!(play.lands, None, "no picture of the new day was made yet");
    assert!(
        play.day().her().now().place.y() < door.y(),
        "she waits inside"
    );
    assert_eq!(
        play.run().header().nerves(),
        nerves,
        "it was paid as the day ended"
    );
    let again = bodies(&play);
    assert_eq!(again.len(), morning.len());
    stand(&mut play, 30);
    assert!(play.end().is_none(), "it is over with the day");
    assert_eq!(play.day().spec.day_number(), 5);
}

/// A car whose way reaches her has its caret, which goes by what the last picture found: none before there was one.
#[test]
fn a_car_that_comes_at_her_has_its_red_caret() {
    let mut play = play(&format!("day=5&{CROSSING}"));
    let car = before_a_car(&mut play, 70.0);
    let caret = |play: &Play| {
        let crowd = play.people().crowd().seen();
        let seen = crowd.into_iter().find(|seen| seen.id == car.id);
        seen.expect("it is there").caret
    };
    play.lands = None;
    stand(&mut play, 1);
    assert_eq!(caret(&play), None);
    play.draw(1.0);
    stand(&mut play, 1);
    assert!(caret(&play).is_some_and(|caret| caret.is_lethal));
}

/// The ground before her door is kept free until she has walked off it, and is given back then.
#[test]
fn nobody_walks_over_her_doorstep_while_she_stands_on_it() {
    let at = play("").city().map.doorstep_world_position();
    let mut play = play(&format!("at={},{}", at.x(), at.y()));
    let tiles = play.city().map.doorstep_tiles();
    let is_free = |play: &Play| {
        let now = play.city().now();

        tiles.iter().all(|tile| !now.is_obstructed(*tile))
    };
    stand(&mut play, 60);
    assert!(!is_free(&play));
    let grid = play.city().map.grid().clone();
    assert!(
        bodies(&play)
            .iter()
            .filter(|body| !is_a_car(body))
            .all(|body| !tiles.contains(&grid.tile_at(body.place)))
    );
    play.put_her(play.day().her().now().place + Vec2::new(200.0, 0.0));
    stand(&mut play, 1);
    assert!(is_free(&play));
}
