//! The rules of the rounds at a van, on made-up vans and the clock walked in small steps.

use super::*;

/// Each step a crew goes through on its clock, as it begins: the word and when.
fn steps_of(mut crew: VanCrew, seconds: f64) -> Vec<(String, f64)> {
    let mut seen = vec![(crew.step().to_owned(), 0.0)];
    let mut begun = crew.begun();
    let mut now = 0.0;
    while now < seconds {
        now += 0.01;
        crew.go_on_to(now);
        if crew.begun() != begun {
            begun = crew.begun();
            seen.push((crew.step().to_owned(), now));
        }
    }
    seen
}

fn seller() -> VanCrew {
    VanCrew::new(true, 11, Vec::new())
}

fn words(steps: &[(String, f64)]) -> Vec<&str> {
    steps.iter().map(|step| step.0.as_str()).collect()
}

#[test]
fn the_seller_stands_blinks_hands_out_and_digs_into_his_chest_in_a_round() {
    let steps = steps_of(seller(), 20.0);
    let words = words(&steps);
    let start = [
        "still",
        "blink",
        "still",
        "looks",
        "still",
        "blink",
        "still",
        "holds_out",
        "still",
        "puts_away",
        "digs_near",
        "digs_far",
    ];
    assert_eq!(words[..start.len()], start);
    let lifts = words.iter().position(|word| *word == "lifts").unwrap_or(0);
    assert_eq!(words[lifts + 1], "fills");
    let digs = words[..lifts].iter().filter(|w| **w == "digs_near").count();
    assert!((2..=3).contains(&digs), "{digs}");
    // The round begins again after he fills.
    assert_eq!(words[lifts + 2], "still");
}

#[test]
fn each_step_is_held_within_its_own_seconds() {
    let steps = steps_of(VanCrew::new(false, 5, Vec::new()), 40.0);
    for pair in steps.windows(2) {
        let (word, held) = (pair[0].0.as_str(), pair[1].1 - pair[0].1);
        let (least, most) = match word {
            "up_01" | "up_03" | "up_05" | "up_07" | "up_09" | "up_11" => (0.12, 0.12),
            "up_00" | "up_02" | "up_04" | "up_06" | "up_08" | "up_10" | "up_12" => (0.26, 0.36),
            "" => (3.5, 6.0),
            "top" => (0.5, 1.1),
            "lays" => (0.34, 0.44),
            _ => continue,
        };
        assert!(
            held > least - 0.02 && held < most + 0.02,
            "{word} held {held}"
        );
    }
}

#[test]
fn the_man_climbs_up_looks_both_ways_climbs_down_and_stays_below() {
    let steps = steps_of(VanCrew::new(false, 5, Vec::new()), 30.0);
    let words = words(&steps);
    assert_eq!(words[..3], ["up_00", "up_01", "up_02"]);
    let top = words.iter().position(|word| *word == "top").unwrap_or(0);
    let (first, second) = (words[top + 1], words[top + 3]);
    assert!(
        [first, second] == ["looks_left", "looks_right"]
            || [first, second] == ["looks_right", "looks_left"]
    );
    let below = words.iter().position(|word| word.is_empty()).unwrap_or(0);
    assert_eq!(words[below - 1], "up_00");
    assert_eq!(words[below + 1], "up_00");
}

#[test]
fn the_round_is_the_same_whenever_it_is_asked_and_begins_again_when_the_clock_goes_back() {
    let mut walked = seller();
    for step in 1..=900 {
        walked.go_on_to(f64::from(step) * 0.01);
    }
    let mut jumped = seller();
    jumped.go_on_to(9.0);
    assert_eq!(walked, jumped);
    jumped.go_on_to(0.0);
    assert_eq!(jumped.begun(), 1);
    assert_eq!(jumped, seller());
}

#[test]
fn a_set_round_begins_at_one_of_its_beats_and_goes_round_from_its_first() {
    let beats: Vec<Beat> = ["a", "b", "c"]
        .iter()
        .map(|word| Beat::new((*word).to_owned(), 1.0, 1.0))
        .collect();
    let steps = steps_of(VanCrew::new(false, 2, beats), 6.0);
    let words = words(&steps);
    let first = ["a", "b", "c"]
        .iter()
        .position(|word| *word == words[0])
        .expect("a beat of the round");
    let round = ["a", "b", "c", "a", "b", "c", "a", "b", "c"];
    assert_eq!(words[..], round[first..first + words.len()]);
}
