//! What a run is started with, carried over from the parsing cases of `tests/test_run_config.gd`,
//! `tests/test_presentation_mode.gd` and `tests/test_trailer_flags.gd`. Every config here is parsed from the words a
//! test would type, never from this process's own command line.

use super::{FINALE_LENGTH_SECONDS, RunConfig};
use crate::day_spec::DEFAULT_ESCAPE_BAG;
use crate::{DevFlags, EventCatalogue, day_spec};
use base::{Cell, CitySizes, GroundRule, Json, OrderedMap, Vec2, city_sizes, ground_rule, tuning};

fn parse(args: &[&str], query: &str, debug: bool) -> RunConfig {
    let args: Vec<String> = args.iter().map(ToString::to_string).collect();
    RunConfig::parse(&args, query, debug, false, None, true)
}

/// A release page opened on `query`.
fn page(query: &str) -> RunConfig {
    parse(&[], query, false)
}

/// A debug build started with `args`.
fn debug(args: &[&str]) -> RunConfig {
    parse(args, "", true)
}

#[test]
fn a_release_build_reads_no_command_line_flag_but_the_telemetry_opt_out() {
    let release = parse(
        &[
            "--day",
            "5",
            "--seed",
            "7",
            "--invincible",
            "--layers",
            "1",
            "--route",
            "home",
            "--no-telemetry",
        ],
        "",
        false,
    );
    assert_eq!((release.day_override(), release.seed_override()), (1, 0));
    assert!(!release.is_invincible() && !release.runs_as_a_rig());
    assert!(release.layers_override().is_empty() && release.route_targets().is_empty());
    assert!(release.dev_flag_words().is_empty());
    assert_eq!(release.escape_bag(), DEFAULT_ESCAPE_BAG);
    assert!(release.refuses_telemetry());
}

/// A player on the shipped page opens it with the one word, and no readout comes with it to change what is measured.
#[test]
fn the_page_alone_asks_for_its_starts_seconds_on_every_build() {
    for query in ["?starttimes=1", "?x=1&starttimes=1"] {
        for is_debug in [false, true] {
            let run = parse(&[], query, is_debug);
            assert!(run.asks_for_start_times(), "{query}");
            assert!(!run.asks_for_the_readout() && !run.used_a_web_debug_flag());
        }
    }
    for query in [
        "",
        "?debug=1",
        "?starttimes=0",
        "?starttimes",
        "?starttimes=11",
    ] {
        assert!(!page(query).asks_for_start_times(), "{query}");
    }
    assert!(!debug(&["--starttimes", "1"]).asks_for_start_times());
}

#[test]
fn a_debug_build_reads_them() {
    let run = debug(&[
        "--day",
        "99",
        "--seed",
        "7",
        "--invincible",
        "--layers",
        "1,3",
        "--ground-mode",
        "3",
        "--day-length",
        "40",
        "--escape-bag",
        "B",
        "--daylight",
        "0.25",
    ]);
    assert_eq!(
        run.day_override(),
        tuning::RUN_LENGTH_DAYS,
        "--day is clamped into the run"
    );
    assert_eq!((run.seed_override(), run.ground_mode()), (7, 3));
    assert!(run.is_invincible());
    assert_eq!(run.layers_override(), [1, 3]);
    assert!((run.day_length_for(3) - 40.0).abs() < 1e-9);
    assert!((run.daylight() - 0.25).abs() < 1e-9);
    assert_eq!(run.escape_bag(), "B");
    assert_eq!(run.dev_flag_words().len(), 15);
}

#[test]
fn tasks_starts_the_run_with_that_many_and_refuses_a_count_out_of_range() {
    for count in [0, 3, crate::dev_flags::MOST_TASKS] {
        assert_eq!(
            debug(&["--tasks", &count.to_string()]).tasks_override(),
            count
        );
    }
    assert_eq!(debug(&[]).tasks_override(), -1);
    assert_eq!(parse(&["--tasks", "3"], "", false).tasks_override(), -1);
    for refused in ["9", "-1", "x", "", "3.5", "100"] {
        let run = debug(&["--tasks", refused]);
        assert_eq!(run.tasks_override(), -1, "{refused}");
        assert_eq!(run.refused_flags().len(), 1, "{refused} says so");
    }
}

#[test]
fn a_release_page_opens_the_bundle_only_with_debug() {
    let unasked = page("?day=9&invincible=1");
    assert_eq!(unasked.day_override(), 1);
    assert!(
        !unasked.is_invincible() && !unasked.is_live_debug() && !unasked.used_a_web_debug_flag()
    );
    let asked = page("?debug=1&day=9&invincible=1");
    assert_eq!(asked.day_override(), 9);
    assert!(asked.is_invincible() && asked.is_live_debug() && asked.used_a_web_debug_flag());
    assert!(asked.asks_for_the_readout());
    assert_eq!(asked.page_query_string(), "?debug=1&day=9&invincible=1");
    let readout_only = page("?debug=1");
    assert!(readout_only.is_live_debug() && !readout_only.used_a_web_debug_flag());
}

#[test]
fn the_polygon_shadows_switch_reads_like_the_frame_record() {
    assert!(debug(&["--polygon-shadows"]).draws_shadows_as_polygons());
    assert!(!parse(&["--polygon-shadows"], "", false).draws_shadows_as_polygons());
    assert!(page("?debug=1&polygonshadows=1").draws_shadows_as_polygons());
    for query in ["?polygonshadows=1", "?debug=1&polygonshadows=0", "?debug=1"] {
        assert!(!page(query).draws_shadows_as_polygons(), "{query}");
    }
    assert!(page("?debug=1&polygonshadows=1").used_a_web_debug_flag());
}

#[test]
fn parsing_again_with_no_recipe_gives_the_same_run() {
    let args: Vec<String> = ["--invincible", "--layers", "1"].map(String::from).to_vec();
    let movie = RunConfig::parse(&args, "", true, true, None, true);
    let again = movie.with_recipe(None);
    assert!(again.records_a_movie() && again.is_invincible());
    assert_eq!(again.layers_override(), [1]);
    assert_eq!(again.dev_flag_words(), movie.dev_flag_words());
    let mut words = movie.dev_flag_words();
    words.push("--walk".to_string());
    assert!(!movie.dev_flag_words().contains(&"--walk".to_string()));
}

fn record(entries: Vec<(&str, Json)>) -> Json {
    let mut map = OrderedMap::new();
    for (key, value) in entries {
        map.insert(key.to_string(), value);
    }
    Json::Record(map)
}

#[test]
fn a_recipe_stands_in_for_the_run_flags() {
    let base = debug(&["--recipe", "scene.json", "--seed", "3", "--day", "2"]);
    let text = |word: &str| Json::Text(word.to_string());
    let recipe = record(vec![
        ("seed", Json::Number(9.0)),
        ("kind", text("escape")),
        (
            "setup",
            record(vec![
                ("day", Json::Number(7.0)),
                ("parent", text("father")),
                ("progression", record(vec![("escape_part", text("lobby"))])),
            ]),
        ),
    ]);
    let overlaid = base.with_recipe(Some(&recipe));
    assert_eq!((overlaid.seed_override(), overlaid.day_override()), (9, 7));
    assert!(overlaid.starts_in_the_escape());
    assert_eq!(overlaid.start_escape_at(), "lobby");
    assert_eq!(overlaid.parent_override(), "father");
    assert_eq!(overlaid.recipe_path(), "scene.json");
    let release = RunConfig::parse(
        &["--seed".to_string(), "3".to_string()],
        "",
        false,
        false,
        Some(&recipe),
        true,
    );
    assert_eq!(
        release.seed_override(),
        0,
        "a release build keeps no recipe"
    );
    assert_eq!((base.seed_override(), base.day_override()), (3, 2));
}

#[test]
fn the_charger_timing_is_the_flags_or_the_shipped_one() {
    let flagged = debug(&["--chargers", "1.5", "1.2"]).charger_timing();
    assert!((flagged.warning() - 1.5).abs() < 1e-6);
    assert!((flagged.notice(100.0) - 120.0).abs() < 1e-4);
    let asked = page("?debug=1&chargers=1.25,1.35");
    assert!((asked.charger_timing().warning() - 1.25).abs() < 1e-6);
    assert!((asked.charger_timing().notice(100.0) - 135.0).abs() < 1e-4);
    assert!(asked.used_a_web_debug_flag());
    let shipped = EventCatalogue::shipped_charger_timing();
    for run in [
        page("?chargers=1.25,1.35"),
        parse(&["--chargers", "1.5", "1.2"], "", false),
        debug(&[]),
    ] {
        assert!(run.charger_timing().same_as(&shipped));
    }
}

#[test]
fn the_settings_are_the_flags_or_the_games() {
    let asked = [
        "--block",
        "10x13",
        "--up-the-screen",
        "0.643",
        "0.8",
        "--archways",
        "2",
    ];
    let flagged = debug(&asked);
    assert_eq!(flagged.city_sizes().block(), Cell::new(10, 13));
    assert_eq!(flagged.city_sizes().archways(), 2);
    assert!(flagged.ground_rule().same_as(&GroundRule::new(0.643, 0.8)));
    assert_eq!(flagged.settings_refusal(), "");
    assert_eq!(
        flagged.settings_in_words(),
        ["block 10x13", "archways 2", "up-the-screen 0.643 0.800"]
    );
    let asked_page = page("?debug=1&block=12x12&streets-up=96%2C160&up-the-screen=0.643,0.8");
    assert_eq!(asked_page.city_sizes().block(), Cell::new(12, 12));
    assert_eq!(asked_page.city_sizes().streets(true).road_px(), 160);
    assert!(
        asked_page
            .ground_rule()
            .same_as(&GroundRule::new(0.643, 0.8))
    );
    for &(setting, _) in city_sizes::SETTINGS.iter().chain(ground_rule::SETTINGS) {
        assert!(
            page(&format!("?debug=1&{setting}=")).used_a_web_debug_flag(),
            "{setting}"
        );
    }
    for run in [
        page("?block=12x12&up-the-screen=0.643,0.8"),
        parse(&asked, "", false),
        debug(&[]),
    ] {
        assert!(run.settings_in_words().is_empty() && run.settings_refusal().is_empty());
    }
}

#[test]
fn a_refused_setting_leaves_the_games() {
    let refused: [&[&str]; 11] = [
        &["--block", "9x13"],
        &["--tile", "wide"],
        &["--house-rows"],
        &["--up-the-screen", "0.39", "1"],
        &["--up-the-screen", "1", "1.01"],
        &["--up-the-screen", "fast", "1"],
        &["--up-the-screen", "0.8"],
        &["--block", "9x13", "--up-the-screen", "0.643", "1"],
        &["--up-the-screen", "0.2", "1", "--block", "12x12"],
        &["--block", "12x12", "--recipe", "res://a.json"],
        &["--up-the-screen", "0.643", "1", "--recipe", "res://a.json"],
    ];
    for words in refused {
        let run = debug(words);
        assert!(
            !run.settings_refusal().is_empty() && run.settings_in_words().is_empty(),
            "{words:?}: {}",
            run.settings_refusal()
        );
        assert!(run.city_sizes().words() == CitySizes::of_the_game().words());
    }
    assert!(
        !page("?debug=1&up-the-screen=0.8")
            .settings_refusal()
            .is_empty()
    );
    let shipped = GroundRule::shipped().words();
    let mut words = vec!["--recipe", "res://a.json", "--up-the-screen"];
    words.extend(shipped.split(' '));
    assert_eq!(
        debug(&words).settings_refusal(),
        "",
        "the game's own settings are no refusal"
    );
}

#[test]
fn how_far_the_lead_grows_is_the_flags_or_the_games() {
    let games = debug(&[]).lead_growth();
    assert!(
        games.x() > 0.0 && games.x() <= tuning::CAMERA_LEAD_GROWS_ACROSS_MOST && games.y() > 0.0
    );
    let across_most = (tuning::CAMERA_LEAD_GROWS_ACROSS_MOST + 1.0).to_string();
    let down_most = (tuning::CAMERA_LEAD_GROWS_DOWN + 1.0).to_string();
    let cases: [(&[&str], Vec2); 8] = [
        (&["--lead-grows", "80"], Vec2::new(80.0, games.y())),
        (&["--lead-grows", "80", "20"], Vec2::new(80.0, 20.0)),
        (
            &["--lead-grows", "80", "--no-save"],
            Vec2::new(80.0, games.y()),
        ),
        (&["--lead-grows", "0"], Vec2::ZERO),
        (&["--lead-grows", &across_most], games),
        (&["--lead-grows", "80", &down_most], games),
        (&["--lead-grows", "-1"], games),
        (&["--lead-grows", "far"], games),
    ];
    for (words, expected) in cases {
        assert_eq!(debug(words).lead_growth(), expected, "{words:?}");
    }
}

#[test]
fn the_step_rate_is_the_flags_or_once_each_way() {
    assert_eq!(
        debug(&["--step-rate", "1", "1.5"]).step_rate(),
        Vec2::new(1.0, 1.5)
    );
    let asked = page("?debug=1&steprate=0.5,2");
    assert_eq!(asked.step_rate(), Vec2::new(0.5, 2.0));
    assert!(asked.used_a_web_debug_flag());
    for run in [
        page("?steprate=0.5,2"),
        parse(&["--step-rate", "1", "1.5"], "", false),
        debug(&[]),
    ] {
        assert_eq!(run.step_rate(), Vec2::ONE);
    }
    let refused: [&[&str]; 5] = [
        &["--step-rate", "5", "1"],
        &["--step-rate", "1", "0.1"],
        &["--step-rate", "x", "1"],
        &["--step-rate", "1", "x"],
        &["--step-rate", "1"],
    ];
    for words in refused {
        assert_eq!(debug(words).step_rate(), Vec2::ONE, "{words:?}");
    }
    for query in [
        "?debug=1&steprate=1",
        "?debug=1&steprate=1,2,3",
        "?debug=1&steprate=5,1",
        "?debug=1&steprate=x,1",
    ] {
        assert_eq!(page(query).step_rate(), Vec2::ONE, "{query}");
    }
}

#[test]
fn a_day_and_a_section_run_their_own_length_unless_day_length_says() {
    let plain = debug(&[]);
    for day in [1, tuning::RUN_LENGTH_DAYS] {
        assert!((plain.day_length_for(day) - tuning::day_length(day)).abs() < 1e-9);
    }
    assert!((plain.escape_section_length() - FINALE_LENGTH_SECONDS).abs() < 1e-9);
    let short = debug(&["--day-length", "30"]);
    assert!((short.day_length_for(1) - 30.0).abs() < 1e-9);
    assert!((short.escape_section_length() - 30.0).abs() < 1e-9);
    assert!((short.rig_quit_seconds() - DevFlags::rig_quit_seconds_from(-1.0, 30.0)).abs() < 1e-9);
}

#[test]
fn every_rig_flag_makes_a_rig() {
    let rigs: [&[&str]; 6] = [
        &["--screenshot", "x.png"],
        &["--walk", "1e"],
        &["--flee"],
        &["--press", "pause", "1"],
        &["--tap", "1", "1"],
        &["--route", "home"],
    ];
    for words in rigs {
        assert!(debug(words).runs_as_a_rig(), "{words:?}");
    }
    assert!(RunConfig::parse(&[], "", true, true, None, true).runs_as_a_rig());
    assert!(debug(&["--recipe", "x.json", "--recipe-mode", "scripted"]).runs_as_a_rig());
    assert!(!debug(&["--seed", "1", "--day", "9"]).runs_as_a_rig());
    assert!(!parse(&["--walk", "1e"], "", false).runs_as_a_rig());
}

#[test]
fn the_title_is_skipped_by_a_rig_or_a_recipe() {
    assert!(!debug(&[]).skips_the_title());
    let skips: [&[&str]; 5] = [
        &["--screenshot", "x.png"],
        &["--no-title"],
        &["--frame-record", "--after", "5"],
        &["--recipe", "x.json", "--title"],
        &["--route", "mark,home"],
    ];
    for words in skips {
        assert!(debug(words).skips_the_title(), "{words:?}");
    }
    assert!(!debug(&["--screenshot", "x.png", "--title"]).skips_the_title());
    assert!(!debug(&["--route", "mark,home", "--title"]).skips_the_title());
    assert!(!parse(&["--route", "mark,home"], "", false).skips_the_title());
}

#[test]
fn a_reload_is_marked_on_a_debug_build_alone() {
    assert!(debug(&["--reloaded"]).asks_for_a_reloaded_run());
    assert!(!debug(&["--ending", "bad"]).asks_for_a_reloaded_run());
    assert!(!parse(&["--reloaded"], "", false).asks_for_a_reloaded_run());
}

#[test]
fn the_readout_is_asked_by_the_documented_shapes_alone() {
    for query in ["?debug=1", "?x=1&debug=1"] {
        assert!(page(query).asks_for_the_readout(), "{query}");
    }
    assert!(debug(&["--debug"]).asks_for_the_readout());
    for query in ["?debug=0", "", "?debugx=1"] {
        assert!(!page(query).asks_for_the_readout(), "{query}");
    }
    let run = parse(&["--spawn", "park", "--walk", "1e"], "?debug=1", false);
    assert!(run.asks_for_the_readout() && !run.is_debug_build());
    assert!(run.dev_flag_words().is_empty() && run.spawn_target().is_empty());
}

#[test]
fn skip_takes_its_four_words_or_none_of_them() {
    assert_eq!(
        page("?debug=1&skip=events,crowd,shadows,motion").skip_words(),
        ["events", "crowd", "shadows", "motion"]
    );
    assert_eq!(
        page("?debug=1&skip=shadows,events").skip_words(),
        ["shadows", "events"]
    );
    for query in [
        "?debug=1&skip=events,bogus",
        "?debug=1&skip=bogus",
        "?debug=1&skip=",
        "?debug=1",
    ] {
        assert!(page(query).skip_words().is_empty(), "{query}");
    }
    let words = ["--skip", "events,crowd,shadows,motion"];
    let unasked = debug(&words);
    assert!(unasked.skip_words().is_empty() && !unasked.leaves_out_the_events());
    for word in ["events", "crowd", "shadows", "motion"] {
        let run = debug(&["--debug", "--skip", word]);
        let left_out = [
            ("events", run.leaves_out_the_events()),
            ("crowd", run.leaves_out_the_crowd()),
            ("shadows", run.leaves_out_the_shadows()),
            ("motion", run.leaves_out_the_motion()),
        ];
        for (asked, answer) in left_out {
            assert_eq!(answer, asked == word, "--skip {word}: {asked}");
        }
    }
}

#[test]
fn the_pages_seed_is_a_positive_whole_number_and_asks_for_debug() {
    assert_eq!(page("?debug=1&seed=12345").seed_override(), 12345);
    assert_eq!(page("?seed=12345&debug=1").seed_override(), 12345);
    for query in [
        "?seed=12345",
        "",
        "?debug=1&seed=0",
        "?debug=1&seed=-3",
        "?debug=1&seed=abc",
        "?debug=1&seed=",
    ] {
        assert_eq!(page(query).seed_override(), 0, "{query}");
    }
}

#[test]
fn the_pages_day_is_clamped_as_the_flags_is() {
    assert_eq!(page("?debug=1&day=9").day_override(), 9);
    assert_eq!(
        page("?debug=1&day=99").day_override(),
        tuning::RUN_LENGTH_DAYS
    );
    for query in [
        "?debug=1&day=0",
        "?debug=1&day=abc",
        "?day=5",
        "",
        "?debug=1",
        "?debug=1&day=1",
    ] {
        assert_eq!(page(query).day_override(), 1, "{query}");
    }
    assert_eq!(page("?seed=1&day=5&debug=1").day_override(), 5);
    assert_eq!(parse(&["--day", "4"], "?debug=1", true).day_override(), 4);
}

#[test]
fn the_bundles_own_parameters_count_as_used() {
    for key in [
        "day",
        "invincible",
        "layers",
        "controls",
        "escape",
        "meters",
        "daylength",
        "ending",
        "blackout",
        "escapebag",
        "buildingflashgap",
        "groundmode",
        "framerecord",
    ] {
        assert!(
            page(&format!("?debug=1&{key}=1")).used_a_web_debug_flag(),
            "{key}"
        );
    }
    for query in ["", "?debug=1", "?debug=1&seed=1234&skip=events", "?day=3"] {
        assert!(!page(query).used_a_web_debug_flag(), "{query}");
    }
}

#[test]
fn the_pages_bundle_reads_layers_controls_escape_ending_and_blackout() {
    assert_eq!(page("?debug=1&layers=1,3").layers_override(), [1, 3]);
    assert!(page("?debug=1").layers_override().is_empty());
    assert!(page("?layers=1,3").layers_override().is_empty());
    assert_eq!(
        page("?debug=1&controls=joystick").controls_word(),
        "joystick"
    );
    assert_eq!(page("?debug=1&seed=4&controls=tap").controls_word(), "tap");
    assert_eq!(page("?controls=joystick").controls_word(), "");
    assert_eq!(
        parse(&["--controls", "tap"], "?controls=joystick", true).controls_word(),
        "tap"
    );
    assert_eq!(parse(&["--controls", "tap"], "", false).controls_word(), "");
    assert!(page("?debug=1&escape=1").starts_in_the_escape());
    assert!(page("?debug=1&seed=3&escape=1").starts_in_the_escape());
    for query in ["?debug=1&escape=0", "?debug=1", "?escape=1"] {
        assert!(!page(query).starts_in_the_escape(), "{query}");
    }
    assert_eq!(page("?debug=1&ending=bad").ending_override(), "bad");
    assert_eq!(
        page("?debug=1&seed=2&ending=good").ending_override(),
        "good"
    );
    assert_eq!(page("?debug=1").ending_override(), "");
    assert!(page("?debug=1&blackout=1").asks_for_the_blackout());
    assert!(!page("?debug=1&blackout=0").asks_for_the_blackout());
}

#[test]
fn the_pages_meters_are_two_numbers_clamped_into_the_meters() {
    assert_eq!(
        page("?debug=1&meters=10,90").meters_override(),
        Vec2::new(10.0, 90.0)
    );
    assert_eq!(
        page("?debug=1&meters=150,-5").meters_override(),
        Vec2::new(tuning::METER_MAX, 0.0)
    );
    let none = Vec2::new(-1.0, -1.0);
    for query in ["?debug=1", "?debug=1&meters=10", "?debug=1&meters=a,b"] {
        assert_eq!(page(query).meters_override(), none, "{query}");
    }
}

#[test]
fn the_pages_day_length_is_a_positive_number_of_at_least_one_second() {
    assert!((page("?debug=1&daylength=45").day_length_for(3) - 45.0).abs() < 1e-9);
    assert!((page("?debug=1&daylength=0.1").day_length_for(3) - 1.0).abs() < 1e-9);
    for query in [
        "?debug=1",
        "?debug=1&daylength=abc",
        "?debug=1&daylength=-4",
    ] {
        assert!(
            (page(query).day_length_for(3) - tuning::day_length(3)).abs() < 1e-9,
            "{query}"
        );
    }
}

#[test]
fn the_building_flash_gap_is_a_number_of_at_least_zero() {
    let gap = |run: RunConfig| run.building_flash_gap();
    assert!(gap(debug(&[])).abs() < 1e-9);
    assert!((gap(debug(&["--building-flash-gap", "0.4"])) - 0.4).abs() < 1e-9);
    assert!(
        (gap(parse(
            &["--building-flash-gap", "0.4"],
            "?debug=1&buildingflashgap=1",
            true
        )) - 0.4)
            .abs()
            < 1e-9
    );
    assert!((gap(parse(&[], "?debug=1&buildingflashgap=0.4", true)) - 0.4).abs() < 1e-9);
    assert!(gap(page("?buildingflashgap=0.4")).abs() < 1e-9);
    for bad in ["-1", "abc", ""] {
        assert!(
            gap(debug(&["--building-flash-gap", bad])).abs() < 1e-9,
            "{bad}"
        );
    }
}

#[test]
fn the_escape_bag_is_a_named_one_or_the_default() {
    assert_eq!(debug(&["--escape-bag", "B"]).escape_bag(), "B");
    assert_eq!(debug(&["--escape-bag", "c"]).escape_bag(), "C");
    assert_eq!(
        parse(
            &["--seed", "4", "--escape-bag", "A"],
            "?debug=1&escapebag=B",
            true
        )
        .escape_bag(),
        "A"
    );
    assert_eq!(parse(&[], "?debug=1&escapebag=B", true).escape_bag(), "B");
    assert_eq!(page("?escapebag=B").escape_bag(), DEFAULT_ESCAPE_BAG);
    assert_eq!(page("?debug=1&escapebag=B").escape_bag(), "B");
    for raw in ["AB", "1", ""] {
        assert_eq!(
            debug(&["--escape-bag", raw]).escape_bag(),
            day_spec::DEFAULT_ESCAPE_BAG,
            "{raw}"
        );
    }
}

#[test]
fn the_ground_mode_is_one_two_or_three_or_the_default() {
    let default = crate::dev_flags::GROUND_MODE_DEFAULT;
    assert_eq!(debug(&["--ground-mode", "1"]).ground_mode(), 1);
    assert_eq!(
        parse(
            &["--seed", "4", "--ground-mode", "3"],
            "?debug=1&groundmode=2",
            true
        )
        .ground_mode(),
        3
    );
    assert_eq!(parse(&[], "?debug=1&groundmode=3", true).ground_mode(), 3);
    assert_eq!(parse(&[], "?debug=1", true).ground_mode(), default);
    assert_eq!(page("").ground_mode(), default);
    assert_eq!(page("?groundmode=3").ground_mode(), default);
    assert_eq!(page("?debug=1&groundmode=3").ground_mode(), 3);
    for raw in ["0", "4", "two", ""] {
        assert_eq!(
            debug(&["--ground-mode", raw]).ground_mode(),
            default,
            "{raw}"
        );
    }
}

#[test]
fn parent_accepts_mother_and_father_and_nothing_else() {
    for word in ["mother", "father"] {
        assert_eq!(debug(&["--parent", word]).parent_override(), word);
    }
    for word in ["dad", "", "Mother"] {
        assert_eq!(debug(&["--parent", word]).parent_override(), "", "{word}");
    }
}

/// `?nosave=1` lets a person play a debug page without touching the save they have there. Any other value is no answer, and
/// a release page takes the word from nobody.
#[test]
fn the_address_says_that_nothing_is_to_be_saved() {
    let asked = |query: &str, is_debug| parse(&[], query, is_debug).refuses_saving();
    assert!(asked("?nosave=1", true));
    assert!(asked("?day=5&nosave=1", true));
    assert!(!asked("?nosave=0", true) && !asked("?nosave", true) && !asked("", true));
    assert!(!asked("?nosave=1", false));
}

/// The day's map is the one layer with a name and no number.
#[test]
fn the_map_is_named_among_the_layers() {
    for (named, numbers) in [
        (page("?debug=1&layers=map"), vec![]),
        (page("?debug=1&layers=1,map,3"), vec![1, 3]),
        (debug(&["--layers", "3,map"]), vec![3]),
    ] {
        assert!(named.asks_for_the_map());
        assert_eq!(named.layers_override(), numbers);
        assert!(
            named.refused_flags().is_empty(),
            "the map's name is no typo"
        );
    }
    for not_named in [
        page("?debug=1&layers=1,3"),
        page("?debug=1&layers=maps"),
        page("?layers=map"),
        page("?debug=1&map=1"),
        debug(&["--layers", "1"]),
        debug(&[]),
    ] {
        assert!(!not_named.asks_for_the_map());
    }
}
