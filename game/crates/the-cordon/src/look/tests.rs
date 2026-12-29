//! What is drawn. Carried from `test_carried_poles.gd`: every picture of an officer with the poles is baked and a
//! pole in his hand has its place in the hand table.

use super::*;
use paint::{FakePictures, PictureNow, Shape};
use std::cell::RefCell;
use std::rc::Rc;

mod placed;

fn file(path: &str) -> String {
    let path = format!("{}/{path}", env!("CARGO_MANIFEST_DIR"));
    std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{path}: {why}"))
}

fn hands() -> CordonHands {
    let json = Json::parse(&file("../../../assets/cordon_hands.json")).expect("JSON");
    CordonHands::read(&json).expect("the officers' hands")
}

/// Every baked picture, by name.
fn baked() -> FakePictures {
    let text = file("../rows/data/picture_sizes.json");
    let names = text
        .split('"')
        .filter(|word| word.starts_with("illustrated/") || word.starts_with("closures/"));
    FakePictures(
        names
            .map(|name| (name.to_string(), Vec2::new(8.0, 8.0)))
            .collect(),
    )
}

/// The looks handed in, writing down who they were asked to draw.
#[derive(Clone, Default)]
struct Asked(Rc<RefCell<Vec<&'static str>>>);

struct GrownUps(Asked);
struct Children(Asked);

impl Look<CrowdSeen> for GrownUps {
    fn draw(&self, _: &CrowdSeen, _: f64, _: &dyn Pictures, _: &mut DrawList) {
        self.0.0.borrow_mut().push("grown-up");
    }
}

impl Look<ParkPersonSeen> for Children {
    fn draw(&self, _: &ParkPersonSeen, _: f64, _: &dyn Pictures, _: &mut DrawList) {
        self.0.0.borrow_mut().push("child");
    }
}

fn look(pictures: &FakePictures, asked: &Asked) -> CordonLook {
    CordonLook::new(
        Box::new(hands()),
        Box::new(GrownUps(asked.clone())),
        Box::new(Children(asked.clone())),
        pictures,
    )
}

/// What is drawn of `seen`: each picture's name, the row it sorts by and where its picture lies.
fn drawn(seen: &CordonSeen) -> Vec<(String, f64, Rect)> {
    let pictures = baked();
    let look = look(&pictures, &Asked::default());
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: Rect::new(-1000.0, -1000.0, 4000.0, 4000.0),
        ..PictureNow::default()
    });
    look.draw(seen, 1.0, &pictures, &mut list);
    list.drawn()
        .iter()
        .filter_map(|one| match &one.what {
            Shape::Picture { picture, on, .. } => {
                Some((pictures.name(*picture).to_string(), one.feet, *on))
            }
            _ => None,
        })
        .collect()
}

#[test]
fn every_picture_of_an_officer_with_the_poles_is_baked_and_his_hand_has_its_place() {
    let pictures = baked();
    let look = look(&pictures, &Asked::default());
    // He carries along the four sides only, so no slant is baked and none is asked for.
    assert_eq!(look.missing(), &[] as &[String]);
    let hands = hands();
    for is_right in [false, true] {
        for way in [0, 2, 4, 6] {
            for arm in 4..=6 {
                let at = arm_at(ports::CordonCarries { is_right, arm }, way);
                let name = &look.arm_names[at];
                for frame in 0..=STANDING {
                    assert_ne!(hands.hand(name, frame), Vec2::ZERO, "{name} {frame}");
                }
            }
        }
    }
    assert!(CordonHands::read(&Json::parse("{}").expect("JSON")).is_none());
}

#[test]
fn tape_lies_along_its_stretch_and_a_pole_sorts_by_its_foot() {
    let mut seen = CordonSeen::default();
    seen.tapes.push((Vec2::new(0.0, 0.0), Vec2::new(32.0, 0.0)));
    seen.tapes
        .push((Vec2::new(100.0, 32.0), Vec2::new(100.0, 0.0)));
    seen.poles.push(CordonPoleSeen {
        place: Vec2::new(200.0, 50.0),
        falls: None,
    });
    let found = drawn(&seen);
    let names: Vec<&str> = found.iter().map(|one| one.0.as_str()).collect();
    assert_eq!(names, [POLE, TAPE_ACROSS, TAPE_ALONG]);
    assert_eq!(found[1].2.size.x(), 32.0, "as long as its stretch");
    assert_eq!(found[2].2.size.y(), 32.0);
    assert_eq!((found[0].1, found[1].1, found[2].1), (50.0, 0.0, 32.0));
}

#[test]
fn a_child_walking_out_is_drawn_as_the_parks_and_a_grown_up_as_one_of_the_crowd() {
    let asked = Asked::default();
    let pictures = baked();
    let look = look(&pictures, &asked);
    let mut seen = CordonSeen::default();
    for is_a_child in [false, true] {
        seen.leavers.push(CordonLeaverSeen {
            who: ParkPersonSeen {
                place_before: Vec2::ZERO,
                place: Vec2::new(1.0, 0.0),
                facing: Vec2::new(1.0, 0.0),
                figure: "one",
                is_a_child,
                coat: base::Color {
                    r: 1.0,
                    g: 1.0,
                    b: 1.0,
                    a: 1.0,
                },
                doing: "walks",
                clock: 1.0,
            },
            dress: 1,
        });
    }
    let mut list = DrawList::default();
    list.begin(PictureNow::default());
    look.draw(&seen, 1.0, &pictures, &mut list);
    assert_eq!(*asked.0.borrow(), ["grown-up", "child"]);
}

/// A table of hands that answers the same for every arm and writes down what it is asked.
#[derive(Clone, Default)]
struct FakeHands(Rc<RefCell<Vec<(String, u32)>>>);

const CORNER: Vec2 = Vec2::new(3.0, -30.0);
const HAND: Vec2 = Vec2::new(5.0, -12.0);

impl HandPlaces for FakeHands {
    fn corner(&self, _: &str) -> Vec2 {
        CORNER
    }
    fn hand(&self, arm: &str, frame: u32) -> Vec2 {
        self.0.borrow_mut().push((arm.to_string(), frame));
        HAND
    }
}

/// Everything drawn of `seen`, with the made-up table of hands.
fn all_drawn(seen: &CordonSeen, hands: &FakeHands) -> Vec<Drawn> {
    let pictures = baked();
    let asked = Asked::default();
    let look = CordonLook::new(
        Box::new(hands.clone()),
        Box::new(GrownUps(asked.clone())),
        Box::new(Children(asked)),
        &pictures,
    );
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: Rect::new(-1000.0, -1000.0, 4000.0, 4000.0),
        ..PictureNow::default()
    });
    look.draw(seen, 1.0, &pictures, &mut list);
    list.drawn().to_vec()
}

/// The names and places of the pictures drawn of the officers.
fn officers_drawn(seen: &CordonSeen) -> Vec<(String, Rect)> {
    let pictures = baked();
    all_drawn(seen, &FakeHands::default())
        .into_iter()
        .filter_map(|one| match one.what {
            Shape::Picture { picture, on, .. } => {
                let name = pictures.name(picture).to_string();
                (name.contains("policeman") && !name.contains("shadow")).then_some((name, on))
            }
            _ => None,
        })
        .collect()
}

/// Every picture's name, the shadows among them.
fn drawn_names(seen: &CordonSeen) -> Vec<String> {
    let pictures = baked();
    all_drawn(seen, &FakeHands::default())
        .into_iter()
        .filter_map(|one| match one.what {
            Shape::Picture { picture, .. } => Some(pictures.name(picture).to_string()),
            _ => None,
        })
        .collect()
}

fn officer(carries: Option<u8>, stands: bool) -> CordonOfficerSeen {
    CordonOfficerSeen {
        place_before: Vec2::new(30.0, 0.0),
        place: Vec2::new(40.0, 0.0),
        way: 0,
        travelled: 10.0,
        covered_last_step: 10.0,
        stands: stands.then_some(ports::StandingMotion::of(1).now()),
        carries: carries.map(|arm| ports::CordonCarries {
            is_right: true,
            arm,
        }),
    }
}

#[test]
fn one_with_the_poles_is_drawn_as_his_body_and_his_arm_and_one_without_as_a_policeman() {
    let mut seen = CordonSeen::default();
    seen.officers.push(officer(Some(6), false));
    let found = officers_drawn(&seen);
    let names: Vec<&str> = found.iter().map(|one| one.0.as_str()).collect();
    assert_eq!(found.len(), 2, "{names:?}");
    let body = names[0].strip_prefix("illustrated/policeman-carrying/right_east_");
    let arm = names[1].strip_prefix("illustrated/policeman-carrying/right_east_held000_");
    assert_eq!(body, arm, "the same picture of his walk: {names:?}");
    assert_ne!(body.expect("a walking picture"), "stand");
    assert!(
        drawn_names(&seen)
            .iter()
            .any(|name| name.contains("shadow")),
        "he casts one"
    );
    // The arm is laid at its corner from where his body is put.
    let foot = found[0].1.position + Vec2::new(4.0, 8.0) - ModelledFigure::Policeman.foot();
    assert_eq!(found[1].1.position, foot + CORNER);

    seen.officers[0] = officer(Some(0), true);
    let found = officers_drawn(&seen);
    assert!(found[0].0.ends_with("right_east_stand"), "{found:?}");
    assert!(
        found[1].0.ends_with("right_east_empty000_stand"),
        "{found:?}"
    );

    seen.officers[0] = officer(None, false);
    let found = officers_drawn(&seen);
    assert_eq!(found.len(), 1, "{found:?}");
    assert!(!found[0].0.contains("carrying"), "{found:?}");
}

/// The pieces of the loose tape, as their two ends along the slant.
fn pieces(seen: &CordonSeen) -> Vec<(Vec2, Vec2)> {
    all_drawn(seen, &FakeHands::default())
        .into_iter()
        .filter_map(|one| match one.what {
            Shape::Slanted { at, right, .. } => Some((at, at + right)),
            _ => None,
        })
        .collect()
}

fn pole_at(x: f64) -> CordonPoleSeen {
    CordonPoleSeen {
        place: Vec2::new(x, 0.0),
        falls: None,
    }
}

fn loose(to: CordonRibbonEnd, out: f64, sunk: f64) -> CordonSeen {
    let ribbon = CordonRibbonSeen {
        from: 0,
        to,
        out,
        sunk,
        lies: false,
        is_across: true,
    };
    CordonSeen {
        poles: vec![pole_at(0.0), pole_at(64.0)],
        ribbons: vec![ribbon],
        ..CordonSeen::default()
    }
}

/// How high the tape runs on a pole, to the middle of the band of its picture.
const AT_THE_HOUSING: f64 = -15.3 - 6.7;

#[test]
fn the_loose_tape_runs_from_a_poles_housing_sagging_as_far_as_it_has_run_out() {
    let whole = pieces(&loose(CordonRibbonEnd::Pole(1), 1.0, 0.0));
    let (from, to) = (whole[0].0, whole[whole.len() - 1].1);
    assert!(from.distance_to(Vec2::new(0.0, AT_THE_HOUSING)) < 0.1);
    assert!(to.distance_to(Vec2::new(64.0, AT_THE_HOUSING)) < 0.1);
    for pair in whole.windows(2) {
        assert!(pair[0].1.distance_to(pair[1].0) < 0.01, "no gap");
    }
    let low = whole.iter().map(|p| p.0.y()).fold(f64::MIN, f64::max);
    assert!((low - AT_THE_HOUSING - 1.5).abs() < 0.1, "{low}");

    let half = pieces(&loose(CordonRibbonEnd::Pole(1), 0.5, 0.0));
    assert!((half[half.len() - 1].1.x() - 32.0).abs() < 0.1);

    // Sunk, its middle lies on the ground and its ends stay up.
    let sunk = pieces(&loose(CordonRibbonEnd::Pole(1), 1.0, 1.0));
    let low = sunk.iter().map(|p| p.0.y()).fold(f64::MIN, f64::max);
    assert!((low - AT_THE_HOUSING - 15.3).abs() < 0.1, "{low}");
    assert!(sunk[0].0.distance_to(Vec2::new(0.0, AT_THE_HOUSING)) < 0.1);
}

#[test]
fn in_his_hand_it_ends_where_his_hand_is_in_the_picture_shown() {
    let hands = FakeHands::default();
    for (arm, up) in [(0, 0.0), (6, 5.9)] {
        let mut seen = loose(CordonRibbonEnd::Hand(0), 1.0, 0.0);
        seen.officers.push(officer(Some(arm), true));
        let drawn = pieces(&seen);
        let end = drawn[drawn.len() - 1].1;
        let hand = Vec2::new(40.0, -6.7 - up) + HAND;
        assert!(end.distance_to(hand) < 0.1, "{arm}: {end:?} {hand:?}");
    }
    let mut seen = loose(CordonRibbonEnd::Hand(0), 1.0, 0.0);
    seen.officers.push(officer(Some(0), false));
    all_drawn(&seen, &hands);
    let shown = ModelledFigure::Policeman.frame(FigurePose::Walking, 10.0);
    assert!(
        hands
            .0
            .borrow()
            .contains(&("right_east_empty000".to_string(), shown))
    );
}

#[test]
fn a_pole_falls_from_his_grip_to_stand_on_its_place() {
    let from = CordonHandSeen {
        place: Vec2::new(100.0, 0.0),
        carries: ports::CordonCarries {
            is_right: true,
            arm: 6,
        },
        way: 0,
        walked: None,
    };
    let foot = |since: f64| {
        let mut seen = CordonSeen::default();
        seen.poles.push(CordonPoleSeen {
            place: Vec2::new(130.0, 40.0),
            falls: Some(CordonFall {
                lasts: 0.3,
                since,
                from,
            }),
        });
        let drawn = all_drawn(&seen, &FakeHands::default());
        let Shape::Picture { on, .. } = drawn[0].what else {
            panic!("{drawn:?}");
        };
        assert_eq!(drawn[0].feet, 40.0, "it sorts by its place all the way");
        on.position + Vec2::new(on.size.x() / 2.0, on.size.y())
    };
    let start = from.place + HAND + Vec2::new(0.0, 9.4);
    assert!(foot(0.0).distance_to(start) < 0.1, "{:?}", foot(0.0));
    let halfway = foot(0.15);
    assert!(halfway.x() > start.x() && halfway.x() < 130.0);
    assert!(foot(0.35).y() < 40.0, "it bounces");
    assert!(foot(0.4).distance_to(Vec2::new(130.0, 40.0)) < 0.1);
}

#[test]
fn the_table_of_hands_answers_each_arm_its_corner_and_each_picture_of_his_walk_its_hand() {
    let json = Json::parse(r#"{"arms":{"a":{"at":[1,2],"hands":[[3,4],[5,6]]}}}"#).expect("JSON");
    let table = CordonHands::read(&json).expect("a table");
    assert_eq!(table.corner("a"), Vec2::new(1.0, 2.0));
    assert_eq!(table.hand("a", 0), Vec2::new(3.0, 4.0));
    assert_eq!(table.hand("a", 1), Vec2::new(5.0, 6.0));
    assert_eq!(
        (table.corner("b"), table.hand("a", 2)),
        (Vec2::ZERO, Vec2::ZERO)
    );
}

/// The crowd's look, writing down the whole of who it is handed.
struct Crowds(Rc<RefCell<Vec<CrowdSeen>>>);

impl Look<CrowdSeen> for Crowds {
    fn draw(&self, seen: &CrowdSeen, _: f64, _: &dyn Pictures, _: &mut DrawList) {
        self.0.borrow_mut().push(seen.clone());
    }
}

#[test]
fn a_grown_up_is_handed_to_the_crowds_look_as_they_walk_or_stand() {
    let handed = Rc::new(RefCell::new(Vec::new()));
    let pictures = baked();
    let look = CordonLook::new(
        Box::new(FakeHands::default()),
        Box::new(Crowds(handed.clone())),
        Box::new(Children(Asked::default())),
        &pictures,
    );
    let coat = base::Color {
        r: 0.5,
        g: 0.25,
        b: 1.0,
        a: 1.0,
    };
    let leaver = |doing| CordonLeaverSeen {
        who: ParkPersonSeen {
            place_before: Vec2::new(10.0, 20.0),
            place: Vec2::new(13.0, 24.0),
            facing: Vec2::new(0.0, 1.0),
            figure: "one",
            is_a_child: false,
            coat,
            doing,
            clock: 37.0,
        },
        dress: 12345,
    };
    let seen = CordonSeen {
        leavers: vec![leaver("walks"), leaver("stands")],
        ..CordonSeen::default()
    };
    let mut list = DrawList::default();
    list.begin(PictureNow::default());
    look.draw(&seen, 1.0, &pictures, &mut list);
    let handed = handed.borrow();
    let one = &handed[0];
    assert_eq!(
        (one.place_before, one.place),
        (Vec2::new(10.0, 20.0), Vec2::new(13.0, 24.0))
    );
    assert_eq!(
        (one.heading, one.way, one.dress),
        (Vec2::new(0.0, 1.0), 2, 12345)
    );
    assert_eq!((one.travelled, one.covered_last_step), (37.0, 5.0));
    assert!(one.coat == coat && one.is_shown && !one.is_standing);
    assert!(handed[1].is_standing);
    assert_ne!(one.id, handed[1].id, "two are two");
}

/// Nearly all of a barrier stands level, where the order of the list decides what lies in front: the taut tape is strung over
/// the poles it runs between, and a pole stands before the officer who dropped it and before his loose tape.
#[test]
fn of_what_stands_level_the_taut_tape_lies_over_its_poles_and_a_pole_over_who_dropped_it() {
    let mut seen = loose(CordonRibbonEnd::Pole(1), 1.0, 0.0);
    seen.tapes = vec![(Vec2::new(-64.0, 0.0), Vec2::new(0.0, 0.0))];
    seen.officers = vec![officer(Some(0), true)];
    let mut names: Vec<String> = all_drawn(&seen, &FakeHands::default())
        .into_iter()
        .filter(|one| one.layer == Layer::Entities)
        .map(|one| match one.what {
            Shape::Picture { picture, .. } => baked().name(picture).to_string(),
            _ => "loose".to_string(),
        })
        .collect();
    names.dedup();
    assert_eq!(
        names,
        [
            "illustrated/policeman-carrying/right_east_stand",
            "illustrated/policeman-carrying/right_east_empty000_stand",
            "loose",
            "closures/cordon_post",
            "closures/cordon_tape_across",
        ]
    );
}
