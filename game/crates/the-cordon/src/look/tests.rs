//! What is drawn. Carried from `test_carried_poles.gd`: every picture of an officer with the poles is baked and a
//! pole in his hand has its place in the hand table.

use super::*;
use paint::{FakePictures, PictureNow, Shape};
use std::cell::RefCell;
use std::rc::Rc;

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
    // He carries along the four sides only, and no picture of a slant is baked.
    let slants = ["south-east", "south-west", "north-west", "north-east"];
    let missing: Vec<&String> = look
        .missing()
        .iter()
        .filter(|name| !slants.iter().any(|slant| name.contains(slant)))
        .collect();
    assert!(missing.is_empty(), "{missing:?}");
    let hands = hands();
    for is_right in [false, true] {
        for way in [0, 2, 4, 6] {
            for arm in FIRST_WITH_A_POLE..=6 {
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
    assert_eq!(names, [TAPE_ACROSS, TAPE_ALONG, POLE]);
    assert_eq!(found[0].2.size.x(), 32.0, "as long as its stretch");
    assert_eq!(found[1].2.size.y(), 32.0);
    assert_eq!((found[0].1, found[1].1, found[2].1), (0.0, 32.0, 50.0));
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
