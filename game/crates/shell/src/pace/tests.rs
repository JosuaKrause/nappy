use super::*;

/// The turns of a device that gives a picture every `between` milliseconds, the first one left out.
fn turns(between: f64, count: u32) -> Vec<Turn> {
    let mut pace = Pace::default();
    pace.turn(5000.0);
    let turns = (1..=count).map(|picture| pace.turn(5000.0 + between * f64::from(picture)));
    turns.collect()
}

fn steps(turns: &[Turn]) -> u32 {
    turns.iter().map(|turn| turn.steps).sum()
}

#[test]
fn a_second_has_thirty_steps_whatever_the_picture_rate() {
    for rate in [20.0, 30.0, 50.0, 60.0, 90.0, 120.0] {
        let second = turns(1000.0 / rate, rate as u32);
        assert_eq!(steps(&second), 30, "{rate} pictures a second");
        assert!(second.iter().all(|turn| turn.lost == 0.0));
        let seconds: f64 = second.iter().map(|turn| turn.seconds).sum();
        assert!((seconds - 1.0).abs() < 1.0e-9);
    }
}

#[test]
fn the_first_picture_has_nothing_to_catch_up_on() {
    let first = Pace::default().turn(9000.0);
    assert_eq!(first, Turn::default());
}

#[test]
fn between_two_steps_a_picture_shows_how_far_it_is() {
    let seen: Vec<f64> = turns(STEP_MS / 4.0, 5)
        .iter()
        .map(|turn| turn.into)
        .collect();
    for (into, should) in seen.iter().zip([0.25, 0.5, 0.75, 0.0, 0.25]) {
        assert!((into - should).abs() < 1.0e-6, "{seen:?}");
    }
}

#[test]
fn a_phone_that_falls_behind_slows_the_world_and_never_jumps() {
    let slow = turns(100.0, 20);
    assert!(
        slow.iter().all(|turn| turn.steps == 2),
        "never more than two"
    );
    let (went, lost) = slow.iter().fold((0.0, 0.0), |(went, lost), turn| {
        (went + turn.seconds, lost + turn.lost)
    });
    assert!(
        (went - 40.0 / 30.0).abs() < 0.04,
        "the world counts its own steps: {went}"
    );
    assert!((went + lost - 2.0).abs() < 1.0e-9);
}

#[test]
fn a_second_of_nothing_is_two_steps_and_not_thirty() {
    let mut pace = Pace::default();
    pace.turn(0.0);
    let after = pace.turn(1000.0);
    assert_eq!(after.steps, 2);
    let next = pace.turn(1000.0 + STEP_MS);
    assert_eq!(next.steps, 1, "and nothing is owed after it");
}

#[test]
fn a_page_that_was_hidden_goes_on_where_it_was() {
    let mut pace = Pace::default();
    pace.turn(0.0);
    let before = pace.turn(STEP_MS / 2.0);
    pace.rest();
    let after = pace.turn(3_600_000.0);
    assert_eq!((after.steps, after.seconds, after.lost), (0, 0.0, 0.0));
    assert_eq!(after.into, before.into);
}

#[test]
fn a_clock_that_goes_back_or_says_nothing_stands() {
    let mut pace = Pace::default();
    pace.turn(1000.0);
    assert_eq!(pace.turn(900.0).steps, 0);
    assert_eq!(pace.turn(f64::NAN).steps, 0);
    assert_eq!(pace.turn(900.0 + STEP_MS).steps, 1);
}
