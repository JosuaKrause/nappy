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
