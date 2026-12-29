//! The debug view as the page has it: what is there from the start, what each key and a tap do, and what is kept for whoever
//! asks for it. This page is a debug build. That a day is the same with it is `debug_view`'s own suite's.

use super::*;
use base::Cell as Tile;
use facts::WorldMap as _;
use paint::{Drawn, Layer, Shape};

/// What a layer writes that no other line of the game does.
const READOUT: &str = "seed  4242   day ";
const MAP: &str = "today's routes";
const NOTE: &str = "DEBUG MODE ON";

fn lines(page: &Page) -> impl Iterator<Item = &Drawn> {
    play_of(page).last_drawn().drawn().iter()
}

fn has(page: &Page, said: &str) -> bool {
    lines(page)
        .any(|line| matches!(&line.what, Shape::Text { words, .. } if words.starts_with(said)))
}

fn draws_in_the_city(page: &Page) -> bool {
    lines(page).any(|line| line.layer == Layer::Debug)
}

/// A key pressed so, and let go.
fn pressed(page: &mut Page, desk: &mut Desk, pressed: Key, is_repeat: bool, has_modifier: bool) {
    let input = |is_down| ScreenInput::Key {
        key: pressed,
        is_down,
        is_repeat,
        has_modifier,
    };
    desk.show(page, 1, 0.0, &[input(true)]);
    desk.show(page, 1, 0.0, &[input(false)]);
}

fn walked(query: &str) -> (Page, Desk) {
    let (mut page, mut desk) = Desk::walked(query, WIDE, false);
    desk.show(&mut page, 1, 0.0, &[]);
    (page, desk)
}

#[test]
fn a_page_opens_on_what_a_player_sees_and_shows_the_readout_to_whoever_asks() {
    let (mut page, mut desk) = walked("day=5");
    assert!(!has(&page, READOUT) && !has(&page, NOTE) && !has(&page, MAP));
    assert!(!draws_in_the_city(&page));
    desk.press(&mut page, Key::Sign('4'));
    assert!(has(&page, READOUT) && !has(&page, NOTE));
    desk.press(&mut page, Key::Sign('4'));
    assert!(!has(&page, READOUT));
    for (query, readout, note) in [
        ("day=5&layers=4", true, false),
        ("day=5&layers=1,4", true, false),
        ("day=5&layers=1", false, false),
        ("day=5&debug=1", true, true),
    ] {
        let (page, _) = walked(query);
        assert_eq!(
            (has(&page, READOUT), has(&page, NOTE)),
            (readout, note),
            "{query}"
        );
        assert_eq!(
            draws_in_the_city(&page),
            query.contains("layers=1"),
            "{query}"
        );
    }
}

/// Each number turns its own layer and no other, on and off again.
#[test]
fn each_number_turns_its_layer_on_and_off() {
    let (mut page, mut desk) = walked("day=9");
    desk.show(&mut page, 20, 0.0, &[]);
    let count = |page: &Page| {
        let city = lines(page)
            .filter(|line| line.layer == Layer::Debug)
            .count();
        let graph = lines(page).any(
            |line| matches!(line.what, Shape::Filled(on) if on.position == frame_figures::GRAPH_AT),
        );
        (city, graph, has(page, READOUT))
    };
    assert_eq!(count(&page), (0, false, false));
    for number in ['1', '2', '3', '5', '7'] {
        desk.press(&mut page, Key::Sign(number));
        let (city, graph, readout) = count(&page);
        assert!(city > 0 && !graph && !readout, "{number}");
        desk.press(&mut page, Key::Sign(number));
        assert_eq!(count(&page), (0, false, false), "{number}");
    }
    desk.press(&mut page, Key::Sign('6'));
    assert_eq!(count(&page), (0, true, false));
    for _ in 0..5 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    let bars = lines(&page).filter(|line| {
        matches!(line.what, Shape::Filled(on) if on.size.x() == 1.0 && line.layer == Layer::Screen)
    });
    assert!(bars.count() >= 5, "a bar for each picture");
    desk.press(&mut page, Key::Sign('6'));
    assert_eq!(count(&page), (0, false, false));
}

/// A key held down is one press, and one with Command, Control or Alt is the browser's. Shift is how she runs.
#[test]
fn a_held_key_and_a_browsers_own_turn_nothing_and_one_pressed_while_she_runs_does() {
    let (mut page, mut desk) = walked("day=5");
    let m = Key::Sign('M');
    pressed(&mut page, &mut desk, m, true, false);
    assert!(!has(&page, MAP), "an echo");
    pressed(&mut page, &mut desk, m, false, true);
    assert!(!has(&page, MAP), "Command+M puts the window away");
    desk.show(&mut page, 1, 0.0, &[key(Key::Shift, true)]);
    pressed(&mut page, &mut desk, m, false, true);
    assert!(has(&page, MAP), "she runs");
    desk.show(&mut page, 1, 0.0, &[key(Key::Shift, false)]);
    pressed(&mut page, &mut desk, m, false, true);
    assert!(has(&page, MAP));
    // Shift is let go in another window.
    desk.show(&mut page, 1, 0.0, &[key(Key::Shift, true)]);
    desk.show(
        &mut page,
        1,
        0.0,
        &[ScreenInput::KeysLost, ScreenInput::CameBack],
    );
    desk.now += 1000.0;
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 60, |page| page.front.stands() == Stands::Nothing);
    pressed(&mut page, &mut desk, m, false, true);
    assert!(has(&page, MAP));
    desk.press(&mut page, m);
    assert!(!has(&page, MAP));
}

/// The game goes on under the map, a tap on it puts it away and steers nobody, and one beside it is hers.
#[test]
fn a_tap_on_the_map_puts_it_away_and_steers_nobody() {
    for (window, has_touch) in [(WIDE, false), (UPRIGHT, true)] {
        let (mut page, mut desk) = Desk::walked("?tile=60,20&layers=map", window, has_touch);
        desk.show(&mut page, 1, 0.0, &[]);
        assert!(has(&page, MAP));
        let left = play_of(&page).day().seconds_left();
        desk.show(&mut page, 9, 0.0, &[]);
        assert!(play_of(&page).day().seconds_left() < left);
        let size = desk.fit.is_turned;
        let (middle, corner) = if size {
            (Vec2::new(360.0, 640.0), Vec2::new(716.0, 1276.0))
        } else {
            (Vec2::new(640.0, 360.0), Vec2::new(1276.0, 716.0))
        };
        // Right of where she is, which would have her walk there.
        let tap = |at: Vec2| ScreenInput::Down(Pointer::Finger(1), at);
        let up = |at: Vec2| ScreenInput::Up(Pointer::Finger(1), at);
        desk.show(&mut page, 1, 0.0, &[tap(corner), up(corner)]);
        assert!(has(&page, MAP), "beside it the map stays");
        desk.now += 1000.0;
        desk.press(&mut page, Key::Down);
        desk.pace(&mut page, 90);
        desk.show(&mut page, 1, 0.0, &[tap(middle + Vec2::new(150.0, 0.0))]);
        assert!(!has(&page, MAP));
        assert!(desk.pace(&mut page, 10).length() < 1.0, "she stands");
        desk.show(&mut page, 1, 0.0, &[up(middle)]);
        desk.press(&mut page, Key::Sign('M'));
        assert!(has(&page, MAP), "the key brings it back");
    }
}

/// How much of the map has the color that stands before these words of it.
fn in_the_color_of(page: &Page, said: &str) -> usize {
    let words = lines(page)
        .position(|line| matches!(&line.what, Shape::Text { words, .. } if words == said));
    let words = words.expect("the map stands");
    let all: Vec<&Drawn> = lines(page).collect();
    let square = all[words - 1].tint;
    let same =
        |line: &&&Drawn| (line.tint.r, line.tint.g, line.tint.b) == (square.r, square.g, square.b);
    all.iter().filter(same).count() - 1
}

fn tiles_walked(page: &Page) -> usize {
    in_the_color_of(page, "walked")
}

/// What is drawn on the map is the day's: its streets, its routes, what is shut and what it placed.
#[test]
fn the_map_is_the_days_own() {
    let (page, _) = walked("day=5&layers=map");
    for said in [
        "today's routes",
        "main road",
        "closed street",
        "calm place",
        "home",
        "wall",
        "friction",
    ] {
        assert!(in_the_color_of(&page, said) > 0, "{said}");
    }
}

/// A tap that brings the page back is no tap on the map.
#[test]
fn a_tap_that_is_not_heard_leaves_the_map() {
    let (mut page, mut desk) = walked("day=5&layers=map&no-focus-pause");
    let left = [ScreenInput::Hidden, ScreenInput::CameBack];
    let tap = click(Vec2::new(500.0, 360.0));
    desk.show(&mut page, 1, 0.0, &[&left[..], &tap[..]].concat());
    assert!(has(&page, MAP));
    desk.now += 1000.0;
    desk.show(&mut page, 1, 0.0, &tap);
    assert!(!has(&page, MAP));
}

/// It stays on over the evening's screen, where it is not drawn, and the next day's has nothing of her last way on it.
#[test]
fn a_new_day_begins_with_no_way_walked_on_a_map_that_was_left_on() {
    let (mut page, mut desk) = walked("day=5&daylight=0.03&layers=map,1");
    desk.show(&mut page, 1, 0.0, &[key(Key::Down, true)]);
    for _ in 0..90 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    let walked_on = tiles_walked(&page);
    assert!(walked_on > 2, "{walked_on}");
    desk.until(&mut page, 900, |page| {
        page.front.stands() == Stands::Summary
    });
    desk.show(&mut page, 0, 0.0, &[key(Key::Down, false)]);
    assert!(!has(&page, MAP));
    desk.press(&mut page, Key::Sign('M'));
    assert!(!has(&page, MAP), "in a menu its key does nothing");
    for _ in 0..30 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert!(!draws_in_the_city(&page), "the street is a picture by now");
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 60, |page| page.front.stands() == Stands::Nothing);
    assert!(!is_walked(&page) && !has(&page, MAP), "nobody walks yet");
    desk.until(&mut page, 300, is_walked);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(has(&page, MAP));
    assert!(tiles_walked(&page) <= 2, "{}", tiles_walked(&page));
}

/// A pause takes the map and the readout off and gives them back, and the title has neither.
#[test]
fn a_screen_over_the_walk_takes_them_off_and_gives_them_back() {
    let (mut page, mut desk) = walked("day=5&layers=map,4,1");
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Pause);
    assert!(!has(&page, MAP) && !has(&page, READOUT) && draws_in_the_city(&page));
    // A tap where the map was is the pause's own.
    desk.press(&mut page, Key::Sign('M'));
    desk.press(&mut page, Key::Escape);
    desk.until(&mut page, 60, |page| page.front.stands() == Stands::Nothing);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(has(&page, MAP) && has(&page, READOUT));

    let (mut page, mut desk) = at_the_title("day=5&layers=map,4&debug=1");
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(!has(&page, MAP) && !has(&page, READOUT) && has(&page, NOTE));
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 600, is_walked);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(has(&page, MAP) && has(&page, READOUT));
}

/// A key of the developer's is no press: the view from the park goes on to her door as if nobody had touched a thing.
#[test]
fn a_key_of_the_debug_view_does_not_cut_the_opening_shot() {
    let (mut page, mut desk) = at_the_title("");
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Nothing);
    let door = her(&page);
    let mut far = 0.0;
    for pressed in ['1', '4', 'P', 'B'] {
        desk.press(&mut page, Key::Sign(pressed));
        far = play_of(&page).view(0.0).center.distance_to(door);
        assert!(far > 200.0, "{pressed}");
    }
    desk.press(&mut page, Key::Sign('T'));
    let near = play_of(&page).view(0.0).center.distance_to(door);
    assert!(
        near < far - 100.0,
        "another key is a press: {near} px after {far}"
    );
}

/// The readout says the game's own figures of the moment, made anew four times a second.
#[test]
fn the_readout_says_what_is_there_now() {
    let (mut page, mut desk) = walked("day=5&layers=4&invincible");
    desk.show(
        &mut page,
        1,
        0.0,
        &[key(Key::Down, true), key(Key::Shift, true)],
    );
    for _ in 0..70 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    // The text of a moment ago is within a quarter of a second of now.
    desk.show_after(&mut page, 0.3, (0, 0.0), &[]);
    let play = play_of(&page);
    let (day, events) = (play.day(), play.events());
    let tile: Tile = play.city().now().world_to_tile(day.her().now().place);
    let [out, _] = play.counted();
    use ports::LiveEvents as _;
    let speed = play
        .config()
        .ground_rule()
        .travel()
        .length(day.her().now().velocity);
    assert!(speed > 60.0 && day.her().now().run_excess > 0.0);
    let fixed = base::words::fixed;
    for said in [
        format!("build {}", page.build.text()),
        "seed  4242   day 5".to_owned(),
        format!("phase walking  {}s left", fixed(day.seconds_left(), 0)),
        format!("tile  {}, {}  (", tile.x, tile.y),
        format!("speed       {:>6}", fixed(speed, 1)),
        format!("run excess  {:>6}", fixed(day.her().now().run_excess, 2)),
        format!(
            "events      {:>6} live of {}",
            events.living().ids().len(),
            events.plans().plans().len()
        ),
        format!("ahead owed  {:>6}", events.owed()),
        format!("crowd       {:>6}", out.walkers + out.cars),
        "drawn       1280x720".to_owned(),
        format!("incoming    {:>6}", fixed(day.baby().now().incoming, 2)),
        format!("decay       {:>6}", fixed(day.baby().now().decay, 2)),
    ] {
        assert!(has(&page, &said), "{said}");
    }
    // 50 pictures of 20 ms, each with work of its own.
    let costs = |name: &str| {
        let said = lines(&page).find_map(|line| match &line.what {
            Shape::Text { words, .. } => words.strip_prefix(name),
            _ => None,
        });
        let number = said
            .expect("it is there")
            .split_whitespace()
            .find_map(|word| word.parse::<f64>().ok());
        number.expect("a number")
    };
    assert!((45.0..=52.0).contains(&costs("fps")), "{}", costs("fps"));
    assert_eq!(costs("physics"), 1.0);
    for counted in ["draws", "objects", "primitives", "process"] {
        assert!(costs(counted) >= 1.0, "{counted}");
    }
    assert!(costs("objects") > 100.0 && costs("primitives") > costs("objects"));
    // The clock goes on by one between two steps, which is the picture's work, and by one within each, which is not.
    let stands = [key(Key::Down, false), key(Key::Shift, false)];
    desk.show(&mut page, 1, 0.0, &stands);
    let [of_one, of_four] = [1, 4].map(|steps| {
        for _ in 0..115 {
            desk.show(&mut page, steps, 0.0, &[]);
        }
        let said = lines(&page).find_map(|line| match &line.what {
            Shape::Text { words, .. } => words.strip_prefix("process     worst"),
            _ => None,
        });
        let said = said.expect("it is there").trim().trim_end_matches(" ms");
        said.parse::<f64>().expect("a number")
    });
    assert_eq!(of_four - of_one, 3.0);
}

/// P and F9: the picture of now is kept under a name of its own, and the log says where she was.
#[test]
fn a_picture_asked_for_is_kept_and_stands_in_the_log() {
    let (mut page, mut desk) = walked("day=5&meters=40,20");
    desk.press(&mut page, Key::Sign('P'));
    desk.press(&mut page, Key::Function(9));
    assert_eq!(
        desk.page.pictures,
        ["001-attempt1-asked", "002-attempt1-asked"]
    );
    let tile = play_of(&page).city().now().world_to_tile(her(&page));
    let baby = play_of(&page).day().baby().now();
    let said = format!(
        "shot     asked for a picture at ({},{}) | exc {}, sleep {} | playing",
        tile.x,
        tile.y,
        baby.excitement.round(),
        baby.sleepiness.round()
    );
    let of_the_log = |desk: &Desk, said: &str| {
        let lines = desk.page.lines.iter();
        lines.filter(|line| line.ends_with(said)).count()
    };
    assert_eq!(
        of_the_log(&desk, &said),
        2,
        "{said}: {:#?}",
        desk.page.lines
    );
    desk.press(&mut page, Key::Escape);
    desk.press(&mut page, Key::Sign('P'));
    assert_eq!(of_the_log(&desk, "| paused"), 1);
}

/// B: twelve pictures a second for three seconds, and a file that says when each was taken.
#[test]
fn a_burst_keeps_three_seconds_of_pictures_and_says_when_each_was() {
    let (mut page, mut desk) = walked("day=5");
    desk.asked.set(0.0);
    desk.press(&mut page, Key::Sign('B'));
    desk.press(&mut page, Key::Sign('B'));
    // The clock of a test goes on as it is asked.
    for _ in 0..4000 {
        if !desk.page.files.is_empty() {
            break;
        }
        desk.asked.set(desk.asked.get() + 20.0);
        desk.show(&mut page, 1, 0.0, &[]);
    }
    let pictures = &desk.page.pictures;
    assert_eq!(pictures.len(), 36);
    assert!(pictures[0].ends_with("-001-frame-0001") && pictures[35].ends_with("-001-frame-0036"));
    let (name, text) = &desk.page.files[0];
    assert!(
        name.starts_with("burst-") && name.ends_with("-001-burst.json"),
        "{name}"
    );
    let file = base::Json::parse(text).expect("a record");
    assert_eq!(
        file.get("status").and_then(base::Json::as_str),
        Some("complete")
    );
    desk.show(&mut page, 1, 0.0, &[]);
    let log = desk.page.lines.join("\n");
    for said in [
        "burst started: asked for an animation burst at (",
        "burst refused: another burst is active",
        "burst complete: 36 frames | duration",
    ] {
        assert_eq!(log.matches(said).count(), 1, "{said}");
    }
}

/// A day that ends, or a run that is thrown away, ends the pictures of it.
#[test]
fn a_burst_ends_with_its_day_and_with_its_run() {
    let (mut page, mut desk) = walked("day=5&daylight=0.01");
    desk.until(&mut page, 600, |page| {
        play_of(page).day().seconds_left() < 0.5
    });
    desk.press(&mut page, Key::Sign('B'));
    desk.until(&mut page, 60, |page| play_of(page).end().is_some());
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(desk.page.files.len(), 1);
    assert!(desk.page.files[0].1.contains("day ended"));
    // One of the evening is the evening's.
    desk.press(&mut page, Key::Sign('B'));
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(desk.page.files.len(), 1);
    let Some(Stage::Walked(_)) = &page.stage else {
        panic!("she has walked");
    };
    desk.press(&mut page, Key::Sign('P'));
    page.leads_to = Some(Anew::ARun);
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(desk.page.files.len(), 2);
    assert!(desk.page.files[1].1.contains("run ended"));
    // Another run numbers its pictures anew.
    while !matches!(page.stage, Some(Stage::Walked(_))) {
        desk.show(&mut page, 0, 0.0, &[]);
    }
    desk.page.pictures.clear();
    desk.press(&mut page, Key::Sign('P'));
    assert_eq!(desk.page.pictures, ["001-attempt1-asked"]);
}

/// The record of every picture: its link, its file, its line on the readout and its share of the page's own figures.
#[test]
fn the_record_is_kept_where_the_address_asks_for_it() {
    let (mut page, mut desk) = walked("day=5&framerecord=1&layers=4");
    assert_eq!(page.file_link(), Some("Save the frames"));
    for _ in 0..40 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert!(has(&page, "slow "));
    desk.press(&mut page, Key::Escape);
    desk.show(&mut page, 1, 0.0, &[]);
    let (name, text) = page.file("2026-01-31T17-05-09").expect("it keeps one");
    assert_eq!(name, "nappy-frames-seed4242-2026-01-31T17-05-09.json");
    let file = base::Json::parse(&text).expect("a record");
    let list = |name: &str| match file.get(name) {
        Some(base::Json::List(list)) => list.clone(),
        other => panic!("{name}: {other:?}"),
    };
    let columns = list("columns");
    let column = |name: &str| {
        let at = columns
            .iter()
            .position(|column| column.as_str() == Some(name));
        at.unwrap_or_else(|| panic!("no {name} among {columns:?}"))
    };
    let rows: Vec<Vec<f64>> = list("rows")
        .iter()
        .map(|row| match row {
            base::Json::List(row) => row.iter().filter_map(base::Json::as_f64).collect(),
            _ => panic!("a row"),
        })
        .collect();
    let last = rows.last().expect("some are kept");
    let play = play_of(&page);
    let at = |name: &str| last[column(name)];
    assert_eq!(at("physics_steps"), 1.0);
    assert_eq!(at("day"), 5.0);
    assert_eq!(at("drawn"), 1.0);
    assert_eq!(at("opening_shot"), 0.0);
    assert_eq!(at("player_x"), her(&page).x().trunc());
    assert_eq!(at("player_y"), her(&page).y().trunc());
    let [out, _] = play.counted();
    assert_eq!(at("crowd_agents"), (out.walkers + out.cars) as f64);
    for counted in [
        "draw_calls",
        "live_events",
        "draws_crowd",
        "draws_scenery",
        "draws_player",
        "draws_other",
    ] {
        assert!(at(counted) > 0.0, "{counted}");
    }
    for system in [
        "crowd",
        "influence",
        "events",
        "resistance",
        "cues",
        "scenery",
        "draw",
        "render",
        "physics_rest",
    ] {
        assert!(at(&format!("{system}_usec")) > 0.0, "{system}");
    }
    let paused = desk.picture - 1;
    let kept = rows.iter().map(|row| row[column("process_frame")]);
    assert!(kept.max_by(f64::total_cmp).expect("some") < paused as f64 - 1.0);
    let figures = base::Json::parse(&desk.figures.text("a test")).expect("a record");
    assert!(figures.get("crowd_middle").is_some());

    let (mut page, _) = walked("day=5");
    assert_eq!(page.file_link(), None);
    assert!(page.file("now").is_none());
}

/// What the record has under the columns that begin with `column`, a sum for each picture.
fn of_the_record(page: &mut Page, column: &str) -> Vec<f64> {
    let (_, text) = page.file("now").expect("it keeps one");
    let file = base::Json::parse(&text).expect("a record");
    let list = |name: &str| file.get(name).and_then(base::Json::as_list).expect(name);
    let is_asked = |name: &base::Json| name.as_str().is_some_and(|name| name.starts_with(column));
    let sum = |row: &base::Json| {
        let row = row.as_list().expect("a row").iter().zip(list("columns"));
        row.filter(|(_, name)| is_asked(name))
            .filter_map(|(value, _)| value.as_f64())
            .sum()
    };
    list("rows").iter().map(sum).collect()
}

/// Every line of the picture is counted once, under what it is; and the picture in which the file was made is not kept, nor
/// anything of it.
#[test]
fn the_record_counts_each_line_once_and_leaves_out_the_picture_of_its_file() {
    let (mut page, mut desk) = walked("day=9&framerecord=1");
    desk.show(&mut page, 1, 0.0, &[]);
    let lines_of_it = play_of(&page).last_drawn().drawn().len() as f64;
    desk.show(&mut page, 1, 0.0, &[]);
    let drawn = of_the_record(&mut page, "draws_");
    assert_eq!(drawn.last(), Some(&lines_of_it));
    let of_the_file = (desk.picture - 1) as f64;
    for _ in 0..3 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    let kept = of_the_record(&mut page, "process_frame");
    assert!(
        !kept.contains(&of_the_file) && kept.contains(&(of_the_file + 1.0)),
        "{kept:?}"
    );
    // Whoever is sent after her comes with a badge, once she walks where he has a way to her.
    desk.show(&mut page, 1, 0.0, &[key(Key::Down, true)]);
    for _ in 0..30 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    crate::play::tests::send_a_pursuer(play_in(&mut page));
    desk.show(
        &mut page,
        1,
        0.0,
        &[key(Key::Down, false), key(Key::Right, true)],
    );
    let counts_a_badge = |page: &Page| {
        let counts = page.over.counts();
        counts
            .iter()
            .any(|(kind, many)| *kind == base::DrawKind::Badges && *many > 0)
    };
    desk.until(&mut page, 600, counts_a_badge);
}

/// The time behind the steps is the picture's own and not the steps', whether there was a step or none.
#[test]
fn the_time_behind_the_steps_is_the_pictures() {
    let (mut page, mut desk) = walked("day=5&framerecord=1");
    // The last one's row comes with the picture after it.
    for steps in [0, 1, 0] {
        desk.show(&mut page, steps, 0.0, &[]);
    }
    let own = of_the_record(&mut page, "process_rest_usec");
    let [.., without, with] = own[..] else {
        panic!("two pictures: {own:?}");
    };
    assert!(without > 0.0 && with >= without, "{own:?}");
}

/// The page in a walk with the debug view it has where it is published on `channel` and asked with `query`.
fn walked_as(channel: &'static str, query: &str) -> (Page, Desk) {
    let (mut page, desk) = walked("day=5");
    let build = BuildInfo { channel, ..BUILD };
    let config = run_config_of_the_page(query, &build, true);
    page.debug = DebugView::new(&config, &build, names_the_readout(query));
    let begun = std::mem::take(&mut page.stage);
    if let Some(Stage::Walked(play)) = &begun {
        page.debug.a_walk_begins(play);
    }
    page.stage = begun;
    (page, desk)
}

/// Whoever plays a published page has none of it, whatever is pressed: on the released one asked with `?debug=1` too, but
/// for the readout.
#[test]
fn a_players_page_answers_no_key_and_shows_no_map() {
    for (channel, query, readout) in [
        (BuildInfo::RELEASE, "?layers=1,4,map", false),
        (BuildInfo::RELEASE, "?debug=1&layers=map", true),
        (BuildInfo::RELEASE_CANDIDATE, "?layers=1,4,map", false),
    ] {
        let (mut page, mut desk) = walked_as(channel, query);
        for pressed in ['1', '2', '3', '4', '5', '6', '7', 'M', 'P', 'B'] {
            desk.press(&mut page, Key::Sign(pressed));
            assert!(
                has(&page, READOUT) == readout && !has(&page, MAP) && !draws_in_the_city(&page),
                "{channel} {query} {pressed}"
            );
        }
        assert!(desk.page.pictures.is_empty() && page.file_link().is_none());
    }
}

/// The candidate is there to be tried: asked with `?debug=1` it has the keys and the map, and the map comes by the address
/// too, for a phone.
#[test]
fn the_candidate_asked_for_the_debug_view_answers_its_keys() {
    let (mut page, mut desk) = walked_as(BuildInfo::RELEASE_CANDIDATE, "?debug=1");
    desk.press(&mut page, Key::Sign('M'));
    assert!(has(&page, READOUT) && has(&page, MAP));
    desk.press(&mut page, Key::Sign('M'));
    assert!(!has(&page, MAP));
    desk.press(&mut page, Key::Sign('1'));
    assert!(draws_in_the_city(&page));
    desk.press(&mut page, Key::Sign('P'));
    assert_eq!(desk.page.pictures.len(), 1);
    let (mut page, mut desk) = walked_as(BuildInfo::RELEASE_CANDIDATE, "?debug=1&layers=map");
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(has(&page, MAP));
}

/// `?frame-trace=1` keeps the time between any two pictures while she walks, and none of a pause; the record's link saves it.
#[test]
fn the_trace_is_kept_where_the_address_asks_for_it_and_only_while_she_walks() {
    let (mut page, mut desk) = walked("day=5&frame-trace=1");
    assert_eq!(page.file_link(), Some("Save the frames"));
    let kept = |page: &mut Page| {
        let (name, text) = page.file("2026-01-31T17-05-09").expect("it keeps one");
        assert_eq!(name, "nappy-frame-trace-seed4242-2026-01-31T17-05-09.json");
        let file = base::Json::parse(&text).expect("a trace");
        file.get("retained").and_then(base::Json::as_f64)
    };
    // Its first five seconds are left out, by a clock that goes on by a millisecond as it is asked.
    for _ in 0..1500 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    let walked = kept(&mut page).expect("a number");
    assert!(walked > 50.0, "{walked}");
    desk.press(&mut page, Key::Escape);
    for _ in 0..200 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    let paused = kept(&mut page).expect("a number");
    assert!(paused - walked < 5.0, "{walked} to {paused}");
}
