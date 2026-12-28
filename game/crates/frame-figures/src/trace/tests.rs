use super::*;

fn sample(picture: i64) -> Sample {
    Sample {
        picture,
        draw_calls: picture * 10,
        day: 3,
        ..Sample::default()
    }
}

#[test]
fn each_interval_keeps_its_own_counts_and_a_pause_is_no_hitch() {
    let mut trace = Trace::new(3);
    trace.presented(0, true, sample(1));
    trace.presented(WARMUP - 1, true, sample(2));
    assert!(trace.rows.is_empty());
    trace.presented(WARMUP, true, sample(3));
    trace.presented(WARMUP + 40_000, true, sample(4));
    trace.presented(WARMUP + 50_000, false, sample(5));
    trace.presented(WARMUP + 9_000_000, true, sample(6));
    trace.presented(WARMUP + 9_010_000, true, sample(7));
    let columns = |row: usize| (trace.rows[row][1], trace.rows[row][2], trace.rows[row][4]);
    assert_eq!(columns(0), (0, 3, 30));
    assert_eq!(columns(1), (40_000, 4, 40));
    assert_eq!(columns(2), (0, 6, 60));
    assert_eq!(trace.dropped, 1);
    let file = Json::parse(&trace.report(60.0, &[])).expect("a file");
    let figure = |name: &str| {
        let summary = file.get("summary").expect("a summary");
        summary.get(name).and_then(Json::as_f64).expect("a number")
    };
    assert_eq!((figure("intervals"), figure("max_ms")), (1.0, 40.0));
    assert_eq!(figure("over_30hz_budget"), 1.0);
    assert_eq!(figure("over_refresh_budget"), 1.0);
}

#[test]
fn each_column_of_a_sample_holds_its_own_count() {
    let mut trace = Trace::new(2);
    let sample = Sample {
        picture: 1,
        steps: 2,
        draw_calls: 3,
        live_events: 4,
        crowd_agents: 5,
        player_x_millipx: 6,
        player_y_millipx: 7,
        day: 8,
        readout_on: 9,
        graph_on: 10,
        telemetry_on: 11,
    };
    trace.presented(0, true, sample);
    trace.presented(WARMUP, true, sample);
    let file = Json::parse(&trace.report(-1.0, &[])).expect("a file");
    let list = |name: &str| file.get(name).and_then(Json::as_list).expect("a list");
    let row = list("samples")[0].as_list().expect("a row");
    let names = list("columns")
        .iter()
        .map(|name| name.as_str().expect("a name"));
    let got: Vec<(&str, f64)> = names
        .zip(row.iter().map(|value| value.as_f64().expect("a number")))
        .skip(2)
        .collect();
    let want = [
        ("process_frame", 1.0),
        ("physics_frame", 2.0),
        ("draw_calls", 3.0),
        ("live_events", 4.0),
        ("crowd_agents", 5.0),
        ("player_x_millipx", 6.0),
        ("player_y_millipx", 7.0),
        ("day", 8.0),
        ("readout_on", 9.0),
        ("graph_on", 10.0),
        ("telemetry_on", 11.0),
    ];
    assert_eq!(got, want);
}

#[test]
fn a_pause_before_the_first_sample_starts_the_warm_up_again() {
    let mut trace = Trace::new(2);
    trace.presented(0, true, sample(1));
    trace.presented(10, false, sample(2));
    trace.presented(WARMUP, true, sample(3));
    assert!(trace.rows.is_empty());
}

#[test]
fn the_percentiles_are_of_the_intervals_in_order_and_each_budget_is_its_own() {
    let mut trace = Trace::new(64);
    trace.presented(0, true, sample(0));
    let mut now = WARMUP;
    // The longest first, then eighteen of 10 ms and one of 20 ms: between a 60 Hz and a 30 Hz budget.
    for ms in [
        0, 50, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 20,
    ] {
        now += ms * 1000;
        trace.presented(now, true, sample(ms));
    }
    let file = Json::parse(&trace.report(120.0, &[])).expect("a file");
    let summary = file.get("summary").expect("a summary");
    let figure = |name: &str| summary.get(name).and_then(Json::as_f64).expect("a number");
    assert_eq!(figure("intervals"), 19.0);
    assert_eq!(
        (figure("p50_ms"), figure("p95_ms"), figure("max_ms")),
        (10.0, 50.0, 50.0)
    );
    assert_eq!(
        (figure("over_60hz_budget"), figure("over_30hz_budget")),
        (2.0, 1.0)
    );
    assert_eq!(figure("over_refresh_budget"), 19.0);
    assert!((figure("refresh_budget_ms") - 1000.0 / 120.0).abs() < 1e-9);
}
