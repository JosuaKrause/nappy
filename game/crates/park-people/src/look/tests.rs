//! The pictures of one person, laid by the places the render wrote beside them (`places.json`), and that every picture of
//! the families is one somebody is drawn with and every one asked for is baked. Carries
//! `tests/test_park_person_look.gd`, `tests/test_park_kit.gd` and the look's half of `tests/test_park_swing.gd`.

use super::*;
use crate::placed::{CHILDREN, GROWN_UPS};
use crate::tests::{baked, json, pictures};
use base::{Json, Rect};
use paint::{FakePictures, Region};
use std::cell::RefCell;
use std::collections::BTreeSet;

const PLACE: Vec2 = Vec2::new(400.0, 300.0);
const COAT: base::Color = base::palette::COATS[2];

/// The render's places of one family of pictures.
struct Places(Json);

impl Places {
    fn of(family: &str) -> Self {
        Self(json(&format!("art/illustrated/{family}/places.json")))
    }
    fn pair(value: &Json) -> Vec2 {
        let pair = value.as_list().expect("a pair");
        let at = |i: usize| pair[i].as_f64().expect("a number");
        Vec2::new(at(0), at(1))
    }
    fn ground(&self, among: &str, group: &str) -> Vec2 {
        let group = self.0.get(among).and_then(|among| among.get(group));
        Self::pair(
            group
                .and_then(|group| group.get("ground"))
                .expect("a ground"),
        )
    }
    fn head(&self, name: &str) -> Vec2 {
        let head = self.0.get("heads").and_then(|heads| heads.get(name));
        Self::pair(head.unwrap_or_else(|| panic!("a head of {name}")))
    }
}

/// The table, remembering what it was asked for.
struct Asked {
    table: FakePictures,
    asked: RefCell<BTreeSet<String>>,
}

impl Pictures for Asked {
    fn find(&self, name: &str) -> Option<PictureId> {
        self.asked.borrow_mut().insert(name.to_owned());
        self.table.find(name)
    }
    fn region(&self, picture: PictureId) -> Region {
        self.table.region(picture)
    }
    fn name(&self, picture: PictureId) -> &str {
        self.table.name(picture)
    }
    fn of_the_ground(&self, _: i64, _: u32) -> Option<PictureId> {
        None
    }
}

/// One line as a case expects it: the picture's name without `illustrated/`, its upper left corner from the place, and
/// its tint, `w` white, `c` the coat, `s` a shadow.
type Line = (String, Vec2, char);

fn told(list: &DrawList, table: &dyn Pictures) -> Vec<Line> {
    let lines = list.drawn().iter().map(|drawn| {
        let Shape::Picture { picture, on, .. } = &drawn.what else {
            panic!("a picture");
        };
        let tint = if drawn.tint == base::palette::SHADOW {
            assert_eq!(drawn.layer, Layer::Shadows);
            's'
        } else {
            assert_eq!(drawn.layer, Layer::Entities);
            if drawn.tint == COAT { 'c' } else { 'w' }
        };
        assert_eq!(drawn.feet, PLACE.y());
        assert_eq!(on.size, table.region(*picture).size);
        let reach = Rect::new(PLACE.x() - 36.0, PLACE.y() - 42.0, 62.0, 74.0);
        assert!(reach.encloses(*on), "{} {on:?}", table.name(*picture));
        let name = table.name(*picture).trim_start_matches("illustrated/");
        (name.to_owned(), on.position - PLACE, tint)
    });
    lines.collect()
}

fn look(kind: Pose, who: &str, way: &str, play: &str, table: &dyn Pictures) -> FigureLook {
    let mut missing = Vec::new();
    let mut finder = Finder {
        pictures: table,
        missing: &mut missing,
    };
    let look = FigureLook::new(kind, who, way, play, &mut finder);
    assert!(missing.is_empty(), "{missing:?}");
    look
}

fn drawn(
    person: &FigureLook,
    pose: &'static str,
    head: &'static str,
    up: bool,
    gone: bool,
    table: &dyn Pictures,
) -> Vec<Line> {
    let now = Now {
        place: PLACE,
        coat: COAT,
        pose,
        look: head,
        breathes_in: up,
        has_left: gone,
    };
    let mut list = DrawList::default();
    person.draw(&now, table, &mut list);
    told(&list, table)
}

fn line(name: String, ground: Vec2, tint: char) -> Line {
    (name, -ground, tint)
}

/// The head of `who`, its middle at `head` from the person's place.
fn head_line(name: String, head: Vec2, up: bool) -> Line {
    let breath = if up { Vec2::new(0.0, -1.0) } else { Vec2::ZERO };
    let middle = Places::of("park-people").ground("pictures", "head");
    (name, head + breath - middle, 'w')
}

#[test]
fn who_sits_is_the_bench_then_coat_hands_head_and_what_stands_before_them() {
    let table = pictures();
    let (people, benches) = (Places::of("park-people"), Places::of("park-benches"));
    for who in GROWN_UPS {
        for way in [SOUTH, EAST, WEST, NORTH] {
            let person = look(Pose::Sitting, who, way, "digs", &table);
            let bench = line(
                format!("park-benches/bench_{way}"),
                benches.ground("pictures", "bench"),
                'w',
            );
            for pose in clock::SITTING_POSES {
                for seen in LOOKS {
                    for up in [false, true] {
                        if up && clock::is_on_the_way(pose) {
                            continue;
                        }
                        let near = clock::nearest_seated(pose);
                        let shadow = line(
                            format!("long-shadows/bench_{way}_{near}"),
                            benches.ground("shadows", "bench"),
                            's',
                        );
                        let folder = if way == SOUTH {
                            "park-people"
                        } else {
                            "park-benches"
                        };
                        let places = if way == SOUTH { &people } else { &benches };
                        let ground = places.ground("pictures", "sitter");
                        let held = format!("{folder}/sitter_{way}_{pose}");
                        let breath = if up { "_in" } else { "" };
                        let head = if way == NORTH {
                            let seen = if seen == "shut" { "open" } else { seen };
                            format!("park-benches/head_north_{who}_{seen}")
                        } else {
                            format!("park-people/head_{way}_{who}_{seen}")
                        };
                        let at = places.head(&format!("sitter_{way}_{pose}"));
                        let mut old = vec![
                            shadow,
                            bench.clone(),
                            line(format!("{held}{breath}_coat"), ground, 'c'),
                            line(format!("{held}_trim_{who}"), ground, 'w'),
                            head_line(head, at, up),
                        ];
                        if way != SOUTH {
                            old.push(line(
                                format!("park-benches/bench_{way}_before"),
                                benches.ground("pictures", "bench"),
                                'w',
                            ));
                        }
                        assert_eq!(drawn(&person, pose, seen, up, false, &table), old);
                    }
                }
                // The bench and its own shadow stay once they have gone.
                let empty = line(
                    format!("long-shadows/bench_{way}"),
                    benches.ground("shadows", "bench"),
                    's',
                );
                let old = [empty, bench.clone()];
                assert_eq!(drawn(&person, pose, "open", false, true, &table), old);
            }
        }
    }
}

#[test]
fn who_stands_is_drawn_with_a_cup_or_loose_arms_and_leaves_nothing() {
    let table = pictures();
    let people = Places::of("park-people");
    let ground = people.ground("pictures", "stander");
    let mut with_a_cup = BTreeSet::new();
    for who in GROWN_UPS {
        let cup = format!("illustrated/park-people/stander_south_stands_cup_trim_{who}");
        let arms = if table.find(&cup).is_some() {
            "cup"
        } else {
            "loose"
        };
        with_a_cup.insert(arms);
        for way in [SOUTH, EAST, WEST] {
            let person = look(Pose::Standing, who, way, "digs", &table);
            for pose in clock::STANDING_POSES {
                for up in [false, true] {
                    let held = format!("park-people/stander_{way}_{pose}_{arms}");
                    let breath = if up { "_in" } else { "" };
                    let at = people.head(&format!("stander_{way}_{pose}_{arms}"));
                    let old = [
                        line(
                            format!("long-shadows/park_stander_{way}_{pose}_{arms}"),
                            people.ground("shadows", "stander"),
                            's',
                        ),
                        line(format!("{held}{breath}_coat"), ground, 'c'),
                        line(format!("{held}_trim_{who}"), ground, 'w'),
                        head_line(format!("park-people/head_{way}_{who}_left"), at, up),
                    ];
                    assert_eq!(drawn(&person, pose, "left", up, false, &table), old);
                }
                assert!(drawn(&person, pose, "open", false, true, &table).is_empty());
            }
        }
    }
    assert_eq!(with_a_cup.len(), 2);
}

#[test]
fn who_kneels_leaves_the_pail_and_the_dug_sand() {
    let table = pictures();
    let people = Places::of("park-people");
    let ground = people.ground("pictures", "child");
    let shadow_ground = people.ground("shadows", "child");
    for who in CHILDREN {
        for way in [SOUTH, EAST, WEST] {
            for (play, poses) in clock::PLAYS
                .into_iter()
                .zip([clock::DIGGING.as_slice(), clock::SMOOTHING.as_slice()])
            {
                let person = look(Pose::Child, who, way, play, &table);
                for &pose in poses {
                    let held = format!("park-people/child_{way}_{pose}");
                    let at = people.head(&format!("child_{way}_{pose}"));
                    let shadow = format!("long-shadows/park_child_{way}_{play}");
                    let old = [
                        line(shadow.clone(), shadow_ground, 's'),
                        line(format!("{held}_coat"), ground, 'c'),
                        line(format!("{held}_trim_{who}"), ground, 'w'),
                        head_line(format!("park-people/head_{way}_{who}_shut"), at, false),
                    ];
                    assert_eq!(drawn(&person, pose, "shut", false, false, &table), old);
                    let left = [
                        line(format!("{shadow}_left"), shadow_ground, 's'),
                        line(format!("park-people/child_{way}_{play}_left"), ground, 'w'),
                    ];
                    assert_eq!(drawn(&person, pose, "open", false, true, &table), left);
                }
            }
        }
    }
}

#[test]
fn who_swings_sits_over_the_seat_and_who_pushes_stands_behind_it() {
    let table = pictures();
    let swings = Places::of("park-swings");
    let before_the_frame = Vec2::new(0.0, 1.0);
    for who in CHILDREN {
        let person = look(Pose::ChildSwinging, who, SOUTH, "digs", &table);
        let seat = |number: usize| {
            let hangs = number.min(32 - number);
            let ground = swings.ground("pictures", "seat") + before_the_frame;
            line(format!("park-swings/seat_{hangs}"), ground, 'w')
        };
        let shadow = |pose: &str| {
            let ground = swings.ground("shadows", "swings") + before_the_frame;
            line(format!("long-shadows/swings_{pose}"), ground, 's')
        };
        for (number, pose) in swing::SWINGS.into_iter().enumerate() {
            let ground = swings.ground("pictures", "swings") + before_the_frame;
            let at = swings.head(pose) - before_the_frame;
            let old = [
                shadow(pose),
                seat(number),
                line(format!("park-swings/{pose}_coat"), ground, 'c'),
                line(format!("park-swings/{pose}_trim_{who}"), ground, 'w'),
                head_line(format!("park-people/head_south_{who}_right"), at, false),
            ];
            assert_eq!(drawn(&person, pose, "right", false, false, &table), old);
        }
        for (number, pose) in swing::LEFT.into_iter().enumerate() {
            let old = [shadow(pose), seat(number)];
            assert_eq!(drawn(&person, pose, "open", false, true, &table), old);
        }
        let pusher = look(Pose::ChildPushing, who, SOUTH, "digs", &table);
        for pose in swing::PUSHING {
            let ground = swings.ground("pictures", "pushes");
            let old = [
                line(
                    format!("long-shadows/swings_{pose}"),
                    swings.ground("shadows", "pushes"),
                    's',
                ),
                line(format!("park-swings/{pose}_coat"), ground, 'c'),
                line(format!("park-swings/{pose}_trim_{who}"), ground, 'w'),
                head_line(
                    format!("park-people/head_south_{who}_open"),
                    swings.head(pose),
                    false,
                ),
            ];
            assert_eq!(drawn(&pusher, pose, "open", false, false, &table), old);
            assert!(drawn(&pusher, pose, "open", false, true, &table).is_empty());
        }
    }
}

#[test]
fn every_picture_asked_for_is_baked_and_every_one_baked_is_somebodys() {
    let table = Asked {
        table: pictures(),
        asked: RefCell::default(),
    };
    let mut missing = Vec::new();
    OnFoot::new(&mut Finder {
        pictures: &table,
        missing: &mut missing,
    });
    for who in GROWN_UPS {
        for way in [SOUTH, EAST, WEST, NORTH] {
            look(Pose::Sitting, who, way, "digs", &table);
        }
        for way in [SOUTH, EAST, WEST] {
            look(Pose::Standing, who, way, "digs", &table);
        }
    }
    for who in CHILDREN {
        for way in [SOUTH, EAST, WEST] {
            for play in clock::PLAYS {
                look(Pose::Child, who, way, play, &table);
            }
        }
        look(Pose::ChildSwinging, who, SOUTH, "digs", &table);
        look(Pose::ChildPushing, who, SOUTH, "digs", &table);
    }
    assert!(missing.is_empty(), "{missing:?}");
    // The swings without the seat somebody has are `street-things`' to draw.
    let never: Vec<String> = baked()
        .into_iter()
        .map(|(name, _)| name)
        .filter(|name| !table.asked.borrow().contains(name) && !name.ends_with("swings_taken"))
        .collect();
    assert!(never.is_empty(), "{never:?}");
}

#[test]
fn what_a_kneeling_child_digs_is_on_the_sand() {
    let people = Places::of("park-people");
    let ground = people.ground("pictures", "child");
    let sizes = baked();
    assert!(
        Playground::new(Rect::new(0.0, 0.0, 96.0, 96.0))
            .children()
            .is_empty()
    );
    let there = Playground::new(Rect::new(0.0, 0.0, 256.0, 192.0));
    let sandbox = there
        .pieces()
        .iter()
        .find(|piece| piece.thing() == "sandbox");
    let inside = sandbox.expect("a sandbox").foot().grow(-3.0);
    assert!(there.children().len() >= 2);
    for spot in there.children() {
        for play in clock::PLAYS {
            let name = format!("illustrated/park-people/child_{}_{play}_left", spot.way());
            let (_, of) = sizes.iter().find(|(here, _)| *here == name).expect("baked");
            let digs = Rect::new(
                spot.at().x() - ground.x() + of[2],
                spot.at().y() - ground.y() + of[3],
                of[4],
                of[5],
            );
            assert!(digs.has_area() && inside.encloses(digs), "{name}: {digs:?}");
        }
    }
}
