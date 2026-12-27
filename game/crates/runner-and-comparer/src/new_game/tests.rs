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
    for unread in [
        "force",
        "spawn",
        "pelican",
        "chargers",
        "skip",
        "start-escape",
    ] {
        let why = settings_of(&format!("--seed 7 --{unread} word --day 2")).err();
        let why = why.unwrap_or_else(|| panic!("--{unread} is let pass"));
        assert!(why.contains(&format!("--{unread}")), "{why}");
    }
    let two = settings_of("--spikes --seed 7 --force cat 2").err();
    let two = two.expect("neither is read");
    assert!(two.contains("--spikes, --force"), "{two}");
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

/// Places are the engine's bytes, the lowest first: read the other way round everybody would stand at nought.
#[test]
fn what_was_sent_is_read_by_its_bits() {
    let at = Vec2::new(1.5, -2.0);
    let (bits, right) = ("0000c03f000000c0", "0000803f00000000");
    let text = format!(
        "0\tdraws\t624.0\t{bits}\n0\tspawns\tneighbor\t{bits}{right}{bits}{right}\n0\tgoes in\t0\t\n7\tretires\t1\t\n"
    );
    let sent = [
        (0, Sent::Draws { at, reach: 624.0 }),
        (
            0,
            Sent::Spawns {
                row: "neighbor".to_owned(),
                at,
                facing: Vec2::RIGHT,
                way: vec![at, Vec2::RIGHT],
            },
        ),
        (0, Sent::GoesIn(0)),
        (7, Sent::Retires(1)),
    ];
    assert_eq!(sent_of(&text), Some(sent.to_vec()));
    for wrong in [
        "0\tdraws\t624.0",
        "0\tspawns\trow\t00",
        "0\tdances\t0\t",
        "x\tgoes in\t0\t",
    ] {
        assert_eq!(sent_of(wrong), None, "{wrong}");
    }
}

/// The new game sends the neighbor who leaves for work itself, on the mornings before he waits at a task. Sent twice, two of
/// him would go to the station; and who is named by his number is another without him.
#[test]
fn the_neighbor_who_leaves_for_work_is_not_sent_again() {
    let draws = || Sent::Draws {
        at: Vec2::ZERO,
        reach: 9.0,
    };
    let spawns = |row: &str| Sent::Spawns {
        row: row.to_owned(),
        at: Vec2::ZERO,
        facing: Vec2::RIGHT,
        way: Vec::new(),
    };
    let sent = vec![
        (0, draws()),
        (0, spawns("neighbor")),
        (0, Sent::GoesIn(0)),
        (0, draws()),
        (0, spawns("alley_robbery")),
        (1, Sent::Retires(1)),
    ];
    let of_the_task = [
        (0, draws()),
        (0, spawns("alley_robbery")),
        (1, Sent::Retires(0)),
    ];
    assert_eq!(of_the_tasks(sent.clone(), 9), of_the_task);
    assert_eq!(of_the_tasks(sent.clone(), 10), sent);
}
