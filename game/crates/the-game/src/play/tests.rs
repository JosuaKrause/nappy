//! A walk through the city the old game made, with every part in its place: this suite combines them all, since what it holds
//! is that they fit, and the order in which the root asks them. What each part answers is its own suite's.

use super::*;
use paint::{Layer, Pictures, Shape};
use std::path::Path;

const STEP: f64 = 1.0 / 30.0;

fn read(path: &str) -> String {
    let crates = Path::new(env!("CARGO_MANIFEST_DIR")).parent();
    let file = crates.expect("a crate stands beside the others").join(path);
    std::fs::read_to_string(&file).unwrap_or_else(|why| panic!("{}: {why}", file.display()))
}

/// The page's table over the pictures the bake last measured, all on one sheet: a test has no sheets.
fn table() -> String {
    let file = read("rows/data/picture_sizes.json");
    let file = base::Json::parse(&file).expect("the bake's own file");
    let pictures = file.get("pictures").and_then(base::Json::as_record);
    let mut lines: Vec<String> = pictures
        .expect("pictures")
        .iter()
        .map(|(name, size)| {
            let size = size
                .as_list()
                .expect("a size")
                .iter()
                .map(|part| part.as_i64().expect("a number"));
            let [wide, high, x, y, drawn_wide, drawn_high] = *size.collect::<Vec<_>>() else {
                panic!("six numbers");
            };
            format!("{name} 0 0 0 {drawn_wide} {drawn_high} {x} {y} {wide} {high}")
        })
        .collect();
    lines.sort();
    format!(
        "pictures 1\n1 {}\nall 0\n{}\nrest\n{{\"pictures\":{{}},\"figures\":{{}}}}\n",
        lines.len(),
        lines.join("\n")
    )
}

fn play(query: &str) -> Play {
    let made = Rc::new(Made::of(&table()).expect("the table is read"));
    let config = words::run_config(query);
    let text = read("facts/tests/old_game/answers/city-4242.json");
    let city = City::of_a_file(&text, &config, &made).expect("the city is read");
    let run = run_of(city.map.city_seed(), &config);
    Play::begin(config, made, run, city, query)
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

/// The maker, the routes, the regions and the dressing meet here for the first time, so this holds their answers to each
/// other to what the old game wrote of the same city.
#[test]
fn the_city_of_a_seed_is_the_one_the_old_game_made() {
    let made = Rc::new(Made::of(&table()).expect("the table is read"));
    let config = words::run_config("");
    let mut trace = RunTrace::new();
    let city = City::of_a_seed(4242, &config, &made, &mut trace);
    assert!(trace.take().iter().all(|note| note.kind != "fault"));
    let places = [
        "",
        "?at=700,1000",
        "?at=2000,3000",
        "?at=5000,1500",
        "?at=4000,6200",
    ];
    let mut made_here = Play::begin(config.clone(), made, run_of(4242, &config), city, "");
    let mut recorded = play("");
    for query in places {
        for play in [&mut made_here, &mut recorded] {
            if let Some(at) = words::place(query, "at") {
                play.day
                    .her
                    .carry_out(&[ports::HerOrder::ResetAt(at, Vec2::DOWN)]);
            }
        }
        let (here, there) = (picture(&mut made_here, 1.0), picture(&mut recorded, 1.0));
        assert!(here.drawn().len() > 50, "{query} shows the city");
        assert!(
            here == there,
            "{query}: {} and {}",
            here.drawn().len(),
            there.drawn().len()
        );
    }
}

/// Two pictures a step, as on a screen of 60 a second. On the old phone's page both she and the camera stood for one picture and
/// went on in the next.
#[test]
fn from_picture_to_picture_she_and_the_camera_go_on_evenly() {
    let mut play = play("?at=700,1000");
    walk(&mut play, Vec2::DOWN, 12);
    let mut places = Vec::new();
    for _ in 0..8 {
        walk(&mut play, Vec2::DOWN, 1);
        for between in [0.0, 0.5] {
            let seen = play.day.her.seen();
            let her = seen.place_before.lerp(seen.place, between);
            places.push([her.y(), picture(&mut play, between).now().view.position.y()]);
        }
    }
    for which in [0, 1] {
        let went: Vec<f64> = places
            .windows(2)
            .map(|two| two[1][which] - two[0][which])
            .collect();
        assert!(went.iter().all(|px| *px > 1.0), "{went:?}");
        let uneven = went.windows(2).map(|two| (two[1] - two[0]).abs());
        assert!(uneven.fold(0.0, f64::max) < 0.25, "{went:?}");
    }
}
