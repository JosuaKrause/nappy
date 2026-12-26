//! Holds the days, the run's settings, the tutorial's lessons, the resistance's steps and the texts to what the old game
//! answers, as `game/recordings/rows/days.sh` wrote it into `old_game_days/answers.txt`: one line an answer, a tab
//! between what it is about, its key and its value, a number's bits and never its decimals.
//!
//! The words a flag's value is read by are private to `dev_flags`, so their answers are held by that module's own test.

use base::{CityExit, CitySizes, Ending, Json, OrderedMap, StreetLattice, Vec2, tuning};
use rows::charger_timing::ChargerTiming;
use rows::day_spec::{self, DaySpec};
use rows::resistance_steps::{self, Step};
use rows::tutorial_lessons::{self, Layout, Lesson};
use rows::{DevFlags, EventCatalogue, RunConfig, texts};
use std::collections::BTreeMap;
use std::rc::Rc;

const ANSWERS: &str = include_str!("old_game_days/answers.txt");

/// What one side answered: what it is about and its key, to the value as it is written.
#[derive(Default)]
struct Told(BTreeMap<(String, String), String>);

impl Told {
    fn say(&mut self, about: &str, key: &str, value: String) {
        self.0.insert((about.to_string(), key.to_string()), value);
    }

    /// Fails with each difference between the old game's answers about `abouts` and these.
    fn hold(&self, abouts: &[&str]) {
        let mut old: BTreeMap<(String, String), &str> = BTreeMap::new();
        for line in ANSWERS.lines() {
            let mut parts = line.splitn(3, '\t');
            let (Some(about), Some(key), Some(value)) = (parts.next(), parts.next(), parts.next())
            else {
                continue;
            };
            if abouts.contains(&about) {
                old.insert((about.to_string(), key.to_string()), value);
            }
        }
        assert!(!old.is_empty(), "the old game answered about {abouts:?}");
        let mut differences = Vec::new();
        for (name, theirs) in &old {
            match self.0.get(name) {
                None => differences.push(format!(
                    "{} {}: we say nothing, they {theirs}",
                    name.0, name.1
                )),
                Some(ours) if ours != theirs => {
                    differences.push(format!("{} {}: we {ours}, they {theirs}", name.0, name.1))
                }
                Some(_) => {}
            }
        }
        for (name, ours) in &self.0 {
            if abouts.contains(&name.0.as_str()) && !old.contains_key(name) {
                differences.push(format!(
                    "{} {}: we {ours}, they say nothing",
                    name.0, name.1
                ));
            }
        }
        assert!(
            differences.is_empty(),
            "{} of {} answers differ, the first of them:\n{}",
            differences.len(),
            old.len(),
            differences
                .iter()
                .take(60)
                .cloned()
                .collect::<Vec<_>>()
                .join("\n")
        );
    }
}

fn escape(value: &str) -> String {
    value
        .replace('\\', "\\\\")
        .replace('\n', "\\n")
        .replace('\r', "\\r")
        .replace('\t', "\\t")
        .replace('\u{1f}', "\\u")
        .replace('"', "\\\"")
}

fn unescape(value: &str) -> String {
    let mut out = String::new();
    let mut letters = value.chars();
    while let Some(letter) = letters.next() {
        if letter != '\\' {
            out.push(letter);
            continue;
        }
        match letters.next() {
            Some('n') => out.push('\n'),
            Some('r') => out.push('\r'),
            Some('t') => out.push('\t'),
            Some('u') => out.push('\u{1f}'),
            Some(other) => out.push(other),
            None => {}
        }
    }
    out
}

fn text(value: &str) -> String {
    format!("\"{}\"", escape(value))
}

fn flag(value: bool) -> String {
    value.to_string()
}

fn whole(value: i64) -> String {
    value.to_string()
}

fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|byte| format!("{byte:02x}")).collect()
}

fn number(value: f64) -> String {
    if value.is_nan() {
        "fnan".to_string()
    } else {
        format!("f{}", hex(&value.to_le_bytes()))
    }
}

fn single(value: f32) -> String {
    if value.is_nan() {
        "nan".to_string()
    } else {
        hex(&value.to_le_bytes())
    }
}

fn place(value: Vec2) -> String {
    format!("v({},{})", single(value.x), single(value.y))
}

fn list(items: impl IntoIterator<Item = String>) -> String {
    format!("[{}]", items.into_iter().collect::<Vec<_>>().join(","))
}

fn texts_list(items: &[String]) -> String {
    list(items.iter().map(|item| text(item)))
}

fn record(entries: impl IntoIterator<Item = (String, String)>) -> String {
    let entries: Vec<String> = entries
        .into_iter()
        .map(|(key, value)| format!("{key}:{value}"))
        .collect();
    format!("{{{}}}", entries.join(","))
}

/// A key of a table of texts, as the old game writes it.
trait Key {
    fn written(&self) -> String;
}

impl Key for &str {
    fn written(&self) -> String {
        text(self)
    }
}

impl Key for i64 {
    fn written(&self) -> String {
        whole(*self)
    }
}

impl Key for Ending {
    fn written(&self) -> String {
        whole(*self as i64)
    }
}

impl Key for CityExit {
    fn written(&self) -> String {
        whole(*self as i64)
    }
}

// ---- the texts ----

fn the_texts(told: &mut Told) {
    told.say("text", "TITLE_NAME", text(texts::TITLE_NAME));
    told.say("text", "TITLE_PREMISE", text(texts::TITLE_PREMISE));
    told.say("text", "TITLE_BODY", text(texts::TITLE_BODY));
    told.say(
        "text",
        "TITLE_CAPTION_JOYSTICK",
        text(texts::TITLE_CAPTION_JOYSTICK),
    );
    told.say("text", "TITLE_CAPTION_TAP", text(texts::TITLE_CAPTION_TAP));
    told.say("text", "TITLE_HINT_BEGIN", text(texts::TITLE_HINT_BEGIN));
    told.say("text", "TITLE_HINT_AGAIN", text(texts::TITLE_HINT_AGAIN));
    told.say("text", "TITLE_HARD_MODE", text(texts::TITLE_HARD_MODE));
    told.say("text", "TITLE_MODE_NORMAL", text(texts::TITLE_MODE_NORMAL));
    told.say("text", "TITLE_MODE_HARD", text(texts::TITLE_MODE_HARD));
    told.say("text", "TITLE_LETTER_LEFT", text(texts::TITLE_LETTER_LEFT));
    told.say(
        "text",
        "TITLE_LETTER_RIGHT",
        text(texts::TITLE_LETTER_RIGHT),
    );
    told.say("text", "PAUSE_TITLE", text(texts::PAUSE_TITLE));
    told.say("text", "PAUSE_STANDING", text(texts::PAUSE_STANDING));
    told.say(
        "text",
        "WALKING_LESSON_PAUSE",
        text(texts::WALKING_LESSON_PAUSE),
    );
    told.say("text", "BUTTON_CONTINUE", text(texts::BUTTON_CONTINUE));
    told.say(
        "text",
        "BUTTON_HOLD_TO_RESTART",
        text(texts::BUTTON_HOLD_TO_RESTART),
    );
    told.say("text", "PAUSE_TOKEN", text(texts::PAUSE_TOKEN));
    told.say("text", "RUN_TOKEN", text(texts::RUN_TOKEN));
    told.say("text", "RUN_TAP", text(texts::RUN_TAP));
    told.say("text", "RUN_JOYSTICK", text(texts::RUN_JOYSTICK));
    told.say("text", "WALKING_LESSON", text(texts::WALKING_LESSON));
    told.say("text", "PAUSE_LESSON", text(texts::PAUSE_LESSON));
    told.say("text", "CITY_WENT_QUIET", text(texts::CITY_WENT_QUIET));
    told.say(
        "text",
        "THOUGHT_BLOCKED_GO_BACK",
        text(texts::THOUGHT_BLOCKED_GO_BACK),
    );
    told.say("text", "THOUGHT_BLOCKED", text(texts::THOUGHT_BLOCKED));
    told.say(
        "text",
        "THOUGHT_OFF_THE_PLAN",
        text(texts::THOUGHT_OFF_THE_PLAN),
    );
    told.say("text", "THOUGHT_WRONG_WAY", text(texts::THOUGHT_WRONG_WAY));
    told.say(
        "text",
        "THOUGHT_WRONG_WAY_NO_ARROW",
        text(texts::THOUGHT_WRONG_WAY_NO_ARROW),
    );
    told.say(
        "text",
        "THOUGHT_USE_CROSSWALK",
        text(texts::THOUGHT_USE_CROSSWALK),
    );
    told.say(
        "text",
        "THOUGHT_CROSS_STREET",
        text(texts::THOUGHT_CROSS_STREET),
    );
    told.say("text", "THOUGHT_TURN_HERE", text(texts::THOUGHT_TURN_HERE));
    told.say("text", "THOUGHT_PARK", text(texts::THOUGHT_PARK));
    told.say(
        "text",
        "THOUGHT_CHALK_MARK",
        text(texts::THOUGHT_CHALK_MARK),
    );
    told.say("text", "THOUGHT_HEAD_HOME", text(texts::THOUGHT_HEAD_HOME));
    told.say("text", "THOUGHT_GUARD_HUT", text(texts::THOUGHT_GUARD_HUT));
    for (key, value) in texts::THING_NAMES {
        told.say(
            "text",
            &format!("THING_NAMES[{}]", key.written()),
            text(value),
        );
    }
    for (key, value) in texts::THING_SOUNDS {
        told.say(
            "text",
            &format!("THING_SOUNDS[{}]", key.written()),
            text(value),
        );
    }
    told.say("text", "THOUGHT_CROSS", text(texts::THOUGHT_CROSS));
    told.say("text", "THOUGHT_KEEP_AWAY", text(texts::THOUGHT_KEEP_AWAY));
    told.say("text", "METER_SLEEPINESS", text(texts::METER_SLEEPINESS));
    told.say("text", "METER_EXCITEMENT", text(texts::METER_EXCITEMENT));
    told.say("text", "TASK_LINE", text(texts::TASK_LINE));
    told.say("text", "ARROW_HOME", text(texts::ARROW_HOME));
    told.say("text", "ARROW_TASK", text(texts::ARROW_TASK));
    told.say("text", "DISTANCE_METRES", text(texts::DISTANCE_METRES));
    for (key, value) in texts::DAY_BRIEF {
        told.say(
            "text",
            &format!("DAY_BRIEF[{}]", key.written()),
            text(value),
        );
    }
    told.say("text", "SUMMARY_DAY", text(texts::SUMMARY_DAY));
    told.say("text", "SUMMARY_NERVES", text(texts::SUMMARY_NERVES));
    told.say("text", "SUMMARY_TRY_AGAIN", text(texts::SUMMARY_TRY_AGAIN));
    told.say(
        "text",
        "SUMMARY_BACK_TO_CHECKPOINT",
        text(texts::SUMMARY_BACK_TO_CHECKPOINT),
    );
    told.say(
        "text",
        "SUMMARY_FELL_ASLEEP",
        text(texts::SUMMARY_FELL_ASLEEP),
    );
    told.say(
        "text",
        "SUMMARY_REASON_AFTER",
        text(texts::SUMMARY_REASON_AFTER),
    );
    told.say(
        "text",
        "SUMMARY_REASON_AFTER_REST",
        text(texts::SUMMARY_REASON_AFTER_REST),
    );
    told.say(
        "text",
        "SUMMARY_REASON_THEN_CLOCK",
        text(texts::SUMMARY_REASON_THEN_CLOCK),
    );
    told.say(
        "text",
        "SUMMARY_TALLY_DONE",
        text(texts::SUMMARY_TALLY_DONE),
    );
    told.say("text", "SUMMARY_TALLY", text(texts::SUMMARY_TALLY));
    told.say(
        "text",
        "SUMMARY_TALLY_LOST_ONE",
        text(texts::SUMMARY_TALLY_LOST_ONE),
    );
    told.say(
        "text",
        "SUMMARY_TALLY_LOST",
        text(texts::SUMMARY_TALLY_LOST),
    );
    told.say("text", "DAY_LOST_DUSK", text(texts::DAY_LOST_DUSK));
    told.say("text", "DAY_LOST_CRYING", text(texts::DAY_LOST_CRYING));
    told.say("text", "DAY_LOST_DEFAULT", text(texts::DAY_LOST_DEFAULT));
    for (key, value) in texts::CRYING_BY_GROUP {
        told.say(
            "text",
            &format!("CRYING_BY_GROUP[{}]", key.written()),
            text(value),
        );
    }
    for (key, value) in texts::HARD_FAIL_TEXT {
        told.say(
            "text",
            &format!("HARD_FAIL_TEXT[{}]", key.written()),
            text(value),
        );
    }
    told.say("text", "RESUMED_DAY_LOST", text(texts::RESUMED_DAY_LOST));
    told.say(
        "text",
        "RESUMED_LAST_NERVE",
        text(texts::RESUMED_LAST_NERVE),
    );
    for (key, value) in texts::ENDING_HEADING {
        told.say(
            "text",
            &format!("ENDING_HEADING[{}]", key.written()),
            text(value),
        );
    }
    told.say(
        "text",
        "ENDING_HEADING_DEFAULT",
        text(texts::ENDING_HEADING_DEFAULT),
    );
    for (key, value) in texts::ENDING_TITLE {
        told.say(
            "text",
            &format!("ENDING_TITLE[{}]", key.written()),
            text(value),
        );
    }
    told.say(
        "text",
        "ENDING_TITLE_DEFAULT",
        text(texts::ENDING_TITLE_DEFAULT),
    );
    for (key, value) in texts::ENDING_BODY {
        told.say(
            "text",
            &format!("ENDING_BODY[{}]", key.written()),
            text(value),
        );
    }
    told.say(
        "text",
        "ENDING_DAY_REACHED",
        text(texts::ENDING_DAY_REACHED),
    );
    told.say("text", "ENDING_PLAYED", text(texts::ENDING_PLAYED));
    told.say(
        "text",
        "TIME_PLAYED_INACCURATE",
        text(texts::TIME_PLAYED_INACCURATE),
    );
    told.say("text", "ENDING_LAST_DAY", text(texts::ENDING_LAST_DAY));
    told.say("text", "FINALE_HEADING", text(texts::FINALE_HEADING));
    told.say("text", "FINALE_TITLE", text(texts::FINALE_TITLE));
    told.say(
        "text",
        "FINALE_BODY_DEFAULT",
        text(texts::FINALE_BODY_DEFAULT),
    );
    for (key, value) in texts::FINALE_BODY {
        told.say(
            "text",
            &format!("FINALE_BODY[{}]", key.written()),
            text(value),
        );
    }
    told.say("text", "FINALE_OUT_IN", text(texts::FINALE_OUT_IN));
    told.say("text", "ESCAPE_BUILDING", text(texts::ESCAPE_BUILDING));
    told.say("text", "ESCAPE_CITY", text(texts::ESCAPE_CITY));
    told.say("text", "MARK_TITLE", text(texts::MARK_TITLE));
    told.say("text", "MARK_TITLE_MORE", text(texts::MARK_TITLE_MORE));
    told.say("text", "NOTE_TITLE", text(texts::NOTE_TITLE));
    told.say("text", "NOTE_BRIEF", text(texts::NOTE_BRIEF));
    told.say("text", "NOTE_HEADER", text(texts::NOTE_HEADER));
    told.say("text", "PACKAGE_TITLE", text(texts::PACKAGE_TITLE));
    told.say("text", "PACKAGE_BRIEF", text(texts::PACKAGE_BRIEF));
    told.say("text", "PACKAGE_HEADER", text(texts::PACKAGE_HEADER));
    told.say("text", "BURNT_SHELL_TITLE", text(texts::BURNT_SHELL_TITLE));
    told.say("text", "BURNT_SHELL_BRIEF", text(texts::BURNT_SHELL_BRIEF));
    told.say(
        "text",
        "BURNT_SHELL_HEADER",
        text(texts::BURNT_SHELL_HEADER),
    );
    told.say("text", "CROSSING_TITLE", text(texts::CROSSING_TITLE));
    told.say("text", "CROSSING_BRIEF", text(texts::CROSSING_BRIEF));
    told.say("text", "CROSSING_HEADER", text(texts::CROSSING_HEADER));
    told.say("text", "NEIGHBOR_TITLE", text(texts::NEIGHBOR_TITLE));
    told.say("text", "NEIGHBOR_BRIEF", text(texts::NEIGHBOR_BRIEF));
    told.say("text", "NEIGHBOR_HEADER", text(texts::NEIGHBOR_HEADER));
    told.say("text", "MAST_TITLE", text(texts::MAST_TITLE));
    told.say("text", "MAST_BRIEF", text(texts::MAST_BRIEF));
    told.say("text", "MAST_HEADER", text(texts::MAST_HEADER));
    told.say("text", "SWING_TITLE", text(texts::SWING_TITLE));
    told.say("text", "SWING_BRIEF", text(texts::SWING_BRIEF));
    told.say("text", "SWING_HEADER", text(texts::SWING_HEADER));
    told.say("text", "ROADBLOCK_TITLE", text(texts::ROADBLOCK_TITLE));
    told.say("text", "ROADBLOCK_BRIEF", text(texts::ROADBLOCK_BRIEF));
    told.say("text", "ROADBLOCK_HEADER", text(texts::ROADBLOCK_HEADER));
    told.say("text", "LAST_NIGHT_TITLE", text(texts::LAST_NIGHT_TITLE));
    told.say("text", "LAST_NIGHT_HEADER", text(texts::LAST_NIGHT_HEADER));
    told.say("text", "START_TIMES", text(texts::START_TIMES));
    told.say(
        "text",
        "START_TIMES_NO_CITY",
        text(texts::START_TIMES_NO_CITY),
    );
    told.say("text", "START_TIMES_SAVE", text(texts::START_TIMES_SAVE));
    for cause in [
        "crowd",
        "traffic",
        "self",
        "cyclist",
        "",
        "Crowd",
        "car_strike",
    ] {
        let key = format!("crying_reason({})", escape(cause));
        told.say("text", &key, text(&texts::crying_reason(cause)));
    }
    for nerves in -2..9 {
        let key = format!("nerve_stars({nerves})");
        told.say("text", &key, text(&texts::nerve_stars(nerves)));
    }
}

#[test]
fn every_text_is_the_old_games() {
    let mut told = Told::default();
    the_texts(&mut told);
    told.hold(&["text"]);
}

// ---- the day's spec ----

fn day_specs() -> Vec<(String, DaySpec)> {
    let mut specs: Vec<(String, DaySpec)> = (0..17)
        .map(|day| {
            (
                format!("for_day({day})"),
                DaySpec::for_day(day, tuning::DAY_LENGTH_SECONDS),
            )
        })
        .collect();
    specs.push(("for_day(3,90)".to_string(), DaySpec::for_day(3, 90.0)));
    for which in 0..3 {
        specs.push((
            format!("for_section({which})"),
            DaySpec::for_section(
                which,
                180.0,
                "Escape the city",
                day_spec::DEFAULT_ESCAPE_BAG,
            ),
        ));
    }
    for &(bag, _) in day_spec::ESCAPE_BAGS {
        specs.push((
            format!("for_section(2,{bag})"),
            DaySpec::for_section(2, 12.5, "", bag),
        ));
    }
    let mut spec = DaySpec::for_section(2, 180.0, "", day_spec::DEFAULT_ESCAPE_BAG);
    let mut exits = OrderedMap::new();
    exits.insert(CityExit::Tunnel, Vec2::new(10.5, -4.25));
    exits.insert(CityExit::Bridge, Vec2::new(0.1, 8300.7));
    spec.use_exits(&exits, 128.0, 32.0);
    specs.push(("exits".to_string(), spec));
    specs
}

fn bag(counts: &OrderedMap<&'static str, i64>) -> String {
    record(
        counts
            .iter()
            .map(|(marble, count)| (text(marble), whole(*count))),
    )
}

fn spec_answers(spec: &DaySpec) -> Vec<(&'static str, String)> {
    vec![
        ("day_number", whole(spec.day_number())),
        ("goal_kind", whole(spec.goal_kind() as i64)),
        ("section_kind", whole(spec.section_kind() as i64)),
        ("world_kind", whole(spec.world_kind() as i64)),
        ("title", text(spec.title())),
        ("seconds_on_the_clock", number(spec.seconds_on_the_clock())),
        ("crowd_share", number(spec.crowd_share())),
        (
            "exit_points",
            record(
                spec.exit_points()
                    .iter()
                    .map(|(exit, at)| (exit.written(), place(*at))),
            ),
        ),
        ("exit_road_px", number(spec.exit_road_px())),
        ("exit_row_px", number(spec.exit_row_px())),
        ("counts_in_hundredths", flag(spec.counts_in_hundredths())),
        ("closes_the_streets", flag(spec.closes_the_streets())),
        ("start_point", whole(spec.start_point() as i64)),
        ("photographs_the_dawn", flag(spec.photographs_the_dawn())),
        ("runs_the_resistance", flag(spec.runs_the_resistance())),
        (
            "starts_with_the_baby_asleep",
            flag(spec.starts_with_the_baby_asleep()),
        ),
        ("spends_the_one_shots", flag(spec.spends_the_one_shots())),
        ("events_stream", text(spec.events_stream())),
        ("shuts_the_spent_calm", flag(spec.shuts_the_spent_calm())),
        (
            "runs_the_daylight_down",
            flag(spec.runs_the_daylight_down()),
        ),
        (
            "is_dark_from_the_start",
            flag(spec.is_dark_from_the_start()),
        ),
        ("share_of_walls_drawn", number(spec.share_of_walls_drawn())),
        ("walk_bag", bag(&spec.walk_bag())),
        ("marbles_a_street", whole(spec.marbles_a_street())),
        (
            "draws_before_she_sets_off",
            flag(spec.draws_before_she_sets_off()),
        ),
        (
            "keeps_the_home_streets_clear",
            flag(spec.keeps_the_home_streets_clear()),
        ),
        ("owes_her_a_return", flag(spec.owes_her_a_return())),
        ("director_sends", whole(spec.director_sends() as i64)),
        ("handout_wait_share", number(spec.handout_wait_share())),
        (
            "sends_a_pursuer_for_a_torn_poster",
            flag(spec.sends_a_pursuer_for_a_torn_poster()),
        ),
        ("keeps_her_walk_open", flag(spec.keeps_her_walk_open())),
        ("notices_one_at_a_time", flag(spec.notices_one_at_a_time())),
        (
            "keeps_the_unused_calm_clean",
            flag(spec.keeps_the_unused_calm_clean()),
        ),
        ("seal_pictures", whole(spec.seal_pictures() as i64)),
        (
            "seals_off_the_main_road",
            flag(spec.seals_off_the_main_road()),
        ),
        ("tutorial_walk", whole(spec.tutorial_walk() as i64)),
        ("walks_the_tutorial", flag(spec.walks_the_tutorial())),
        ("starts_car_free", flag(spec.starts_car_free())),
        ("opens_on_a_shot", flag(spec.opens_on_a_shot())),
        (
            "seals_off_every_other_street",
            flag(spec.seals_off_every_other_street()),
        ),
        ("pastes_the_posters", flag(spec.pastes_the_posters())),
        ("region_wall_stands", flag(spec.region_wall_stands())),
        ("guards_walk_the_city", flag(spec.guards_walk_the_city())),
        (
            "a_loss_costs_a_nerve(false)",
            flag(spec.a_loss_costs_a_nerve(false)),
        ),
        (
            "a_loss_costs_a_nerve(true)",
            flag(spec.a_loss_costs_a_nerve(true)),
        ),
        (
            "a_loss_undoes_the_attempt",
            flag(spec.a_loss_undoes_the_attempt()),
        ),
        ("a_win_regains_a_nerve", flag(spec.a_win_regains_a_nerve())),
        ("a_win_leads_into", whole(spec.a_win_leads_into() as i64)),
        ("is_saved_as_under_way", flag(spec.is_saved_as_under_way())),
    ]
}

#[test]
fn every_day_and_section_answers_as_the_old_game() {
    let mut told = Told::default();
    told.say(
        "const",
        "day_spec.EMPTY_MARBLE",
        text(day_spec::EMPTY_MARBLE),
    );
    told.say(
        "const",
        "day_spec.DEFAULT_ESCAPE_BAG",
        text(day_spec::DEFAULT_ESCAPE_BAG),
    );
    let bags = record(day_spec::ESCAPE_BAGS.iter().map(|&(name, marbles)| {
        let marbles = marbles
            .iter()
            .map(|&(marble, count)| (text(marble), whole(count)));
        (text(name), record(marbles))
    }));
    told.say("const", "day_spec.ESCAPE_BAGS", bags);
    told.say(
        "const",
        "day_spec.ESCAPE_MARBLES_A_STREET",
        record(
            day_spec::ESCAPE_MARBLES_A_STREET
                .iter()
                .map(|&(name, count)| (text(name), whole(count))),
        ),
    );
    told.say(
        "const",
        "day_spec.ESCAPE_HANDOUT_WAIT_SHARE",
        number(day_spec::ESCAPE_HANDOUT_WAIT_SHARE),
    );
    told.say(
        "const",
        "day_spec.GATEHOUSE_DAY_WALL_ROW_SHARE",
        number(day_spec::GATEHOUSE_DAY_WALL_ROW_SHARE),
    );
    told.say(
        "const",
        "day_spec.BUILDING_DAY",
        whole(day_spec::BUILDING_DAY),
    );
    told.say("const", "day_spec.CITY_DAY", whole(day_spec::CITY_DAY));
    for (name, spec) in day_specs() {
        for (getter, value) in spec_answers(&spec) {
            told.say("day", &format!("{name}.{getter}"), value);
        }
    }
    constants_of_the_other_modules(&mut told);
    told.hold(&["const", "day"]);
}

#[test]
fn every_walk_bag_stands_the_old_games_rows() {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let mut told = Told::default();
    for (name, spec) in day_specs() {
        let found = spec.walk_bag_rows(&rows);
        told.say(
            "bagrows",
            &name,
            record(
                found
                    .iter()
                    .map(|(marble, row)| (text(marble), text(row.id()))),
            ),
        );
        let handed: Vec<String> = rows
            .all()
            .iter()
            .filter(|def| spec.hands_the_director(def))
            .map(|def| text(def.id()))
            .collect();
        told.say("handed", &name, list(handed));
    }
    told.hold(&["bagrows", "handed"]);
}

// ---- the tutorial's lessons and the resistance's steps ----

fn constants_of_the_other_modules(told: &mut Told) {
    told.say(
        "const",
        "tutorial_lessons.TAKES_THE_SIDEWALK_SHE_COMES_BY",
        list(
            tutorial_lessons::TAKES_THE_SIDEWALK_SHE_COMES_BY
                .iter()
                .map(|&lesson| whole(lesson as i64)),
        ),
    );
    for (name, value) in [
        ("A_PINCH", tutorial_lessons::A_PINCH),
        (
            "SHUTS_HER_SIDEWALK_IN_TRAFFIC",
            tutorial_lessons::SHUTS_HER_SIDEWALK_IN_TRAFFIC,
        ),
        ("THE_LOUD_CRASH", tutorial_lessons::THE_LOUD_CRASH),
        (
            "SHUTS_HER_FIRST_SIDEWALK",
            tutorial_lessons::SHUTS_HER_FIRST_SIDEWALK,
        ),
        ("SHUTS_HER_SIDEWALK", tutorial_lessons::SHUTS_HER_SIDEWALK),
        ("PACES_HER_SIDEWALK", tutorial_lessons::PACES_HER_SIDEWALK),
    ] {
        told.say("const", &format!("tutorial_lessons.{name}"), text(value));
    }
    for (name, value) in [
        ("NEIGHBOR_DAY", resistance_steps::NEIGHBOR_DAY),
        (
            "MAST_WITHIN_THE_NEXT",
            resistance_steps::MAST_WITHIN_THE_NEXT,
        ),
        (
            "TASK_CONTACT_WITHIN_THE_NEXT",
            resistance_steps::TASK_CONTACT_WITHIN_THE_NEXT,
        ),
        ("VAN_WITHIN_THE_NEXT", resistance_steps::VAN_WITHIN_THE_NEXT),
    ] {
        told.say("const", &format!("resistance_steps.{name}"), whole(value));
    }
    told.say(
        "const",
        "resistance_steps.NARROW_KINDS",
        list(
            resistance_steps::NARROW_KINDS
                .iter()
                .map(|&kind| whole(kind as i64)),
        ),
    );
}

fn layout_answers(told: &mut Told, about: &str, layout: &Layout) {
    for lesson in [
        Lesson::AShutSidewalk,
        Lesson::NoiseWithLessRoom,
        Lesson::CrossingWithCars,
        Lesson::CrossingWithNoVan,
        Lesson::TimingTheYeller,
        Lesson::APinchOnHerSidewalk,
        Lesson::CrossingInTraffic,
    ] {
        told.say(
            "lesson",
            &format!("{about}.street_of({})", lesson as i64),
            whole(layout.street_of(lesson)),
        );
    }
    for street in -1..6 {
        told.say(
            "lesson",
            &format!("{about}.is_crossed_onto({street})"),
            flag(layout.is_crossed_onto(street)),
        );
    }
    let slots = layout.slots().iter().map(|slot| {
        list([
            text(slot.row_id()),
            whole(slot.street()),
            whole(slot.sidewalk() as i64),
            whole(slot.from() as i64),
        ])
    });
    told.say("lesson", &format!("{about}.slots"), list(slots));
    let mouths = layout
        .named_mouths()
        .into_iter()
        .map(|mouth| list([whole(mouth.junction()), text(mouth.picture())]));
    told.say("lesson", &format!("{about}.named_mouths"), list(mouths));
}

#[test]
fn every_lesson_stands_where_the_old_game_stands_it() {
    let mut told = Told::default();
    for (walk, tutorial) in [
        day_spec::TutorialWalk::None,
        day_spec::TutorialWalk::First,
        day_spec::TutorialWalk::Second,
    ]
    .into_iter()
    .enumerate()
    {
        let layout = tutorial_lessons::layout_for(tutorial);
        layout_answers(&mut told, &format!("layout{walk}"), &layout);
    }
    told.hold(&["lesson"]);
}

fn step_fields(step: Option<&Step>) -> String {
    let Some(step) = step else {
        return "[]".to_string();
    };
    list([
        whole(step.index),
        text(step.title),
        whole(step.day),
        flag(step.is_pickup),
        flag(step.grants_progress),
        list(step.placement.iter().map(|&tile| whole(tile))),
        text(step.task_event_id),
        whole(step.target_kind as i64),
        flag(step.is_one_place),
        number(step.deadline_fraction),
        flag(step.needs_goal),
        text(step.brief),
        text(step.header),
        flag(step.applies_package_weight),
        flag(step.completes_at_inner_radius),
        flag(step.is_a_guarded_band),
        text(step.trap_row),
        text(step.trap_noun),
        flag(step.at_a_front_door),
        flag(step.lingers_after_handover),
        whole(step.rigs_within),
        flag(step.lays_its_rigged_row_just_ahead()),
    ])
}

#[test]
fn every_step_of_the_resistance_answers_as_the_old_game() {
    let mut told = Told::default();
    let all = resistance_steps::all();
    for step in &all {
        let key = format!("step{}", step.index);
        told.say("step", &key, step_fields(Some(step)));
        told.say(
            "step",
            &format!("{key}.answers_at_several_places"),
            flag(resistance_steps::answers_at_several_places(step.clone())),
        );
        told.say(
            "step",
            &format!("{key}.sits_on_a_bare_point"),
            flag(resistance_steps::sits_on_a_bare_point(step.clone())),
        );
        told.say(
            "step",
            &format!("{key}.stands_on_held_ground"),
            flag(resistance_steps::stands_on_held_ground(step.clone())),
        );
    }
    told.say(
        "step",
        "warning_step",
        step_fields(resistance_steps::warning_step().as_ref()),
    );
    told.say("step", "swing_day", whole(resistance_steps::swing_day()));
    for day in 0..17 {
        told.say(
            "step",
            &format!("guarded_row_on({day})"),
            text(resistance_steps::guarded_row_on(day)),
        );
        told.say(
            "step",
            &format!("narrow_target_on({day})"),
            step_fields(resistance_steps::narrow_target_on(day).as_ref()),
        );
        let indexes: Vec<i64> = all
            .iter()
            .filter(|step| step.day == day)
            .map(|step| step.index)
            .collect();
        let mut done_sets: Vec<Vec<i64>> = vec![Vec::new()];
        if let Some(&first) = indexes.first() {
            done_sets.push(vec![first]);
            done_sets.push(indexes.clone());
        }
        for (set_number, done) in done_sets.iter().enumerate() {
            for goal in [false, true] {
                let completed = resistance_steps::for_day(day, done, &[], goal, &[]);
                told.say(
                    "step",
                    &format!("for_day({day},done{set_number},{goal})"),
                    step_fields(completed.as_ref()),
                );
                let failed = resistance_steps::for_day(day, &[], done, goal, &[]);
                told.say(
                    "step",
                    &format!("for_day({day},failed{set_number},{goal})"),
                    step_fields(failed.as_ref()),
                );
            }
        }
    }
    for index in -1..20 {
        told.say(
            "step",
            &format!("by_index({index})"),
            step_fields(resistance_steps::by_index(index, &[]).as_ref()),
        );
    }
    told.hold(&["step"]);
}

// ---- the flags and the run's settings ----

struct Case {
    number: usize,
    args: Vec<String>,
    query: String,
    debug: bool,
    movie: bool,
    headless: bool,
    recipe: Option<Json>,
}

/// The recipe a case names, as the loaded recipe's data: `seed` and `kind`, and `day`, `parent` and `escape_part`
/// under its setup.
fn recipe_of(words: &str) -> Option<Json> {
    if words.is_empty() {
        return None;
    }
    let mut data = OrderedMap::new();
    let mut setup = OrderedMap::new();
    for word in words.split('\u{1f}') {
        let (key, raw) = word.split_once('=').expect("a recipe word is key=value");
        let value = match raw.parse::<f64>() {
            Ok(number) if raw.contains('.') => Json::Number(number),
            _ => Json::Text(raw.to_string()),
        };
        match key {
            "day" | "parent" => {
                setup.insert(key.to_string(), value);
            }
            "escape_part" => {
                let mut progression = OrderedMap::new();
                progression.insert(key.to_string(), value);
                setup.insert("progression".to_string(), Json::Record(progression));
            }
            _ => {
                data.insert(key.to_string(), value);
            }
        }
    }
    if !setup.is_empty() {
        data.insert("setup".to_string(), Json::Record(setup));
    }
    Some(Json::Record(data))
}

fn cases() -> Vec<Case> {
    ANSWERS
        .lines()
        .filter(|line| line.starts_with("case\t"))
        .map(|line| {
            let parts: Vec<&str> = line.split('\t').collect();
            Case {
                number: parts[1].parse().expect("a case has a number"),
                debug: parts[2] == "true",
                movie: parts[3] == "true",
                headless: parts[4] == "true",
                recipe: recipe_of(&unescape(parts[5])),
                query: unescape(parts[6]),
                args: if parts[7].is_empty() {
                    Vec::new()
                } else {
                    parts[7].split('\u{1f}').map(unescape).collect()
                },
            }
        })
        .collect()
}

/// The answers of every case, those of a case that are the first case's own left out.
fn told_of_cases(about: &str, answers: impl Fn(&Case) -> Vec<(&'static str, String)>) -> Told {
    let mut told = Told::default();
    let mut baseline: BTreeMap<&str, String> = BTreeMap::new();
    for case in cases() {
        for (getter, value) in answers(&case) {
            let key = format!("{}.{getter}", case.number);
            if case.number == 0 {
                baseline.insert(getter, value.clone());
                told.say(about, &key, value);
            } else if baseline.get(getter) != Some(&value) {
                told.say(about, &key, value);
            }
        }
    }
    told
}

fn flag_answers(flags: &DevFlags) -> Vec<(&'static str, String)> {
    vec![
        ("enabled", flag(flags.enabled())),
        ("active_args", texts_list(&flags.active_args())),
        ("readout_requested", flag(flags.readout_requested())),
        ("live_debug_requested", flag(flags.live_debug_requested())),
        ("web_debug_flag_used", flag(flags.web_debug_flag_used())),
        ("no_telemetry", flag(flags.no_telemetry())),
        ("start_times_requested", flag(flags.start_times_requested())),
        ("skip_words", texts_list(&flags.skip_words())),
        ("seed_override", whole(flags.seed_override())),
        ("day_override", whole(flags.day_override())),
        ("spawn_target", text(&flags.spawn_target())),
        ("follow_target", text(&flags.follow_target())),
        ("route_targets", texts_list(&flags.route_targets())),
        ("forced_row", text(&flags.forced_row())),
        ("forced_interval", number(flags.forced_interval())),
        ("pelican", flag(flags.pelican())),
        ("meters_override", place(flags.meters_override())),
        (
            "charger_timing_override",
            place(flags.charger_timing_override()),
        ),
        (
            "settings_asked",
            record(
                flags
                    .settings_asked()
                    .iter()
                    .map(|(name, words)| (text(name), text(words))),
            ),
        ),
        ("step_rate", place(flags.step_rate())),
        ("overview_requested", flag(flags.overview_requested())),
        ("blackout_requested", flag(flags.blackout_requested())),
        ("escape_bag", text(&flags.escape_bag())),
        ("building_flash_gap", number(flags.building_flash_gap())),
        ("lead_growth", place(flags.lead_growth())),
        ("ground_mode", whole(flags.ground_mode())),
        ("start_escape", flag(flags.start_escape())),
        ("start_escape_at", text(&flags.start_escape_at())),
        ("day_length_override", number(flags.day_length_override())),
        ("daylight", number(flags.daylight())),
        ("zoom_override", number(flags.zoom_override())),
        ("ending_override", text(&flags.ending_override())),
        ("reloaded_requested", flag(flags.reloaded_requested())),
        ("controls_word", text(&flags.controls_word())),
        (
            "layers_override",
            list(flags.layers_override().iter().map(|&n| whole(n))),
        ),
        ("invincible", flag(flags.invincible())),
        ("no_focus_pause", flag(flags.no_focus_pause())),
        ("no_save", flag(flags.no_save())),
        ("spikes_requested", flag(flags.spikes_requested())),
        ("frame_trace_requested", flag(flags.frame_trace_requested())),
        (
            "frame_record_requested",
            flag(flags.frame_record_requested()),
        ),
        (
            "polygon_shadows_requested",
            flag(flags.polygon_shadows_requested()),
        ),
        (
            "quit_when_still_requested",
            flag(flags.quit_when_still_requested()),
        ),
        (
            "quit_when_still_seconds",
            number(flags.quit_when_still_seconds()),
        ),
        ("touch_forced", flag(flags.touch_forced())),
        ("steady_camera_forced", flag(flags.steady_camera_forced())),
        ("web_preview", flag(flags.web_preview())),
        ("title_requested", flag(flags.title_requested())),
        ("no_title_requested", flag(flags.no_title_requested())),
        ("screenshot_path", text(&flags.screenshot_path())),
        ("recording", flag(flags.recording())),
        ("player_view_requested", flag(flags.player_view_requested())),
        ("parent_override", text(&flags.parent_override())),
        ("hard_mode_requested", flag(flags.hard_mode_requested())),
        ("nerves_override", whole(flags.nerves_override())),
        ("tasks_override", whole(flags.tasks_override())),
        ("zoom_out_seconds", number(flags.zoom_out_seconds())),
        ("zoom_out_delay", number(flags.zoom_out_delay())),
        ("caption_text", text(&flags.caption_text())),
        ("title_card_text", text(&flags.title_card_text())),
        ("recipe_path", text(&flags.recipe_path())),
        ("recipe_mode", text(&flags.recipe_mode())),
        ("recipe_scripted", flag(flags.recipe_scripted())),
        ("recipe_validate", flag(flags.recipe_validate())),
        ("recipe_manifest_path", text(&flags.recipe_manifest_path())),
        ("recipe_draft_path", text(&flags.recipe_draft_path())),
        ("is_rig", flag(flags.is_rig())),
        ("rig_after", number(flags.rig_after())),
    ]
}

#[test]
fn every_flag_is_read_as_the_old_game_reads_it() {
    let told = told_of_cases("flag", |case| {
        flag_answers(&DevFlags::new(
            &case.args,
            &case.query,
            case.debug,
            case.movie,
            case.recipe.as_ref(),
        ))
    });
    told.hold(&["flag"]);
}

fn config_answers(config: &RunConfig) -> Vec<(&'static str, String)> {
    let timing: ChargerTiming = config.charger_timing();
    vec![
        ("is_headless", flag(config.is_headless())),
        ("is_debug_build", flag(config.is_debug_build())),
        ("asks_for_the_readout", flag(config.asks_for_the_readout())),
        ("is_live_debug", flag(config.is_live_debug())),
        (
            "used_a_web_debug_flag",
            flag(config.used_a_web_debug_flag()),
        ),
        ("page_query_string", text(&config.page_query_string())),
        ("dev_flag_words", texts_list(&config.dev_flag_words())),
        ("refuses_telemetry", flag(config.refuses_telemetry())),
        ("asks_for_start_times", flag(config.asks_for_start_times())),
        ("seed_override", whole(config.seed_override())),
        ("day_override", whole(config.day_override())),
        ("parent_override", text(config.parent_override())),
        ("asks_for_hard_mode", flag(config.asks_for_hard_mode())),
        ("nerves_override", whole(config.nerves_override())),
        ("tasks_override", whole(config.tasks_override())),
        ("daylight", number(config.daylight())),
        ("is_invincible", flag(config.is_invincible())),
        ("starts_in_the_escape", flag(config.starts_in_the_escape())),
        ("start_escape_at", text(config.start_escape_at())),
        ("ending_override", text(config.ending_override())),
        ("controls_word", text(config.controls_word())),
        ("refuses_saving", flag(config.refuses_saving())),
        (
            "skips_the_focus_pause",
            flag(config.skips_the_focus_pause()),
        ),
        ("forces_touch", flag(config.forces_touch())),
        ("lead_growth", place(config.lead_growth())),
        ("forces_steady_camera", flag(config.forces_steady_camera())),
        ("previews_the_web", flag(config.previews_the_web())),
        ("spawn_target", text(config.spawn_target())),
        ("meters_override", place(config.meters_override())),
        (
            "charger_timing",
            list([number(timing.warning()), number(timing.notice(1.0))]),
        ),
        ("city_sizes", text(&config.city_sizes().words())),
        ("ground_rule", text(&config.ground_rule().words())),
        ("settings_refusal", text(config.settings_refusal())),
        ("settings_in_words", texts_list(&config.settings_in_words())),
        ("forced_row", text(config.forced_row())),
        ("forced_interval", number(config.forced_interval())),
        (
            "draws_cyclists_as_the_pelican",
            flag(config.draws_cyclists_as_the_pelican()),
        ),
        (
            "asks_for_the_blackout",
            flag(config.asks_for_the_blackout()),
        ),
        (
            "asks_for_a_reloaded_run",
            flag(config.asks_for_a_reloaded_run()),
        ),
        ("skip_words", texts_list(config.skip_words())),
        (
            "leaves_out_the_events",
            flag(config.leaves_out_the_events()),
        ),
        ("leaves_out_the_crowd", flag(config.leaves_out_the_crowd())),
        (
            "leaves_out_the_shadows",
            flag(config.leaves_out_the_shadows()),
        ),
        (
            "leaves_out_the_motion",
            flag(config.leaves_out_the_motion()),
        ),
        ("escape_bag", text(config.escape_bag())),
        ("building_flash_gap", number(config.building_flash_gap())),
        ("ground_mode", whole(config.ground_mode())),
        ("step_rate", place(config.step_rate())),
        (
            "layers_override",
            list(config.layers_override().iter().map(|&n| whole(n))),
        ),
        (
            "asks_for_the_player_view",
            flag(config.asks_for_the_player_view()),
        ),
        (
            "asks_for_the_overview",
            flag(config.asks_for_the_overview()),
        ),
        ("zoom_override", number(config.zoom_override())),
        ("follow_target", text(config.follow_target())),
        ("asks_for_spikes", flag(config.asks_for_spikes())),
        (
            "asks_for_a_frame_trace",
            flag(config.asks_for_a_frame_trace()),
        ),
        (
            "asks_for_a_frame_record",
            flag(config.asks_for_a_frame_record()),
        ),
        (
            "draws_shadows_as_polygons",
            flag(config.draws_shadows_as_polygons()),
        ),
        ("runs_as_a_rig", flag(config.runs_as_a_rig())),
        ("records_a_movie", flag(config.records_a_movie())),
        ("route_targets", texts_list(config.route_targets())),
        ("screenshot_path", text(config.screenshot_path())),
        ("rig_after", number(config.rig_after())),
        ("quits_when_still", flag(config.quits_when_still())),
        (
            "quit_when_still_seconds",
            number(config.quit_when_still_seconds()),
        ),
        ("zoom_out_seconds", number(config.zoom_out_seconds())),
        ("zoom_out_delay", number(config.zoom_out_delay())),
        ("caption_text", text(config.caption_text())),
        ("title_card_text", text(config.title_card_text())),
        ("recipe_path", text(config.recipe_path())),
        (
            "plays_the_recipe_scripted",
            flag(config.plays_the_recipe_scripted()),
        ),
        ("validates_the_recipe", flag(config.validates_the_recipe())),
        ("recipe_manifest_path", text(config.recipe_manifest_path())),
        ("recipe_draft_path", text(config.recipe_draft_path())),
        ("day_length_for(1)", number(config.day_length_for(1))),
        ("day_length_for(6)", number(config.day_length_for(6))),
        ("day_length_for(14)", number(config.day_length_for(14))),
        (
            "escape_section_length",
            number(config.escape_section_length()),
        ),
        ("rig_quit_seconds", number(config.rig_quit_seconds())),
        ("screenshot_rig", flag(config.screenshot_rig())),
        ("skips_the_title", flag(config.skips_the_title())),
        (
            "warms_the_canvas_shaders",
            flag(config.warms_the_canvas_shaders()),
        ),
    ]
}

#[test]
fn every_run_is_set_up_as_the_old_game_sets_it_up() {
    let told = told_of_cases("config", |case| {
        config_answers(&RunConfig::parse(
            &case.args,
            &case.query,
            case.debug,
            case.movie,
            case.recipe.as_ref(),
            case.headless,
        ))
    });
    told.hold(&["config"]);
}
