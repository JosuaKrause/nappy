//! Where the picture is while she walks, stands, is in a hut and is put down. Carries the rules of
//! `tests/test_camera_tick_place.gd`, `tests/test_camera_view_gap.gd` and the camera's part of `tests/test_stroller.gd`.

use super::*;
use ports::InView;

const STEP: f64 = 1.0 / 30.0;
const HOME: Vec2 = Vec2::new(1000.0, 800.0);
const EAST: Vec2 = Vec2::new(1.0, 0.0);
const NORTH: Vec2 = Vec2::new(0.0, -1.0);

fn going(place: Vec2, way: Vec2) -> Followed {
    Followed {
        place,
        facing: way,
        went: way * tuning::WALK_SPEED,
        has_stepped: true,
    }
}

fn step(camera: &mut Camera, her: &Followed) {
    camera.follow(her, STEP);
    camera.ease(STEP);
    camera.note();
    camera.end_the_step(STEP);
}

/// Walks `way` for `steps` and answers where she is.
fn walk(camera: &mut Camera, from: Vec2, way: Vec2, steps: usize) -> Vec2 {
    (0..steps).fold(from, |at, _| {
        let at = at + way * tuning::WALK_SPEED * STEP;
        step(camera, &going(at, way));
        at
    })
}

fn camera() -> Camera {
    Camera::new(HOME, Vec2::new(60.0, 40.0))
}

#[test]
fn put_down_it_stands_on_her_until_her_first_step() {
    let mut camera = camera();
    walk(&mut camera, HOME, EAST, 50);
    camera.put_down(HOME);
    assert_eq!((camera.place(), camera.margin()), (HOME, 6.5));
    let turning = Followed {
        went: Vec2::ZERO,
        has_stepped: false,
        ..going(HOME, NORTH)
    };
    for _ in 0..30 {
        step(&mut camera, &turning);
    }
    assert_eq!(camera.place(), HOME);
}

#[test]
fn it_leads_her_and_leads_farther_the_longer_she_goes_on() {
    let mut camera = camera();
    let at = walk(&mut camera, HOME, EAST, 30);
    let early = camera.place().x() - at.x();
    assert!(early > 0.0);
    let at = walk(&mut camera, at, EAST, 150);
    let late = camera.place().x() - at.x();
    assert!(late > early + 30.0, "{early} {late}");
    assert!(late <= longest_lead_for(EAST).x(), "{late}");
}

#[test]
fn up_the_screen_it_leads_farther_than_down() {
    let lead = |way: Vec2| {
        let mut camera = camera();
        let at = walk(&mut camera, HOME, way, 200);
        (camera.place() - at).length()
    };
    assert!(lead(NORTH) > lead(NORTH * -1.0) + 10.0);
}

#[test]
fn the_drawn_picture_stays_within_the_margin_of_the_noted_place() {
    let mut camera = camera();
    // She comes to her pace in a few steps, as her own step has her do.
    let mut at = HOME;
    for share in [0.2, 0.4, 0.6, 0.8] {
        at += EAST * (share * tuning::WALK_SPEED * STEP);
        step(&mut camera, &going(at, EAST));
    }
    for (way, steps) in [(EAST, 40), (NORTH, 30), (EAST * -1.0, 50)] {
        for _ in 0..steps {
            let margin = camera.margin();
            let from = camera.place();
            at = walk(&mut camera, at, way, 1);
            for between in [0.0, 0.5] {
                let off = (camera.drawn_from(between) - from).abs();
                assert!(off.x() <= margin && off.y() <= margin, "{off:?} {margin}");
            }
        }
    }
    // What is drawn at the end of one step is where the next one begins, and put down it is there at once.
    let end = camera.drawn_from(1.0);
    walk(&mut camera, at, EAST, 1);
    assert_eq!(camera.drawn_from(0.0), end);
    camera.put_down(HOME);
    assert_eq!(
        (camera.drawn_from(0.0), camera.drawn_from(1.0)),
        (HOME, HOME)
    );
}

#[test]
fn onto_a_hut_and_back_it_eases_without_a_jump() {
    let mut camera = camera();
    let at = walk(&mut camera, HOME, EAST, 90);
    let hut = at + Vec2::new(150.0, -60.0);
    let standing = Followed {
        went: Vec2::ZERO,
        ..going(at, EAST)
    };
    let mut last = camera.place();
    let mut widest = 0.0f64;
    let mut run = |camera: &mut Camera, steps: usize| {
        for _ in 0..steps {
            step(camera, &standing);
            widest = widest.max(camera.place().distance_to(last));
            last = camera.place();
        }
    };
    camera.focus_on(hut);
    run(&mut camera, 8);
    assert_ne!(camera.place(), hut);
    run(&mut camera, 10);
    assert_eq!(camera.place(), hut);
    camera.release();
    run(&mut camera, 16);
    assert!(camera.place().distance_to(at) < 10.0);
    // 160 px in half a second, at one and a half times the pace in the middle.
    assert!(widest < 200.0 * 1.5 * STEP * 2.0 + 1.0, "{widest}");
}

/// Whatever way she went before the hut, back from it the picture leads her as it does one who begins to walk.
#[test]
fn back_from_a_hut_its_lead_begins_anew() {
    let mut camera = camera();
    let at = walk(&mut camera, HOME, NORTH, 120);
    let standing = Followed {
        went: Vec2::ZERO,
        ..going(at, NORTH)
    };
    camera.focus_on(at + EAST * 40.0);
    step(&mut camera, &standing);
    camera.release();
    for _ in 0..16 {
        step(&mut camera, &standing);
    }
    assert_eq!(camera.place(), at);
    let mut fresh = Camera::new(at, Vec2::new(60.0, 40.0));
    for _ in 0..20 {
        step(&mut camera, &standing);
        step(&mut fresh, &standing);
        assert_eq!(camera.place(), fresh.place());
    }
    assert!(camera.place().y() < at.y() - 1.0);
}

#[test]
fn a_shake_moves_the_picture_and_leaves_no_trace() {
    let (mut one, mut two) = (camera(), camera());
    two.shake(1.0);
    let at = walk(&mut one, HOME, EAST, 3);
    walk(&mut two, HOME, EAST, 3);
    assert_ne!(one.place(), two.place());
    walk(&mut one, at, EAST, 40);
    walk(&mut two, at, EAST, 40);
    assert!(one.place().distance_to(two.place()) < 0.001);
}

#[test]
fn it_never_shows_past_an_interiors_walls_and_centers_one_smaller_than_the_picture() {
    let mut camera = camera();
    camera.stays_within(Some(Rect::new(900.0, 700.0, 1000.0, 200.0)));
    camera.put_down(HOME);
    assert_eq!(camera.place(), Vec2::new(900.0 + 320.0, 800.0));
    // A wall between two whole px is taken as at the one nearer to zero.
    camera.stays_within(Some(Rect::new(900.75, 700.0, 1000.0, 200.0)));
    camera.put_down(HOME);
    assert_eq!(camera.place(), Vec2::new(900.0 + 320.0, 800.0));
    camera.stays_within(None);
    camera.put_down(HOME);
    assert_eq!(camera.place(), HOME);
}

#[test]
fn what_is_in_view_is_the_noted_picture() {
    let mut camera = camera();
    camera.shows(Vec2::new(100.0, 50.0));
    camera.put_down(HOME);
    let view = camera.view(None);
    assert_eq!(view.picture(), Rect::new(900.0, 750.0, 200.0, 100.0));
    assert_eq!(view.margin(), camera.margin());
}

#[test]
fn a_scene_can_begin_with_the_lead_at_rest() {
    let mut camera = camera();
    camera.rest_the_lead(&going(HOME, NORTH));
    camera.note();
    let lead = camera.place() - HOME;
    assert!(lead.y() < -tuning::CAMERA_LOOK_AHEAD_UP, "{lead:?}");
}

#[test]
fn down_the_screen_it_leads_her_by_seven_tenths_of_what_it_does_across() {
    let at_rest = |way: Vec2| {
        let mut camera = camera();
        camera.rest_the_lead(&going(HOME, way));
        camera.note();
        camera.place() - HOME
    };
    let (across, down) = (at_rest(EAST).x(), at_rest(NORTH * -1.0).y());
    assert!((down - across * 0.7).abs() < 0.001, "{down} of {across}");
}

/// Under three tenths of her walk she is not going a way: the lead stays the one she has standing.
#[test]
fn only_from_three_tenths_of_her_walk_on_does_the_lead_grow() {
    let led = |share: f64| {
        let mut camera = camera();
        let her = Followed {
            went: EAST * tuning::WALK_SPEED * share,
            ..going(HOME, EAST)
        };
        for _ in 0..300 {
            step(&mut camera, &her);
        }
        camera.place().x() - HOME.x()
    };
    let standing = led(0.0);
    assert!((led(0.29) - standing).abs() < 0.01, "{}", led(0.29));
    assert!(led(0.31) > standing + 30.0, "{}", led(0.31));
}
