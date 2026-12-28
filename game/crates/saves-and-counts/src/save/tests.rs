//! The rules of the save's text.

use super::*;
use base::Cell;
use rows::DaySpec;
use rows::day_spec::Section;

fn a_run_well_on() -> RunState {
    let mut run = RunState::new();
    run.start_run(4242);
    run.header_mut().set_day(6);
    run.header_mut().set_nerves(2);
    run.add_scar("burning_building", base::Vec2::new(10.5, 20.25));
    run.facts_mut().remember_fenced_park(Cell::new(2, 3), 2);
    run
}

fn record_of(text: &str) -> OrderedMap<String, Json> {
    Json::parse(text)
        .expect("the save is JSON")
        .as_record()
        .expect("a record")
        .clone()
}

fn written(data: OrderedMap<String, Json>) -> String {
    Json::Record(data).write("", true)
}

fn with(text: &str, key: &str, value: Json) -> String {
    let mut data = record_of(text);
    data.insert(key.to_owned(), value);
    written(data)
}

fn without(text: &str, key: &str) -> String {
    let mut data = record_of(text);
    data.erase(&key.to_owned());
    written(data)
}

#[test]
fn a_save_holds_the_run_and_the_facts_about_the_file() {
    let run = a_run_well_on();
    let data = record_of(&file_text(&run, Walk::Nothing, "v1 (abc)"));
    for key in run.run_data().as_record().expect("a record").keys() {
        assert!(data.has(key), "{key}");
    }
    assert_eq!(
        data.get(&"format_version".to_owned()),
        Some(&Json::Number(7.0))
    );
    assert_eq!(
        data.get(&"build".to_owned()),
        Some(&Json::Text("v1 (abc)".to_owned()))
    );
    assert_eq!(data.get(&"hard_mode".to_owned()), Some(&Json::Bool(false)));
    assert_eq!(
        data.get(&"checkpoint".to_owned()),
        Some(&Json::Record(OrderedMap::new()))
    );
}

#[test]
fn a_save_is_one_line_with_its_keys_sorted() {
    let text = file_text(&a_run_well_on(), Walk::Nothing, "b");
    assert!(!text.contains('\n'));
    assert!(
        text.starts_with(
            "{\"build\":\"b\",\"checkpoint\":{},\"completed_resistance_alley_tiles\":[]"
        )
    );
}

#[test]
fn what_was_under_way_is_said_by_two_flags() {
    let run = a_run_well_on();
    for (walk, day, section) in [
        (Walk::Nothing, false, false),
        (Walk::Day, true, false),
        (Walk::Section, false, true),
    ] {
        let data = record_of(&file_text(&run, walk, "b"));
        assert_eq!(
            data.get(&"day_under_way".to_owned()),
            Some(&Json::Bool(day))
        );
        assert_eq!(
            data.get(&"section_under_way".to_owned()),
            Some(&Json::Bool(section))
        );
    }
}

#[test]
fn a_walk_that_begins_is_saved_as_what_it_is() {
    assert_eq!(
        Walk::of_the_walk_that_begins(&DaySpec::for_day(3, 200.0)),
        Some(Walk::Day)
    );
    for section in [Section::Building, Section::City] {
        let spec = DaySpec::for_section(
            section as i64,
            180.0,
            "",
            rows::day_spec::DEFAULT_ESCAPE_BAG,
        );
        assert_eq!(Walk::of_the_walk_that_begins(&spec), Some(Walk::Section));
    }
}

#[test]
fn a_run_comes_back_as_it_was_written() {
    let run = a_run_well_on();
    let text = file_text(&run, Walk::Nothing, "b");
    let mut back = RunState::new();
    assert_eq!(
        read(&mut back, &text),
        Some(Resumed {
            day_under_way: false
        })
    );
    assert_eq!(file_text(&back, Walk::Nothing, "b"), text);
    assert_eq!(back.header().day(), 6);
    assert_eq!(back.header().nerves(), 2);
}

#[test]
fn what_cannot_be_read_is_refused_and_leaves_the_run_alone() {
    let text = file_text(&a_run_well_on(), Walk::Day, "b");
    let refused = [
        String::new(),
        "{".to_owned(),
        "[1]".to_owned(),
        "\"7\"".to_owned(),
        without(&text, "format_version"),
        with(&text, "format_version", Json::Whole(6)),
        with(&text, "format_version", Json::Whole(8)),
        with(&text, "format_version", Json::Null),
        with(&text, "format_version", Json::List(vec![])),
        without(&text, "state"),
        with(&text, "state", Json::List(vec![])),
    ];
    let untouched = {
        let mut run = RunState::new();
        run.start_run(1);
        run
    };
    for bad in refused {
        let mut run = untouched.clone();
        assert_eq!(read(&mut run, &bad), None, "{bad}");
        assert_eq!(run, untouched, "{bad}");
    }
}

#[test]
fn a_state_short_of_any_one_field_is_refused() {
    let text = file_text(&a_run_well_on(), Walk::Nothing, "b");
    let state = record_of(&text)
        .get(&"state".to_owned())
        .and_then(Json::as_record)
        .expect("a state")
        .clone();
    assert!(state.len() > 20);
    for key in state.keys() {
        let mut short = state.clone();
        short.erase(key);
        let mut run = RunState::new();
        assert_eq!(
            read(&mut run, &with(&text, "state", Json::Record(short))),
            None,
            "{key}"
        );
    }
}

#[test]
fn the_format_number_is_read_as_a_whole_number_is_cast() {
    let text = file_text(&a_run_well_on(), Walk::Nothing, "b");
    for version in [
        Json::Whole(7),
        Json::Number(7.9),
        Json::Text("7".to_owned()),
        Json::Text("v7.3".to_owned()),
        // A minus sign counts before the first digit alone.
        Json::Text("7-".to_owned()),
    ] {
        let mut run = RunState::new();
        assert!(
            read(&mut run, &with(&text, "format_version", version.clone())).is_some(),
            "{version:?}"
        );
    }
    for version in [
        Json::Bool(true),
        Json::Text("-7".to_owned()),
        Json::Text(String::new()),
    ] {
        let mut run = RunState::new();
        assert_eq!(
            read(&mut run, &with(&text, "format_version", version.clone())),
            None,
            "{version:?}"
        );
    }
}

#[test]
fn a_walk_under_way_marks_the_runs_time_short_and_only_a_day_is_told() {
    let run = a_run_well_on();
    for (walk, day_under_way, short) in [
        (Walk::Nothing, false, false),
        (Walk::Day, true, true),
        (Walk::Section, false, true),
    ] {
        let mut back = RunState::new();
        let resumed = read(&mut back, &file_text(&run, walk, "b"));
        assert_eq!(resumed, Some(Resumed { day_under_way }));
        assert_eq!(back.facts().total_time_is_short(), short, "{walk:?}");
    }
}

#[test]
fn the_mode_is_read_back_and_missing_means_normal() {
    let mut run = a_run_well_on();
    run.restore_mode(true);
    let text = file_text(&run, Walk::Nothing, "b");
    let mut back = RunState::new();
    read(&mut back, &text);
    assert!(back.in_hard_mode());
    read(&mut back, &without(&text, "hard_mode"));
    assert!(!back.in_hard_mode());
    read(&mut back, &with(&text, "hard_mode", Json::Number(1.0)));
    assert!(back.in_hard_mode());
    read(&mut back, &with(&text, "hard_mode", Json::Number(0.0)));
    assert!(!back.in_hard_mode());
}

#[test]
fn a_flag_that_is_no_flag_ends_the_reading() {
    let text = file_text(&a_run_well_on(), Walk::Day, "b");
    for key in ["hard_mode", "day_under_way"] {
        let mut run = RunState::new();
        assert_eq!(read(&mut run, &with(&text, key, Json::Null)), None, "{key}");
    }
    // The section's flag is looked at only where no day was under way.
    let mut run = RunState::new();
    assert!(read(&mut run, &with(&text, "section_under_way", Json::Null)).is_some());
    let mut run = RunState::new();
    let between = file_text(&a_run_well_on(), Walk::Nothing, "b");
    assert_eq!(
        read(&mut run, &with(&between, "section_under_way", Json::Null)),
        None
    );
}

#[test]
fn a_checkpoint_is_kept_only_when_it_could_be_given_back() {
    let run = a_run_well_on();
    let text = file_text(&run, Walk::Nothing, "b");
    let good = run.run_data();
    let mut kept = RunState::new();
    read(&mut kept, &with(&text, "checkpoint", good.clone()));
    assert_eq!(
        kept.checkpoint(),
        Json::parse(&good.write("", true)).ok().as_ref()
    );

    let short = {
        let mut data = good.as_record().expect("a record").clone();
        let mut state = data
            .get(&"state".to_owned())
            .and_then(Json::as_record)
            .expect("a state")
            .clone();
        state.erase(&"day".to_owned());
        data.insert("state".to_owned(), Json::Record(state));
        Json::Record(data)
    };
    for unusable in [
        Json::Null,
        Json::Record(OrderedMap::new()),
        Json::List(vec![]),
        short,
        Json::Record(OrderedMap::from_iter([(
            "state".to_owned(),
            Json::List(vec![]),
        )])),
    ] {
        let mut run = RunState::new();
        assert!(read(&mut run, &with(&text, "checkpoint", unusable.clone())).is_some());
        assert_eq!(run.checkpoint(), None, "{unusable:?}");
    }
}

#[test]
fn a_save_from_before_any_one_rider_loads_with_that_part_as_a_new_run_has_it() {
    let mut run = a_run_well_on();
    run.pelican_mut().count_a_draw();
    run.facts_mut().set_escape_section(1);
    run.facts_mut()
        .record_completed_alley_tile(Cell::new(77, 78));
    run.facts_mut().set_last_day_seconds(84.5);
    let text = file_text(&run, Walk::Nothing, "b");
    let data = record_of(&text);
    let fresh = record_of(&file_text(&RunState::new(), Walk::Nothing, "b"));
    let riders = [
        "completed_resistance_alley_tiles",
        "escape_section",
        "fenced_park",
        "fenced_park_act",
        "last_day_seconds",
        "pelican",
    ];
    for key in riders {
        let key = key.to_owned();
        assert_ne!(data.get(&key), fresh.get(&key), "{key} is set for this");
        let mut back = RunState::new();
        assert!(read(&mut back, &without(&text, &key)).is_some(), "{key}");
        let again = record_of(&file_text(&back, Walk::Nothing, "b"));
        assert_eq!(again.get(&key), fresh.get(&key), "{key}");
    }
    for key in [
        "build",
        "checkpoint",
        "hard_mode",
        "day_under_way",
        "section_under_way",
    ] {
        let mut back = RunState::new();
        assert!(read(&mut back, &without(&text, key)).is_some(), "{key}");
        assert_eq!(back.header().day(), 6, "{key}");
    }
}
