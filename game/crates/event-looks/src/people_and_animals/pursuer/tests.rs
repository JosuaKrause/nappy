//! A man who comes after her: his model in the pose he is handed, and whoever he holds.

use super::PursuerLook;
use crate::people_and_animals::testing::{Shot, near, place, seen, standing_at};
use base::{Color, Vec2};
use ports::{EventIs, EventSeen, FigurePose, ModelledFigure, StandsNow};
use rows::event_pictures;

fn running() -> PursuerLook {
    PursuerLook::new(|_, _| FigurePose::Running)
}

#[test]
fn each_row_draws_its_own_man_in_the_pose_he_is_handed_on_his_ground() {
    for (id, figure) in [
        ("alley_robbery", ModelledFigure::Robber),
        ("robber_giving_chase", ModelledFigure::Robber),
        ("policeman_giving_chase", ModelledFigure::Policeman),
        ("guardsman_giving_chase", ModelledFigure::Guard),
        ("masked_pursuer", ModelledFigure::Guard),
        ("door_guard", ModelledFigure::Guard),
        ("van_guard_giving_chase", ModelledFigure::Guard),
    ] {
        let mut one = seen(id);
        one.travelled = 30.0;
        one.way = 4;
        for pose in [FigurePose::Running, FigurePose::Standing] {
            let look = PursuerLook::new(if pose == FigurePose::Running {
                |_: &EventIs, _: &EventSeen| FigurePose::Running
            } else {
                |_: &EventIs, _: &EventSeen| FigurePose::Standing
            });
            let shot = Shot::of(&look, &one);
            let his = shot.pictures();
            assert_eq!(his.len(), 1, "{id}");
            assert_eq!(his[0].name, figure.picture(pose, 4, 30.0, None), "{id}");
            assert_eq!(his[0].is_mirrored, figure.is_mirrored(pose, 4));
            let foot = place() + figure.off_his_ground(pose, 4, 30.0) + figure.foot();
            assert!(near(his[0].on.position, standing_at(foot).position));
            assert_eq!(shot.shadows()[0].name, figure.shadow(pose, 4, 30.0).0);
        }
    }
}

#[test]
fn the_rule_of_the_pose_is_handed_what_the_event_is_and_what_is_seen_of_him() {
    let look = PursuerLook::new(|is, seen| match (is.at_her, seen.way) {
        (true, 2) => FigurePose::Lunging,
        _ => FigurePose::Standing,
    });
    let mut one = seen("door_guard");
    one.way = 2;
    let drawn = |one: &EventSeen, pose| {
        let name = ModelledFigure::Guard.picture(pose, one.way, 0.0, None);
        assert_eq!(Shot::of(&look, one).names(), [name]);
    };
    drawn(&one, FigurePose::Standing);
    one.is.at_her = true;
    drawn(&one, FigurePose::Lunging);
}

#[test]
fn a_man_who_walks_is_drawn_on_the_ground_between_two_steps() {
    let look = PursuerLook::new(|_, _| FigurePose::Walking);
    let mut one = seen("door_guard");
    (one.travelled, one.covered_last_step) = (30.0, 4.0);
    let figure = ModelledFigure::Guard;
    let name = |ground| figure.picture(FigurePose::Walking, 0, ground, None);
    assert_ne!(name(28.0), name(30.0));
    assert_eq!(Shot::between(&look, &one, 0.5).names(), [name(28.0)]);
}

#[test]
fn one_who_stands_holds_himself_as_it_is_seen() {
    let stands = StandsNow {
        breathes_out: true,
        ..StandsNow::default()
    };
    let figure = ModelledFigure::Guard;
    let mut one = seen("door_guard");
    one.way = 2;
    one.stands = vec![stands];
    let look = PursuerLook::new(|_, _| FigurePose::Standing);
    let expected = figure.picture(FigurePose::Standing, 2, 0.0, Some(stands));
    assert_ne!(expected, figure.picture(FigurePose::Standing, 2, 0.0, None));
    assert_eq!(Shot::of(&look, &one).names(), [expected]);
}

#[test]
fn whoever_he_holds_is_drawn_in_their_coat_behind_him_above_and_before_him_below() {
    let coat = Color::hex(0x2d5c88);
    let mut one = seen("door_guard");
    one.way = 0;
    one.holds = Some((Vec2::ZERO, coat));
    let body =
        |table: &[(&str, &'static str)]| crate::common::picture_of(table, "side").expect("a view");
    let figure = ModelledFigure::Guard;
    // Level with him, which is where the side view puts them, they are behind him.
    for (held_at, under) in [
        (Vec2::new(6.0, -4.0), true),
        (Vec2::new(6.0, 0.0), true),
        (Vec2::new(6.0, 4.0), false),
    ] {
        one.carried.held_at = held_at;
        for stepping in [false, true] {
            one.travelled = (0..200)
                .map(f64::from)
                .find(|covered| figure.is_passing(FigurePose::Running, *covered) == stepping)
                .expect("a step of the run");
            let shot = Shot::of(&running(), &one);
            let (coated, trim) = if stepping {
                (
                    body(event_pictures::HELD_PASSER_BY_BODY_BY_VIEW_B),
                    body(event_pictures::HELD_PASSER_BY_TRIM_BY_VIEW_B),
                )
            } else {
                (
                    body(event_pictures::HELD_PASSER_BY_BODY_BY_VIEW),
                    body(event_pictures::HELD_PASSER_BY_TRIM_BY_VIEW),
                )
            };
            let all = shot.pictures();
            let first = if under { 0 } else { 1 };
            assert_eq!((all[first].name.as_str(), all[first].tint), (coated, coat));
            assert_eq!(
                (all[first + 1].name.as_str(), all[first + 1].tint),
                (trim, Color::WHITE)
            );
            assert!(near(
                all[first].on.position,
                standing_at(place() + held_at).position
            ));
            // The oval under them, after his own long shadow.
            let shadows = shot.shadows();
            assert_eq!(shadows.len(), 2);
            let oval = shadows[1].on;
            assert!(oval.size.x() >= 2.0 * event_pictures::HELD_SHADOW_RADIUS);
            assert!(
                oval.center().distance_to(place() + held_at) < 6.0,
                "{oval:?}"
            );
        }
    }
}
