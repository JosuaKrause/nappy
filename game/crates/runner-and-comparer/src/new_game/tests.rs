use super::*;

/// A flag that is let pass unread plays another day.
#[test]
fn the_flags_of_a_head_are_read_as_the_page_reads_its_address() {
    let said = "--seed 4242 --day 6 --meters 0 45 --invincible";
    assert_eq!(query_of(said), "seed=4242&day=6&meters=0,45&invincible");
    assert_eq!(query_of("-"), "");
}

/// What the root reads is in its settings, and every other flag is refused by its name, whatever else is there.
#[test]
fn a_flag_nobody_reads_is_refused_by_its_name() {
    let said =
        "--seed 7 --day 9 --hard --nerves 2 --tasks 4 --meters 60 10 --blackout --route calm";
    let (config, query) = settings_of(said).expect("all of them are read");
    assert!(config.asks_for_hard_mode() && config.asks_for_the_blackout());
    assert!(config.forces_steady_camera(), "no window, no easing");
    assert_eq!((config.nerves_override(), config.tasks_override()), (2, 4));
    assert_eq!(config.meters_override(), Vec2::new(60.0, 10.0));
    assert!(query.starts_with("seed=7&day=9&hard&"));
    for unread in ["spawn", "chargers", "skip"] {
        let why = settings_of(&format!("--seed 7 --{unread} word --day 2")).err();
        let why = why.unwrap_or_else(|| panic!("--{unread} is let pass"));
        assert!(why.contains(&format!("--{unread}")), "{why}");
    }
    let a_script = "--seed 7 --day 12 --screenshot unused.png --after 100 --walk 2.2s0.38w";
    assert!(settings_of(a_script).is_ok(), "a walk by a script of keys");
    let two = settings_of("--spikes --seed 7 --spawn alley").err();
    let two = two.expect("neither is read");
    assert!(two.contains("--spikes, --spawn"), "{two}");
}

/// What is sent at her by a flag comes in the new game too.
#[test]
fn what_a_flag_sends_at_her_is_read() {
    let (config, _) = settings_of("--seed 7 --day 4 --force cyclist 6 --pelican").expect("read");
    assert_eq!((config.forced_row(), config.forced_interval()), ("cyclist", 6.0));
    assert!(config.draws_cyclists_as_the_pelican());
}

/// The last night is asked for with the part she begins in, or without.
#[test]
fn a_walk_of_the_escape_begins_where_its_head_says() {
    for (said, part) in [("--start-escape", ""), ("--start-escape city", "city")] {
        let (config, _) = settings_of(&format!("--seed 7 {said} --route tunnel")).expect("read");
        assert!(config.starts_in_the_escape());
        assert_eq!(config.start_escape_at(), part);
    }
}

/// A value that says nothing is ignored where a person plays, and the walk was then another.
#[test]
fn a_flag_whose_value_says_nothing_is_refused() {
    for wrong in ["--nerves many", "--tasks 99", "--block 3x3"] {
        assert!(
            settings_of(&format!("--seed 7 {wrong}")).is_err(),
            "{wrong}"
        );
    }
}

/// A mark that is told under another number would name the wrong order in every report.
#[test]
fn an_order_is_told_by_its_line_and_its_numbers() {
    let up = HerOrder::Warn(Alert::Now, 0.35, AlertSource::Events);
    let said = [U8(12), F64(2.0), F64(0.35), F64(1.0), F64(0.0)];
    assert_eq!(an_order(&up), said);
    assert_eq!(bits(&[true, false, true]), U8(5));
}
