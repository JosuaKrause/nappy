//! What only the parser answers: the bare parsing of a value and the deadline of a rig.

use super::{DevFlags, RIG_QUIT_CEILING_SECONDS, RIG_QUIT_MARGIN_SECONDS};
use base::{city_sizes, ground_rule, tuning};

#[test]
fn a_rig_quits_a_margin_past_what_it_plays_and_never_past_the_ceiling() {
    let margin = RIG_QUIT_MARGIN_SECONDS;
    let eq = |a: f64, b: f64| assert!((a - b).abs() < 1e-9, "{a} is not {b}");
    eq(DevFlags::rig_quit_seconds_from(5.0, 210.0), 5.0 + margin);
    eq(DevFlags::rig_quit_seconds_from(-1.0, 30.0), 30.0 + margin);
    eq(DevFlags::rig_quit_seconds_from(0.0, 210.0), margin);
    eq(
        DevFlags::rig_quit_seconds_from(1e6, 210.0),
        RIG_QUIT_CEILING_SECONDS,
    );
}

#[test]
fn a_zoom_a_count_of_nerves_and_a_count_of_tasks_are_refused_whole() {
    assert!((DevFlags::parse_zoom("0.5") - 0.5).abs() < 1e-9);
    for bad in ["0", "-1", "x", ""] {
        assert!((DevFlags::parse_zoom(bad) - 1.0).abs() < 1e-9, "{bad}");
    }
    assert_eq!(DevFlags::parse_nerves("2"), 2);
    for bad in ["0", "99", "x", "1.5"] {
        assert_eq!(DevFlags::parse_nerves(bad), 0, "{bad}");
    }
    assert_eq!(DevFlags::parse_tasks("0"), 0);
    for bad in ["9", "-1", "x"] {
        assert_eq!(DevFlags::parse_tasks(bad), -1, "{bad}");
    }
}

/// The shell tools refuse a value before the game starts by the form the flag table gives it, and print in `--help` what
/// it is: the numbers of both are the ones the game refuses by.
#[test]
fn the_flag_table_says_what_each_setting_takes() {
    let ends = |least: i64, most: i64| format!("{least}..{most}");
    let pair = |p: base::Cell| ends(i64::from(p.x), i64::from(p.y));
    let block = pair(city_sizes::BLOCK_TILES);
    let tile = pair(city_sizes::TILE_PX);
    let street = format!(
        "{},{}",
        pair(city_sizes::SIDEWALK_PX),
        pair(city_sizes::ROAD_PX)
    );
    let forms = [
        ("block", format!("{block}x{block}")),
        ("tile", format!("{tile}x{tile}")),
        ("streets-up", street.clone()),
        ("streets-across", street),
        ("house-rows", pair(city_sizes::HOUSE_ROWS)),
        ("archways", pair(city_sizes::ARCHWAYS)),
        ("roof-reach", pair(city_sizes::ROOF_REACH_PX)),
        ("up-the-screen", format!("{}..1", ground_rule::LEAST)),
        (
            "lead-grows",
            format!(
                "{}/{}",
                ends(0, tuning::CAMERA_LEAD_GROWS_ACROSS_MOST.round() as i64),
                ends(0, tuning::CAMERA_LEAD_GROWS_DOWN.round() as i64)
            ),
        ),
    ];
    let source = include_str!("../dev_flags.rs");
    let table = source
        .split_once("DEV_FLAG_VALUES --")
        .and_then(|(_, rest)| rest.split_once("END_DEV_FLAG_VALUES"))
        .map(|(table, _)| table)
        .expect("the table of values stands in the doc comment");
    let table = format!("--{table}").replace("\n///", "");
    for (setting, form) in forms {
        let said = table
            .split_once(&format!("--{setting} "))
            .map(|(_, rest)| rest.split(" --").next().unwrap_or(rest))
            .expect("every setting has a line");
        assert!(said.starts_with(&form), "--{setting} is {form}: {said}");
        let words = &said[form.len()..];
        for number in form.replace(['x', ',', '/'], "..").split("..") {
            assert!(
                words.contains(number),
                "--{setting}'s words name {number}: {words}"
            );
        }
    }
}
