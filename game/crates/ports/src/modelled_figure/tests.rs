//! Somebody drawn from a model: a picture for each way it faces or the eastern one turned round, a gait that goes by the
//! ground covered, a walk drawn where its picture belongs, its shadow of the same step, and how it stands. Carried from
//! `tests/test_modelled_figure.gd`. The one other thing built is the table of the baked pictures' sizes, the data the
//! game loads, since that a picture asked for is one that was baked is a rule of both.

use super::*;
use FigurePose as P;
use ModelledFigure as F;
use base::{Json, OrderedMap};
use std::path::PathBuf;

/// How many steps of ground each gait is watched for: more than two cycles of any.
const STEPS: u32 = 250;

/// A figure, the word of its files, its poses that are one picture, its gaits with the pictures of each, and its
/// poses drawn mirrored going west.
struct Who {
    figure: ModelledFigure,
    word: &'static str,
    still: &'static [FigurePose],
    gaits: &'static [(FigurePose, u32)],
    mirrored: &'static [FigurePose],
}

const REACHING: &[FigurePose] = &[P::Standing, P::Alert, P::Lunging];

const EVERYBODY: [Who; 8] = [
    Who {
        figure: F::Policeman,
        word: "policeman",
        still: REACHING,
        gaits: &[
            (P::Walking, 32),
            (P::Jogging, 8),
            (P::Running, 8),
            (P::Holding, 32),
        ],
        mirrored: &[],
    },
    Who {
        figure: F::Robber,
        word: "robber",
        still: REACHING,
        gaits: &[
            (P::Creeping, 32),
            (P::Walking, 32),
            (P::Running, 8),
            (P::Fleeing, 8),
        ],
        mirrored: &[
            P::Standing,
            P::Alert,
            P::Lunging,
            P::Creeping,
            P::Walking,
            P::Running,
        ],
    },
    Who {
        figure: F::Guard,
        word: "guard",
        still: REACHING,
        gaits: &[
            (P::Walking, 32),
            (P::Jogging, 8),
            (P::Running, 8),
            (P::Holding, 32),
        ],
        mirrored: &[
            P::Standing,
            P::Alert,
            P::Lunging,
            P::Walking,
            P::Jogging,
            P::Running,
            P::Holding,
        ],
    },
    Who {
        figure: F::Shouter,
        word: "shouter",
        still: &[],
        gaits: &[(P::Walking, 32), (P::Ranting, 64)],
        mirrored: &[P::Walking, P::Ranting],
    },
    Who {
        figure: F::DogWalker,
        word: "dog-walker",
        still: &[],
        gaits: &[(P::Walking, 32)],
        mirrored: &[],
    },
    Who {
        figure: F::WalkedDog,
        word: "walked-dog",
        still: &[],
        gaits: &[(P::Walking, 32), (P::WalkingBarking, 32)],
        mirrored: &[P::Walking, P::WalkingBarking],
    },
    Who {
        figure: F::LooseDog,
        word: "loose-dog",
        still: &[],
        gaits: &[(P::Running, 24), (P::RunningBarking, 24)],
        mirrored: &[P::Running, P::RunningBarking],
    },
    Who {
        figure: F::ChargingDog,
        word: "charging-dog",
        still: &[],
        gaits: &[
            (P::Sitting, 8),
            (P::Rising, 6),
            (P::Alert, 8),
            (P::AlertBarking, 2),
            (P::Running, 24),
            (P::Jogging, 24),
        ],
        mirrored: &[
            P::Sitting,
            P::Rising,
            P::Alert,
            P::AlertBarking,
            P::Running,
            P::Jogging,
        ],
    },
];

impl Who {
    fn poses(&self) -> Vec<FigurePose> {
        let gaits = self.gaits.iter().map(|one| one.0);
        self.still.iter().copied().chain(gaits).collect()
    }
}

/// The number a picture's name ends in.
fn step_of(picture: &str) -> u32 {
    let last = picture.rsplit('_').next().expect("a last word");
    last.parse().expect("a gait's picture")
}

/// How far apart a pose is asked: what is done on the spot goes by seconds, and a round of it is under 3.
fn finely(of: F, pose: P) -> f64 {
    if of.ground_of_a_cycle(pose, 0) < 3.0 {
        0.01
    } else {
        0.7
    }
}

/// The table of the baked pictures' sizes, which the game loads.
fn baked() -> PictureSizes {
    let file = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../rows/data/picture_sizes.json");
    let text = std::fs::read_to_string(file).expect("the sizes");
    PictureSizes::read(&Json::parse(&text).expect("JSON")).expect("a whole table")
}

/// Every way somebody can stand.
fn stands() -> impl Iterator<Item = StandsNow> {
    (0..36).map(|n| StandsNow {
        weight: [StandsOn::Both, StandsOn::Left, StandsOn::Right][n % 3],
        looks: [LooksTo::Ahead, LooksTo::Left, LooksTo::Right][n / 3 % 3],
        breathes_out: n / 9 % 2 == 1,
        has_its_eyes_shut: n / 18 == 1,
    })
}

#[test]
fn every_picture_and_shadow_it_is_shown_in_is_baked() {
    let sizes = baked();
    for who in &EVERYBODY {
        for pose in who.poses() {
            for way in 0..8 {
                for step in 0..STEPS * 4 {
                    let covered = f64::from(step) * finely(who.figure, pose) / 4.0;
                    let picture = who.figure.picture(pose, way, covered, None);
                    assert!(sizes.picture(&picture).is_some(), "{picture}");
                    // A bark has no shadow of its own: whoever draws one casts the silent pose's.
                    let is_a_bark = matches!(
                        pose,
                        P::WalkingBarking | P::RunningBarking | P::AlertBarking
                    );
                    let shadow = who.figure.shadow(pose, way, covered).0;
                    assert_eq!(sizes.picture(&shadow).is_none(), is_a_bark, "{shadow}");
                }
                for now in stands().filter(|_| who.still.contains(&P::Standing)) {
                    let picture = who.figure.picture(P::Standing, way, 0.0, Some(now));
                    assert!(sizes.picture(&picture).is_some(), "{picture}");
                }
            }
        }
    }
}

#[test]
fn each_way_is_a_picture_of_its_own_or_the_eastern_one_turned_round() {
    for who in &EVERYBODY {
        for pose in who.poses() {
            let name = format!("{} {pose:?}", who.word);
            let at = |way| who.figure.picture(pose, way, 0.0, None);
            let turned: Vec<u8> = (0..8)
                .filter(|&way| who.figure.is_mirrored(pose, way))
                .collect();
            if who.mirrored.contains(&pose) {
                assert_eq!(turned, [3, 4, 5], "{name}");
                for (way, east) in [(3, 1), (4, 0), (5, 7)] {
                    let word = format!("_{}", WAYS_IN_WORDS[east]);
                    assert!(at(way).contains(&word), "{name}: {}", at(way));
                }
            } else {
                assert!(turned.is_empty(), "{name}");
                let mut pictures: Vec<String> = (0..8).map(at).collect();
                pictures.sort();
                pictures.dedup();
                assert_eq!(pictures.len(), 8, "{name}");
            }
            let start = format!("illustrated/{}/", who.word);
            assert!(at(0).starts_with(&start), "{}", at(0));
        }
    }
}

#[test]
fn a_mirrored_gait_takes_the_step_of_the_way_it_goes_unless_its_arms_do_their_own() {
    for who in &EVERYBODY {
        // Legs that are swapped by the mirror are half a cycle on. The shouter's one hand is up, and a dog's bound and
        // what it does on the spot are not the same half a cycle on.
        for &(pose, pictures) in who.gaits {
            if !who.mirrored.contains(&pose) {
                continue;
            }
            // The charging dog's jog is the one run of a dog that is half a cycle on.
            let goes_on = matches!(who.figure, F::Shouter | F::LooseDog | F::ChargingDog)
                && pose != P::Jogging;
            let on = if goes_on { 0 } else { pictures / 2 };
            for step in 0..STEPS {
                let covered = f64::from(step) * finely(who.figure, pose);
                for (way, east) in [(3, 1), (4, 0), (5, 7)] {
                    let drawn = step_of(&who.figure.picture(pose, way, covered, None));
                    let eastern = step_of(&who.figure.picture(pose, east, covered, None));
                    let apart = (drawn + pictures - eastern) % pictures;
                    assert_eq!(apart, on, "{} {pose:?}", who.word);
                }
            }
        }
    }
}

#[test]
fn a_gait_goes_through_every_picture_in_order_by_what_it_covers() {
    for who in &EVERYBODY {
        for &(pose, pictures) in who.gaits {
            let mut order = Vec::new();
            let apart = finely(who.figure, pose) / 7.0;
            for step in 0..STEPS * 10 {
                let frame = who.figure.frame(pose, f64::from(step) * apart);
                if order.last() != Some(&frame) {
                    order.push(frame);
                }
            }
            let name = format!("{} {pose:?}", who.word);
            assert!(order.len() > pictures as usize, "{name}: {order:?}");
            for (at, frame) in order.iter().enumerate() {
                assert_eq!(*frame, at as u32 % pictures, "{name}");
            }
        }
    }
}

#[test]
fn a_cycle_is_so_much_ground_and_what_is_done_on_the_spot_so_many_seconds() {
    let pursuit = tuning::PURSUER_SPEED;
    for (figure, pose, cycle) in [
        (F::Policeman, P::Walking, 38.0),
        (F::Policeman, P::Holding, 38.0),
        (F::Policeman, P::Running, 2.0 * pursuit / 3.0),
        (F::Guard, P::Jogging, pursuit / 1.07),
        (F::Robber, P::Creeping, 38.0),
        (F::Robber, P::Fleeing, 2.0 * pursuit / 3.0),
        (F::Shouter, P::Walking, 30.0),
        (F::Shouter, P::Ranting, 60.0),
        (F::ChargingDog, P::Sitting, 2.0),
        (F::ChargingDog, P::Rising, 0.25),
        (F::ChargingDog, P::Alert, 0.8),
        (F::ChargingDog, P::AlertBarking, 0.8),
    ] {
        for way in 0..8 {
            let found = figure.ground_of_a_cycle(pose, way);
            assert_eq!(found, cycle, "{figure:?} {pose:?}");
        }
    }
    // Who is seen as the camera sees him: so much across the screen.
    for (figure, pose, across) in [
        (F::DogWalker, P::Walking, 34.91),
        (F::WalkedDog, P::Walking, 19.27),
        (F::LooseDog, P::Running, 56.2),
        (F::ChargingDog, P::Running, pursuit / 2.0),
        (F::ChargingDog, P::Jogging, 41.36),
    ] {
        let found = figure.ground_of_a_cycle(pose, 0);
        assert_eq!(found, across, "{figure:?} {pose:?}");
    }
}

#[test]
fn up_and_down_the_screen_the_ground_is_as_short_as_a_camera_40_degrees_up_shows_it() {
    let steep = angles::sin(floats::deg_to_rad(40.0));
    assert_eq!(ground_seen(0), 1.0);
    assert!((ground_seen(2) - steep).abs() < 1e-6, "{}", ground_seen(2));
    assert_eq!(ground_seen(6), ground_seen(2));
    // Halfway between, both count.
    let slant = ground_seen(1);
    assert!(slant < 1.0 && slant > ground_seen(2), "{slant}");
    for figure in [F::DogWalker, F::WalkedDog] {
        let across = figure.ground_of_a_cycle(P::Walking, 0);
        let down = figure.ground_of_a_cycle(P::Walking, 2);
        assert!((down - across * steep).abs() < 1e-5);
    }
}

#[test]
fn walking_it_is_drawn_on_its_pictures_own_place_and_its_shadow_on_the_shadows() {
    for who in &EVERYBODY {
        for &(pose, pictures) in who.gaits {
            let is_of_a_dog = matches!(who.figure, F::DogWalker | F::WalkedDog);
            let walks =
                is_of_a_dog || matches!(pose, P::Walking | P::Holding | P::Creeping | P::Ranting);
            let is_a_bound = matches!(who.figure, F::LooseDog | F::ChargingDog)
                && matches!(pose, P::Running | P::RunningBarking | P::Jogging);
            let name = format!("{} {pose:?}", who.word);
            let drawn_between = who.figure.steps_between_two(pose);
            assert_eq!(drawn_between, walks || is_a_bound, "{name}");
            for way in [0_u8, 2, 3, 7] {
                let still_shadow = who.figure.shadow(pose, way, 0.0).1;
                let along = eight_direction::way(i64::from(way));
                let a_picture = who.figure.ground_of_a_cycle(pose, way) / f64::from(pictures);
                let mut furthest = 0.0_f64;
                for step in 0..400 {
                    let covered = f64::from(step) * 0.29;
                    let off = who.figure.off_his_ground(pose, way, covered);
                    let shadow_off = who.figure.shadow(pose, way, covered).1 - still_shadow;
                    if !walks {
                        assert!(off.length() < 1e-4, "{name}");
                        assert!(shadow_off.length() < 1e-4, "{name}");
                        continue;
                    }
                    furthest = furthest.max(off.length());
                    // A walk has a shadow for every other picture, so the shadows' places are twice as far apart.
                    for (moved, apart) in [(off, a_picture), (shadow_off, 2.0 * a_picture)] {
                        let drawn = covered + moved.dot(along);
                        let whole = (drawn / apart).round();
                        assert!(
                            (drawn - whole * apart).abs() < 0.01,
                            "{name} {way}: {covered} drawn at {drawn}"
                        );
                    }
                }
                if walks {
                    assert!(furthest > 0.25 * a_picture, "{name}: {furthest}");
                    assert!(furthest <= 0.5 * a_picture + 0.001, "{name}: {furthest}");
                }
            }
        }
        for &pose in who.still {
            assert_eq!(who.figure.off_his_ground(pose, 3, 17.0), Vec2::ZERO);
            assert!(!who.figure.steps_between_two(pose));
        }
    }
}

#[test]
fn a_bounding_dogs_paws_stay_put_while_down_and_the_rest_is_flown() {
    for (dog, legs) in [(F::LooseDog, 45.14), (F::ChargingDog, 65.12)] {
        for way in [0_u8, 1, 2] {
            let cycle = dog.ground_of_a_cycle(P::Running, way);
            let reach = legs * ground_seen(way);
            assert!(cycle > reach);
            let steps = 2000;
            let (mut slid, mut stood, mut share) = (0.0, 0, 0.0);
            for step in 1..steps {
                let covered = cycle * f64::from(step) / f64::from(steps);
                let now = dog.into_a_cycle(P::Running, way, covered);
                assert!(now > share, "{dog:?} {way}: {now} after {share}");
                // The parts of a bound in which no paw is down, as the dog's own pictures have them.
                let flies = [(0.315, 0.47), (0.795, 1.0)]
                    .iter()
                    .any(|&(from, to)| now > from && share < to);
                if !flies {
                    stood += 1;
                    slid += (cycle / f64::from(steps) - (now - share) * reach).abs();
                }
                share = now;
            }
            assert!(stood > steps / 4 && slid < 0.05 && share > 0.99, "{slid}");
        }
    }
}

#[test]
fn whoever_turns_goes_on_in_the_step_it_is_in() {
    for (figure, pose) in [(F::DogWalker, P::Walking), (F::LooseDog, P::Running)] {
        let mut legs = Legs::default();
        let (mut covered, mut way) = (100.0, 0_u8);
        for turn in 0..24 {
            let was = legs.ground(covered, way) / figure.ground_of_a_cycle(pose, way);
            way = (way + if turn % 2 == 0 { 3 } else { 7 }) % 8;
            let now = legs.ground(covered, way) / figure.ground_of_a_cycle(pose, way);
            assert!((was - now).abs() < 1e-6, "{was} {now}");
            let before = legs.ground(covered, way);
            covered += 7.3;
            assert!((legs.ground(covered, way) - before - 7.3).abs() < 1e-9);
        }
    }
}

#[test]
fn a_pose_that_is_no_gait_is_one_picture_whatever_was_covered() {
    for who in &EVERYBODY {
        for &pose in who.still {
            assert!(!who.gaits.iter().any(|one| one.0 == pose));
            for way in [2, 4] {
                let first = who.figure.picture(pose, way, 0.0, None);
                for covered in (1..STEPS).map(f64::from) {
                    assert_eq!(who.figure.picture(pose, way, covered, None), first);
                    assert_eq!(who.figure.frame(pose, covered), 0);
                    assert!(!who.figure.is_passing(pose, covered));
                    assert_eq!(who.figure.into_a_cycle(pose, way, covered), 0.0);
                    assert_eq!(who.figure.ground_of_a_cycle(pose, way), 0.0);
                }
            }
        }
    }
}

#[test]
fn one_leg_passes_the_other_twice_a_cycle() {
    for who in &EVERYBODY {
        for &(pose, _) in who.gaits {
            // A bound's cycle is flown unevenly, and what is done on the spot has no legs that pass.
            if matches!(who.figure, F::LooseDog | F::ChargingDog) {
                continue;
            }
            let mut turns = 0;
            let mut was = who.figure.is_passing(pose, 0.0);
            let a_cycle = who.figure.ground_of_a_cycle(pose, 0);
            for step in 1..=1000 {
                let now = who
                    .figure
                    .is_passing(pose, a_cycle * f64::from(step) / 1000.0);
                turns += u32::from(now != was);
                was = now;
            }
            assert_eq!(turns, 4, "{} {pose:?}", who.word);
            // The feet are apart at the start of each step, and pass in its second half.
            assert!(!who.figure.is_passing(pose, a_cycle * 0.1));
            assert!(who.figure.is_passing(pose, a_cycle * 0.4));
        }
    }
}

#[test]
fn who_stands_shows_leg_breath_and_head_and_mirrored_its_left_is_the_pictures_right() {
    let other = |word: &str| match word {
        "left" => "right".to_owned(),
        "right" => "left".to_owned(),
        word => word.to_owned(),
    };
    for figure in [F::Policeman, F::Robber, F::Guard] {
        for now in stands() {
            for way in 0..8_u8 {
                let picture = figure.picture(P::Standing, way, 5.0, Some(now));
                let words: Vec<&str> = picture.split('_').collect();
                let has = |word| words.contains(&word);
                let from_the_side = way == 0 || way == 4;
                let shows_weight = now.weight != StandsOn::Both && !from_the_side;
                assert_eq!(has("on"), shows_weight, "{picture}");
                assert_eq!(has("out"), now.breathes_out, "{picture}");
                let looks_about = figure != F::Robber && now.looks != LooksTo::Ahead;
                assert_eq!(has("looks"), looks_about, "{picture}");
                // Only the policeman's eyes are seen to shut, looking ahead, from the front and the sides.
                let blinks =
                    figure == F::Policeman && now.has_its_eyes_shut && !looks_about && way <= 4;
                assert_eq!(has("blinks"), blinks, "{way} {picture}");
                if figure.is_mirrored(P::Standing, way) {
                    let east = (12 - way) % 8;
                    let eastern = figure.picture(P::Standing, east, 5.0, Some(now));
                    let turned: Vec<String> = eastern.split('_').map(other).collect();
                    assert_eq!(picture, turned.join("_"));
                }
            }
        }
    }
    // Which side is which, on one who is not mirrored.
    let now = StandsNow {
        weight: StandsOn::Left,
        looks: LooksTo::Right,
        ..StandsNow::default()
    };
    assert_eq!(
        F::Policeman.picture(P::Standing, 2, 0.0, Some(now)),
        "illustrated/policeman/stand_on_left_looks_right_south"
    );
}

#[test]
fn whoever_has_no_motion_stands_in_the_plain_picture_and_other_poses_in_their_own() {
    let now = StandsNow {
        breathes_out: true,
        weight: StandsOn::Left,
        looks: LooksTo::Left,
        has_its_eyes_shut: true,
    };
    for figure in [F::Policeman, F::Robber, F::Guard] {
        let alert = figure.picture(P::Alert, 2, 0.0, Some(now));
        assert_eq!(alert, figure.picture(P::Alert, 2, 0.0, None));
    }
    let shouter = F::Shouter.picture(P::Standing, 2, 0.0, Some(now));
    assert_eq!(shouter, "illustrated/shouter/stand_south");
}

#[test]
fn the_shadow_is_of_the_way_faced_and_the_step_drawn_and_never_mirrored() {
    for who in &EVERYBODY {
        for pose in who.poses() {
            let is_a_gait = who.gaits.iter().any(|one| one.0 == pose);
            for way in 0..8 {
                for step in 0..STEPS {
                    let covered = f64::from(step) * finely(who.figure, pose);
                    let (shadow, _) = who.figure.shadow(pose, way, covered);
                    let start = format!("illustrated/long-shadows/{}_", who.word);
                    assert!(shadow.starts_with(&start), "{shadow}");
                    let word = format!("_{}", WAYS_IN_WORDS[usize::from(way)]);
                    assert!(shadow.contains(&word), "{shadow} facing{word}");
                    assert_eq!(!shadow.ends_with(&word), is_a_gait, "{shadow}");
                }
            }
        }
    }
    // A walk has a shadow for every other picture, of the step itself.
    for step in 0..STEPS {
        let covered = f64::from(step) * 0.7;
        let shadow = step_of(&F::Policeman.shadow(P::Walking, 0, covered).0);
        let picture = F::Policeman.frame(P::Walking, covered);
        let apart = (2 * shadow + 32 - picture) % 32;
        assert!(apart <= 1 || apart == 31, "{shadow} under {picture}");
    }
}

#[test]
fn the_pictures_stand_so_far_under_it_and_its_shadow_is_registered_at_its_ground() {
    for (figure, below, on_the_shadow) in [
        (F::Policeman, 7.0, (35.0, 6.0)),
        (F::Robber, 7.0, (35.0, 6.0)),
        (F::Guard, 7.0, (37.0, 6.0)),
        (F::Shouter, 7.0, (38.0, 7.0)),
        (F::DogWalker, 6.0, (27.0, 6.0)),
        (F::WalkedDog, 10.0, (24.0, 9.0)),
        (F::LooseDog, 10.0, (24.0, 9.0)),
        (F::ChargingDog, 13.0, (33.0, 13.0)),
    ] {
        assert_eq!(figure.foot(), Vec2::new(0.0, below), "{figure:?}");
        // A pose that moves nothing: the shadow's corner is the registration alone.
        let (_, corner) = figure.shadow(P::Standing, 1, 0.0);
        let registered = Vec2::new(-on_the_shadow.0, -on_the_shadow.1);
        assert_eq!(corner, registered, "{figure:?}");
    }
}

/// A table with one picture of a 20 by 30 canvas, whose drawn part begins at (x, y) and is so large.
fn one(name: &str, x: i32, y: i32, wide: i32, high: i32) -> PictureSizes {
    let mut pictures = OrderedMap::default();
    let size = PictureSize {
        native: Cell::new(20, 30),
        drawn: CellRect::new(x, y, wide, high),
    };
    pictures.insert(name.to_owned(), size);
    PictureSizes::new(pictures, OrderedMap::default())
}

#[test]
fn what_it_fills_is_the_drawn_part_without_the_empty_px_round_it_turned_where_the_picture_is() {
    let name = "illustrated/robber/alert_east";
    let filled =
        |x, y, wide, high, way| F::Robber.filled(P::Alert, way, 0.0, &one(name, x, y, wide, high));
    // Inside the canvas a px of nothing is kept round the part on every side; the canvas stands 7 px under it.
    assert_eq!(filled(3, 4, 8, 10, 0), Rect::new(-6.0, -18.0, 6.0, 8.0));
    // At the canvas' own edges there is none to take off.
    assert_eq!(filled(0, 0, 20, 30, 0), Rect::new(-10.0, -23.0, 20.0, 30.0));
    // Going west it is turned round about the middle.
    assert_eq!(filled(3, 4, 8, 10, 4), Rect::new(0.0, -18.0, 6.0, 8.0));
    // A name the table has not fills nothing, at its foot.
    let none = F::Robber.filled(P::Alert, 0, 0.0, &one("x", 0, 0, 1, 1));
    assert_eq!(none, Rect::new(0.0, 7.0, 0.0, 0.0));
}

#[test]
fn what_its_shadow_fills_is_the_drawn_part_from_the_shadows_corner_never_turned() {
    let name = "illustrated/long-shadows/robber_alert_west";
    let sizes = one(name, 3, 4, 8, 10);
    let filled = F::Robber.shadow_filled(P::Alert, 4, 0.0, &sizes);
    assert_eq!(filled, Rect::new(-31.0, -1.0, 6.0, 8.0));
}

#[test]
fn a_cycle_has_so_many_shadows() {
    for (figure, pose, shadows) in [
        (F::Policeman, P::Walking, 16),
        (F::Policeman, P::Running, 8),
        (F::Shouter, P::Ranting, 32),
        (F::DogWalker, P::Walking, 16),
        (F::LooseDog, P::Running, 12),
        (F::ChargingDog, P::Running, 12),
        (F::ChargingDog, P::Jogging, 12),
        (F::ChargingDog, P::Sitting, 1),
        (F::ChargingDog, P::Rising, 3),
        (F::ChargingDog, P::Alert, 1),
        (F::ChargingDog, P::AlertBarking, 1),
    ] {
        let apart = finely(figure, pose) / 7.0;
        let mut seen: Vec<String> = (0..STEPS * 10)
            .map(|step| figure.shadow(pose, 0, f64::from(step) * apart).0)
            .collect();
        seen.sort();
        seen.dedup();
        assert_eq!(seen.len(), shadows, "{figure:?} {pose:?}");
    }
}

#[test]
fn going_down_the_screen_a_dogs_step_comes_on_after_less_ground() {
    for (figure, pose) in [
        (F::DogWalker, P::Walking),
        (F::WalkedDog, P::WalkingBarking),
    ] {
        let half = figure.ground_of_a_cycle(pose, 2) / 2.0;
        assert_eq!(step_of(&figure.picture(pose, 2, half, None)), 16);
        assert!((figure.into_a_cycle(pose, 2, half) - 0.5).abs() < 1e-6);
    }
    // Its bark covers the ground its walk does.
    let barking = F::WalkedDog.ground_of_a_cycle(P::WalkingBarking, 0);
    assert_eq!(barking, F::WalkedDog.ground_of_a_cycle(P::Walking, 0));
}

#[test]
fn the_feet_pass_from_the_eighth_picture_of_a_step_on() {
    for (frame, passes) in [(7, false), (8, true), (15, true), (16, false)] {
        let covered = 38.0 * f64::from(frame) / 32.0;
        assert_eq!(F::Guard.frame(P::Walking, covered), frame);
        assert_eq!(F::Guard.is_passing(P::Walking, covered), passes, "{frame}");
    }
}

#[test]
fn what_it_fills_goes_with_the_planted_foot_and_has_no_ring_a_px_in_from_the_edge() {
    let name = "illustrated/policeman/walk_east_0";
    let sizes = one(name, 1, 1, 8, 10);
    let at_the_start = F::Policeman.filled(P::Walking, 0, 0.0, &sizes);
    assert_eq!(at_the_start, Rect::new(-8.0, -21.0, 6.0, 8.0));
    // 0.3 px on, the same picture still shows and is drawn where its foot stands.
    let further = F::Policeman.filled(P::Walking, 0, 0.3, &sizes);
    let moved = further.position - at_the_start.position;
    assert!((moved.x() + 0.3).abs() < 1e-5, "{moved:?}");
}
