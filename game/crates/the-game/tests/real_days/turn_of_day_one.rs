//! Day 1's thought to turn on real days: whichever sidewalk of her street she walks straight on along, it comes on her way
//! over the crossing street and before anything stops her (inbox #3062 in amber-hedgehog), and it says nothing to one who turns
//! by herself. It spans the route, what the dawn stands ahead of its bend, the camera and `hints`, so only the whole day can hold it;
//! when it is said and when not, case by case, is `hints`'. What shuts the street ahead is barriers in city 4242 and a thing on each
//! sidewalk in the other. With `OLD_SWEEPS=all` twenty more cities are asked.

use super::rig::{self, STEP};
use base::{Rect, Vec2};
use facts::{TutorialRoute, WorldMap};
use ports::{LessonRoutes, Told};
use routes::LaidWalks;
use the_game::Play;

/// What came of one walk: how far past the crossing street's near side she was as the thought came, and as she was stopped.
struct Walked {
    told_at: Option<f64>,
    stopped_at: Option<f64>,
    /// How far past the crossing street's near side its near and its far curb lie.
    curbs: [f64; 2],
}

fn first_walk(play: &Play) -> TutorialRoute {
    let walks = LaidWalks::on(play.city().now());
    let walk = rows::DaySpec::for_day(1, play.config().day_length_for(1)).tutorial_walk();
    walks.route_for(walk).expect("the first day's walk").clone()
}

fn tells_the_turn(play: &Play) -> bool {
    play.told()
        .iter()
        .any(|told| matches!(told, Told::ThoughtPutUp(thought) if thought.hint == "turn_here"))
}

/// Along her street on its sidewalk `side`, 0 the upper, until something stops her past the crossing street. One who
/// `turns` goes the way the route goes as soon as she stands on that street's near sidewalk.
fn walk(seed: i64, side: usize, turns: bool) -> Walked {
    let mut play = rig::play(seed, seed, "day=1&invincible");
    let route = first_walk(&play);
    let bend = route.bend().expect("the first walk turns").clone();
    let way = bend.came_by().to_vec2();
    let (line, junction, curbs) = {
        let city = play.city().now();
        let lattice = city.map.lattice();
        let junction: Rect = city.tile_rect_to_world(lattice.box_rect(route.junctions()[1]));
        let street = lattice.streets(true);
        let far = junction.size.x() - street.sidewalk_px();
        let line = city.tile_rect_to_world(bend.corners[side]).center().y();
        (line, junction, [street.sidewalk_px(), far])
    };
    let near = if way.x() > 0.0 {
        junction.position.x()
    } else {
        junction.end().x()
    };
    let along = |at: Vec2| (at.x() - near) * way.x();
    let mut walked = Walked {
        told_at: None,
        stopped_at: None,
        curbs,
    };
    let (mut was, mut stood, mut aside) = (rig::her(&play), 0.0, false);
    for _ in 0..(40.0 / STEP) as u32 {
        let her = rig::her(&play);
        // The truck stands on the sidewalk she comes out on, so she walks the lower one as far as the crosswalk.
        let is_near = along(her) > 0.0;
        let line = if is_near || side == 1 {
            line
        } else {
            lower_line(&play, &route)
        };
        let off = line - her.y();
        aside = off.abs() > if aside { 2.0 } else { 12.0 };
        let heads = if turns && along(her) > curbs[0] * 0.5 {
            bend.way_on().to_vec2()
        } else if aside {
            Vec2::new(0.0, off.signum())
        } else {
            way
        };
        rig::step(&mut play, heads, false);
        let her = rig::her(&play);
        if tells_the_turn(&play) {
            walked.told_at.get_or_insert(along(her));
        }
        stood = if her.distance_to(was) < 0.5 {
            stood + STEP
        } else {
            0.0
        };
        was = her;
        if along(her) > curbs[1] && stood > 0.5 {
            walked.stopped_at = Some(along(her));
            break;
        }
        if turns && (her.y() - junction.center().y()).abs() > junction.size.y() {
            break;
        }
    }
    walked
}

/// The middle of the lower sidewalk of her own street.
fn lower_line(play: &Play, route: &TutorialRoute) -> f64 {
    let bend = route.bend().expect("the first walk turns");
    let city = play.city().now();
    city.tile_rect_to_world(bend.corners[1]).center().y()
}

fn cities() -> Vec<i64> {
    let mut cities = vec![4242, 1];
    if rig::is_the_large_set_asked_for() {
        cities.extend(2..=21);
    }
    cities
}

#[test]
fn the_thought_to_turn_comes_as_she_crosses_on_either_sidewalk_and_before_she_is_stopped() {
    for seed in cities() {
        for side in 0..2 {
            let walked = walk(seed, side, false);
            let told = walked
                .told_at
                .unwrap_or_else(|| panic!("seed {seed}, sidewalk {side}: it never comes"));
            let stopped = walked
                .stopped_at
                .unwrap_or_else(|| panic!("seed {seed}, sidewalk {side}: nothing stops her"));
            let [near, far] = walked.curbs;
            assert!(
                (near..far).contains(&told) && told < stopped,
                "seed {seed}, sidewalk {side}: at {told}, between the curbs at {near} and {far}; stopped at {stopped}"
            );
        }
    }
}

#[test]
fn one_who_turns_by_herself_is_told_nothing() {
    for seed in cities() {
        for side in 0..2 {
            let told = walk(seed, side, true).told_at;
            assert_eq!(told, None, "seed {seed}, sidewalk {side}");
        }
    }
}
