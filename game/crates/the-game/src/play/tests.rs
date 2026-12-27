//! A walk through the city the old game made, with every part in its place: this suite combines them all, since what it holds
//! is that they fit, and the order in which the root asks them. What each part answers is its own suite's.

use super::*;
use paint::{Layer, Pictures, Shape};
use ports::Dressing;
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
    let noon = picture(&mut self::play(""), 1.0).now();
    assert!(noon.lamps == 0.0 && noon.light != later.light);
    assert!(play.day().left() >= 0.0);
}

/// The maker, the routes, the regions and the dressing meet here for the first time, so this holds their answers to each
/// other to what the old game wrote of the same city.
#[test]
fn the_city_of_a_seed_is_the_one_the_old_game_made() {
    let made = Rc::new(Made::of(&table()).expect("the table is read"));
    let config = words::run_config("");
    let mut trace = RunTrace::new();
    let city = City::of_a_seed(4242, &config, &made, &mut trace).expect("a city");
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

// **Who is handed to whom.** Each part holds what it does with what it is handed; that it is handed it at all is held here, by
// what she meets.

/// Day `day` of the recorded city's run, once `settled` were settled in on the days before it.
fn play_on_day(day: i64, settled: &[(i64, Cell)]) -> Play {
    let made = Rc::new(Made::of(&table()).expect("the table is read"));
    let config = words::run_config("");
    let text = read("facts/tests/old_game/answers/city-4242.json");
    let city = City::of_a_file(&text, &config, &made).expect("the city is read");
    let mut run = run_of(city.map.city_seed(), &config);
    run.header_mut().set_day(day);
    for (on_day, block) in settled {
        run.settled_mut().remember(*on_day, *block);
    }
    Play::begin(config, made, run, city, "")
}

fn put(play: &mut Play, at: Vec2) {
    let orders = [ports::HerOrder::ResetAt(at, Vec2::DOWN)];
    play.day.her.carry_out(&orders);
}

/// The names of the pictures on the list that begin so, however much of each is drawn.
fn names(play: &Play, list: &DrawList, begins: &str) -> Vec<String> {
    let pictures = &play.made.pictures;
    let of = |drawn: &paint::Drawn| match drawn.what {
        Shape::Picture { picture, .. } | Shape::Part { picture, .. } => {
            Some(pictures.name(picture))
        }
        Shape::Tiled { .. }
        | Shape::Slanted { .. }
        | Shape::Harbor { .. }
        | Shape::Filled(_)
        | Shape::Outline(_)
        | Shape::Line(..)
        | Shape::Text { .. } => None,
    };
    let named = list.drawn().iter().filter_map(of);
    named
        .filter(|name| name.starts_with(begins))
        .map(str::to_owned)
        .collect()
}

/// Where the first `thing` of what is a park today stands, if there is one.
fn found_in_a_park(play: &Play, thing: &str) -> Option<Vec2> {
    let map = &play.city.map;
    let arcs = play.run.attempt_spend().block_arcs();
    let is_park =
        |block: &Cell| arcs.purpose_of(map.plans_by_block(), *block) == base::BlockPurpose::Park;
    let blocks = map.blocks_with_plans().into_iter();
    let mut things = blocks
        .filter(is_park)
        .filter_map(|block| map.park_furniture(block))
        .flat_map(|park| park.others());
    let found = things.find(|here| here.thing() == thing)?;
    Some(found.at())
}

/// The recorded city with a fountain in a park, and where it stands. Its own parks have none on day 1; what stands in a park
/// is drawn by the city's number, so the same streets under other numbers have one soon.
fn play_with_a_fountain() -> (Play, Vec2) {
    let made = Rc::new(Made::of(&table()).expect("the table is read"));
    let config = words::run_config("");
    let text = read("facts/tests/old_game/answers/city-4242.json");
    let numbered = |number: i64| {
        let text = text.replace("\"seed\":4242", &format!("\"seed\":{number}"));
        let city = City::of_a_file(&text, &config, &made).expect("the city is read");
        let run = run_of(city.map.city_seed(), &config);
        Play::begin(config.clone(), Rc::clone(&made), run, city, "")
    };
    let mut plays = (1..40).map(numbered);
    let found = plays.find_map(|play| {
        let at = found_in_a_park(&play, crate::made::FOUNTAIN)?;
        Some((play, at))
    });
    found.expect("two of five parks have one")
}

#[test]
fn a_parks_lamp_stops_her() {
    let mut play = play("");
    let lamp = found_in_a_park(&play, "park_lamp").expect("its parks are lit");
    put(&mut play, lamp - Vec2::RIGHT * 60.0);
    let mut nearest = f64::INFINITY;
    for _ in 0..60 {
        walk(&mut play, Vec2::RIGHT, 1);
        nearest = nearest.min(play.day().her().now().place.distance_to(lamp));
    }
    let body = tuning::PLAYER_BODY_RADIUS;
    assert!((body..50.0).contains(&nearest), "she came to {nearest} px");
}

/// The fountain, the statue and the slide are in the way of whoever chases her, who asks the ground and not her list.
#[test]
fn a_parks_fountain_is_in_the_way_of_whoever_chases_her() {
    use facts::WorldMap;
    let (play, fountain) = play_with_a_fountain();
    let tile = play.city.map.grid().tile_at(fountain);
    assert!(play.city.now().is_obstructed(tile));
}

#[test]
fn the_first_day_begins_on_the_sidewalk_before_her_door_looking_the_way_the_lesson_goes() {
    let play = play("");
    let (map, her) = (&play.city.map, play.day().her().now());
    let door = map.stepping_out_position();
    let sidewalk = map.doorstep_world_position();
    assert!(sidewalk.y() > door.y(), "the door is up a step");
    assert_eq!(her.place, Vec2::new(door.x(), sidewalk.y()));
    let lesson = play.day().streets.tutorial().expect("day 1 walks one");
    assert_eq!(her.facing, lesson.facing_from(sidewalk));
    assert_ne!(her.facing, Vec2::DOWN, "the street runs across");
}

#[test]
fn the_curbs_of_the_days_way_are_yellow() {
    let mut play = play("");
    let list = picture(&mut play, 1.0);
    let curbs = names(&play, &list, "illustrated/ground/curb");
    let is_yellow = |name: &&String| name.ends_with("_on_the_route");
    let yellow = curbs.iter().filter(is_yellow).count();
    assert!(yellow > 0 && yellow < curbs.len(), "{curbs:?}");
}

/// Its pictures go round by the scenery's clock, and it lies on the stone.
#[test]
fn a_fountain_has_water_that_moves() {
    let (mut play, fountain) = play_with_a_fountain();
    put(&mut play, fountain + Vec2::DOWN * 90.0);
    let mut seen = Vec::new();
    for _ in 0..3 {
        walk(&mut play, Vec2::ZERO, 4);
        let list = picture(&mut play, 1.0);
        let here = names(&play, &list, "illustrated/park-things/fountain");
        let [stone, water] = &here[..] else {
            panic!("{here:?}");
        };
        assert!(stone.ends_with("fountain") && water.contains("fountain_water_"));
        seen.push(water.clone());
    }
    assert!(seen[0] != seen[1] && seen[1] != seen[2], "{seen:?}");
}

#[test]
fn the_traffic_lights_change() {
    let mut play = play("");
    let light = play.city.signals.heads()[0].place();
    put(&mut play, light + Vec2::DOWN * 60.0);
    let mut seen = std::collections::BTreeSet::new();
    for _ in 0..40 {
        walk(&mut play, Vec2::ZERO, 30);
        let list = picture(&mut play, 1.0);
        seen.insert(names(&play, &list, "illustrated/street-fixtures/signal_"));
    }
    assert!(seen.len() >= 3, "{seen:?}");
}

/// What the baby's step made of the baby reaches her, who shows it and is told by it whether she may be hinted at; and a
/// baby that cries is quiet again at once while no part ends the day for it.
#[test]
fn she_hears_of_the_baby_and_no_cry_lasts() {
    let mut play = play("");
    let (mut cues, mut awake, mut most) = (Vec::new(), Vec::new(), 0.0_f64);
    for step in 0..7200 {
        let way = WAYS[step / 90 % 4];
        play.step(STEP, HerKeys { way, runs: true });
        let (her, baby) = (&play.day.her, &play.day.baby);
        assert_ne!(baby.now().state, base::BabyState::Crying, "step {step}");
        assert_eq!(her.seen().cue, baby.cue());
        let is_awake = baby.now().state == base::BabyState::Awake;
        assert_eq!(her.now().baby_is_awake, is_awake);
        cues.push(baby.cue());
        awake.push(is_awake);
        most = most.max(baby.now().excitement);
    }
    cues.dedup();
    assert!(cues.len() > 1, "the baby showed something: {cues:?}");
    assert!(most > 90.0, "it was near crying: {most}");
}

/// An order to the camera begins from the picture that was drawn last, which the camera is told to note in every step.
#[test]
fn the_camera_leaves_for_another_place_from_the_picture_she_was_in() {
    let mut play = play("?at=700,1000");
    walk(&mut play, Vec2::RIGHT, 60);
    let before = play.day.her.camera().drawn_from(1.0);
    let far = before + Vec2::RIGHT * 2000.0;
    play.orders.push(ports::HerOrder::FocusCameraOn(far));
    walk(&mut play, Vec2::ZERO, 1);
    let after = play.day.her.camera().drawn_from(0.0);
    assert!(before.distance_to(after) < 8.0, "{before:?} to {after:?}");
    // Carried out once: an order given anew in each step would begin its ease anew and never come there.
    walk(&mut play, Vec2::ZERO, 120);
    let there = play.day.her.camera().drawn_from(1.0);
    assert!(there.distance_to(far) < 1.0, "{there:?} for {far:?}");
}

/// Garbage is laid where the houses say it may lie.
#[test]
fn no_garbage_lies_in_a_way_into_a_house() {
    use ports::Fronts;
    let play = play_on_day(13, &[]);
    let laid = play.city.dressing.laid();
    let doors = play.city.houses.doorways();
    assert!(laid.len() > 50 && doors.len() > 50);
    // Litter blows anywhere; what is put down is not.
    let put_down = |what: &str| !what.contains("litter");
    let mut heaps = laid.iter().filter(|(what, _)| put_down(what)).peekable();
    assert!(heaps.peek().is_some());
    for (what, at) in heaps {
        assert!(
            !doors.iter().any(|door| door.has_point(*at)),
            "{what} {at:?}"
        );
    }
}

/// What the day laid is handed to who draws it.
#[test]
fn the_garbage_of_the_day_is_drawn() {
    let mut play = play_on_day(13, &[]);
    let (what, at) = play.city.dressing.laid()[0];
    put(&mut play, at + Vec2::DOWN * 40.0);
    let list = picture(&mut play, 1.0);
    let drawn = names(&play, &list, "");
    assert!(drawn.iter().any(|name| name == what), "{what} in {drawn:?}");
}

/// Day 2's lesson leads to a park of its own. One she has settled in this act is spoiled, so that day walks none.
#[test]
fn no_lesson_leads_to_a_park_she_has_settled_in() {
    let fresh = play_on_day(2, &[]);
    let park = fresh.day.streets.tutorial().expect("a lesson").park_block();
    let used = play_on_day(2, &[(1, park)]);
    assert!(used.day.streets.tutorial().is_none());
    let elsewhere = play_on_day(2, &[(1, park + Cell::DOWN * 3)]);
    assert!(elsewhere.day.streets.tutorial().is_some());
}

/// Every owner of something that stands in a street is asked for it.
#[test]
fn a_street_shows_the_houses_their_shade_and_the_way_out_of_the_city() {
    let mut play = play("?at=700,1000");
    let list = picture(&mut play, 1.0);
    assert!(!names(&play, &list, "illustrated/house-fronts/").is_empty());
    let is_shade = |drawn: &&paint::Drawn| {
        drawn.layer == Layer::Ground && matches!(drawn.what, Shape::Outline(_))
    };
    assert!(list.drawn().iter().filter(is_shade).count() > 0);
    assert_eq!(list.overhangs(), &play.city.overhangs);
    // Under what hangs over the street the way out of the city begins.
    let (over, _) = play.city.overhangs.areas[0];
    put(&mut play, over.center());
    let list = picture(&mut play, 1.0);
    let edge = [
        names(&play, &list, "illustrated/city-edge/tunnel"),
        names(&play, &list, "illustrated/city-edge/bridge"),
    ];
    assert!(edge.iter().any(|edge| !edge.is_empty()));
}

#[test]
fn the_curbs_of_the_streets_the_lesson_leads_through_are_yellow() {
    let play = play("");
    let streets = &play.day.streets;
    let lesson = streets.tutorial().expect("day 1 walks one");
    let on_the_walk = streets.walk().streets_on_the_walk();
    let led = lesson.lesson_streets();
    assert!(!led.is_empty() && led.iter().all(|street| on_the_walk.contains(street)));
}

#[test]
fn who_walks_is_who_is_drawn() {
    for who in ["mother", "father"] {
        let mut play = play(&format!("?parent={who}"));
        let list = picture(&mut play, 1.0);
        let is_the_father = play.day.her.seen().is_the_father;
        assert_eq!(is_the_father, who == "father");
        assert!(!places_of(&play, &list, "illustrated/stroller/").is_empty());
    }
}

/// All that is drawn but the rooms behind windows in which something moves: those go on from day to day by themselves.
fn still(play: &mut Play) -> Vec<paint::Drawn> {
    let list = picture(play, 1.0);
    let pictures = &play.made.pictures;
    let moves = |drawn: &paint::Drawn| match drawn.what {
        Shape::Picture { picture, .. } | Shape::Part { picture, .. } => pictures
            .name(picture)
            .starts_with("illustrated/moving-rooms/"),
        Shape::Tiled { .. }
        | Shape::Slanted { .. }
        | Shape::Harbor { .. }
        | Shape::Filled(_)
        | Shape::Outline(_)
        | Shape::Line(..)
        | Shape::Text { .. } => false,
    };
    let mut drawn = list.drawn().to_vec();
    drawn.retain(|one| !moves(one));
    drawn
}

/// A later day in the same city is as that day in a city just made: its lights begin anew, its ground is its own, and nothing
/// of the first day lies there.
#[test]
fn nothing_of_yesterday_stays() {
    let mut run = play("");
    let mut fresh = play_on_day(13, &[]);
    // A place whose ground is another one than on day 1, and it was in the picture then.
    let grid = run.city.map.grid().clone();
    let size = run.city.map.size_in_tiles();
    let tiles = (0..size.x).flat_map(|x| (0..size.y).map(move |y| Cell::new(x, y)));
    let mut places = tiles.map(|tile| grid.middle_of(tile));
    let kind = |play: &Play, at: Vec2| play.city.now().tile_type_at_world(at);
    let changed = places.find(|at| kind(&run, *at) != kind(&fresh, *at));
    let changed = changed.expect("some block changes in 13 days");
    put(&mut run, changed);
    picture(&mut run, 1.0);
    walk(&mut run, Vec2::RIGHT, 700);

    run.run.header_mut().set_day(13);
    let made = Rc::clone(&run.made);
    let mut trace = RunTrace::new();
    let (config, state) = (&run.config, &mut run.run);
    run.day = Day::dawn(&mut run.city, state, config, &made, None, &mut trace);
    run.seconds = 0.0;
    assert_eq!(run.city.dressing.laid(), fresh.city.dressing.laid());
    let lights = run.city.signals.heads()[0].place();
    let garbage = fresh.city.dressing.laid()[0].1;
    for at in [lights, garbage, changed] {
        put(&mut run, at);
        put(&mut fresh, at);
        // Which rooms are lit is looked for a few times a second, and both have to look at this place.
        run.seconds += 1.0;
        fresh.seconds += 1.0;
        let (here, there) = (still(&mut run), still(&mut fresh));
        assert!(here == there, "{at:?}: {} and {}", here.len(), there.len());
    }
}

/// A house that lost a wall yesterday is whole today; which one fell is handed to the houses, and only that one is open.
#[test]
fn a_house_is_open_on_the_day_its_wall_fell_and_whole_on_the_next() {
    use ports::Fronts;
    let mut play = play("");
    let mut falls = play.city.houses.falls(play.city.now());
    let streets = play.city.map.street_segments();
    let across = streets.iter().filter(|street| street.is_horizontal());
    let offered = across.flat_map(|street| falls.on(street.key(), 0));
    let of_a_front = |fall: &rows::WallFall| fall.side() == rows::wall_fall::Wall::South;
    let fall = offered
        .into_iter()
        .find(of_a_front)
        .expect("a front above some street can fall");
    let lot = play.city.map.grid().rect_of(fall.lot_of_the_house());
    put(&mut play, Vec2::new(lot.center().x(), lot.end().y() + 40.0));
    let whole = still(&mut play);

    falls.let_fall(fall);
    let mut trace = RunTrace::new();
    play.city.show_the_fallen(&falls, &play.run, &mut trace);
    let open = still(&mut play);
    let list = picture(&mut play, 1.0);
    let torn = names(&play, &list, "illustrated/house-falls/");
    assert!(!torn.is_empty() && open != whole);

    let made = Rc::clone(&play.made);
    let (config, run) = (&play.config, &mut play.run);
    let her = play.day.her.now().place;
    play.day = Day::dawn(&mut play.city, run, config, &made, Some(her), &mut trace);
    let list = picture(&mut play, 1.0);
    assert!(names(&play, &list, "illustrated/house-falls/").is_empty());
}

/// A scene whose file has a house in a word nobody knows is no city. The page stops and says so.
#[test]
fn a_scene_with_a_house_nobody_can_put_up_is_refused() {
    let made = Made::of(&table()).expect("the table is read");
    let config = words::run_config("");
    let listed = |condition: &str| {
        let text = format!(
            r#"{{"district": "residential", "variant": 1, "height": 6, "condition": "{condition}"}}"#
        );
        base::Json::parse(&text).expect("a record")
    };
    let of_a_scene = |condition: &str| {
        let mut draft = City::laid(4242, &config, &made, &mut RunTrace::new());
        let lot = draft.laid().building_lots()[0];
        draft.lay_a_scene(facts::AuthoredScene {
            window: base::CellRect::at(Cell::ZERO, draft.laid().size_in_tiles()),
            stretch: Some(facts::Stretch {
                buildings: vec![(lot, listed(condition))],
                ..facts::Stretch::default()
            }),
            ..facts::AuthoredScene::default()
        });
        City::on(draft.finish(), &made)
    };
    assert!(of_a_scene("burnt").is_ok());
    let why = of_a_scene("lived_on").err().expect("no such condition");
    assert!(why.contains("a condition"), "{why}");
}
