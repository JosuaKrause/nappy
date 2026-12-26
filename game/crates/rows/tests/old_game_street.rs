//! `rows` beside the old game's own answers about what stands and burns in the street.
//!
//! `street_answers.txt` holds what the old game said, one question and one answer a line;
//! `game/recordings/rows/street.sh` asks it again. Each test here asks the new game the same questions in the same
//! words and lays the answers beside the old ones, naming every difference.

#[path = "old_game_street/answers.rs"]
mod answers;
#[path = "old_game_street/asking.rs"]
mod asking;

use answers::Answers;

#[test]
#[ignore = "needs the people of the sidewalk, sidewalk_people's body"]
fn sidewalk_filling() {
    let mut told = Answers::default();
    asking::sidewalk_filling(&mut told);
    told.hold("sidewalk", |_| true);
}

#[test]
fn street_filling() {
    let mut told = Answers::default();
    asking::street_filling(&mut told);
    told.hold("street", |_| true);
}

#[test]
fn street_loop() {
    let mut told = Answers::default();
    asking::street_loop(&mut told);
    told.hold("loop", |_| true);
}

#[test]
fn barrier_kit() {
    let mut told = Answers::default();
    asking::barrier_kit(&mut told);
    told.hold("barrier", |_| true);
}

#[test]
fn vehicle_kit() {
    let mut told = Answers::default();
    asking::vehicle_kit(&mut told);
    told.hold("vehicle", |question| !question.contains("wheels"));
}

#[test]
#[ignore = "needs the picture of a turning wheel, base::rolling_wheels's body"]
fn vehicle_wheels() {
    let mut told = Answers::default();
    asking::vehicle_wheels(&mut told);
    told.hold("vehicle", |question| question.contains("wheels"));
}

#[test]
fn car_crash() {
    let mut told = Answers::default();
    asking::car_crash(&mut told);
    told.hold("crash", |question| !is_of_a_piece(question));
}

#[test]
#[ignore = "needs the ground a piece covers, base::ground_shape's bodies"]
fn car_crash_pieces() {
    let mut told = Answers::default();
    asking::car_crash_pieces(&mut told);
    told.hold("crash", is_of_a_piece);
}

fn is_of_a_piece(question: &str) -> bool {
    question.starts_with("crash cars") || question.starts_with("crash people")
}

#[test]
fn crane_load() {
    let mut told = Answers::default();
    asking::crane_load(&mut told);
    told.hold("crane", |_| true);
}

#[test]
fn kit_fire() {
    let mut told = Answers::default();
    asking::kit_fire(&mut told);
    told.hold("fire", |_| true);
}

#[test]
fn trash_kit() {
    let mut told = Answers::default();
    asking::trash_kit(&mut told);
    told.hold("trash", |question| !question.starts_with("trash is_out_on"));
}

#[test]
#[ignore = "needs how far the city has fallen apart, base::tuning::degradation_for's body"]
fn trash_by_day() {
    let mut told = Answers::default();
    asking::trash_by_day(&mut told);
    told.hold("trash", |question| question.starts_with("trash is_out_on"));
}

#[test]
fn site_crew() {
    let mut told = Answers::default();
    asking::site_crew(&mut told);
    told.hold("crew", |_| true);
}
