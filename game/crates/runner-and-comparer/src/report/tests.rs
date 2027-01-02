//! What a person reads, over two whole walks of the toy.

use crate::bounds::Bounds;
use crate::compare::{Asked, compare};
use crate::groups::{GROUPS, place_of};
use crate::head::MovedBy;
use crate::toy::{Answer, SMALL, Said, Toy, read, recorded, steps};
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
        left_out: Vec::new(),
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
    assert!(
        told.starts_with("The same in all 12 steps.\nCompared, of the 12 steps the walk has:\n"),
        "{told}"
    );
    assert_says(
        &told,
        &[
            "\n  \"walkers\": 48 things in 12 steps\n",
            "\n  \"answers\": 36 questions both asked in 12 steps\n",
            "\n    what is in view: 12 by both in 12 steps, 0 by the left alone, 0 by the right alone\n",
            "\n    may it go on this way: nobody asked (may be so in all steps: no event comes to a corner)\n",
        ],
    );
    for group in &GROUPS {
        assert_says(&told, &[&format!("\n  {:?}: ", group.name)]);
    }
}

#[test]
fn a_seam_is_said_to_be_asked_from_the_first_question_on() {
    let of = || {
        let asks_once = |step: u32, said: &mut Said| {
            if step == 5 {
                said.answers()
                    .push(Answer::of("give_up_the_walker", &[0.0]));
            }
        };
        recorded(Toy::new(SMALL).changed_by(asks_once), STEPS, vec![])
    };
    let told = of_two(&of(), &of(), (0..GROUPS.len()).collect());
    assert_says(&told, &["the crowd's seams: 1 by both in 1 steps, 0 by"]);
}

/// A walk may leave them empty, and then what that says of it is told: whoever knows the walk sees that it is wrong.
#[test]
fn what_a_walk_left_empty_is_told_with_what_it_says() {
    let quiet = |_: u32, said: &mut Said| said.of("warnings").clear();
    let of = || recorded(Toy::new(SMALL).changed_by(quiet), STEPS, vec![]);
    let told = of_two(&of(), &of(), (0..GROUPS.len()).collect());
    assert_says(
        &told,
        &[
            "The same in all 12 steps.",
            "\"warnings\": 0 things in 0 steps (may be empty in all steps: nothing is announced at the picture's edge)\n",
        ],
    );
}

fn of_two(left: &[u8], right: &[u8], groups: Vec<usize>) -> String {
    let mut left = read("old", left).expect("a head");
    let mut right = read("new", right).expect("a head");
    let asked = Asked {
        bounds: Bounds::default(),
        before: 1,
        groups,
        left_out: vec!["cyclist".to_string()],
    };
    compare(&mut left, &mut right, &asked)
        .expect("both are sound")
        .to_string()
}

#[test]
fn what_was_not_compared_is_named_and_nothing_is_said_to_be_the_same() {
    let everything = || (0..GROUPS.len()).collect::<Vec<_>>();
    let changed =
        |change: fn(u32, &mut Said)| recorded(Toy::new(SMALL).changed_by(change), STEPS, vec![]);
    let cut = recorded(Toy::new(SMALL).ends_at(9), STEPS, vec![]);
    let sound = recorded(Toy::new(SMALL), STEPS, vec![]);
    let no_her = changed(|step, said| {
        if step > 3 {
            said.of("her").clear();
        }
    });
    let none_told = changed(|_, said| said.of("told").clear());
    let asks_nothing = changed(|_, said| said.answers().clear());
    for (left, right, why) in [
        (
            &cut,
            &cut,
            "the walk has 12 steps, and both files end after step 9.",
        ),
        (
            &no_her,
            &no_her,
            "\"her\" is empty in both in 9 steps from step 4 on, and has to have something there.",
        ),
        (
            &none_told,
            &none_told,
            "\"told\" is empty in both in every step, and this walk has something of it.",
        ),
        (
            &asks_nothing,
            &asks_nothing,
            "the live events, a seam where neither game asked anything in 12 steps from step 1 on, and somebody has to.",
        ),
        (
            &sound,
            &asks_nothing,
            "what is in view, a seam where the games asked in 12 steps from step 1 on and no question was asked by both.",
        ),
    ] {
        let told = of_two(left, right, everything());
        assert!(told.starts_with("Not proven: "), "{told}");
        assert_says(&told, &[&format!("\n  Not compared: {why}\n")]);
        assert!(!told.contains("The same"), "{told}");
    }
}

#[test]
fn what_only_one_game_asked_is_named() {
    let asks_more = |step: u32, said: &mut Said| {
        if step >= 5 {
            let mut one = Answer::of("share_seen", &[1.0]);
            one.which = 77;
            said.answers().push(one);
        }
    };
    let prints = told(vec![], "", asks_more);
    assert_says(
        &prints,
        &[
            "The same in all 12 steps.",
            "what is in view: 12 by both in 12 steps, 0 by the left alone, 8 by the right alone",
            "is no difference and was compared with nothing. The first is in step 5.",
            "--whole 5-5\n",
        ],
    );
    assert_says(
        &told(steps(6, 6), "", asks_more),
        &[
            "step 6, the right alone: seam 3, asked in \"Events\", asker \"\", which asker 77, asked \"share_seen\", ",
        ],
    );
    let old = recorded(Toy::new(SMALL).changed_by(asks_more), STEPS, steps(6, 6));
    let new = recorded(Toy::new(SMALL), STEPS, steps(6, 6));
    assert_says(
        &of_two(&old, &new, (0..GROUPS.len()).collect()),
        &["step 6, the left alone: seam 3"],
    );
}

/// The answer covers what both asked. What one alone asked is named under it, seam by seam, and a seam with more of
/// that than of what both asked is for a person to read. Both ask one question there in every step of the toy's.
#[test]
fn the_answer_names_what_one_game_alone_asked_at_each_seam() {
    // So many more in the first step, at what is in view, and one more at the way-finder.
    let asking = |more: u32| {
        move |step: u32, said: &mut Said| {
            if step == 1 {
                for which in 0..more {
                    let mut one = Answer::of("share_seen", &[1.0]);
                    one.which = 100 + which;
                    said.answers().push(one);
                }
                said.answers()
                    .push(Answer::of("tiles_straight_from", &[1.0]));
            }
        }
    };
    let in_view = |alone: u32| {
        format!(
            "\n  Not in that answer, at what is in view: questions asked by one game alone {alone}, by both 12."
        )
    };
    let proves_little = " So it proves little there: a person reads them before a part is called the old game's equal.";
    let way_finder = "\n  Not in that answer, at the way-finder: questions asked by one game alone 1, by both 12.\n";
    for (more, tail) in [(12, "\n".to_string()), (13, format!("{proves_little}\n"))] {
        let same = told(vec![], "", asking(more));
        assert!(same.starts_with("The same in all 12 steps.\n"), "{same}");
        assert_says(&same, &[way_finder, &(in_view(more) + &tail)]);
    }
    // Both games' own count, each alone.
    let one = recorded(Toy::new(SMALL).changed_by(asking(7)), STEPS, vec![]);
    let two = recorded(Toy::new(SMALL).changed_by(asking(0)), STEPS, vec![]);
    let groups = || (0..GROUPS.len()).collect::<Vec<_>>();
    for (left, right) in [(&one, &two), (&two, &one)] {
        assert_says(&of_two(left, right, groups()), &[&in_view(7)]);
    }
    // Under "not proven" too, and not under a difference.
    let cut = |more| {
        recorded(
            Toy::new(SMALL).changed_by(asking(more)).ends_at(9),
            STEPS,
            vec![],
        )
    };
    let cut = of_two(&cut(13), &cut(0), groups());
    assert!(cut.starts_with("Not proven: "), "{cut}");
    let of_nine = "at what is in view: questions asked by one game alone 13, by both 9.";
    assert_says(&cut, &[of_nine]);
    let differs = told(vec![], "", |step, said| {
        asking(13)(step, said);
        if step == 9 {
            said.of("walkers")[0][0] = F32(9.0);
        }
    });
    assert!(!differs.contains("Not in that answer"), "{differs}");
}

#[test]
fn what_was_left_out_or_given_is_said_too() {
    let mut old = recorded(Toy::new(SMALL), STEPS, vec![]);
    let told = of_two(&old, &old, vec![place_of("her"), place_of("day")]);
    assert_says(
        &told,
        &["Left out, as asked for: given, camera, baby, orders to her, "],
    );
    assert!(!told.contains("proves nothing"), "she walked: {told}");
    let mut new = Vec::new();
    let mut walk = read("old", &old).expect("a head");
    let mut toy = Toy::new(SMALL);
    crate::play(&mut walk, &mut toy, MovedBy::Places, vec![], &mut new).expect("it is played");
    for _ in 0..2 {
        let told = of_two(&old, &new, (0..GROUPS.len()).collect());
        assert_says(
            &told,
            &["were put where a recording has them", "proves nothing"],
        );
        std::mem::swap(&mut old, &mut new);
    }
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
            "\"events\": 24 things in 12 steps; 5 of 12 steps differ, the first is 8\n",
            "    intensity: 5 values with other bits, at most 1 apart, in step 8",
        ],
    );
    assert!(!told.contains("The same"), "{told}");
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
            "The same within the bounds, in all 12 steps.",
            "\"her\": 12 things in 12 steps\n",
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
        let told = of_two(left, right, vec![0]);
        assert!(told.starts_with(&format!("{says}\nCompared, ")), "{told}");
    }
}
