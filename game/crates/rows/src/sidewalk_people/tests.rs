//! Who sits at the tables and stands behind the stall. Carries over `tests/test_sidewalk_people.gd`; that their pictures
//! are on their sheet is the bake's to hold.

use super::*;

fn places() -> Vec<Vec<PlacePerson>> {
    let mut places = vec![
        at_the_tables_across(),
        at_the_tables_on_the_left(),
        at_the_tables_on_the_right(),
    ];
    places.extend(["west", "east", "north", "south"].map(behind_the_stall));
    places
}

/// What somebody shows at each step of a round.
fn round(one: &PlacePerson) -> Vec<String> {
    let steps = (one.round_seconds() / STEP).round() as i64;
    (0..steps)
        .map(|step| one.picture((step as f64 + 0.5) * STEP))
        .collect()
}

#[test]
fn every_picture_of_theirs_shows_in_a_round() {
    for people in places() {
        assert!(!people.is_empty());
        for one in &people {
            let shown = round(one);
            for picture in one.pictures() {
                assert!(shown.contains(&picture), "{picture}");
            }
        }
    }
}

#[test]
fn one_redraw_a_step_serves_everybody_at_a_place() {
    for people in places() {
        for one in &people {
            assert_eq!(one.round_seconds(), people[0].round_seconds());
            assert_eq!(one.step_at(3.05), people[0].step_at(3.05));
        }
    }
}

#[test]
fn no_two_at_the_tables_move_in_step() {
    for people in &places()[..3] {
        let mut rounds: Vec<Vec<String>> = Vec::new();
        for one in people {
            let numbers: Vec<String> = round(one)
                .iter()
                .map(|picture| picture.rsplit('_').next().unwrap_or_default().to_owned())
                .collect();
            assert!(!rounds.contains(&numbers), "{}", one.picture(0.0));
            rounds.push(numbers);
        }
    }
}
