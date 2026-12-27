//! Pigeons and squirrels, each at its own place in the flock.

use super::FlockLook;
use crate::common::picture_of;
use crate::people_and_animals::testing::{Picture, Shot, near, place, seen, standing_at};
use base::Vec2;
use ports::{BirdSeen, EventPhase, EventSeen};
use rows::event_pictures;

fn of(table: &[(&str, &'static str)], view: &str) -> &'static str {
    picture_of(table, view).expect("a view")
}

fn bird(lift: f64, wingbeat: f64) -> BirdSeen {
    BirdSeen {
        place: Vec2::new(10.0, 4.0),
        lift,
        heading: Vec2::RIGHT,
        wingbeat,
        ..BirdSeen::default()
    }
}

fn pigeons(one: BirdSeen) -> (Picture, Vec<base::Rect>) {
    let mut flock = seen("pigeon_flock");
    flock.flock = vec![one];
    let shot = Shot::of(&FlockLook, &flock);
    let shadows = shot.shadows().into_iter().map(|p| p.on).collect();
    (shot.pictures().remove(0), shadows)
}

#[test]
fn a_pigeons_wings_are_up_only_in_the_air_on_the_upper_beat_and_its_shadow_shrinks_as_it_climbs() {
    let up = of(event_pictures::PIGEON_BY_VIEW, "side");
    let down = of(event_pictures::PIGEON_DOWN_BY_VIEW, "side");
    for (lift, wingbeat, name) in [
        (0.0, 1.0, down),
        (10.0, 1.0, up),
        (10.0, 4.0, down),
        (10.0, 0.0, up),
    ] {
        let (picture, _) = pigeons(bird(lift, wingbeat));
        assert_eq!(picture.name, name, "{lift} {wingbeat}");
        let foot = place() + Vec2::new(10.0, 4.0 - lift);
        assert!(near(picture.on.position, standing_at(foot).position));
    }
    let wide = |lift: f64| {
        pigeons(bird(lift, 0.0))
            .1
            .first()
            .map_or(0.0, |on| on.size.x())
    };
    let on_the_ground = base::GroundShape::point(5.0).shadow_ovals(Vec2::ZERO)[0]
        .size
        .x();
    assert!((wide(0.0) - on_the_ground).abs() < 0.001);
    assert!((wide(23.0) - on_the_ground * 0.5).abs() < 0.001);
    assert!(wide(40.0) > 0.0);
    assert_eq!(wide(46.0), 0.0);
}

fn squirrels(runs: bool, stepping: bool) -> (Vec<String>, usize) {
    let mut flock = seen("squirrels");
    if runs {
        flock.phase = EventPhase::Leaving;
    }
    if stepping {
        flock.covered_last_step = 1.0;
        flock.carried.gait_phase = 0.5;
    }
    let mut second = bird(0.0, 0.0);
    second.place = Vec2::new(10.0, 8.0);
    flock.flock = vec![bird(0.0, 0.0), second];
    let shot = Shot::of(&FlockLook, &flock);
    (shot.names(), shot.shadows().len())
}

#[test]
fn squirrels_sit_until_they_scatter_and_every_other_one_is_a_step_ahead() {
    let sits = of(event_pictures::SQUIRREL_SITTING_BY_VIEW, "side");
    let a = of(event_pictures::SQUIRREL_RUNNING_BY_VIEW, "side");
    let b = of(event_pictures::SQUIRREL_RUNNING_BY_VIEW_B, "side");
    assert_eq!(squirrels(false, false), (vec![sits.into(), sits.into()], 2));
    assert_eq!(squirrels(true, false).0, [a, b]);
    assert_eq!(squirrels(true, true).0, [b, a]);
}

#[test]
fn each_faces_the_way_carried_for_it_and_its_heading_where_none_is() {
    let mut flock: EventSeen = seen("squirrels");
    flock.flock = vec![bird(0.0, 0.0), bird(0.0, 0.0)];
    flock.carried.bird_ways = vec![4];
    let all = Shot::of(&FlockLook, &flock).pictures();
    assert_eq!([all[0].is_mirrored, all[1].is_mirrored], [true, false]);
}
