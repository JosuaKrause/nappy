use super::*;
use crate::fixtures::tests::{answers, same};

#[test]
fn a_light_changes_after_two_to_six_minutes_and_is_counted_from_the_days_change() {
    let turns = LightTurns::new(3);
    let first = Random::new(3).randf_range(0.0, LONGEST_WAIT);
    assert!(!turns.is_changed(false, first - 0.001));
    assert!(
        turns.is_changed(false, first),
        "the change counts from its moment on"
    );
    assert!(
        !turns.is_changed(true, first),
        "the day's light changed over: counted anew"
    );
    assert!(!turns.is_changed(true, first + LEAST_WAIT - 1.0));
    assert!(turns.is_changed(true, first + LONGEST_WAIT));
}

#[test]
fn a_light_answers_as_the_old_games_did() {
    let mut ours = Vec::new();
    let theirs = answers("lights.txt");
    for line in &theirs {
        let mut words = line.split(' ').skip(1);
        let seed: i64 = words.next().expect("a seed").parse().expect("a number");
        words.next();
        let turns = LightTurns::new(seed);
        let asked: Vec<&str> = words.collect();
        let said: String = asked
            .iter()
            .map(|ask| {
                let (by_the_day, hex) = ask.split_once(',').expect("two parts");
                let mut bytes = [0; 8];
                for (at, byte) in bytes.iter_mut().enumerate() {
                    let two = &hex[2 * at..2 * at + 2];
                    *byte = u8::from_str_radix(two, 16).expect("hex");
                }
                let seconds = f64::from_le_bytes(bytes);
                if turns.is_changed(by_the_day == "1", seconds) {
                    '1'
                } else {
                    '0'
                }
            })
            .collect();
        ours.push(format!("light {seed} {said} {}", asked.join(" ")));
    }
    assert!(theirs.len() == 60);
    same(&ours, &theirs);
}
