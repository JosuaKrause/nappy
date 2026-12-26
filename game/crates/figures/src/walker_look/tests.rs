//! Somebody of the crowd on foot: which frame the ground covered has come to, which walk they keep, that the two layers
//! and the shadow are of one view, walk and instant, and where they are drawn. Carried from `tests/test_walker_figure.gd`
//! and what `tests/test_walker_views.gd` asks of the pictures.

use super::*;
use base::{Color, Rect};
use paint::{FakePictures, Layer, Shape};
use ports::{BurstLeft, CrowdId, WalkerId};

fn table() -> FakePictures {
    let none = FakePictures::default();
    let mut finder = Finder::new(&none);
    WalkerLook::new(&mut finder);
    let size = Vec2::new(26.0, 42.0);
    FakePictures(
        finder
            .missing()
            .into_iter()
            .map(|name| (name, size))
            .collect(),
    )
}

/// Somebody walking east, who has covered nothing.
fn walker() -> CrowdSeen {
    CrowdSeen {
        id: CrowdId::Walker(WalkerId(0)),
        place: Vec2::ZERO,
        place_before: Vec2::ZERO,
        heading: Vec2::RIGHT,
        velocity: Vec2::ZERO,
        way: 0,
        is_shown: true,
        dress: 0,
        coat: Color::new(0.5, 0.2, 0.2),
        travelled: 0.0,
        covered_last_step: 0.0,
        is_standing: false,
        stands: StandsNow::default(),
        burst: BurstLeft::default(),
        caret: None,
    }
}

struct Rig {
    pictures: FakePictures,
    look: WalkerLook,
}

impl Rig {
    fn new() -> Self {
        let pictures = table();
        let mut finder = Finder::new(&pictures);
        let look = WalkerLook::new(&mut finder);
        assert!(finder.missing().is_empty());
        Self { pictures, look }
    }

    /// The shadow, the coat and what is over it, each by name, ground and tint.
    fn drawn(&self, seen: &CrowdSeen) -> Vec<(String, Rect, Color, Layer, f64)> {
        let mut list = DrawList::default();
        self.look
            .draw(seen, seen.place, 1.0, &self.pictures, &mut list);
        list.drawn()
            .iter()
            .map(|drawn| {
                let Shape::Picture { picture, on, .. } = drawn.what else {
                    panic!("a picture");
                };
                (
                    self.pictures.name(picture).to_owned(),
                    on,
                    drawn.tint,
                    drawn.layer,
                    drawn.feet,
                )
            })
            .collect()
    }

    fn body(&self, seen: &CrowdSeen) -> String {
        self.drawn(seen)[1].0.clone()
    }

    /// The frame shown by the body's name, `None` for a standing one.
    fn frame(&self, seen: &CrowdSeen) -> Option<i64> {
        let name = self.body(seen);
        name.rsplit('_').next().and_then(|last| last.parse().ok())
    }
}

/// A roll of each walk.
fn roll_of_walk(walk: i64) -> i64 {
    (0..)
        .find(|&roll| whole::posmod(hash::hash_whole(roll), 2) == walk)
        .expect("a roll of each walk")
}

#[test]
fn the_same_ground_shows_the_same_frame_and_ground_back_the_same_steps_back() {
    let rig = Rig::new();
    let mut seen = walker();
    let start = rig.body(&seen);
    seen.travelled = 9.0;
    let ahead = rig.body(&seen);
    assert_ne!(ahead, start);
    seen.travelled = 0.0;
    assert_eq!(rig.body(&seen), start);
}

#[test]
fn a_cycle_of_ground_shows_every_frame_once_in_order_and_never_the_stand() {
    let rig = Rig::new();
    let mut seen = walker();
    let mut shown = Vec::new();
    for step in 0..320 {
        seen.travelled = CYCLE * f64::from(step) / 320.0;
        let frame = rig.frame(&seen).expect("a frame of the walk");
        if shown.last() != Some(&frame) {
            shown.push(frame);
        }
    }
    // The first frame shows again as the cycle ends.
    let expected: Vec<i64> = (0..32).chain([0]).collect();
    assert_eq!(shown, expected);
}

#[test]
fn walking_they_are_on_the_pictures_own_place_and_never_half_a_frame_from_their_own() {
    let rig = Rig::new();
    let a_frame = CYCLE / 32.0;
    for way in 0..8_u8 {
        let mut seen = walker();
        seen.way = way;
        let along = eight_direction::way(i64::from(way));
        let mut furthest = 0.0_f64;
        for step in 0..200 {
            seen.travelled = 0.37 * f64::from(step);
            seen.place = along * seen.travelled;
            let body = &rig.drawn(&seen)[1].1;
            let foot = Vec2::new(
                body.position.x() + 13.0,
                body.end().y() - BELOW_THE_GROUND_POINT,
            );
            let off = (foot - seen.place).dot(along);
            furthest = furthest.max(off.abs());
            // Where they are drawn is a whole number of frames' ground from the start.
            let frames = (foot.dot(along)) / a_frame;
            assert!(
                (frames - frames.round()).abs() < 0.001,
                "way {way} {frames}"
            );
        }
        assert!(furthest > 0.25 * a_frame && furthest <= 0.5 * a_frame + 0.001);
        seen.is_standing = true;
        let body = &rig.drawn(&seen)[1].1;
        assert_eq!(body.position.x() + 13.0, seen.place.x());
    }
}

#[test]
fn between_two_steps_the_walk_is_between_them() {
    let rig = Rig::new();
    let mut seen = walker();
    seen.travelled = CYCLE / 2.0;
    seen.covered_last_step = CYCLE / 2.0;
    let mut list = DrawList::default();
    let mut shown_at = |between| {
        list.clear();
        rig.look
            .draw(&seen, seen.place, between, &rig.pictures, &mut list);
        let Shape::Picture { picture, .. } = list.drawn()[1].what else {
            panic!("a picture");
        };
        rig.pictures
            .name(picture)
            .rsplit('_')
            .next()
            .map(str::to_owned)
    };
    assert_eq!(shown_at(0.0).as_deref(), Some("0"));
    assert_eq!(shown_at(0.5).as_deref(), Some("8"));
    assert_eq!(shown_at(1.0).as_deref(), Some("16"));
}

#[test]
fn a_mirrored_way_is_the_walk_half_a_cycle_on_so_that_the_same_leg_stays_forward() {
    let rig = Rig::new();
    let mut seen = walker();
    seen.travelled = CYCLE / 8.0;
    for (way, frame) in [
        (0, 4),
        (1, 4),
        (2, 4),
        (3, 20),
        (4, 20),
        (5, 20),
        (6, 4),
        (7, 4),
    ] {
        seen.way = way;
        assert_eq!(rig.frame(&seen), Some(frame), "way {way}");
        let is_mirrored = {
            let mut list = DrawList::default();
            rig.look
                .draw(&seen, seen.place, 1.0, &rig.pictures, &mut list);
            let Shape::Picture { turn, .. } = list.drawn()[1].what else {
                panic!("a picture");
            };
            turn.is_mirrored
        };
        assert_eq!(is_mirrored, (3..=5).contains(&way), "way {way}");
    }
}

#[test]
fn a_person_keeps_the_walk_of_their_roll_and_neither_walk_is_rare() {
    let rig = Rig::new();
    let mut seen = walker();
    let mut counts = [0, 0];
    // Even rolls alone: the walk is the roll's hash and not its parity.
    for roll in (0..600).step_by(2) {
        seen.dress = roll;
        let walk = usize::from(rig.body(&seen).contains("_library_"));
        counts[walk] += 1;
        seen.travelled = 20.0;
        assert_eq!(usize::from(rig.body(&seen).contains("_library_")), walk);
        seen.travelled = 0.0;
    }
    assert!(counts.iter().all(|&count| count > 100), "{counts:?}");
}

#[test]
fn coat_and_what_is_over_it_are_of_one_view_walk_and_frame_and_only_the_coat_is_tinted() {
    let rig = Rig::new();
    let mut seen = walker();
    for way in 0..8 {
        for walk in 0..2 {
            seen.way = way;
            seen.dress = roll_of_walk(walk);
            seen.travelled = 3.0 + f64::from(way);
            let drawn = rig.drawn(&seen);
            let [shadow, body, trim] = &drawn[..] else {
                panic!("three layers");
            };
            assert_eq!(body.0.replace("_body_", "_trim_"), trim.0);
            let walks = ["_by_hand_", "_library_"];
            assert!(body.0.contains(walks[walk as usize]), "{}", body.0);
            assert_eq!(body.2, seen.coat);
            assert_eq!(trim.2, Color::WHITE);
            assert_eq!(body.1, trim.1);
            assert_eq!((body.3, trim.3), (Layer::Entities, Layer::Entities));
            assert_eq!(shadow.3, Layer::Shadows);
            // Sorted by where the person stands, not by the lower edge of the canvas.
            assert_eq!((body.4, trim.4), (seen.place.y(), seen.place.y()));
        }
    }
}

#[test]
fn the_shadow_is_of_the_pose_drawn_and_has_a_picture_of_its_own_for_every_way() {
    let rig = Rig::new();
    let mut seen = walker();
    seen.travelled = 5.0;
    let mut ways = Vec::new();
    for way in 0..8 {
        seen.way = way;
        let drawn = rig.drawn(&seen);
        let (shadow, body) = (&drawn[0].0, &drawn[1].0);
        let word = SHADOW_WAYS[usize::from(way)];
        let pose = shadow
            .strip_prefix(&format!("illustrated/long-shadows/walker_{word}_"))
            .expect("the way's own");
        assert!(body.ends_with(pose), "{shadow} under {body}");
        ways.push(shadow.clone());
    }
    ways.sort();
    ways.dedup();
    assert_eq!(ways.len(), 8);
    // Standing, one shadow whatever they do, since a pixel of the chest does not show in it.
    seen.is_standing = true;
    seen.way = 0;
    let still = rig.drawn(&seen)[0].0.clone();
    seen.stands.breathes_out = true;
    seen.stands.looks = LooksTo::Left;
    assert_eq!(rig.drawn(&seen)[0].0, still);
}

#[test]
fn somebody_who_stands_shows_how_they_stand_and_the_side_view_no_weight() {
    let rig = Rig::new();
    let mut seen = walker();
    seen.is_standing = true;
    seen.way = 2;
    seen.travelled = 7.0;
    let name = |seen: &CrowdSeen| rig.drawn(seen)[2].0.clone();
    assert_eq!(
        name(&seen),
        "illustrated/crowd-walkers/walker_front_trim_stand"
    );
    seen.stands = StandsNow {
        breathes_out: true,
        weight: StandsOn::Right,
        looks: LooksTo::Left,
        has_its_eyes_shut: true,
    };
    assert_eq!(
        name(&seen),
        "illustrated/crowd-walkers/walker_front_trim_stand_on_right_out_looks_left"
    );
    seen.way = 0;
    assert_eq!(
        name(&seen),
        "illustrated/crowd-walkers/walker_side_trim_stand_out_looks_left"
    );
    // The body has no head, so no look in its name.
    assert_eq!(
        rig.drawn(&seen)[1].0,
        "illustrated/crowd-walkers/walker_side_body_stand_out"
    );
}

#[test]
fn a_cycle_is_the_ground_the_models_legs_cover_so_no_foot_slides_over_many() {
    let rig = Rig::new();
    let mut seen = walker();
    // Ten cycles of 34.907 px each.
    seen.travelled = 349.07;
    assert_eq!(rig.frame(&seen), Some(0));
    seen.travelled = 349.07 + 34.907 / 2.0;
    assert_eq!(rig.frame(&seen), Some(16));
}

#[test]
fn the_canvas_ends_7_px_under_the_person_and_the_shadow_is_registered_at_its_ground_point() {
    let rig = Rig::new();
    let mut seen = walker();
    (seen.place, seen.is_standing) = (Vec2::new(100.0, 200.0), true);
    let drawn = rig.drawn(&seen);
    assert_eq!(drawn[1].1.end().y(), 207.0);
    assert_eq!(drawn[0].1.position, seen.place - Vec2::new(26.0, 7.0));
}

#[test]
fn walking_the_shadow_goes_with_the_planted_foot() {
    let rig = Rig::new();
    let mut seen = walker();
    for step in 0..40 {
        seen.travelled = 0.37 * f64::from(step);
        let drawn = rig.drawn(&seen);
        let apart = drawn[0].1.position - drawn[1].1.position;
        // The body's canvas begins 13 px left of the ground under it and 35 px over it, the shadow's 26 and 7.
        assert!(
            apart.distance_to(Vec2::new(-13.0, 28.0)) < 0.001,
            "{apart:?}"
        );
    }
}
