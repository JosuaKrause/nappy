//! The clock alone, told the time: when one of a park's people blinks, breathes, turns their head and changes how they
//! sit, stand or play. Carries `tests/test_park_person_clock.gd`.

use super::*;

const WATCHED: f64 = 60.0;
const STEP: f64 = 1.0 / 60.0;
const PEOPLE: i64 = 40;
const KINDS: [Pose; 5] = [
    Pose::Sitting,
    Pose::Standing,
    Pose::Child,
    Pose::ChildSwinging,
    Pose::ChildPushing,
];

/// The clock of somebody of `kind`; those at the swings are each in a park of their own.
fn clock(kind: Pose, number: i64) -> Clock {
    let of = |what: &str| base::hash::hash_text(&format!("{what} {number}"));
    Clock::new(kind, of("somebody"), PLAYS[number as usize % 2], of("park"))
}

/// One moment of a clock: when, and how the person is.
type Seen = (f64, &'static str, bool, &'static str);

/// Every change of `clock`, watched a minute, frame by frame.
fn changes(mut clock: Clock) -> Vec<Seen> {
    let mut found = Vec::new();
    for frame in 0..(WATCHED / STEP) as u32 {
        let now = f64::from(frame) * STEP;
        if clock.run_to(now) {
            found.push((now, clock.pose(), clock.breathes_in(), clock.look()));
        }
    }
    found
}

/// How long each stretch lasted over which `of` answered one thing, with what it answered; the first and the last, which
/// are cut off, left out.
fn stretches<T: PartialEq + Copy>(seen: &[Seen], of: impl Fn(&Seen) -> T) -> Vec<(T, f64)> {
    let mut starts: Vec<(T, f64)> = Vec::new();
    for one in seen {
        if starts.last().is_none_or(|(last, _)| *last != of(one)) {
            starts.push((of(one), one.0));
        }
    }
    let lasted = starts.windows(2).map(|two| (two[0].0, two[1].1 - two[0].1));
    lasted.skip(1).collect()
}

/// That every one of `lasted` lies in `[least, most]`, to a frame, and that they come near both ends: within a tenth of
/// the way between them.
fn fill(lasted: &[f64], least: f64, most: f64, what: &str) {
    let low = lasted.iter().copied().fold(f64::INFINITY, f64::min);
    let high = lasted.iter().copied().fold(0.0, f64::max);
    let near = (most - least) * 0.1 + 2.0 * STEP;
    assert!(lasted.len() > 30, "{what}: {} of them", lasted.len());
    assert!(
        low >= least - 2.0 * STEP && low <= least + near,
        "{what}: least {low}"
    );
    assert!(
        high <= most + 2.0 * STEP && high >= most - near,
        "{what}: most {high}"
    );
}

fn everyone(kind: Pose) -> impl Iterator<Item = Vec<Seen>> {
    (0..PEOPLE).map(move |number| changes(clock(kind, number)))
}

#[test]
fn nobody_is_still_for_longer_than_the_longest_wait_between_blinks() {
    for kind in KINDS {
        for seen in everyone(kind) {
            let mut last = 0.0;
            for one in &seen {
                assert!(one.0 - last <= 5.5 + STEP, "{kind:?}: {}", one.0 - last);
                last = one.0;
            }
            assert!(WATCHED - last <= 5.5 + STEP, "{kind:?}");
        }
    }
}

#[test]
fn no_two_of_a_kind_move_in_step() {
    for kind in KINDS {
        let all: Vec<Vec<Seen>> = everyone(kind).take(12).collect();
        let at_the_swings = matches!(kind, Pose::ChildSwinging | Pose::ChildPushing);
        let most = if at_the_swings { 0.5 } else { 0.25 };
        for (one, first) in all.iter().enumerate() {
            for second in all.iter().skip(one + 1) {
                let shared = first.iter().filter(|change| {
                    second.iter().any(|theirs| {
                        (theirs.1, theirs.2, theirs.3) == (change.1, change.2, change.3)
                            && (theirs.0 - change.0).abs() <= 0.05
                    })
                });
                assert!(
                    (shared.count() as f64) < most * first.len() as f64,
                    "{kind:?}"
                );
            }
        }
    }
}

#[test]
fn the_same_roll_is_the_same_clock_however_often_it_is_asked() {
    for kind in KINDS {
        for number in 0..12 {
            let mut often = clock(kind, number);
            for frame in 0..3600 {
                often.run_to(f64::from(frame) * STEP);
                if frame % 300 == 299 {
                    let mut once = clock(kind, number);
                    once.run_to(f64::from(frame) * STEP);
                    assert_eq!(
                        (once.pose(), once.breathes_in(), once.look()),
                        (often.pose(), often.breathes_in(), often.look()),
                        "{kind:?} {number}"
                    );
                    assert!((once.next_change() - often.next_change()).abs() < 1e-9);
                }
            }
        }
    }
}

#[test]
fn run_on_answers_whether_the_person_looks_different_and_nothing_is_due_before_it_is() {
    for kind in KINDS {
        let mut clock = clock(kind, 3);
        for _ in 0..200 {
            let due = clock.next_change();
            let before = (clock.pose(), clock.breathes_in(), clock.look());
            assert!(!clock.run_to(due - 1e-9), "{kind:?}");
            assert_eq!(before, (clock.pose(), clock.breathes_in(), clock.look()));
            assert_eq!(clock.next_change(), due);
            let changed = clock.run_to(due);
            assert_eq!(
                changed,
                before != (clock.pose(), clock.breathes_in(), clock.look())
            );
            assert!(clock.next_change() > due);
        }
    }
}

#[test]
fn eyes_are_shut_a_fraction_of_a_second_and_open_for_seconds() {
    let mut shut = Vec::new();
    let mut open = Vec::new();
    for seen in everyone(Pose::Standing) {
        let looks = stretches(&seen, |one| one.3);
        for (at, &(look, lasted)) in looks.iter().enumerate() {
            if look == EYES_SHUT {
                shut.push(lasted);
            } else if look == AHEAD
                && at > 0
                && looks[at - 1].0 == EYES_SHUT
                && looks.get(at + 1).is_some_and(|next| next.0 == EYES_SHUT)
            {
                open.push(lasted);
            }
        }
    }
    assert!(shut.len() > 100);
    assert!(
        shut.iter()
            .all(|lasted| (lasted - 0.17).abs() <= STEP + 1e-9)
    );
    // From the start of one blink to the next 2.5 to 5.5 s, of which the eyes are shut 0.17.
    fill(&open, 2.5 - 0.17, 5.5 - 0.17, "open");
}

#[test]
fn a_head_turns_to_one_side_and_then_to_the_other_and_holds_it_a_while() {
    let (mut held, mut after, mut between_turns) = (Vec::new(), Vec::new(), Vec::new());
    let mut sides = [0, 0];
    for number in 0..PEOPLE {
        let seen = changes(clock(Pose::Child, number));
        let looks = stretches(&seen, |one| one.3);
        let mut last = "";
        let mut since = 0.0;
        for (at, &(look, lasted)) in looks.iter().enumerate() {
            since += lasted;
            if TURNED.contains(&look) {
                assert_ne!(look, last, "the other side next");
                if !last.is_empty() {
                    between_turns.push(since - lasted);
                }
                since = 0.0;
                last = look;
                sides[usize::from(look == TURNED[1])] += 1;
                held.push(lasted);
            } else if look == AHEAD
                && at > 0
                && TURNED.contains(&looks[at - 1].0)
                && at + 1 < looks.len()
            {
                after.push(lasted);
            }
        }
    }
    assert!(sides[0] > 30 && sides[1] > 30, "{sides:?}");
    fill(&held, 1.2, 2.8, "held");
    // A blink comes 0.6 to 2.5 s after a turn has ended.
    fill(&after, 0.6, 2.5, "after a turn");
    // The next turn is due 4 to 8 s after that blink began, and comes with the next blink that is due.
    let soonest = between_turns.iter().copied().fold(f64::INFINITY, f64::min);
    let latest = between_turns.iter().copied().fold(0.0, f64::max);
    assert!((0.6 + 4.0..0.6 + 4.0 + 2.5).contains(&soonest), "{soonest}");
    assert!(
        (2.5 + 8.0 + 1.0..2.5 + 8.0 + 5.5 + STEP).contains(&latest),
        "{latest}"
    );
}

#[test]
fn who_begins_blinks_and_turns_at_once_or_after_a_while() {
    let (mut blinks, mut turns, mut lefts) = (Vec::new(), Vec::new(), 0);
    for number in 0..300 {
        let clock = clock(Pose::Child, number);
        blinks.push(clock.look_changes);
        turns.push(clock.turn_due);
        lefts += usize::from(clock.side == 0);
    }
    fill(&blinks, 0.0, 5.5, "the first blink");
    fill(&turns, 0.0, 8.0, "the first turn");
    assert!((100..200).contains(&lefts), "{lefts}");
}

#[test]
fn who_sits_or_stands_breathes_in_for_the_smaller_share_of_each_breath() {
    for kind in [Pose::Sitting, Pose::Standing] {
        let (mut breaths, mut shares, mut first) = (Vec::new(), Vec::new(), Vec::new());
        for number in 0..300 {
            let mut clock = clock(kind, number);
            breaths.push(clock.breath);
            assert!(!clock.chest_up);
            first.push(clock.breath_changes / (clock.breath * 0.55));
            let began = clock.breath_changes;
            clock.run_to(began);
            let up = clock.breath_changes - began;
            let top = clock.breath_changes;
            clock.run_to(top);
            let down = clock.breath_changes - top;
            shares.push(up / clock.breath);
            assert!((up + down - clock.breath).abs() < 1e-9);
        }
        fill(&breaths, 3.0, 4.4, "a breath");
        fill(&first, 0.0, 1.0, "into the breath out");
        assert!(shares.iter().all(|share| (share - 0.45).abs() < 1e-9));
    }
    for kind in [Pose::Child, Pose::ChildSwinging, Pose::ChildPushing] {
        for seen in everyone(kind).take(12) {
            assert!(seen.iter().all(|one| !one.2), "a child has no breath drawn");
        }
    }
}

#[test]
fn one_way_of_sitting_becomes_another_through_the_pictures_between() {
    let follows = |from: &str| -> &[&str] {
        match from {
            "rests" => &["to_lean_1", "to_cross_1"],
            "to_lean_1" => &["to_lean_2", "rests"],
            "to_lean_2" => &["to_lean_3", "to_lean_1"],
            "to_lean_3" => &["leans", "to_lean_2"],
            "leans" => &["to_lean_3"],
            "to_cross_1" => &["to_cross_2", "rests"],
            "to_cross_2" => &["to_cross_3", "to_cross_1"],
            "to_cross_3" => &["crosses", "to_cross_2"],
            _ => &["to_cross_3"],
        }
    };
    let (mut kept, mut between) = (Vec::new(), Vec::new());
    let mut sat_in = std::collections::BTreeSet::new();
    for number in 0..PEOPLE {
        let poses = stretches(&changes(clock(Pose::Sitting, number)), |one| one.1);
        let settled: Vec<&str> = poses
            .iter()
            .map(|one| one.0)
            .filter(|pose| !is_on_the_way(pose))
            .collect();
        // Back against the back between the other two, which come in turn.
        for three in settled.windows(3) {
            assert_eq!(three[0] == RESTS, three[2] == RESTS);
            assert_ne!(three[0] == RESTS, three[1] == RESTS);
            if three[0] != RESTS {
                assert_ne!(three[0], three[2], "the other one the next time");
            }
        }
        let seen = changes(clock(Pose::Sitting, number));
        assert!(
            seen.iter().all(|one| !(one.2 && is_on_the_way(one.1))),
            "no picture has the chest up on the way"
        );
        for two in poses.windows(2) {
            assert!(
                follows(two[0].0).contains(&two[1].0),
                "{} to {}",
                two[0].0,
                two[1].0
            );
        }
        for &(pose, lasted) in &poses {
            sat_in.insert(pose);
            if is_on_the_way(pose) {
                between.push(lasted);
            } else {
                kept.push(lasted);
            }
        }
    }
    assert_eq!(sat_in.len(), 9, "{sat_in:?}");
    fill(&kept, 5.0, 10.0, "a way of sitting");
    assert!(
        between
            .iter()
            .all(|lasted| (lasted - 0.15).abs() <= STEP + 1e-9)
    );
}

#[test]
fn who_stands_shifts_from_leg_to_leg_over_both() {
    let (mut on_one, mut on_both) = (Vec::new(), Vec::new());
    for number in 0..PEOPLE {
        let poses = stretches(&changes(clock(Pose::Standing, number)), |one| one.1);
        for three in poses.windows(3) {
            if three[1].0 == ON_BOTH {
                assert_ne!(three[0].0, three[2].0, "to the other leg");
                assert_ne!(three[0].0, ON_BOTH);
            }
        }
        for &(pose, lasted) in &poses {
            if pose == ON_BOTH {
                on_both.push(lasted);
            } else {
                on_one.push(lasted);
            }
        }
    }
    fill(&on_one, 3.0, 6.0, "on one leg");
    assert!(
        on_both
            .iter()
            .all(|lasted| (lasted - 0.3).abs() <= STEP + 1e-9)
    );
}

#[test]
fn a_child_in_the_sand_makes_a_few_strokes_and_rests() {
    for (play, resting, stroke) in [
        (
            PLAYS[0],
            "digs_2",
            ["digs_1", "digs_2", "digs_3", "digs_4", "digs_3"].as_slice(),
        ),
        (
            PLAYS[1],
            "smooths_1",
            ["smooths_2", "smooths_1", "smooths_3", "smooths_1"].as_slice(),
        ),
    ] {
        let seconds: &[f64] = if play == PLAYS[0] {
            &[0.45, 0.3, 0.35, 0.5, 0.25]
        } else {
            &[0.5, 0.25, 0.5, 0.25]
        };
        let (mut rests, mut paces) = (Vec::new(), Vec::new());
        let mut counts = std::collections::BTreeSet::new();
        for number in 0..200 {
            let mut clock = Clock::new(Pose::Child, number * 7919, play, 0);
            assert_eq!(clock.pose(), resting);
            rests.push(clock.pose_changes);
            // The first run of strokes, held pose by held pose, and the rest after it.
            clock.pose_on();
            let coming: Vec<Held> = std::iter::once(Held {
                pose: clock.pose,
                seconds: 0.0,
            })
            .chain(clock.coming.iter().copied())
            .collect();
            let (last, strokes) = coming.split_last().expect("a rest ends it");
            assert_eq!(last.pose, resting);
            rests.push(last.seconds);
            assert_eq!(strokes.len() % stroke.len(), 0);
            counts.insert(strokes.len() / stroke.len());
            for (at, held) in strokes.iter().enumerate() {
                assert_eq!(held.pose, stroke[at % stroke.len()]);
                if at > 0 {
                    paces.push(held.seconds / seconds[at % stroke.len()]);
                }
            }
        }
        assert_eq!(counts.into_iter().collect::<Vec<_>>(), [2, 3, 4]);
        fill(&rests, 0.0, 2.6, "a rest");
        let longer: Vec<f64> = rests.iter().copied().skip(1).step_by(2).collect();
        fill(&longer, 0.8, 2.6, "a rest between strokes");
        fill(&paces, 0.9, 1.2, "a pace");
    }
}

#[test]
fn the_breath_the_look_and_the_pose_each_draw_from_a_stream_of_their_own() {
    for number in 0..50 {
        // How far into its range each stream's first draw fell.
        let child = clock(Pose::Child, number);
        let (look, pose) = (child.look_changes / 5.5, child.pose_changes / 2.6);
        assert!((look - pose).abs() > 1e-4, "{number}");
        let stands = clock(Pose::Standing, number);
        let breath = (stands.breath - 3.0) / 1.4;
        assert!(
            (stands.look_changes / 5.5 - breath).abs() > 1e-4,
            "{number}"
        );
        assert!(
            (stands.pose_changes / 6.0 - breath).abs() > 1e-4,
            "{number}"
        );
    }
}

#[test]
fn every_kind_is_some_way_into_its_first_pose() {
    for (kind, longest) in [
        (Pose::Sitting, 10.0),
        (Pose::Standing, 6.0),
        (Pose::Child, 2.6),
    ] {
        let first: Vec<f64> = (0..300)
            .map(|number| clock(kind, number).pose_changes)
            .collect();
        fill(&first, 0.0, longest, "the first pose");
    }
    let sits: std::collections::BTreeSet<&str> = (0..50)
        .map(|number| clock(Pose::Sitting, number).pose())
        .collect();
    assert_eq!(sits.len(), 3);
    let stands: std::collections::BTreeSet<&str> = (0..50)
        .map(|number| clock(Pose::Standing, number).pose())
        .collect();
    assert_eq!(stands, ON_A_LEG.into_iter().collect());
}

#[test]
fn the_hands_are_at_the_back_whenever_the_seat_comes_to_them() {
    let mut pushes = 0;
    for park in 0..12 {
        let together = base::hash::hash_whole(park);
        let mut swings = Clock::new(Pose::ChildSwinging, park, PLAYS[0], together);
        let mut hands = Clock::new(Pose::ChildPushing, park + 100, PLAYS[0], together);
        for frame in 0..3600 {
            swings.run_to(f64::from(frame) * STEP);
            hands.run_to(f64::from(frame) * STEP);
            if swings.pose() == "swings_0" {
                pushes += 1;
                assert!(
                    ["pushes_3", "pushes_4"].contains(&hands.pose()),
                    "{}",
                    hands.pose()
                );
            } else if swings.pose() == "swings_16" {
                assert_eq!(hands.pose(), "pushes_0");
            }
        }
    }
    assert!(pushes > 100);
}

#[test]
fn the_swings_of_two_parks_go_at_their_own_pace_from_their_own_place() {
    let (mut rounds, mut places) = (Vec::new(), Vec::new());
    for park in 0..300 {
        let clock = Clock::new(
            Pose::ChildSwinging,
            park,
            PLAYS[0],
            base::hash::hash_whole(park),
        );
        let round: f64 = clock.round.iter().map(|held| held.seconds).sum();
        rounds.push(round / 2.6);
        places.push(clock.pose());
    }
    fill(&rounds, 0.96, 1.06, "the pace");
    places.sort_unstable();
    places.dedup();
    assert_eq!(places.len(), 32);
}

#[test]
fn once_they_are_up_only_a_swing_goes_on() {
    for kind in KINDS {
        let mut clock = clock(kind, 1);
        clock.run_to(WATCHED);
        let pose = clock.pose();
        clock.get_up();
        if kind == Pose::ChildSwinging {
            assert!(clock.next_change() < f64::INFINITY, "the seat swings on");
            assert!(clock.pose().starts_with("left_"), "{}", clock.pose());
            assert_eq!(swing::seat(clock.pose()), swing::seat(pose));
            clock.run_to(WATCHED * 2.0);
            assert_eq!(clock.pose(), "left_8");
        }
        assert_eq!(clock.next_change(), f64::INFINITY, "{kind:?}");
        assert!(!clock.run_to(WATCHED * 3.0), "{kind:?}");
    }
}

#[test]
fn who_swings_gets_up_where_the_seat_hangs_straight_and_everybody_else_when_asked() {
    for park in 0..12 {
        for moment in 0..40 {
            let from = f64::from(moment) * 1.45;
            let mut clock = Clock::new(
                Pose::ChildSwinging,
                park,
                PLAYS[0],
                base::hash::hash_whole(park),
            );
            clock.run_to(from * 0.5);
            let before = clock.clone();
            let at = clock.gets_up_at(from);
            assert_eq!(
                clock.pose_changes, before.pose_changes,
                "asking changes nothing"
            );
            assert!(at >= from && at - from <= 2.6 * 1.06 / 2.0, "{from} {at}");
            clock.run_to(at + 0.001);
            assert_eq!(swing::seat(clock.pose()), swing::seat("swings_8"), "{from}");
            // Asked while it hangs straight, they get up at once.
            assert_eq!(clock.gets_up_at(at + 0.001), at + 0.001);
        }
    }
    for kind in KINDS {
        if kind != Pose::ChildSwinging {
            assert_eq!(clock(kind, 2).gets_up_at(7.3), 7.3, "{kind:?}");
        }
    }
}

#[test]
fn the_shadow_of_a_way_between_two_ways_of_sitting_is_that_of_the_nearest() {
    for pose in SITTING_POSES {
        let nearest = match pose {
            "leans" | "to_lean_1" | "to_lean_2" | "to_lean_3" => "leans",
            "crosses" => "crosses",
            _ => "rests",
        };
        assert_eq!(nearest_seated(pose), nearest, "{pose}");
    }
}
