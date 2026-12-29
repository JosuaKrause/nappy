use super::*;
use crate::Costs;
use base::BuildInfo;
use ports::{EventNow, EventSeen, FakeEvents};
use std::rc::Rc;

fn config(query: &str) -> RunConfig {
    RunConfig::parse(&[], query, true, false, None, true)
}

fn switches(debug: bool) -> Switches {
    Switches::new(
        &RunConfig::parse(&[], "", debug, false, None, true),
        &BuildInfo::handed_in(None, None, None),
    )
}

fn now(events: &FakeEvents) -> ReadoutNow<'_> {
    ReadoutNow {
        seed: 4242,
        day: 5,
        title: "",
        phase: DayPhase::Returning,
        seconds_left: 61.4,
        ground: Ground::City {
            tile: Cell::new(3, -4),
            kind: TileType::Park,
            calm: true,
            alley: false,
        },
        her_place: Vec2::new(100.0, 0.0),
        speed: 12.34,
        run_excess: 0.0,
        abroad: Abroad::City {
            live: 7,
            planned: 40,
            owed: -1,
            crowd: 123,
        },
        events,
        costs: Costs::default(),
        window: None,
        drawn: (1280, 720),
        record: None,
        incoming: 1.5,
        decay: 4.0,
    }
}

fn said(events: &FakeEvents, query: &str) -> Vec<String> {
    let readout = Readout::new(&config(query), "v1 abc");
    readout
        .text(&now(events))
        .split('\n')
        .map(str::to_owned)
        .collect()
}

fn has(lines: &[String], line: &str) -> bool {
    lines.iter().any(|said| said == line)
}

#[test]
fn the_text_is_made_on_the_first_picture_and_then_a_few_times_a_second() {
    let mut readout = Readout::new(&config(""), "v1");
    let mut graph = crate::Graph::default();
    let mut up = switches(true);
    up.stand_ready();
    assert!(up.writes_the_readout());
    let due: Vec<bool> = [0.0, 0.1, 0.1, 0.1, 0.1]
        .map(|delta| readout.is_due(delta, &up))
        .into();
    assert_eq!(due, [true, false, false, true, false]);
    // Off and on again, it is made at once rather than after what was left of the wait.
    up.press(4, &mut graph);
    assert!(!readout.is_due(0.0, &up));
    up.press(4, &mut graph);
    assert!(readout.is_due(0.0, &up));
}

#[test]
fn nothing_is_counted_behind_the_title() {
    let mut readout = Readout::new(&config(""), "v1");
    let mut up = switches(true);
    up.stand_ready();
    assert!(readout.is_due(0.0, &up));
    up.open_the_title();
    assert!(!readout.is_due(10.0, &up));
    up.close_the_title();
    assert!(!readout.is_due(0.1, &up));
}

#[test]
fn the_column_says_the_run_her_ground_and_what_is_out() {
    let events = FakeEvents::default();
    let lines = said(&events, "");
    for line in [
        "build v1 abc",
        "seed  4242   day 5",
        "phase returning  61s left",
        "tile  3, -4  (park)",
        "calm  yes    alley  no",
        "speed         12.3",
        "events           7 live of 40",
        "ahead owed      -1",
        "crowd          123",
        "nearest     none",
        "window      unknown",
        "drawn       1280x720",
        "incoming      1.50 /s",
        "net          -2.50 /s",
    ] {
        assert!(has(&lines, line), "{line:?} in {lines:#?}");
    }
    assert!(
        !lines
            .iter()
            .any(|line| line.starts_with("skip") || line.starts_with("set  "))
    );
}

#[test]
fn a_day_with_a_title_the_building_a_window_and_a_record_are_said_so() {
    let events = FakeEvents::default();
    let mut at = now(&events);
    at.title = "The Long Night";
    at.ground = Ground::Building {
        tile: Cell::new(1, 2),
    };
    at.abroad = Abroad::Building { live: 2 };
    at.window = Some(Window {
        width: 390,
        height: 844,
        ratio: 2.6249,
    });
    at.record = Some("frame 3 ms");
    at.phase = DayPhase::Over;
    let text = Readout::new(&config(""), "v1").text(&at);
    let lines: Vec<String> = text.split('\n').map(str::to_owned).collect();
    for line in [
        "seed  4242   day 5   the long night",
        "phase over  61s left",
        "tile  1, 2  (building)",
        "events           2 live",
        "window      390x844 @2.62",
        "frame 3 ms",
    ] {
        assert!(has(&lines, line), "{line:?} in {lines:#?}");
    }
    assert!(
        !lines
            .iter()
            .any(|line| line.starts_with("calm") || line.starts_with("crowd"))
    );
}

#[test]
fn what_the_run_leaves_out_and_sets_stands_under_the_seed() {
    let events = FakeEvents::default();
    let asked = config("?debug=1&skip=crowd,events");
    assert!(!asked.skip_words().is_empty());
    let text = Readout::new(&asked, "v1").text(&now(&events));
    let skip = format!("skip  {}", asked.skip_words().join(", "));
    assert_eq!(text.split('\n').nth(2), Some(skip.as_str()));
}

#[test]
fn the_nearest_thing_is_the_one_closest_to_her_with_how_loud_it_is() {
    let sizes = base::CitySizes::of_the_game();
    let lattice = Rc::new(base::StreetLattice::new(&sizes, None));
    let chargers = rows::EventCatalogue::shipped_charger_timing();
    let catalogue = rows::EventCatalogue::new(&chargers, &lattice);
    let row = Rc::clone(
        catalogue
            .all()
            .iter()
            .find(|row| row.peak() > 1.0)
            .expect("a loud one"),
    );
    let other = Rc::clone(&catalogue.all()[1]);
    let mut events = FakeEvents::default();
    events.stand(EventNow::standing(&other, Vec2::new(400.0, 0.0)));
    let mut near = EventNow::standing(&row, Vec2::new(130.0, 0.0));
    near.age = 1.25;
    near.is.telegraphing = true;
    let id = events.stand(near);
    let mut seen = EventSeen::of(events.now(id).expect("it stands"));
    seen.intensity = 0.5;
    events.seen.push(seen);
    let want = format!(
        "nearest     {} telegraph age=1.2/{} 30px i={}",
        row.id(),
        words::fixed(row.telegraphs_for(), 1),
        words::fixed(0.5 * row.peak(), 1),
    );
    let lines = said(&events, "");
    assert!(has(&lines, &want), "{want:?} in {lines:#?}");
}

#[test]
fn each_line_is_laid_a_pitch_under_the_one_before_and_an_empty_one_keeps_its_place() {
    let mut list = DrawList::default();
    draw_readout("a\n\nb", &mut list);
    let laid: Vec<(String, Vec2)> = list
        .drawn()
        .iter()
        .map(|drawn| match &drawn.what {
            Shape::Text { words, at, .. } => {
                assert_eq!((drawn.layer, drawn.tint), (Layer::Screen, READOUT_TEXT));
                (words.clone(), *at)
            }
            other => panic!("{other:?}"),
        })
        .collect();
    let first = AT + Vec2::new(0.0, 13.0);
    let third = first + Vec2::new(0.0, 2.0 * PITCH);
    assert_eq!(laid, [("a".to_owned(), first), ("b".to_owned(), third)]);
}

#[test]
fn the_note_stands_at_the_other_corner_in_its_own_letters() {
    let mut list = DrawList::default();
    draw_mode_note("debug=1", &mut list);
    let [drawn] = list.drawn() else {
        panic!("one line: {:?}", list.drawn());
    };
    let Shape::Text {
        words, at, size, ..
    } = &drawn.what
    else {
        panic!("{:?}", drawn.what);
    };
    assert_eq!((words.as_str(), *size), ("debug=1", NOTE_SIZE));
    assert_eq!(*at, NOTE_AT + Vec2::new(0.0, 15.0));
    assert_eq!(drawn.tint, NOTE_TEXT);
}

#[test]
fn a_run_on_settings_of_its_own_says_them_and_the_pictures_of_the_last_second() {
    let events = FakeEvents::default();
    let args = ["--up-the-screen", "0.643", "1"].map(str::to_owned);
    let asked = RunConfig::parse(&args, "", true, false, None, true);
    let set = asked.settings_in_words();
    assert!(!set.is_empty(), "{set:?}");
    let mut at = now(&events);
    at.costs.fps = 57;
    let text = Readout::new(&asked, "v1").text(&at);
    let lines: Vec<String> = text.split('\n').map(str::to_owned).collect();
    assert!(has(&lines, &format!("set  {}", set[0])), "{lines:#?}");
    assert!(has(&lines, "fps             57"), "{lines:#?}");
}
