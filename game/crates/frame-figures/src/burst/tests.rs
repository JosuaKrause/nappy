use super::*;

fn texts(trace: &mut RunTrace) -> Vec<String> {
    trace.take().into_iter().map(|note| note.text).collect()
}

fn parsed(manifest: Manifest) -> Json {
    Json::parse(&manifest.text).expect("a manifest")
}

#[test]
fn twelve_a_second_for_three_seconds_under_names_of_their_own() {
    let mut bursts = Bursts::default();
    let mut trace = RunTrace::new();
    assert!(!bursts.start(0, false, "x", &mut trace));
    assert!(bursts.start(100, true, "(1,2)", &mut trace));
    assert!(!bursts.start(200, true, "x", &mut trace));
    let first = bursts.picture(100, &mut trace).0.expect("due at once");
    assert_eq!(first, "asked/burst-100-001/frame-0001.png");
    assert_eq!(bursts.picture(100 + 83_000, &mut trace), (None, None));
    let second = bursts.picture(100 + 83_334, &mut trace).0;
    assert_eq!(
        second.as_deref(),
        Some("asked/burst-100-001/frame-0002.png")
    );
    let (name, manifest) = bursts.picture(100 + 3_000_000, &mut trace);
    assert_eq!(name, None);
    let manifest = manifest.expect("ended");
    assert_eq!(manifest.name, "asked/burst-100-001/burst.json");
    let file = parsed(manifest);
    assert_eq!(file.get("status").and_then(Json::as_str), Some("complete"));
    assert_eq!(file.get("reason").and_then(Json::as_str), Some("duration"));
    let frames = file.get("frames").and_then(Json::as_list).expect("frames");
    assert_eq!(frames.len(), 2);
    assert_eq!(
        texts(&mut trace),
        [
            "burst refused: no drawable viewport",
            "burst started: (1,2) | asked/burst-100-001",
            "burst refused: another burst is active",
            "burst complete: 2 frames | duration",
        ]
    );
    assert!(bursts.start(100, true, "x", &mut trace));
    let again = bursts.picture(100, &mut trace).0.expect("due");
    assert_eq!(again, "asked/burst-100-002/frame-0001.png");
}

#[test]
fn it_takes_36_frames_at_most_and_a_cut_one_says_why() {
    let mut bursts = Bursts::default();
    let mut trace = RunTrace::new();
    bursts.start(0, true, "x", &mut trace);
    // A clock that stands just short of the time's end lets every frame be due at once, and no more than those.
    for _ in 0..36 {
        assert!(bursts.picture(2_999_999, &mut trace).0.is_some());
    }
    assert_eq!(bursts.picture(2_999_999, &mut trace), (None, None));
    let ended = bursts.picture(3_000_000, &mut trace).1.expect("its time");
    assert_eq!(
        parsed(ended).get("reason").and_then(Json::as_str),
        Some("duration")
    );
    bursts.start(0, true, "x", &mut trace);
    bursts.picture(0, &mut trace);
    let cut = bursts.cancel(1, "day ended", &mut trace).expect("cut");
    assert_eq!(
        parsed(cut).get("status").and_then(Json::as_str),
        Some("cancelled")
    );
    assert_eq!(bursts.cancel(2, "day ended", &mut trace), None);
    bursts.start(0, true, "x", &mut trace);
    let empty = bursts.picture(3_000_000, &mut trace).1.expect("late");
    assert_eq!(
        parsed(empty).get("reason").and_then(Json::as_str),
        Some("no frames captured before deadline")
    );
}

#[test]
fn a_days_shots_are_six_three_seconds_apart_and_no_name_comes_twice() {
    let mut shots = Shots::default();
    assert!(shots.allows(0.0));
    shots.take(10.0);
    assert!(!shots.allows(12.9));
    assert!(shots.allows(13.0));
    for _ in 0..5 {
        shots.take_asked();
    }
    assert!(!shots.allows(100.0));
    assert_eq!(
        shots.next_name("asked", "-attempt2"),
        "001-attempt2-asked.png"
    );
    shots.restart_schedule();
    assert!(shots.allows(0.0));
    assert_eq!(shots.next_name("loss", ""), "002-loss.png");
    shots.restart_names();
    assert_eq!(shots.next_name("loss", ""), "001-loss.png");
}

#[test]
fn a_pictures_context_says_her_tile_her_meters_and_the_screen() {
    let said = capture_context(Cell::new(3, -4), Some((12.5, 80.4)), "paused");
    assert_eq!(said, "(3,-4) | exc 13, sleep 80 | paused");
    let said = capture_context(Cell::ZERO, None, "");
    assert_eq!(said, "(0,0) | no baby yet | playing");
}

#[test]
fn a_manifest_says_when_each_frame_was_taken_and_what_stood_on_the_screen() {
    let mut bursts = Bursts::default();
    let mut trace = RunTrace::new();
    bursts.start(1_000_000, true, "(3,4) | playing", &mut trace);
    bursts.picture(1_000_000, &mut trace);
    bursts.picture(1_250_000, &mut trace);
    let file = parsed(
        bursts
            .cancel(2_000_000, "day ended", &mut trace)
            .expect("cut"),
    );
    let figure = |of: &Json, name: &str| of.get(name).and_then(Json::as_f64).expect("a number");
    assert_eq!(figure(&file, "schema_version"), 1.0);
    assert_eq!(figure(&file, "target_fps"), 12.0);
    assert_eq!(figure(&file, "duration_seconds"), 1.0);
    let context = file.get("context").and_then(Json::as_str);
    assert_eq!(context, Some("(3,4) | playing"));
    let frames = file.get("frames").and_then(Json::as_list).expect("frames");
    assert_eq!(figure(&frames[1], "elapsed_seconds"), 0.25);
}

/// A second request while one runs is refused before it can take anything of the first: its context, its frames and
/// its clock stay.
#[test]
fn a_refused_request_leaves_the_running_sequence_whole() {
    let mut bursts = Bursts::default();
    let mut trace = RunTrace::new();
    bursts.start(1_000_000, true, "first", &mut trace);
    bursts.picture(1_000_000, &mut trace);
    assert!(!bursts.start(2_000_000, true, "second", &mut trace));
    let ended = bursts.picture(4_000_000, &mut trace).1.expect("its time");
    let file = parsed(ended);
    let context = file.get("context").and_then(Json::as_str);
    assert_eq!(context, Some("first"));
    let frames = file.get("frames").and_then(Json::as_list).expect("frames");
    assert_eq!(frames.len(), 1);
}

/// A sequence cut short keeps the pictures it has and says why, and nothing of it is left over in the next one, which is
/// timed from its own start.
#[test]
fn a_cut_sequence_says_why_and_the_next_is_timed_from_its_own_start() {
    let mut bursts = Bursts::default();
    let mut trace = RunTrace::new();
    bursts.start(0, true, "old", &mut trace);
    bursts.picture(0, &mut trace);
    let cut = bursts
        .cancel(100_000, "day ended", &mut trace)
        .expect("cut");
    assert_eq!(cut.name, "asked/burst-0-001/burst.json");
    let cut = parsed(cut);
    assert_eq!(cut.get("reason").and_then(Json::as_str), Some("day ended"));
    let frames = cut.get("frames").and_then(Json::as_list).expect("frames");
    assert_eq!(frames.len(), 1);
    assert_eq!(
        texts(&mut trace).last().map(String::as_str),
        Some("burst cancelled: 1 frames | day ended")
    );
    bursts.start(2_000_000, true, "newer", &mut trace);
    // 3.5 s after the old one began and 1.5 s after this one did.
    let (name, ended) = bursts.picture(3_500_000, &mut trace);
    assert_eq!(
        name.as_deref(),
        Some("asked/burst-2000000-002/frame-0001.png")
    );
    assert_eq!(ended, None);
    assert!(bursts.is_active());
}
