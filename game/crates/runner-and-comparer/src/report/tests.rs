//! What a person reads, over two whole walks of the toy.

use crate::bounds::Bounds;
use crate::compare::{Asked, compare};
use crate::groups::{GROUPS, place_of};
use crate::toy::{SMALL, Said, Toy, read, recorded, steps};
use ports::fingerprint::Value::{F32, F64};
use std::ops::RangeInclusive;

const STEPS: u32 = 12;

fn told(whole: Vec<RangeInclusive<u32>>, bounds: &str, change: impl Fn(u32, &mut Said)) -> String {
    let old = recorded(Toy::new(SMALL), STEPS, whole.clone());
    let new = recorded(Toy::new(SMALL).changed_by(change), STEPS, whole);
    let mut left = read("old", &old).expect("a head");
    let mut right = read("new", &new).expect("a head");
    let asked = Asked {
        bounds: Bounds::read(bounds).expect("a list"),
        before: 1,
        groups: (0..GROUPS.len()).collect(),
    };
    compare(&mut left, &mut right, &asked)
        .expect("both are sound")
        .to_string()
}

fn assert_says(told: &str, all: &[&str]) {
    for one in all {
        assert!(told.contains(one), "{one:?} is not in\n{told}");
    }
}

#[test]
fn what_is_the_same_says_over_what() {
    let told = told(vec![], "", |_, _| {});
    assert_says(
        &told,
        &["The same in all 12 steps: given, her, ", ", answers."],
    );
    assert_eq!(told.lines().count(), 1);
}

#[test]
fn a_changed_number_is_told_with_its_bits_and_how_far_it_is_off() {
    let told = told(steps(1, STEPS), "", |step, said| {
        if step >= 8 {
            said.of("events")[1][3] = F32(f32::from_bits(1));
            said.of("events")[1][8] = F64(-0.5);
            said.of("events")[1][9] = F64(1.0);
        }
    });
    assert_says(
        &told,
        &[
            "The first difference is in step 8, in \"events\": the left has 2 there and the right 2.",
            "events[1]\n",
            "facing.x: left 0 (00000000), right 0.000000000000000000000000000000000000000000001 (00000001), ",
            " apart, 1 of the last digit",
            "intensity: left 0.5 (3fe0000000000000), right -0.5 (bfe0000000000000), 1 apart\n",
            "gives her: left 0 (0000000000000000), right 1 (3ff0000000000000), 1 apart\n",
            "step 7, both: row \"cyclist\", place.x 1, ",
            "\"events\": 5 of 12 steps differ, the first is 8",
            "    intensity: 5 values with other bits, at most 1 apart, in step 8",
        ],
    );
    assert!(
        !told.contains("walkers"),
        "what is the same is not told of:\n{told}"
    );
}

#[test]
fn a_fingerprint_says_which_steps_to_write_whole() {
    let told = told(vec![], "", |step, said| {
        if step == 8 {
            said.of("walkers")[1][3] = F32(1.0);
        }
    });
    assert_says(
        &told,
        &[
            "in step 8, in \"walkers\"",
            "--whole 5-10",
            "; 1 by the fingerprint alone",
        ],
    );
}

#[test]
fn the_steps_to_write_whole_never_begin_before_the_first() {
    let told = told(vec![], "", |step, said| {
        if step == 1 {
            said.of("walkers")[1][3] = F32(1.0);
        }
    });
    assert_says(&told, &["--whole 0-3"]);
}

#[test]
fn a_missing_an_extra_and_a_moved_thing_are_named_as_such() {
    let missing = told(steps(1, STEPS), "", |step, said| {
        if step == 8 {
            said.of("events").remove(0);
        }
    });
    assert_says(
        &missing,
        &[
            "the left has 2 there and the right 1",
            "events[0] of the left is missing in the right:\n    row \"pigeon_flock\"",
        ],
    );
    assert_says(&missing, &["; 1 of them have not as many things"]);
    let extra = told(steps(1, STEPS), "", |step, said| {
        if step == 8 {
            let one = said.of("cars")[0].clone();
            said.of("cars").insert(0, one);
        }
    });
    assert_says(&extra, &["of the right is extra, the left lacks it:"]);
    let moved = told(steps(1, STEPS), "", |step, said| {
        if step == 8 {
            said.of("cars").swap(0, 1);
        }
    });
    assert_says(
        &moved,
        &["cars[0] of the left stands in the right as cars[1], in another order"],
    );
}

#[test]
fn what_a_bound_let_pass_is_told_beside_that_it_is_the_same() {
    let told = told(vec![], "her\tplace.x\t2\n", |step, said| {
        if let (8, F32(x)) = (step, said.of("her")[0][0]) {
            said.of("her")[0][0] = F32(x + 1.0);
        }
    });
    assert_says(
        &told,
        &[
            "The same in all 12",
            "\"her\": 0 of 12 steps differ\n",
            "place.x: 1 values with other bits, at most 1 apart, in step 8",
        ],
    );
}

#[test]
fn the_other_groups_of_the_step_and_how_many_more_there_are_are_told() {
    let told = told(steps(1, STEPS), "", |step, said| {
        if step == 8 {
            let one = said.of("walkers")[0].clone();
            said.of("walkers").extend(vec![one; 10]);
            said.of("day")[0][1] = F64(0.0);
            said.of("baby")[0][1] = F64(0.0);
        }
    });
    assert_says(
        &told,
        &[
            "in \"baby\"",
            "In this step differ too: day, walkers.",
            "step 7, both: excitement",
        ],
    );
    assert_eq!(place_of("baby") + 1, place_of("day"));
}

#[test]
fn what_is_too_much_to_tell_is_counted() {
    let told = told(steps(1, STEPS), "", |step, said| {
        if step == 8 {
            let one = said.of("walkers")[0].clone();
            said.of("walkers").extend(vec![one; 10]);
        }
    });
    assert_says(&told, &["  and 2 more of them\n"]);
}

#[test]
fn the_walk_that_ends_first_is_named() {
    let long = recorded(Toy::new(SMALL), STEPS, vec![]);
    let short = recorded(Toy::new(SMALL).ends_at(9), STEPS, vec![]);
    let asked = Asked {
        bounds: Bounds::default(),
        before: 1,
        groups: vec![0],
    };
    for (left, right, says) in [
        (
            &long,
            &short,
            "The right ends after step 9, and the left goes on for 3 more.",
        ),
        (
            &short,
            &long,
            "The left ends after step 9, and the right goes on for 3 more.",
        ),
    ] {
        let mut left = read("old", left).expect("a head");
        let mut right = read("new", right).expect("a head");
        let report = compare(&mut left, &mut right, &asked).expect("both are sound");
        assert_eq!(report.to_string(), format!("{says}\n"));
    }
}
