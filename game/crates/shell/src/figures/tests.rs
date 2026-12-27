use super::*;

fn read(figures: &Figures) -> Json {
    Json::parse(&figures.text("rc 7")).expect("the file can be read")
}

fn number(json: &Json, name: &str) -> f64 {
    json.get(name)
        .and_then(Json::as_f64)
        .expect("it is in the file")
}

fn turn(steps: u32, lost: f64) -> Turn {
    Turn {
        steps,
        lost,
        ..Turn::default()
    }
}

#[test]
fn what_is_noted_has_its_middle_and_its_worst_of_a_hundred_in_the_file() {
    let mut figures = Figures::default();
    for step in 1..=100 {
        figures.note("a_step_ms", f64::from(step) / 10.0);
        figures.note("cars_out", 34.0);
    }
    let file = read(&figures);
    assert_eq!(number(&file, "a_step_ms_middle"), 5.0);
    assert_eq!(number(&file, "a_step_ms_worst_of_a_hundred"), 9.9);
    assert_eq!(number(&file, "cars_out_middle"), 34.0);
}

#[test]
fn the_file_says_how_often_and_how_long() {
    let mut figures = Figures::default();
    for (now, work) in [(0.0, 1.0), (20.0, 2.0), (40.0, 6.0), (110.0, 3.0)] {
        figures.picture(now, &turn(1, 0.0), work, SheetsNow::default());
    }
    let file = read(&figures);
    assert_eq!(number(&file, "pictures"), 3.0);
    assert_eq!(number(&file, "steps"), 4.0);
    assert_eq!(number(&file, "pictures_a_second"), 27.273);
    assert_eq!(number(&file, "pictures_over_50_ms"), 1.0);
    assert_eq!(number(&file, "longest_picture_ms"), 70.0);
    assert_eq!(number(&file, "longest_work_ms"), 6.0);
    assert_eq!(number(&file, "work_a_picture_ms"), 4.0);
    // The time between two pictures and the game's own for each, with its middle and its worst of a hundred: what says
    // whether the page runs smoothly.
    assert_eq!(number(&file, "between_pictures_ms_middle"), 20.0);
    assert_eq!(
        number(&file, "between_pictures_ms_worst_of_a_hundred"),
        70.0
    );
    assert_eq!(number(&file, "work_ms_middle"), 2.0);
    assert_eq!(number(&file, "work_ms_worst_of_a_hundred"), 6.0);
    assert_eq!(file.get("build").and_then(Json::as_str), Some("rc 7"));
}

#[test]
fn an_hour_in_the_background_is_no_long_picture() {
    let mut figures = Figures::default();
    figures.picture(0.0, &turn(0, 0.0), 1.0, SheetsNow::default());
    figures.rest();
    figures.picture(3.6e6, &turn(0, 0.0), 1.0, SheetsNow::default());
    assert_eq!(number(&read(&figures), "longest_picture_ms"), 0.0);
    assert_eq!(figures.pictures_a_second(), 0.0);
}

#[test]
fn what_was_reached_counts_from_its_first_time() {
    let mut figures = Figures::default();
    figures.reach("city_stands", 1200.4567);
    figures.reach("city_stands", 9000.0);
    let file = read(&figures);
    let reached = file.get("reached").expect("it is in the file");
    assert_eq!(number(reached, "city_stands_ms"), 1200.457);
}

#[test]
fn the_memory_the_lost_time_and_the_lost_surface_are_in_it() {
    let mut figures = Figures::default();
    let sheets = SheetsNow {
        held: 2,
        bytes: 3_000_000,
        most_bytes: 8_500_000,
        coming: 0,
    };
    figures.picture(0.0, &turn(2, 0.5), 1.0, sheets);
    figures.lost_the_surface();
    let file = read(&figures);
    for (name, value) in [
        ("sheets_held", 2.0),
        ("sheets_megabytes", 3.0),
        ("sheets_most_megabytes", 8.5),
        ("seconds_the_world_left_out", 0.5),
        ("surfaces_lost", 1.0),
    ] {
        assert_eq!(number(&file, name), value, "{name}");
    }
}
