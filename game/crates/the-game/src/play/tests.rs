//! A walk through the city the old game made, with every part in its place: this suite combines them all, since what it holds
//! is that they fit, and the order in which the root asks them. What each part answers is its own suite's.

use super::*;
use crate::tried::{read, table};
use base::Cell;
use paint::{Layer, Pictures, Shape};
use ports::{Crowd, Dressing, LiveEvents};

mod a_days_ground;
mod chases;
mod cordon;
mod day_three;
pub(crate) mod escape;
mod mornings;
mod no_pop_in;
mod open_ways;
mod roadblocks;
mod shut_sidewalks;
mod staged;
mod tasks;
mod the_building;
mod the_same_day_twice;
mod thought_of_what_she_sees;
mod thoughts;
pub(crate) mod whole_days;

// What a real day's suites of the director's row need, in the root's own tests.
mod loose_dog;
mod real_day;
mod sent_rows;

const STEP: f64 = 1.0 / 30.0;

fn play(query: &str) -> Play {
    play_of(run_of(4242, &words::run_config(query)), query)
}

/// The day `run` is in, in a city nobody has walked in yet.
fn play_of(run: RunState, query: &str) -> Play {
    play_that(Opens::OnHerWalk, run, query)
}

/// The page's own start: the title before the day.
fn behind_the_title(query: &str) -> Play {
    let run = run_of(4242, &words::run_config(query));
    play_that(Opens::AtTheTitle, run, query)
}

fn play_that(opens: Opens, run: RunState, query: &str) -> Play {
    play_as(Plays { opens, ..plays() }, run, query)
}

/// The day of the address, played so.
pub(crate) fn play_with(plays: Plays, query: &str) -> Play {
    play_as(plays, run_of(4242, &words::run_config(query)), query)
}

fn play_as(plays: Plays, run: RunState, query: &str) -> Play {
    let made = Rc::new(Made::of(&table()).expect("the table is read"));
    let config = words::run_config(query);
    let text = read("facts/tests/old_game/answers/city-4242.json");
    let city = City::of_a_file(&text, &config, &made).expect("the city is read");
    Play::begin(plays, config, made, run, city, query)
}

/// With its log open, whose lines a test may read.
pub(crate) fn plays() -> Plays {
    let mut log = RunLog::default();
    log.open(false, "STAMP", "VERSION", &words::run_config(""));
    Plays {
        log,
        opens: Opens::OnHerWalk,
        clock: Rc::new(crate::StandsStill),
        steps_before: 0,
    }
}

/// What a step tells in which an event bumped her, which the event itself says nothing of the crowd in.
pub(crate) fn told_of_a_bump(play: &mut Play) -> Vec<Told> {
    let before = play.told.len();
    play.told
        .push(Told::CrowdBumped(play.day.her.now().place, None));
    play.say_what_the_crowd_gives_her(before);
    play.told[before..].to_vec()
}

/// A part of the step under way tells these, and the log hears them.
pub(crate) fn tell_the_log(play: &mut Play, told: &[Told]) {
    play.told.extend_from_slice(told);
    play.with_the_log(|log, watched, _, told, trace| log.hear(watched, told, trace));
}

/// A step begins for the log: what the last one told is gone.
pub(crate) fn a_step_begins_for_the_log(play: &mut Play) {
    play.told.clear();
    play.with_the_log(|log, watched, _, _, _| log.a_step_begins(watched));
}

/// A part of the step under way leaves this for the log.
pub(crate) fn note(play: &mut Play, text: &str) {
    play.trace.note("test", text.to_owned());
}

/// Somebody is sent after her, as a torn sheet brings him.
pub(crate) fn send_a_pursuer(play: &mut Play) {
    play.with_the_events(Events::send_a_pursuer);
}

/// The run as a seventh day has it once she read the mark of the sixth and did its task.
pub(crate) fn did_the_sixth_days_task(play: &mut Play) {
    for step in [1, 2] {
        play.run
            .complete_resistance_step(step, step == 2, &mut Vec::new());
    }
}

/// The baby is as excited as it can be.
pub(crate) fn excite(play: &mut Play) {
    play.day.baby.set_meters(0.0, tuning::METER_MAX);
}

pub(crate) fn walk(play: &mut Play, way: Vec2, steps: u32) {
    for _ in 0..steps {
        play.step(STEP, HerKeys { way, runs: false });
    }
}

/// The last night's errand has gone through.
pub(crate) fn do_the_sabotage(play: &mut Play) {
    play.run.resistance_mut().record_the_sabotage();
}

/// The baby falls asleep with her at home, and the day is settled.
pub(crate) fn win(play: &mut Play) {
    let map = &play.city().map;
    let home = map.grid().middle_of(map.home_tile());
    play.put_her(home);
    let mut told = Vec::new();
    play.day.baby.fall_asleep(&mut told);
    let city = play.city.now();
    play.day.hear(&told, city, &mut play.run, &mut play.trace);
    play.settle_the_day();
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
        | Shape::Faded { .. }
        | Shape::Harbor { .. }
        | Shape::Filled(_)
        | Shape::Outline(_)
        | Shape::Line(..)
        | Shape::Text { .. } => None,
    };
    list.drawn().iter().filter_map(on).collect()
}

/// Who is out at a dawn is drawn from that day's own stream of the run, so that no day has another's people.
#[test]
fn the_people_of_a_day_are_drawn_from_that_days_own_stream() {
    let mut played = play("day=5");
    // The same crowd made by hand among the same day's events, handed the run's stream of day 5.
    let made = Rc::clone(&played.made);
    let Play { city, day, run, .. } = &mut played;
    let mut people = People::of(&city.map, &made);
    people.clear_for_the_day(day.planned.plan().gates().clone());
    let streets = Streets {
        city: CityNow {
            map: &city.map,
            today: &city.today,
        },
        lights: &mut city.signals,
    };
    let view = seen_from(day.her().camera().place());
    let begins = (day.her().now().place, &view);
    let mut draws = run.day_rng(5, "crowd");
    people.begin_the_day(
        streets,
        (&day.streets, &day.spec, false),
        begins,
        &mut draws,
    );
    let bodies = |people: &People| format!("{:?}", people.crowd().bodies());
    assert!(bodies(played.people()) == bodies(&people));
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

/// A place off the city's ground is none, off to either side or up or down: she starts at her door, and the walk goes
/// on.
#[test]
fn a_place_that_is_none_leaves_her_at_her_door() {
    let door = play("").day().her().now().place;
    for query in [
        "?at=1e300,1e300",
        "?at=-20,1000",
        "?at=1000,1e300",
        "?tile=1e300,0",
        "?tile=-1,5",
        "?tile=5,-1",
    ] {
        let mut play = play(query);
        assert_eq!(play.day().her().now().place, door, "{query}");
        walk(&mut play, Vec2::LEFT, 2);
    }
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
        play.take_lines()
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
fn the_day_grows_dark() {
    let mut play = play("?daylight=0.01");
    let dusk = picture(&mut play, 1.0).now();
    walk(&mut play, Vec2::ZERO, 30);
    let gone = 1.0 / play.config.day_length_for(1);
    assert!((dusk.daylight - play.day().left() - gone).abs() < 1.0e-9);
    let later = picture(&mut play, 1.0).now();
    assert!(later.lamps > 0.0 && later.daylight < dusk.daylight);
    let noon = picture(&mut self::play(""), 1.0).now();
    assert!(noon.lamps == 0.0 && noon.light != later.light);
}

/// The lamps are lit, and so are the panes of her door: the power is there.
#[test]
fn at_dusk_there_is_light_in_the_street_and_behind_her_door() {
    let lit = |query: &str| {
        let mut play = play(query);
        let list = picture(&mut play, 1.0);
        let lamps = |drawn: &&paint::Drawn| drawn.shine == paint::Shine::Light;
        let lamps = list.drawn().iter().filter(lamps).count();
        (names(&play, &list, "illustrated/house-fronts/"), lamps)
    };
    let ((by_day, no_lamps), (at_dusk, lamps)) = (lit(""), lit("?daylight=0.05"));
    assert!(no_lamps < lamps, "{no_lamps} and {lamps}");
    let dark = |names: &[String]| names.iter().filter(|name| name.ends_with("_dark")).count();
    assert_eq!((dark(&by_day), dark(&at_dusk)), (0, 0), "{at_dusk:?}");
    assert!(at_dusk.iter().any(|name| name.contains("her_door_shut")));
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
    let mut made_here = Play::begin(
        plays(),
        config.clone(),
        made,
        run_of(4242, &config),
        city,
        "",
    );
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

/// A day of the recorded city's run, which a test has brought there.
fn play_of_a_run(prepare: impl FnOnce(&mut RunState)) -> Play {
    let mut run = run_of(4242, &words::run_config(""));
    prepare(&mut run);
    play_of(run, "")
}

/// Day `day`, once `settled` were settled in on the days before it.
fn play_on_day(day: i64, settled: &[(i64, Cell)]) -> Play {
    play_of_a_run(|run| {
        run.header_mut().set_day(day);
        for (on_day, block) in settled {
            run.settled_mut().remember(*on_day, *block);
        }
    })
}

pub(crate) fn put(play: &mut Play, at: Vec2) {
    // Nobody walks her down from her door any more.
    play.day.step_out = None;
    let orders = [HerOrder::Release, HerOrder::ResetAt(at, Vec2::DOWN)];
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
        | Shape::Faded { .. }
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

/// The raid boards it up: a window of the house over her door.
pub(crate) fn is_the_neighbors_window_boarded(play: &mut Play) -> bool {
    let door = play.city.houses.home_doorway().center();
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: Rect::at(door - Vec2::new(160.0, 400.0), Vec2::new(320.0, 400.0)),
        ..play.list.now()
    });
    let City {
        houses,
        windows,
        shades,
        ..
    } = &mut play.city;
    houses.draw(windows, shades, &play.made.pictures, &mut list);
    let names = names(play, &list, "");
    names
        .iter()
        .any(|name| name.contains("window") && name.contains("sealed"))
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
        Play::begin(plays(), config.clone(), Rc::clone(&made), run, city, "")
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
    // What is solid near her is listed anew in each step.
    let near = play.solid.len();
    walk(&mut play, Vec2::ZERO, 10);
    assert!(near > 0 && play.solid.len() == near);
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
fn the_first_day_is_hers_on_the_sidewalk_before_her_door_looking_the_way_the_lesson_goes() {
    let mut play = play("");
    walk(&mut play, Vec2::ZERO, 60);
    let (map, her) = (&play.city.map, play.day().her().now());
    let door = map.stepping_out_position();
    let sidewalk = map.doorstep_world_position();
    assert!(sidewalk.y() > door.y(), "the door is up a step");
    assert_eq!(her.place, Vec2::new(door.x(), sidewalk.y()));
    let lesson = play.day().streets.tutorial().expect("day 1 walks one");
    assert!(her.facing.is_equal_approx(lesson.facing_from(sidewalk)));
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
/// baby that cries ends the day. What was told in a step stands until the next one begins, for whoever writes the step
/// down, and no longer.
#[test]
fn she_hears_of_the_baby_and_its_crying_ends_the_day() {
    // Asleep it is so for her too. A day of its own: after a run past the cars the next step may wake it.
    let mut quiet = play("day=6");
    quiet.day.baby.fall_asleep(&mut Vec::new());
    walk(&mut quiet, Vec2::ZERO, 1);
    assert!(!quiet.day.her.now().baby_is_awake);
    assert_eq!(quiet.day.her.seen().cue, ports::BabyCue::Asleep);
    let mut play = play("day=6");
    let mut cues = Vec::new();
    for step in 0..7200 {
        let way = WAYS[step / 90 % 4];
        // Nothing of the page's says this one itself.
        play.told.push(Told::DayPlanned);
        play.step(STEP, HerKeys { way, runs: true });
        let (her, baby) = (&play.day.her, &play.day.baby);
        assert_eq!(her.seen().cue, baby.cue());
        let is_awake = baby.now().state == base::BabyState::Awake;
        assert_eq!(her.now().baby_is_awake, is_awake);
        assert!(!play.told.contains(&Told::DayPlanned));
        cues.push(baby.cue());
        if play.end().is_some() {
            break;
        }
    }
    cues.dedup();
    assert!(cues.len() > 1, "the baby showed something: {cues:?}");
    let end = play.end().expect("she ran until the baby cried");
    assert_eq!(end.result, base::DayResult::LostCrying);
    assert_eq!(play.day.baby.now().state, base::BabyState::Crying);
}

/// The first place from which she can go eight tiles this `way` and every one of them `is_it`.
fn a_walk(play: &Play, way: Cell, is_it: impl Fn(facts::CityNow<'_>, Cell) -> bool) -> Vec2 {
    let (now, size) = (play.city.now(), play.city.map.size_in_tiles());
    let tiles = (0..size.y).flat_map(|y| (8..size.x - 8).map(move |x| Cell::new(x, y)));
    let kind = |tile: Cell| now.tile_type_at_world(now.map.grid().middle_of(tile));
    let mut tiles = tiles.filter(|tile| (-1..8).all(|on| is_it(now, *tile + way * on)));
    let tile = tiles.find(|tile| (-1..8).all(|on| kind(*tile + way * on) == kind(*tile)));
    now.map.grid().middle_of(tile.expect("a city has one"))
}

/// A second of her walk lulls it by a second's worth, and the ground is asked where she is: in a park it grows quiet
/// sooner than in a street, and by the main road hardly at all.
#[test]
fn the_baby_feels_the_ground_she_walks_on_a_second_a_second() {
    let mut play = play("");
    assert_eq!(play.day.baby.now().sleepiness, 0.0, "a day begins awake");
    let is_a_park = |now: facts::CityNow<'_>, tile: Cell| {
        now.tile_type_at_world(now.map.grid().middle_of(tile)) == base::TileType::Park
    };
    let on_the_main_road = |now: facts::CityNow<'_>, tile: Cell| {
        now.map.street_kind_at(true, tile) == base::StreetKind::Main && now.map.is_carriageway(tile)
    };
    let in_a_street = |now: facts::CityNow<'_>, tile: Cell| {
        let kinds = [true, false].map(|vertical| now.map.street_kind_at(vertical, tile));
        kinds
            .iter()
            .all(|kind| !matches!(kind, base::StreetKind::Main | base::StreetKind::Pedestrian))
            && now.map.is_street(tile)
    };
    let places = [
        (a_walk(&play, Cell::RIGHT, is_a_park), Vec2::RIGHT),
        (a_walk(&play, Cell::RIGHT, in_a_street), Vec2::RIGHT),
        (a_walk(&play, Cell::DOWN, on_the_main_road), Vec2::DOWN),
    ];
    let mut quiets = |(at, way): (Vec2, Vec2)| {
        put(&mut play, at);
        walk(&mut play, way, 15);
        let before = play.day.baby.now().sleepiness;
        walk(&mut play, way, 30);
        let baby = play.day.baby.now();
        (baby.decay_rate, baby.sleepiness - before)
    };
    let [park, street, main_road] = places.map(&mut quiets);
    assert!(
        park.0 > street.0 && street.0 > main_road.0,
        "{park:?} {street:?} {main_road:?}"
    );
    assert!(
        (street.1 - tuning::SLEEPINESS_GAIN_WALKING).abs() < 1.0e-9,
        "{street:?}"
    );
    assert_eq!(
        street.0,
        tuning::EXCITEMENT_DECAY_WALKING,
        "nothing is in the stroller"
    );
    assert!(park.1 > street.1);
}

/// The scenery's clock and the lights of the streets go on by the time the steps take.
#[test]
fn the_clocks_of_the_street_go_on_by_the_length_of_each_step() {
    let mut play = play("");
    let mut lights = facts::TrafficSignals::new(&play.city.map);
    let stands = |lights: &facts::TrafficSignals| {
        let on = |head: &facts::SignalHead| {
            [true, false].map(|vertical| lights.green_for(head.junction(), vertical))
        };
        lights.heads().iter().map(on).collect::<Vec<_>>()
    };
    for second in 1..=40 {
        walk(&mut play, Vec2::ZERO, 30);
        lights.advance(1.0 - if second == 1 { 0.01 } else { 0.0 });
        assert_eq!(
            stands(&play.city.signals),
            stands(&lights),
            "after {second} s"
        );
        let seconds = picture(&mut play, 1.0).now().seconds;
        assert!((seconds - f64::from(second)).abs() < 1.0e-9, "{seconds}");
    }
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
    // The shade lies on the ground, and not under it.
    let is_paving = |drawn: &paint::Drawn| match drawn.what {
        Shape::Part { picture, .. } => {
            let name = play.made.pictures.name(picture);
            drawn.layer == Layer::Ground && name.starts_with("illustrated/ground/")
        }
        Shape::Picture { .. }
        | Shape::Tiled { .. }
        | Shape::Slanted { .. }
        | Shape::Faded { .. }
        | Shape::Harbor { .. }
        | Shape::Filled(_)
        | Shape::Outline(_)
        | Shape::Line(..)
        | Shape::Text { .. } => false,
    };
    let paved = list.drawn().iter().rposition(is_paving);
    let shaded = list.drawn().iter().position(|drawn| is_shade(&drawn));
    assert!(paved < shaded, "{paved:?} and {shaded:?}");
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
        | Shape::Faded { .. }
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
    let of_the_city = (&mut run.city, &mut run.people);
    let mut told = Vec::new();
    let days = (&mut run.run, &mut trace, &mut told);
    let clock = plays().clock;
    (run.day, run.events) = dawn_whole(
        of_the_city,
        (&run.config, &made),
        days,
        None,
        (&clock, Opens::OnHerWalk),
    );
    run.lands = None;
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

/// The houses of the last days are not those of the first, her act's light is its own, and the run keeps the dawn a lost
/// nerve goes back to.
#[test]
fn a_later_day_begins_in_the_run_and_in_the_houses_too() {
    let is_boarded = |play: &mut Play| {
        let front = play.city.map.stepping_out_position();
        let mut boarded = 0;
        for at in [
            Vec2::ZERO,
            Vec2::RIGHT * 700.0,
            Vec2::LEFT * 700.0,
            Vec2::UP * 900.0,
        ] {
            put(play, front + at);
            let list = picture(play, 1.0);
            let house = names(play, &list, "illustrated/");
            boarded += house.iter().filter(|name| name.contains("boarded")).count();
        }
        boarded
    };
    let (mut first, mut last) = (play_on_day(1, &[]), play_on_day(12, &[]));
    assert!(first.run.checkpoint().is_none() && last.run.checkpoint().is_some());
    let notes = last.take_lines();
    assert!(
        notes.iter().any(|line| line.contains("checkpoint")),
        "{notes:?}"
    );
    assert!(
        last.day.streets.tutorial().is_none(),
        "the lessons are over"
    );
    let light = |play: &mut Play| picture(play, 1.0).now().light;
    assert_ne!(light(&mut first), light(&mut last), "at the same hour");
    let (early, late) = (is_boarded(&mut first), is_boarded(&mut last));
    assert!(early < late, "{early} and {late}");
}

/// The ground is painted for the day the run is in: the park that was fenced stays so for its act, and one she has slept in
/// is shut.
#[test]
fn the_ground_of_a_day_knows_what_the_run_remembers() {
    let fresh = play_on_day(2, &[]);
    assert_eq!(fresh.city.today.day(), 2);
    let park = fresh.day.streets.tutorial().expect("a lesson").park_block();
    assert!(!fresh.city.today.shut_calm().contains(&park));
    let slept = play_on_day(2, &[(1, park)]);
    assert!(slept.city.today.shut_calm().contains(&park));
    let fenced = play_of_a_run(|run| {
        run.header_mut().set_day(9);
        run.facts_mut().remember_fenced_park(park, 3);
    });
    assert_eq!(fenced.city.today.fenced_park_block(), Some(park));
    assert_eq!(fenced.city.today.fenced_park_act(), 3);
}

/// The words of the address that change how she walks and how the camera leads her.
#[test]
fn her_step_and_the_cameras_lead_are_as_the_address_asks() {
    let walked = |query: &str| {
        let mut play = play(query);
        walk(&mut play, Vec2::RIGHT, 120);
        let her = &play.day.her;
        (
            her.seen().stride,
            her.camera().drawn_from(1.0) - her.now().place,
        )
    };
    let plain = walked("?at=700,1000");
    let stepping = walked("?at=700,1000&step-rate=0.5,0.5");
    assert!(stepping.0 != plain.0 && stepping.1 == plain.1);
    let led = walked("?at=700,1000&lead-grows=90,30");
    assert!(led.0 == plain.0 && led.1 != plain.1);
}

/// She is put down where the address says, by a place of the ground or by a tile.
#[test]
fn a_look_at_another_place_begins_there() {
    let play = play("?tile=30,20");
    let middle = play.city.map.grid().middle_of(Cell::new(30, 20));
    assert_eq!(play.day().her().now().place, middle);
    assert_eq!(
        self::play("?at=700,1000").day().her().now().place,
        Vec2::new(700.0, 1000.0)
    );
}

/// The rims count as rims, and whoever is drawn after one as what they are.
#[test]
fn the_list_says_how_much_of_it_is_rims() {
    let mut play = play("day=5");
    let near = {
        let mut bodies = play.people.crowd().everybody();
        bodies.next().expect("somebody is out").now().place
    };
    put(&mut play, near);
    let of = |play: &mut Play, wanted: DrawKind| {
        let counts = play.draw(1.0).counts();
        let kind = counts.iter().find(|(kind, _)| *kind == wanted);
        kind.map_or(0, |(_, many)| *many)
    };
    for _ in 0..90 {
        walk(&mut play, Vec2::ZERO, 1);
        play.light_the_rims(0.1);
        if of(&mut play, DrawKind::Halos) > 0 {
            break;
        }
    }
    let rims = of(&mut play, DrawKind::Halos);
    let all = play.draw(1.0).drawn().len();
    let crowd = of(&mut play, DrawKind::Crowd);
    play.halo = screens::ExcitementHalo::default();
    assert!(
        rims > 0 && all - play.draw(1.0).drawn().len() == rims,
        "{rims} of {all}"
    );
    assert_eq!(of(&mut play, DrawKind::Crowd), crowd);
}

/// What the frame's record is told of the list: how much of it is she and how much the city.
#[test]
fn the_list_says_what_is_scenery_and_what_is_she() {
    let mut play = play("");
    let counts = play.draw(1.0).counts();
    let [
        (DrawKind::Scenery, city),
        (DrawKind::Player, her),
        (DrawKind::Events, events),
        (DrawKind::Crowd, crowd),
        (DrawKind::Other, 0),
    ] = counts[..]
    else {
        panic!("{counts:?}");
    };
    assert!(her >= 2 && city > her * 10, "{city} and {her}");
    assert!(crowd >= 3, "the lesson's street has people: {crowd}");
    assert!(events > 0, "and something that happens in it");
    assert_eq!(
        city + crowd + events + her,
        play.list.drawn().len(),
        "and nothing is neither"
    );
}

/// Before she walks, and then a piece a picture, all that is soon in the picture is worked out: its houses and the shade on the
/// roofs and the ground.
#[test]
fn nothing_near_the_picture_is_left_to_work_out() {
    let mut play = play("?at=700,1000");
    while play.work_ahead() > 0 {}
    let soon = play.day.her.camera().view(None).picture.grow(200.0);
    let city = &mut play.city;
    assert_eq!(city.shades.work_ahead(soon, usize::MAX), 0);
    let pictures = &play.made.pictures;
    let houses = &mut city.houses;
    assert_eq!(
        houses.work_ahead(soon, usize::MAX, &city.shades, pictures),
        0
    );
}

/// Who walks is drawn from the run's number, unless the address says it.
#[test]
fn a_run_has_its_own_parent_or_the_one_that_is_asked_for() {
    let is_the_father = |seed: i64, query: &str| {
        let run = run_of(seed, &words::run_config(query));
        assert_eq!(run.header().run_seed(), seed);
        run.header().parent_is_father()
    };
    let drawn: Vec<bool> = (1..20).map(|seed| is_the_father(seed, "")).collect();
    assert!(drawn.contains(&true) && drawn.contains(&false));
    for seed in 1..20 {
        assert!(is_the_father(seed, "?parent=father") && !is_the_father(seed, "?parent=mother"));
    }
}

/// The routes are those of the day it is: on the day she is sent to the power station a way leads to its door.
#[test]
fn the_ways_are_those_of_the_day() {
    let play = play_on_day(tuning::POWER_STATION_DAY, &[]);
    let door = play.city.map.power_station_door_street();
    let door = door.expect("this city has one").key();
    assert!(
        play.day
            .streets
            .walk()
            .streets_on_the_walk()
            .contains(&door)
    );
}

/// What stands on a roof throws its shade by the outlines of the pictures, which come with the table.
#[test]
fn what_stands_on_the_roofs_throws_a_shade() {
    let shade = |table: &str| {
        let made = Rc::new(Made::of(table).expect("the table is read"));
        let config = words::run_config("");
        let text = read("facts/tests/old_game/answers/city-4242.json");
        let city = City::of_a_file(&text, &config, &made).expect("the city is read");
        let run = run_of(city.map.city_seed(), &config);
        let mut play = Play::begin(plays(), config, made, run, city, "?at=700,1000");
        let list = picture(&mut play, 1.0);
        let corners = |drawn: &paint::Drawn| match &drawn.what {
            Shape::Outline(corners) => Some(corners.len()),
            Shape::Picture { .. }
            | Shape::Part { .. }
            | Shape::Tiled { .. }
            | Shape::Slanted { .. }
            | Shape::Faded { .. }
            | Shape::Harbor { .. }
            | Shape::Filled(_)
            | Shape::Line(..)
            | Shape::Text { .. } => None,
        };
        list.drawn().iter().filter_map(corners).sum::<usize>()
    };
    let bare = table().replace("\"roof_outlines\"", "\"of_roofs\"");
    let (with, without) = (shade(&table()), shade(&bare));
    assert!(with > without, "{with} and {without}");
}

/// The city is laid by the sizes and the rule of the ground that the address asks for, as she walks by them.
#[test]
fn a_city_of_other_sizes_is_made_as_the_address_asks() {
    let made = Made::of(&table()).expect("the table is read");
    let config = words::run_config("?block=12x12&up-the-screen=0.643,0.8");
    assert_eq!(config.settings_refusal(), "");
    let city = City::of_a_seed(7, &config, &made, &mut RunTrace::new());
    let city = city.expect("a city");
    let block = city.map.lattice().block_rect(Cell::new(1, 1)).size;
    assert_eq!(block, Cell::new(12, 12));
    assert!(city.map.ground_rule().same_as(config.ground_rule()));
    assert!(
        !words::run_config("")
            .ground_rule()
            .same_as(config.ground_rule())
    );
}

// **The parks' people.** `park-people` holds who is stood where and how they move; here it is held that a day of the page
// has them, is told of them and draws them.

use park_people::ParkPeople;
use ports::ParkFolk;

const PARK_PEOPLE: &str = "illustrated/park-people/";
const BENCH_NORTH: &str = "illustrated/park-benches/bench_north";

fn places(play: &Play) -> Vec<Vec2> {
    play.city.park_people.places().collect()
}

/// Puts her beside a place and lets the camera come there.
fn go_to(play: &mut Play, place: Vec2) {
    put(play, place + Vec2::DOWN * 48.0);
    walk(play, Vec2::ZERO, 90);
}

/// Who sits on a bench, not on a swing.
fn a_sitter(play: &Play) -> Vec2 {
    let sitters = sitters(play);
    *sitters.first().expect("somebody sits on a bench")
}

fn sitters(play: &Play) -> Vec<Vec2> {
    let map = &play.city.map;
    let blocks = map.blocks_with_plans().into_iter();
    let parks = blocks.filter_map(|block| map.park_furniture(block));
    let benches: Vec<Vec2> = parks
        .flat_map(|park| park.benches().iter().map(facts::ParkStanding::at))
        .collect();
    let seats = play.city.park_people.seats_taken().into_iter();
    seats.filter(|seat| benches.contains(seat)).collect()
}

/// The whole of a picture's lines whose picture begins so, in the order they are written.
fn lines_of(play: &Play, list: &DrawList, begins: &str) -> Vec<paint::Drawn> {
    let pictures = &play.made.pictures;
    let is_one = |drawn: &&paint::Drawn| match drawn.what {
        Shape::Picture { picture, .. } | Shape::Part { picture, .. } => {
            pictures.name(picture).starts_with(begins)
        }
        Shape::Tiled { .. }
        | Shape::Slanted { .. }
        | Shape::Faded { .. }
        | Shape::Harbor { .. }
        | Shape::Filled(_)
        | Shape::Outline(_)
        | Shape::Line(..)
        | Shape::Text { .. } => false,
    };
    list.drawn().iter().filter(is_one).cloned().collect()
}

/// The ground the first way's park keeps for its animals this morning, and that park.
fn the_park_shown(play: &Play) -> (Vec<Rect>, Rect) {
    let (day, city) = (&play.day, play.city.now());
    let plans = play.events.plans().plans();
    let route = day.streets.tutorial().expect("day 1 walks one");
    let park = city.map.calm_area_rect(route.park_block());
    (
        day.ground_of_the_park_shown(city, plans),
        city.map.grid().rect_of(park),
    )
}

/// What the old game wrote of the people it stood in this city on day 1, asked for a day with no animals in its parks:
/// every one of them, in its order, by place, coat and figure, and the seats they came to. In the park the first way leads
/// to they keep clear of the squirrels, on whose ground two of them would stand.
#[test]
fn the_parks_of_the_first_day_hold_the_people_the_old_game_stood_there() {
    let answers = read("park-people/tests/old_game/answers/days-4242.answers");
    let lines = answers
        .lines()
        .skip_while(|line| !line.starts_with("case 4242 1 "))
        .skip(1)
        .take_while(|line| !line.starts_with("case "));
    let single = |word: &str| f32::from_bits(u32::from_str_radix(word, 16).expect("bits"));
    let place =
        |words: &[&str]| Vec2::new(f64::from(single(words[0])), f64::from(single(words[1])));
    let (mut people, mut seats) = (Vec::new(), Vec::new());
    for line in lines {
        let words: Vec<&str> = line.split(' ').collect();
        match words[0] {
            "p" => {
                let part = |at: usize| f64::from(single(words[at]));
                let coat = base::Color::with_alpha(part(3), part(4), part(5), part(6));
                people.push((place(&words[1..]), coat, words[8].to_owned()));
            }
            "seat" => seats.push(place(&words[1..])),
            _ => {}
        }
    }
    assert!(people.len() > 20, "{}", people.len());
    let mut play = play("");
    let (animals, shown) = the_park_shown(&play);
    let elsewhere = |at: &Vec2| !shown.has_point(*at);
    let among_animals = |at: &Vec2| animals.iter().any(|ground| ground.has_point(*at));
    assert!(people.iter().any(|(at, ..)| among_animals(at)));
    let here = places(&play);
    assert!(!here.iter().any(among_animals));
    assert!(here.iter().any(|at| !elsewhere(at)), "that park is empty");
    let of_the_rest =
        |seats: Vec<Vec2>| -> Vec<Vec2> { seats.into_iter().filter(elsewhere).collect() };
    let taken = play.city.park_people.seats_taken();
    assert_eq!(of_the_rest(taken), of_the_rest(seats));
    people.retain(|(at, ..)| elsewhere(at));
    let stood: Vec<Vec2> = people.iter().map(|(at, ..)| *at).collect();
    assert_eq!(of_the_rest(here.clone()), stood);
    let mut people = people.into_iter();
    for (number, _) in (0..).zip(here).filter(|(_, at)| elsewhere(at)) {
        let (_, coat, who) = people.next().expect("as many as stand there");
        let taken = play.city.park_people.take(number).expect("they are there");
        assert_eq!((taken.coat, taken.figure), (coat, who.as_str()));
    }
}

/// The bench somebody sits on is in their picture, so the street draws none there.
#[test]
fn who_sits_on_a_bench_has_it_and_no_second_one_stands_there() {
    let mut play = play("");
    let on_one_seen_so = sitters(&play).into_iter().any(|seat| {
        go_to(&mut play, seat);
        let list = picture(&mut play, 1.0);
        // The bench without its front, which is a picture of its own over who sits.
        let benches = places_of(&play, &list, BENCH_NORTH);
        let fronts = places_of(&play, &list, &format!("{BENCH_NORTH}_before"));
        let under = |all: &[Rect]| all.iter().filter(|on| on.grow(1.0).has_point(seat)).count();
        assert!(!places_of(&play, &list, PARK_PEOPLE).is_empty());
        let there = under(&benches) - under(&fronts);
        assert!(there <= 1, "{benches:?}");
        there == 1
    });
    assert!(on_one_seen_so, "nobody sits on a bench seen from its front");
}

/// Their small motions go by the time the steps take, as much as each step and once in it: after any number of steps the
/// picture has them as people stood this morning and told the same time would be.
#[test]
fn the_parks_people_move_by_the_length_of_each_step() {
    let mut play = play("");
    let seat = a_sitter(&play);
    let mut reference = ParkPeople::new(&play.made.pictures);
    let arcs = play.run.attempt_spend().block_arcs();
    let (animals, _) = the_park_shown(&play);
    reference.dress(play.city.now(), arcs, &[], &animals, &play.made.pictures);
    put(&mut play, seat + Vec2::DOWN * 48.0);
    let mut seen: Vec<Vec<paint::Drawn>> = Vec::new();
    for _ in 0..40 {
        walk(&mut play, Vec2::ZERO, 30);
        for _ in 0..30 {
            reference.step(STEP, None);
        }
        let list = picture(&mut play, 1.0);
        let mut expected = DrawList::default();
        expected.begin(list.now());
        Look::<()>::draw(&reference, &(), 1.0, &play.made.pictures, &mut expected);
        expected.sort();
        let here = lines_of(&play, &list, PARK_PEOPLE);
        assert!(!here.is_empty());
        assert_eq!(here, lines_of(&play, &expected, PARK_PEOPLE));
        seen.push(here);
    }
    seen.dedup();
    assert!(seen.len() > 3, "they moved {} times", seen.len());
}

/// The old game's order: the things of the street, the people of the parks, then everybody who walks. Where two stand on
/// the same line, the later is drawn over the earlier.
#[test]
fn the_parks_people_are_written_between_the_things_of_the_street_and_the_crowd() {
    let mut play = play("");
    let at_a_place = |play: &mut Play, place: Vec2| {
        go_to(play, place);
        let list = play.draw(1.0).clone();
        let first_of = |begins: &str| lines_of(play, &list, begins).first().cloned();
        let index = |line: Option<paint::Drawn>| {
            line.and_then(|line| list.drawn().iter().position(|drawn| *drawn == line))
        };
        let last_of = |begins: &str| lines_of(play, &list, begins).pop();
        let walker = index(first_of("illustrated/crowd-"))?;
        let thing = index(last_of("illustrated/park-things/"))?;
        let first = index(first_of(PARK_PEOPLE))?;
        let last = index(last_of(PARK_PEOPLE))?;
        Some((thing, first, last, walker))
    };
    // A park is quiet: not every one of its pictures has somebody of the street in it too.
    let all = places(&play);
    let found = all
        .into_iter()
        .find_map(|place| at_a_place(&mut play, place));
    let (thing, first, last, walker) = found.expect("a park lies by a street with people");
    assert!(
        thing < first && last < walker,
        "{thing} {first} {last} {walker}"
    );
}

/// The old game gives them no body and no noise: walking through where each of them is, she comes to the same places and
/// the baby is the same as in a park with nobody in it.
#[test]
fn nobody_of_a_park_is_in_her_way_or_heard_by_the_baby() {
    let mut peopled = play("");
    let mut empty = play("");
    empty.city.park_people.take_down();
    let all = places(&peopled);
    for place in all.iter().step_by(3) {
        for play in [&mut peopled, &mut empty] {
            put(play, *place - Vec2::RIGHT * 40.0);
        }
        for step in 0..45 {
            walk(&mut peopled, Vec2::RIGHT, 1);
            walk(&mut empty, Vec2::RIGHT, 1);
            let her = [&peopled, &empty].map(|play| play.day.her.now().place);
            assert_eq!(her[0], her[1], "{place:?}, step {step}");
            let baby = [&peopled, &empty].map(|play| {
                let baby = play.day.baby.now();
                (baby.excitement, baby.sleepiness, baby.decay_rate)
            });
            assert_eq!(baby[0], baby[1], "{place:?}, step {step}");
        }
    }
}

#[test]
fn the_parks_people_are_counted_and_those_in_the_picture_among_them() {
    let mut play = play("");
    let [all, at_her_door] = play.counted_in_the_parks();
    assert_eq!(all, places(&play).len());
    let seat = a_sitter(&play);
    go_to(&mut play, seat);
    let view = picture(&mut play, 1.0).now().view;
    let within = places(&play)
        .iter()
        .filter(|place| view.has_point(**place))
        .count();
    let [still_all, seen] = play.counted_in_the_parks();
    assert_eq!((still_all, seen), (all, within));
    assert!(
        seen > at_her_door && seen < all,
        "{at_her_door} {seen} {all}"
    );
}

/// What no sheet has is said in the log, of the parks' people as of everything else.
#[test]
fn a_picture_the_parks_people_lack_is_noted() {
    let made = Rc::new(
        Made::of(&crate::tried::without(|line| line.starts_with(PARK_PEOPLE)))
            .expect("the table is read"),
    );
    let config = words::run_config("");
    let text = read("facts/tests/old_game/answers/city-4242.json");
    let city = City::of_a_file(&text, &config, &made).expect("the city is read");
    let run = run_of(city.map.city_seed(), &config);
    let mut play = Play::begin(plays(), config, made, run, city, "");
    let notes = play.take_lines();
    let lacks = |line: &String| line.contains("no sheet has the picture illustrated/park-people/");
    assert!(notes.iter().any(lacks), "{notes:?}");
    // They lack it on every day; the log is told once.
    assert!(!play.take_lines().iter().any(lacks));
}

/// The live events of a day are round her from its first step on.
#[test]
fn a_day_has_live_events() {
    let mut play = play("day=1");
    walk(&mut play, Vec2::ZERO, 2);
    assert!(!play.events().living().ids().is_empty());
}

/// The first press that moves her is hers once she stands where the lesson begins and faces its way.
#[test]
fn before_a_lesson_she_is_walked_down_from_her_door_and_given_back() {
    let mut play = play("day=1");
    let door = play.city().map.stepping_out_position();
    let begins = play.city().map.doorstep_world_position();
    assert_eq!(play.day().her().now().place, door);
    walk(&mut play, Vec2::RIGHT, 10);
    assert!(play.day().her().now().hold.led.is_some());
    walk(&mut play, Vec2::ZERO, 20);
    let her = play.day().her().now();
    assert!(her.hold.led.is_none());
    assert_eq!(her.place, Vec2::new(door.x(), begins.y()));
}

/// A day lost at dusk says so once, and nothing goes on after it.
#[test]
fn the_day_ends_at_dusk_and_no_step_after_it_does_anything() {
    let mut play = play("day=6&daylight=0.0001");
    walk(&mut play, Vec2::ZERO, 5);
    let end = play.end().expect("the day is over");
    assert_eq!(end.result, base::DayResult::LostTimeout);
    let left = play.day().seconds_left();
    walk(&mut play, Vec2::RIGHT, 5);
    assert_eq!(play.day().seconds_left(), left);
    assert!(play.told().is_empty());
}

/// An invincible day's clock stands, or its light would run down on whoever looks around.
#[test]
fn an_invincible_day_has_no_dusk() {
    let mut play = play("day=6&invincible");
    let left = play.day().seconds_left();
    walk(&mut play, Vec2::ZERO, 5);
    assert_eq!(play.day().seconds_left(), left);
    assert!(play.end().is_none());
}

/// Nor does anything reach the baby, whoever she runs into.
#[test]
fn an_invincible_day_lets_nothing_reach_the_baby() {
    let reached = |query| {
        let mut play = play(query);
        let mut most = 0.0;
        for _ in 0..60 {
            let runs = HerKeys {
                way: Vec2::RIGHT,
                runs: true,
            };
            play.step(1.0 / 30.0, runs);
            most = base::floats::maxf(most, play.day().baby().now().incoming);
        }
        most
    };
    assert!(reached("day=6") > 0.0);
    assert_eq!(reached("day=6&invincible"), 0.0);
}

/// She is out and the baby sleeps: only then does her door end the day, and only while it sleeps.
#[test]
fn the_day_is_won_at_her_door_with_the_baby_asleep() {
    use base::BabyState::{Asleep, Awake};
    let mut play = play("day=6");
    let hears = |play: &mut Play, told: &[Told]| {
        let city = play.city.now();
        play.day.hear(told, city, &mut play.run, &mut play.trace);
    };
    let doorstep = play.city().map.doorstep_world_position();
    play.put_her(doorstep);
    hears(
        &mut play,
        &[Told::BabyStateChanged(Asleep), Told::ReturnBegan],
    );
    assert_eq!(play.day().phase(), base::DayPhase::Returning);
    hears(&mut play, &[Told::BabyStateChanged(Awake)]);
    assert_eq!(play.day().phase(), base::DayPhase::Walking);
    hears(&mut play, &[Told::ReturnBegan]);
    let map = &play.city().map;
    let home = map.grid().middle_of(map.home_tile());
    play.put_her(home);
    let city = play.city.now();
    play.day.tick(STEP, city, &mut Vec::new());
    let end = play.end().expect("she is home");
    assert_eq!(end.result, base::DayResult::Won);
}

/// Whatever struck her is named, for the words of the day that is lost.
#[test]
fn what_struck_her_ends_the_day_under_its_name() {
    let mut play = play("day=6");
    let told = [Told::HardFail("car".to_owned())];
    let city = play.city.now();
    play.day.hear(&told, city, &mut play.run, &mut play.trace);
    let end = play.end().expect("the day is lost");
    assert_eq!(
        (end.result, end.cause.as_str()),
        (base::DayResult::LostHardFail, "car")
    );
}

/// Where the pictures of each live event stand that stand on the ground, by the middle of each one's lower edge.
fn where_events_are_drawn(play: &Play, between: f64) -> Vec<(facts::EventId, Vec<Vec2>)> {
    let living = play.events().living();
    let ids = living.ids().iter();
    let foot = |drawn: &paint::Drawn| match drawn.what {
        Shape::Picture { on, .. } | Shape::Part { on, .. } if drawn.layer == Layer::Entities => {
            Some(on.position + Vec2::new(on.size.x() * 0.5, on.size.y()))
        }
        _ => None,
    };
    ids.map(|id| {
        let mut list = DrawList::default();
        list.begin(PictureNow {
            view: Rect::new(-1.0e5, -1.0e5, 2.0e5, 2.0e5),
            ..play.list.now()
        });
        let seen = living.seen(*id).expect("it is live");
        play.events()
            .looks()
            .draw(seen, between, &play.made.pictures, &mut list);
        (*id, list.drawn().iter().filter_map(foot).collect())
    })
    .collect()
}

/// A picture may lie anywhere between two steps, so every event stands at the end of one step where it stands at the
/// beginning of the next: nothing of it jumps back or ahead as a step goes by.
#[test]
fn what_happens_in_the_street_goes_on_evenly_from_step_to_step() {
    let mut moved = 0;
    for query in [
        "day=1&invincible&at=3308,3900",
        "day=5&invincible&at=3308,4500",
    ] {
        let mut play = play(query);
        for step in 0..700 {
            let before = where_events_are_drawn(&play, 1.0);
            walk(&mut play, Vec2::DOWN, 1);
            let after = where_events_are_drawn(&play, 0.0);
            for (id, was) in before {
                let Some((_, is)) = after.iter().find(|(other, _)| *other == id) else {
                    continue;
                };
                if is.len() != was.len() {
                    continue;
                }
                let seen = play.events().living().seen(id).expect("it is live");
                moved += i32::from(seen.place != seen.place_before);
                for one in was {
                    // The nearest, since birds are written by who stands farther up.
                    let off = is.iter().map(|two| one.distance_to(*two));
                    let off = off.fold(f64::INFINITY, f64::min);
                    let row = seen.row.id();
                    assert!(off < 5.0, "{query}, step {step}: {row} jumps {off} px");
                }
            }
        }
    }
    assert!(moved > 500, "{moved}");
}

/// Won at home: the evening names the day that comes, it dawns in pieces behind the screen, and she waits inside for it.
#[test]
fn a_won_day_leads_to_the_next_one_from_her_door() {
    let mut play = play("");
    win(&mut play);
    let evening = play.evening().expect("the day is won");
    assert!(!evening.tells_of_a_loss && evening.body.starts_with("Day 2 of"));
    assert!(play.is_the_evening_due(), "a won day holds no beat");
    let mut pieces = 0;
    while play.dawn_behind_the_evening() {
        pieces += 1;
    }
    assert!(pieces > 10, "its events come one after another: {pieces}");
    assert_eq!(play.run().day(), 2);
    let raised_in = play.flow().mode().number();
    assert_eq!(play.go_on_from(raised_in + 1), day_flow::Step::Nothing);
    assert_eq!(play.go_on_from(raised_in), day_flow::Step::NextDay);
    assert_eq!(play.day().spec.day_number(), 2);
    assert!(play.end().is_none() && play.evening().is_none());
    let mut steps = 0;
    while !play.is_she_walked() {
        assert!(steps < 300, "she never comes out");
        play.step(STEP, HerKeys::default());
        steps += 1;
    }
    assert!(steps > 20, "the door opens first: {steps}");
    assert!((play.day().left() - 1.0).abs() < 0.01);
}

/// `meters` in the address: a day tried from there, and a full sleep is a baby that sleeps, with her on the way home.
#[test]
fn a_day_can_be_tried_from_the_meters_the_address_asks_for() {
    let awake = play("day=6&meters=40,90");
    let baby = awake.day().baby().now();
    assert_eq!((baby.sleepiness, baby.excitement), (40.0, 90.0));
    assert_eq!(awake.day().phase(), base::DayPhase::Walking);
    let away = play("meters=100,0&at=3488,3870");
    assert_eq!(away.day().phase(), base::DayPhase::Returning);
    let mut asleep = behind_the_title("meters=100,0");
    assert_eq!(asleep.day().phase(), base::DayPhase::Walking);
    // To the fade, the shot of the way, her door.
    asleep.leave_the_title();
    while !asleep.advance_the_fade(STEP) {}
    asleep.press();
    asleep.press();
    // She waits at home, and a day settled there would have the run stand on its second.
    assert_eq!((asleep.run().day(), asleep.evening()), (1, None));
    for _ in 0..200 {
        asleep.step(STEP, HerKeys::default());
    }
    assert!(asleep.is_she_walked());
    assert_eq!(asleep.day().phase(), base::DayPhase::Returning);
}

/// The view goes along the way to her door over streets that are lived in: what the day has there stands in it, cars drive
/// where it looks, the crowd goes with it, and nobody sees her yet. Once she is the player's all of it is gone.
#[test]
fn the_opening_view_passes_what_the_day_has_on_the_way() {
    let mut play = behind_the_title("");
    play.leave_the_title();
    while !play.advance_the_fade(STEP) {}
    let door = play.day().her().now().place;
    let days_walkers = play.counted()[0].walkers;
    assert!(play.looks_at().distance_to(door) > 1000.0);
    let has_figures = |play: &Play| !play.events().manager().figures_of_the_shot().is_empty();
    assert!(has_figures(&play), "the park has its squirrels");
    let [mut events, mut cars, mut steps] = [0; 3];
    while play.day().flow().shot().is_some() {
        let [_, seen] = play.counted();
        cars = cars.max(seen.cars);
        assert!(
            seen.walkers > 0 || steps > 0,
            "the park's streets have people"
        );
        let list = picture(&mut play, 1.0);
        let shown = seen_from(play.looks_at()).shown;
        let living = play.events().living();
        let here = |id: &&facts::EventId| {
            let now = living.now(**id);
            now.is_some_and(|now| shown.has_point(now.place))
        };
        let figures = play.events().manager().figures_of_the_shot().iter();
        events = events.max(figures.filter(here).count());
        assert!(!list.drawn().is_empty());
        for _ in 0..20 {
            play.step(STEP, HerKeys::default());
        }
        steps += 20;
        assert!(steps < 3000);
    }
    assert!(events > 0 && cars > 0, "{events} events and {cars} cars");
    while !play.is_she_walked() {
        play.step(STEP, HerKeys::default());
    }
    assert!(!has_figures(&play));
    assert!(play.counted()[0].walkers <= days_walkers + 4);
}

/// The title and her door have a street behind them that does not know of her; she walks into it as the day becomes hers.
#[test]
fn nothing_of_the_day_sees_her_before_it_is_hers() {
    let mut play = behind_the_title("day=6");
    assert!(play.stands_aside && !play.has_been_met);
    play.leave_the_title();
    assert!(play.stands_aside && !play.has_been_met);
    while !play.is_she_walked() {
        play.step(STEP, HerKeys::default());
    }
    assert!(!play.stands_aside && play.has_been_met);
}

/// A picture may take several steps, and what is told between two of them is nobody's: the page is handed all of it, once.
#[test]
fn the_page_is_handed_everything_that_was_told_and_each_line_once() {
    let mut play = play("day=6");
    play.take_what_was_told();
    play.tell(Told::RoadEntered);
    walk(&mut play, Vec2::ZERO, 2);
    play.tell(Told::CalmGroundEntered);
    let told = play.take_what_was_told();
    let times = |what: &Told| told.iter().filter(|told| *told == what).count();
    assert_eq!(times(&Told::RoadEntered), 1);
    assert_eq!(times(&Told::CalmGroundEntered), 1);
    assert!(play.take_what_was_told().is_empty());
    walk(&mut play, Vec2::ZERO, 1);
    assert!(!play.take_what_was_told().contains(&Told::CalmGroundEntered));
}
