use super::*;
use std::cell::Cell;

thread_local! {
    static NOW: Cell<f64> = const { Cell::new(0.0) };
    static READ: Cell<u32> = const { Cell::new(0) };
}

fn clock() -> f64 {
    READ.set(READ.get() + 1);
    NOW.get()
}

fn nothing() -> Vec<String> {
    Vec::new()
}

/// What the page does once a picture is drawn at this second.
fn draws(times: &mut StartTimes, at: f64) -> Option<StartLine> {
    NOW.set(at * 1000.0);
    times.a_picture_is_drawn(nothing)
}

fn shown(line: Option<StartLine>) -> StartFigures {
    match line {
        Some(StartLine::Comes(figures)) => figures,
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_page_that_was_not_asked_reads_no_clock_and_shows_nothing() {
    let mut times = StartTimes::default();
    for moment in [
        StartMoment::CityStands,
        StartMoment::SheCanWalkFromTheNextPicture,
        StartMoment::IsOver,
    ] {
        times.come_to(moment);
        assert_eq!(
            times.a_picture_is_drawn(|| panic!("nobody asked for it")),
            None
        );
    }
}

#[test]
fn the_two_moments_are_read_as_each_comes_and_the_line_comes_with_a_picture() {
    let mut times = StartTimes::on(clock);
    NOW.set(31260.0);
    times.come_to(StartMoment::CityStands);
    let missing = || vec!["sheets/park.webp".to_owned()];
    assert_eq!(times.a_picture_is_drawn(missing), None);
    NOW.set(40_000.0);
    times.come_to(StartMoment::SheCanWalkFromTheNextPicture);
    assert_eq!(READ.get(), 1, "the second is not read before its picture");
    let figures = shown(draws(&mut times, 41.5));
    assert_eq!((figures.city, figures.walk), (Some(31.26), 41.5));
    // What was to come when the city stood, and not what is once she walks.
    assert_eq!(figures.still_to_come, ["sheets/park.webp"]);
    assert_eq!(
        figures.line(),
        "Since the page opened: city 31.3 s, walking 41.5 s"
    );
    assert_eq!(draws(&mut times, 42.0), None, "it comes once");
}

#[test]
fn a_start_that_makes_no_city_says_the_second_moment_alone() {
    let mut times = StartTimes::on(clock);
    times.come_to(StartMoment::SheCanWalkFromTheNextPicture);
    let figures = shown(draws(&mut times, 12.0));
    assert_eq!(figures.line(), "Since the page opened: walking 12.0 s");
    let file = Json::parse(&figures.text("a build", "{}")).expect("a file");
    assert_eq!(file.get("city_stands_seconds"), Some(&Json::Null));
    assert_eq!(file.get("she_can_walk_seconds"), Some(&Json::Number(12.0)));
}

#[test]
fn the_line_goes_once_when_the_start_is_over_and_never_comes_again() {
    let mut times = StartTimes::on(clock);
    times.come_to(StartMoment::SheCanWalkFromTheNextPicture);
    shown(draws(&mut times, 5.0));
    times.come_to(StartMoment::IsOver);
    assert_eq!(draws(&mut times, 6.0), Some(StartLine::Goes));
    for moment in [
        StartMoment::IsOver,
        StartMoment::CityStands,
        StartMoment::SheCanWalkFromTheNextPicture,
    ] {
        times.come_to(moment);
        assert_eq!(draws(&mut times, 7.0), None, "{moment:?}");
    }
}

#[test]
fn a_start_that_is_over_before_its_picture_shows_no_line() {
    let mut times = StartTimes::on(clock);
    times.come_to(StartMoment::SheCanWalkFromTheNextPicture);
    times.come_to(StartMoment::IsOver);
    assert_eq!(draws(&mut times, 5.0), Some(StartLine::Goes));
    assert_eq!(draws(&mut times, 6.0), None);
}

/// The names are those of the old page's file, which whoever compares the two reads.
#[test]
fn the_file_has_the_old_pages_names_and_what_was_still_to_come() {
    let figures = StartFigures {
        city: Some(3.45678),
        walk: 4.0004,
        still_to_come: vec!["sheets/park.webp".to_owned()],
    };
    let facts = r#"{"download_bytes": 26500000, "download_seconds": 28.5, "from_cache": false, "screen": {"width": 393}, "browser": "a browser"}"#;
    let text = figures.text("v1", facts);
    let file = Json::parse(&text).expect("a file");
    let names: Vec<&String> = file.as_record().expect("a record").keys().collect();
    assert_eq!(
        names,
        [
            "browser",
            "build",
            "city_stands_seconds",
            "download_bytes",
            "download_seconds",
            "from_cache",
            "schema",
            "schema_version",
            "screen",
            "she_can_walk_seconds",
            "still_to_come",
        ]
    );
    let number = |what: &str| file.get(what).and_then(Json::as_f64);
    assert_eq!(number("city_stands_seconds"), Some(3.457));
    assert_eq!(number("she_can_walk_seconds"), Some(4.0));
    assert_eq!(number("download_bytes"), Some(26_500_000.0));
    assert_eq!(number("schema_version"), Some(1.0));
    let word = |what: &str| file.get(what).and_then(Json::as_str);
    assert_eq!(word("schema"), Some("nappy-start-times"));
    assert_eq!(word("build"), Some("v1"));
    let to_come = file.get("still_to_come").and_then(Json::as_list);
    assert_eq!(
        to_come,
        Some(&[Json::Text("sheets/park.webp".to_owned())][..])
    );
    assert!(text.contains("\n  \"build\": \"v1\""), "{text}");
}

#[test]
fn a_browser_that_says_nothing_of_itself_leaves_the_figures() {
    let figures = StartFigures {
        city: None,
        walk: 1.0,
        still_to_come: Vec::new(),
    };
    for facts in ["", "null", "[1]"] {
        assert!(figures.text("v1", facts).contains("she_can_walk_seconds"));
    }
}
