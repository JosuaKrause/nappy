//! A walk through the city the old game made, with every part in its place: this suite combines them all, since what it holds
//! is that they fit, and the order in which the root asks them. What each part answers is its own suite's.

use super::*;
use crate::Files;
use paint::{Layer, Pictures, Shape};
use std::path::Path;

const STEP: f64 = 1.0 / 30.0;

fn read(path: &str) -> String {
    let crates = Path::new(env!("CARGO_MANIFEST_DIR")).parent();
    let file = crates.expect("a crate stands beside the others").join(path);
    std::fs::read_to_string(&file).unwrap_or_else(|why| panic!("{}: {why}", file.display()))
}

/// A table of the pictures the bake last measured, each alone on its sheet: a test has no sheets.
fn regions(sizes: &str) -> String {
    let file = base::Json::parse(sizes).expect("the bake's own file");
    let pictures = file.get("pictures").and_then(base::Json::as_record);
    let mut text = String::from(r#"{"version":1,"pages":{"all":{}},"regions":{"#);
    for (line, (name, size)) in pictures.expect("pictures").iter().enumerate() {
        let size = size.as_list().expect("a size");
        let of = |at: usize| size[at].as_i64().expect("a number");
        let comma = if line == 0 { "" } else { "," };
        text += &format!(
            r#"{comma}"{name}":{{"group":"all","rect":[0,0,{},{}],"size":[{},{}],"at":[0,0]}}"#,
            of(0),
            of(1),
            of(0),
            of(1)
        );
    }
    text + "}}"
}

fn play(query: &str) -> Play {
    let sizes = read("rows/data/picture_sizes.json");
    let regions = regions(&sizes);
    let files = Files {
        regions: &regions,
        sizes: &sizes,
    };
    let made = Rc::new(Made::of(&files).expect("the tables are read"));
    let config = words::run_config(query);
    let text = read("facts/tests/old_game/answers/city-4242.json");
    let city = City::of_a_file(&text, &config, &made).expect("the city is read");
    Play::begin(config, made, city, query)
}

fn walk(play: &mut Play, way: Vec2, steps: u32) {
    for _ in 0..steps {
        play.step(STEP, HerKeys { way, runs: false });
    }
}

/// The list of the picture `between` the last two steps, sorted as the page sorts it.
fn picture(play: &mut Play, between: f64) -> DrawList {
    let list = play.draw(between);
    list.sort();
    list.clone()
}

/// Where each picture whose name begins so stands.
fn places_of(play: &Play, list: &DrawList, begins: &str) -> Vec<Rect> {
    let on = |drawn: &paint::Drawn| match drawn.what {
        Shape::Picture { picture, on, .. } => {
            let name = play.made.pictures.name(picture);
            name.starts_with(begins).then_some(on)
        }
        Shape::Part { .. }
        | Shape::Tiled { .. }
        | Shape::Slanted { .. }
        | Shape::Harbor { .. }
        | Shape::Filled(_)
        | Shape::Outline(_)
        | Shape::Line(..)
        | Shape::Text { .. } => None,
    };
    list.drawn().iter().filter_map(on).collect()
}

const WAYS: [Vec2; 4] = [Vec2::DOWN, Vec2::LEFT, Vec2::UP, Vec2::RIGHT];

#[test]
fn she_walks_the_streets_and_through_no_house() {
    let mut play = play("");
    let begins = play.day().her().now().place;
    for (way, steps) in WAYS.into_iter().cycle().zip([90, 300, 200, 400, 90, 500]) {
        for _ in 0..steps {
            walk(&mut play, way, 1);
            let place = play.day().her().now().place;
            let tile = play.city().now().tile_type_at_world(place);
            assert_ne!(tile, base::TileType::Building, "{place:?}");
        }
    }
    let went = play.day().her().now().place.distance_to(begins);
    assert!(went > 100.0, "she came {went} px far");
}

#[test]
fn nobody_walks_off_the_edge_of_the_world() {
    // A sidewalk at the west edge of the map.
    let mut play = play("?at=20,1000");
    walk(&mut play, Vec2::LEFT, 120);
    let west = play.day().her().now().place.x();
    assert!((0.0..40.0).contains(&west), "she stands at {west}");
}

#[test]
fn she_is_drawn_between_the_last_two_steps_and_so_is_the_camera() {
    let mut play = play("?at=700,1000");
    walk(&mut play, Vec2::LEFT, 12);
    let [from, half, to] = [0.0, 0.5, 1.0].map(|between| picture(&mut play, between));
    let seen = |list: &DrawList| {
        let her = places_of(&play, list, "illustrated/stroller/")[0].position;
        (her, list.now().view.position)
    };
    let (from, half, to) = (seen(&from), seen(&half), seen(&to));
    let went = to.0 - from.0;
    assert!(went.x() < -1.0, "she walks: {went:?}");
    let off = half.0.distance_to(from.0 + went * 0.5);
    // Each picture of a stride has a place of its own on the ground, so she is not to the px where the half would be.
    assert!(off < 1.0, "half way she is {off} px off");
    assert!(half.1.distance_to((from.1 + to.1) * 0.5) < 0.01);
}

#[test]
fn a_picture_at_her_door_has_ground_houses_and_her_in_this_order() {
    let mut play = play("");
    let list = picture(&mut play, 1.0);
    assert!(
        play.take_notes()
            .iter()
            .all(|line| !line.contains("no sheet has"))
    );
    let first = |layer: Layer| list.drawn().iter().position(|drawn| drawn.layer == layer);
    assert!(first(Layer::Ground) < first(Layer::Entities));
    assert!(!places_of(&play, &list, "illustrated/stroller/").is_empty());
    let named = |begins: &str| {
        let pictures = &play.made.pictures;
        let of = |drawn: &&paint::Drawn| matches!(drawn.what, Shape::Picture { picture, .. } | Shape::Part { picture, .. } if pictures.name(picture).starts_with(begins));
        list.drawn().iter().filter(of).count()
    };
    assert!(named("illustrated/ground/") > 20);
    assert!(named("illustrated/city-kit/") > 20 || named("illustrated/") > 60);
}

#[test]
fn the_same_keys_give_the_same_picture() {
    let walked = || {
        let mut play = play("?at=700,1000");
        walk(&mut play, Vec2::RIGHT, 60);
        picture(&mut play, 0.3)
    };
    assert!(walked() == walked());
}

#[test]
fn the_day_grows_dark_and_stays_so() {
    let mut play = play("?daylight=0.01");
    let dusk = picture(&mut play, 1.0).now();
    walk(&mut play, Vec2::ZERO, 90);
    let later = picture(&mut play, 1.0).now();
    assert!(later.lamps > 0.0 && later.daylight <= dusk.daylight);
    assert!(play.day().left() >= 0.0);
}
