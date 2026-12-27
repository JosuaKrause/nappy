//! The protest and the firefight: who stands where in the row and at which feet, what the placards point at, the
//! caret under the front row, and the flashes at the muzzles.

use super::RankLook;
use crate::people_and_animals::testing::{Every, Shot, list, near, place, seen, size, standing_at};
use base::{Color, Vec2, palette};
use paint::{Look, Shape};
use ports::{Caret, EventSeen};
use rows::event_pictures;

fn protest() -> EventSeen {
    let mut one = seen("protest");
    one.body_place = place() + Vec2::new(0.0, 7.0);
    one
}

/// How many stand in the front row: enough to cover the body with pictures a fifth overlapping, two at the least.
fn across(one: &EventSeen) -> u32 {
    let wide = one.row.body().drawn_width();
    ((wide / (size().x() * 0.8)).round() as u32).max(2)
}

#[test]
fn a_protest_stands_in_two_rows_across_its_body_the_back_one_in_the_gaps_of_the_front() {
    let one = protest();
    let n = across(&one);
    assert!(n > 2);
    let half = one.row.body().drawn_width() * 0.5;
    let step = half * 2.0 / f64::from(n);
    let mut expected = Vec::new();
    for k in 1..n {
        expected.push(Vec2::new(-half + step * f64::from(k), -14.0));
    }
    for k in 0..n {
        expected.push(Vec2::new(-half + step * (f64::from(k) + 0.5), 0.0));
    }
    let shot = Shot::of(&RankLook, &one);
    let stood = shot.pictures();
    assert_eq!(stood.len(), expected.len());
    for (picture, foot) in stood.iter().zip(&expected) {
        let at = standing_at(one.body_place + *foot);
        assert!(near(picture.on.position, at.position), "{foot:?}");
    }
    // Each sorts at its own feet, and the shadow of the body lies with the first of them.
    let feet: Vec<f64> = shot
        .lines
        .iter()
        .filter(|line| matches!(line.what, Shape::Picture { .. }))
        .map(|line| line.feet)
        .collect();
    assert!(feet[..(n - 1) as usize].iter().all(|f| *f == 93.0));
    assert!(feet[(n - 1) as usize..].iter().all(|f| *f == 107.0));
    let shadows: Vec<_> = shot
        .lines
        .iter()
        .filter(|line| line.tint == palette::SHADOW)
        .collect();
    assert!(!shadows.is_empty());
    assert!(shadows.iter().all(|line| line.feet == 93.0));
}

#[test]
fn a_protester_shows_his_view_and_stride_or_points_at_what_the_placards_point_at() {
    let mut one = protest();
    let of =
        |table: &[(&str, &'static str)]| crate::common::picture_of(table, "side").expect("a view");
    let names = |one: &EventSeen| Shot::of(&RankLook, one).names();
    assert!(
        names(&one)
            .iter()
            .all(|n| n == of(event_pictures::PROTESTER_BY_VIEW))
    );
    one.covered_last_step = 1.0;
    one.carried.gait_phase = 0.5;
    assert!(
        names(&one)
            .iter()
            .all(|n| n == of(event_pictures::PROTESTER_BY_VIEW_B))
    );
    one.way = 4;
    assert!(
        Shot::of(&RankLook, &one)
            .pictures()
            .iter()
            .all(|p| p.is_mirrored)
    );
    let objective = place() + Vec2::new(300.0, -300.0);
    one.placards_point_at = Some(objective);
    let pointing = event_pictures::protester_texture(one.place, objective);
    assert_ne!(pointing, event_pictures::PROTESTER);
    assert!(names(&one).iter().all(|n| *n == pointing));
    assert!(
        Shot::of(&RankLook, &one)
            .pictures()
            .iter()
            .all(|p| !p.is_mirrored)
    );
}

#[test]
fn the_front_row_of_a_protest_covers_its_caret_and_the_back_row_does_not() {
    let mut one = protest();
    one.body_place = place();
    one.caret = Some(Caret {
        is_lethal: false,
        is_hollow: false,
        strength: 1.0,
    });
    let (table, mut all) = (Every::default(), list());
    RankLook.draw(&one, 1.0, &table, &mut all);
    all.sort();
    let lines = all.drawn();
    let at = |wanted: &dyn Fn(&paint::Drawn) -> bool| -> Vec<usize> {
        (0..lines.len()).filter(|i| wanted(&lines[*i])).collect()
    };
    let is_mark = |line: &paint::Drawn| {
        matches!(line.what, Shape::Outline(_)) && line.tint != palette::SHADOW
    };
    let marks = at(&is_mark);
    let front = at(&|line| matches!(line.what, Shape::Picture { .. }) && line.feet == place().y());
    let back = at(&|line| matches!(line.what, Shape::Picture { .. }) && line.feet < place().y());
    assert!(!marks.is_empty() && !front.is_empty() && !back.is_empty());
    assert!(
        marks.iter().all(|m| front.iter().all(|f| m < f)),
        "{marks:?} {front:?}"
    );
    assert!(
        marks.iter().all(|m| back.iter().all(|b| b < m)),
        "{marks:?} {back:?}"
    );
}

fn gunfight(intensity: f64, age: f64) -> EventSeen {
    let mut one = seen("firefight");
    one.body_place = place() + Vec2::new(0.0, 7.0);
    one.intensity = intensity;
    one.age = age;
    one
}

#[test]
fn two_gunmen_face_each_other_from_the_two_ends() {
    let one = gunfight(0.0, 0.0);
    let half = one.row.body().drawn_width() * 0.5;
    let shot = Shot::of(&RankLook, &one);
    let both = shot.pictures();
    assert_eq!(
        shot.names(),
        [event_pictures::GUNMAN, event_pictures::GUNMAN]
    );
    for (gunman, side) in both.iter().zip([-1.0, 1.0]) {
        let foot = one.body_place + Vec2::new(side * half * 0.62, 0.0);
        assert!(
            near(gunman.on.position, standing_at(foot).position),
            "{side}"
        );
        assert_eq!(gunman.is_mirrored, side > 0.0);
    }
    assert!(
        shot.outlines()
            .iter()
            .all(|(_, color)| *color == palette::SHADOW),
        "no flash"
    );
}

/// The middle and radius of a disc among the outlines.
fn discs(one: &EventSeen) -> Vec<(Vec2, f64, Color)> {
    let outlines = Shot::of(&RankLook, one).outlines();
    let disc = |(points, color): (Vec<Vec2>, Color)| {
        let sum = points.iter().fold(Vec2::ZERO, |a, p| a + *p);
        let middle = sum / points.len() as f64;
        (middle, points[0].distance_to(middle), color)
    };
    outlines
        .into_iter()
        .filter(|(_, color)| *color != palette::SHADOW)
        .map(disc)
        .collect()
}

#[test]
fn a_muzzle_flashes_where_its_flare_is_above_a_quarter_larger_the_stronger_it_is() {
    let half = gunfight(0.0, 0.0).row.body().drawn_width() * 0.5;
    let flare = |intensity: f64, age: f64, side: f64| {
        intensity * (0.6 + 0.4 * base::angles::sin(age * 17.0 + side * 2.1))
    };
    let mut seen_both = (false, false);
    for k in 0..40 {
        let (intensity, age) = (0.2 + f64::from(k % 5) * 0.2, f64::from(k) * 0.137);
        let one = gunfight(intensity, age);
        let mut expected = Vec::new();
        for side in [-1.0, 1.0] {
            let f = flare(intensity, age, side);
            if f <= 0.25 {
                seen_both.0 = true;
                continue;
            }
            seen_both.1 = true;
            let muzzle = one.body_place + Vec2::new(side * half * 0.62 + side * 15.0, -12.0);
            expected.push((muzzle, 3.0 + 4.0 * f, Color::hex(0xe8b64a)));
            expected.push((muzzle, 1.5 + 2.0 * f, Color::WHITE));
        }
        let got = discs(&one);
        assert_eq!(got.len(), expected.len(), "{intensity} {age}");
        for (g, e) in got.iter().zip(&expected) {
            assert!(
                near(g.0, e.0) && (g.1 - e.1).abs() < 0.001 && g.2 == e.2,
                "{g:?} {e:?}"
            );
        }
    }
    assert_eq!(seen_both, (true, true), "both sides of the line were asked");
}
