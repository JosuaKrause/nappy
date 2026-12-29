//! Where the picture is while she walks, stands, is in a hut and is put down. Carries the rules of
//! `tests/test_camera_tick_place.gd`, `tests/test_camera_view_gap.gd` and the camera's part of `tests/test_stroller.gd`.
//! One walk is held to the old game's own digits, since how far the picture trails her and how wide its margin is have no
//! rule but what the old camera did.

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
    // What is drawn at the end of one step is where the next one begins, halfway between the two it is in the middle, and
    // put down it is there at once.
    let end = camera.drawn_from(1.0);
    walk(&mut camera, at, EAST, 1);
    assert_eq!(camera.drawn_from(0.0), end);
    let middle = (camera.drawn_from(0.0) + camera.drawn_from(1.0)) * 0.5;
    assert!(camera.drawn_from(0.5).distance_to(middle) < 0.001);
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
    // What sets one off says how strong it is.
    let after_a_step = |share: f64| {
        let mut camera = camera();
        camera.shake(share);
        step(&mut camera, &standing(HOME));
        camera.place()
    };
    let off = |share: f64| after_a_step(share).distance_to(after_a_step(0.0));
    assert!((off(0.5) * 2.0 - off(1.0)).abs() < 0.001 && off(1.0) > 0.5);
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

/// Near a wall the picture stops at it, on each of the four sides, and short of it the picture is on her.
#[test]
fn near_each_of_an_interiors_walls_it_stops_at_it() {
    let mut camera = camera();
    // From 200.5 to 1800.75 across and from 100.25 to 1300.5 down: taken as 200 to 1800 and as 100 to 1300.
    camera.stays_within(Some(Rect::new(200.5, 100.25, 1600.25, 1200.25)));
    for (her, middle) in [
        ((519.0, 700.0), (520.0, 700.0)),
        ((521.0, 700.0), (521.0, 700.0)),
        ((1479.0, 700.0), (1479.0, 700.0)),
        ((1790.0, 700.0), (1480.0, 700.0)),
        ((1000.0, 110.0), (1000.0, 280.0)),
        ((1000.0, 281.0), (1000.0, 281.0)),
        ((1000.0, 1119.0), (1000.0, 1119.0)),
        ((1000.0, 1290.0), (1000.0, 1120.0)),
    ] {
        camera.put_down(Vec2::new(her.0, her.1));
        assert_eq!(camera.place(), Vec2::new(middle.0, middle.1), "{her:?}");
    }
}

#[test]
fn what_is_in_view_is_the_noted_picture() {
    let mut camera = camera();
    camera.shows(Vec2::new(100.0, 50.0));
    camera.put_down(HOME);
    let view = camera.view(None);
    assert_eq!(view.picture(), Rect::new(900.0, 750.0, 200.0, 100.0));
    // On the way it is the place noted that is in view, with its margin and what the controls cover.
    walk(&mut camera, HOME, EAST, 20);
    let covered = Some([
        Rect::new(0.0, 0.0, 9.0, 9.0),
        Rect::new(50.0, 0.0, 9.0, 9.0),
    ]);
    let view = camera.view(covered);
    let corner = camera.place() - Vec2::new(100.0, 50.0);
    assert_eq!(view.picture(), Rect::at(corner, Vec2::new(200.0, 100.0)));
    assert_eq!(view.margin(), camera.margin());
    assert!(view.margin() > 7.0);
    assert_eq!(view.covered, covered);
}

#[test]
fn a_scene_can_begin_with_the_lead_at_rest() {
    let mut camera = camera();
    camera.rest_the_lead(&going(HOME, NORTH));
    camera.note();
    let lead = camera.place() - HOME;
    assert!(lead.y() < -tuning::CAMERA_LOOK_AHEAD_UP, "{lead:?}");
}

/// At rest the lead down the screen is seven tenths of the one across, straight up it reaches farther than down by the
/// further reach, and half way up, at 30 degrees, by a quarter of it.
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
    let further = tuning::CAMERA_LOOK_AHEAD_UP;
    let up = -at_rest(NORTH).y();
    assert!((up - down - further).abs() < 0.001, "{up} {down}");
    let half_up = Vec2::new(0.75f64.sqrt(), -0.5);
    let slant = at_rest(half_up);
    assert!((slant.x() - across * half_up.x()).abs() < 0.001);
    let over = -slant.y() - down * 0.5;
    assert!((over - further * 0.25).abs() < 0.001, "{over}");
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

/// Where the old game's camera looked from and its margin, by their digits, at a step of this walk: asked of its engine by
/// a probe that is not checked in, her own step stopped and she put where the walk puts her.
const OLD_CAMERA: [(usize, u32, u32, u64); 13] = [
    (1, 0x447b_d69c, 0x4448_0000, 0x4043_cb7c_0000_0000),
    (2, 0x447d_d17c, 0x4448_0000, 0x4034_1470_0000_0000),
    (11, 0x4486_5bb8, 0x4448_0000, 0x402d_5c90_0000_0000),
    (16, 0x4489_80c6, 0x4448_0000, 0x402b_9250_0000_0000),
    (30, 0x4492_1cd6, 0x4448_0000, 0x402c_b9a0_0000_0000),
    (31, 0x4491_d178, 0x4446_8cf1, 0x4033_32fd_4000_0000),
    (33, 0x4491_0a80, 0x4443_048e, 0x4033_a038_7c00_0000),
    (45, 0x448e_50d6, 0x442f_4bc0, 0x402f_29dc_c000_0000),
    (50, 0x448d_51c6, 0x4428_6491, 0x402d_8bd5_2800_0000),
    (51, 0x4492_1387, 0x4424_6992, 0x4065_f2b6_9300_0000),
    (52, 0x4494_6d28, 0x4421_faa6, 0x4043_20d1_8000_0000),
    (55, 0x4496_51a8, 0x441d_2f9a, 0x402e_9004_0000_0000),
    (60, 0x4496_4eae, 0x4416_f037, 0x402b_a0c7_e000_0000),
];

/// East from rest at 4 px a step, then north, and in the 51st step set down elsewhere at once.
#[test]
fn walked_and_set_down_elsewhere_it_looks_from_where_the_old_games_camera_did() {
    let mut camera = camera();
    let mut at = HOME;
    for index in 1..=60 {
        let way = if index <= 30 { EAST } else { NORTH };
        if index == 51 {
            at = Vec2::new(1200.0, 700.0);
            camera.went_to(at, STEP);
        }
        at += way * 4.0;
        let her = Followed {
            went: way * 120.0,
            ..going(at, way)
        };
        step(&mut camera, &her);
        if let Some(&(_, x, y, margin)) = OLD_CAMERA.iter().find(|old| old.0 == index) {
            let old = Vec2 {
                x: f32::from_bits(x),
                y: f32::from_bits(y),
            };
            let now = (camera.place(), camera.margin().to_bits());
            assert_eq!(now, (old, margin), "step {index}");
        }
    }
}

/// The furthest lead said for a way is the one she comes to have, at the longest reach a run may ask for: held against
/// one led the same way, who goes no way of her own and so is not led by the camera.
#[test]
fn at_the_longest_reach_it_leads_her_as_far_as_it_says() {
    let longest = Vec2::new(
        tuning::CAMERA_LEAD_GROWS_ACROSS_MOST,
        tuning::CAMERA_LEAD_GROWS_DOWN,
    );
    for way in [EAST, NORTH, NORTH * -1.0] {
        let mut leading = Camera::new(HOME, longest);
        let mut not = Camera::new(HOME, longest);
        let mut at = HOME;
        for _ in 0..300 {
            at += way * 4.0;
            step(&mut leading, &going(at, way));
            let led = Followed {
                went: Vec2::ZERO,
                has_stepped: false,
                ..going(at, way)
            };
            step(&mut not, &led);
        }
        let lead = leading.place() - not.place();
        let said = longest_lead_for(way);
        assert!(lead.distance_to(said) < 0.01, "{lead:?} {said:?}");
    }
}

/// An ease of the lead never overshoots where it is going.
#[test]
fn however_long_a_step_the_lead_comes_in_whole_and_no_farther() {
    let standing = Followed {
        went: Vec2::ZERO,
        ..going(HOME, NORTH)
    };
    let mut rested = camera();
    rested.rest_the_lead(&standing);
    rested.note();
    let mut camera = camera();
    camera.follow(&standing, 1.0);
    camera.ease(1.0);
    camera.note();
    assert_eq!(camera.place(), rested.place());
}

fn standing(at: Vec2) -> Followed {
    Followed {
        went: Vec2::ZERO,
        ..going(at, EAST)
    }
}

/// A quarter of the half second onto a hut it has gone less than a quarter of the way, half way at its half.
#[test]
fn onto_a_hut_it_sets_off_and_arrives_slowly() {
    let mut camera = camera();
    camera.focus_on(HOME + EAST * 100.0);
    let mut gone = || {
        camera.follow(&standing(HOME), 0.125);
        camera.ease(0.125);
        camera.note();
        camera.place().x() - HOME.x()
    };
    let (quarter, half, three_quarters) = (gone(), gone(), gone());
    assert!(quarter < 20.0, "{quarter}");
    assert!((half - 50.0).abs() < 0.001, "{half}");
    assert!(three_quarters > 80.0, "{three_quarters}");
}

/// The ease onto a hut begins at the place noted, not where the camera has eased to behind it, and no picture glides
/// there. The way back begins at the noted place too, which a wall may hold short of the point.
#[test]
fn a_huts_ease_begins_where_the_picture_is_both_ways() {
    let mut camera = camera();
    camera.stays_within(Some(Rect::new(0.0, 0.0, 2000.0, 1600.0)));
    let at = walk(&mut camera, HOME, EAST, 20);
    let before = camera.place();
    camera.focus_on(at + EAST * 1000.0);
    assert_eq!(
        (camera.drawn_from(0.0), camera.drawn_from(1.0)),
        (before, before)
    );
    // The order comes after her step and before the step's end, which draws what the camera wants by then.
    camera.end_the_step(STEP);
    assert_eq!(
        (camera.drawn_from(0.0), camera.drawn_from(1.0)),
        (before, before)
    );
    camera.follow(&standing(at), 0.0);
    camera.ease(0.0);
    camera.note();
    assert_eq!(camera.place(), before);
    for _ in 0..20 {
        step(&mut camera, &standing(at));
    }
    let on_it = camera.place();
    assert_eq!(on_it.x(), 2000.0 - 320.0);
    camera.release();
    camera.follow(&standing(at), 0.25);
    camera.ease(0.25);
    camera.note();
    let half_way = (on_it.x() + at.x()) * 0.5;
    assert!((camera.place().x() - half_way).abs() < 0.001);
}

/// A morning with no scene at her door has the picture on her all the way down, and gives it back to her all the same. It
/// goes on trailing her then, and is on her once the half second is over, which its last picture glides to.
#[test]
fn given_back_to_her_with_no_hut_before_it_trails_on() {
    let led = |place: Vec2| Followed {
        went: Vec2::ZERO,
        has_stepped: false,
        ..going(place, EAST)
    };
    let mut camera = camera();
    let mut at = HOME;
    for _ in 0..20 {
        at += EAST * 4.0;
        step(&mut camera, &led(at));
    }
    let (from, behind) = (camera.place(), camera.drawn_from(1.0));
    assert!(behind.x() < at.x() - 1.0);
    camera.release();
    step(&mut camera, &led(at));
    let wants = lerpf(from.x(), at.x(), smoothstep(0.0, 1.0, STEP / EASE_SECONDS));
    let trailed = lerpf(behind.x(), wants, FOLLOWS * STEP);
    assert!((camera.place().x() - trailed).abs() < 0.001);
    for _ in 0..14 {
        at += EAST * 4.0;
        step(&mut camera, &led(at));
    }
    let last = camera.drawn_from(1.0);
    assert!(last.x() < at.x() - 1.0);
    at += EAST * 4.0;
    step(&mut camera, &led(at));
    assert_eq!((camera.place(), camera.drawn_from(1.0)), (at, at));
    let begins = camera.drawn_from(0.0).x();
    assert!(last.x() + 0.5 < begins && begins < at.x() - 0.5);
}

/// Back from a hut the picture is on her at once as the ease ends, with no glide from where it was, though she walks.
#[test]
fn back_from_a_hut_the_last_of_the_way_is_no_glide() {
    let mut camera = camera();
    camera.focus_on(HOME + EAST * 300.0);
    let mut at = HOME;
    for _ in 0..20 {
        step(&mut camera, &standing(at));
    }
    camera.release();
    for _ in 0..15 {
        at += EAST * 4.0;
        step(&mut camera, &standing(at));
    }
    at += EAST * 4.0;
    assert!(camera.drawn_from(1.0).x() < at.x() - 3.0);
    step(&mut camera, &standing(at));
    assert_eq!(camera.drawn_from(0.0), at);
}

/// Put down, it is as one just made there, whatever it was at: walking, shaking, on a hut.
#[test]
fn put_down_it_is_as_one_just_made() {
    let all = |camera: &Camera| {
        let drawn = (camera.drawn_from(0.0), camera.drawn_from(1.0));
        (camera.place(), camera.margin(), drawn)
    };
    for is_on_a_hut in [false, true] {
        let mut used = camera();
        let at = walk(&mut used, HOME, NORTH, 100);
        used.shake(1.0);
        walk(&mut used, at, NORTH, 1);
        if is_on_a_hut {
            used.focus_on(HOME + EAST * 300.0);
            step(&mut used, &standing(at));
        }
        used.put_down(HOME);
        let mut new = camera();
        for camera in [&mut used, &mut new] {
            assert_eq!(all(camera), (HOME, 6.5, (HOME, HOME)));
            // The step it was put down in ends with no picture anywhere else.
            camera.end_the_step(STEP);
            assert_eq!(all(camera), (HOME, 6.5, (HOME, HOME)));
        }
        let mut at = HOME;
        for way in [EAST, NORTH] {
            for _ in 0..30 {
                walk(&mut new, at, way, 1);
                at = walk(&mut used, at, way, 1);
                assert_eq!(all(&used), all(&new));
            }
        }
    }
}

/// Put somewhere else at once in the middle of a day, the drawn picture is taken on by one ease and does not glide
/// there; on a hut it stays.
#[test]
fn set_elsewhere_the_picture_follows_by_its_own_ease_and_stays_on_a_hut() {
    let mut camera = camera();
    let at = walk(&mut camera, HOME, EAST, 20);
    let before = camera.drawn_from(1.0);
    let elsewhere = at + EAST * 500.0;
    camera.went_to(elsewhere, STEP);
    let after = camera.drawn_from(1.0);
    assert_eq!(camera.drawn_from(0.0), after);
    assert!(after.x() > before.x() + 50.0 && after.x() < elsewhere.x());
    camera.focus_on(at);
    for _ in 0..20 {
        step(&mut camera, &standing(at));
    }
    let on_it = (camera.drawn_from(0.0), camera.drawn_from(1.0));
    camera.went_to(elsewhere, STEP);
    assert_eq!((camera.drawn_from(0.0), camera.drawn_from(1.0)), on_it);
}

/// A hut ends the lead and the shake that rode on it: a shake under way when it began drags nothing once she has the
/// picture again and the shake is over.
#[test]
fn a_shake_cut_off_by_a_hut_leaves_no_trace() {
    let (mut shaken, mut not) = (camera(), camera());
    shaken.shake(1.0);
    for camera in [&mut shaken, &mut not] {
        walk(camera, HOME, EAST, 2);
        camera.focus_on(HOME);
        for _ in 0..20 {
            step(camera, &standing(HOME));
        }
        camera.release();
        for _ in 0..16 + 15 {
            step(camera, &standing(HOME));
        }
    }
    assert!(shaken.place().distance_to(not.place()) < 0.001);
}

#[test]
fn noted_where_a_recording_had_it_the_picture_is_there_and_drawn_there() {
    let mut camera = camera();
    let at = walk(&mut camera, HOME, EAST, 30);
    let there = Vec2::new(1040.0, 790.0);
    camera.note_at(there, 9.25);
    camera.end_the_step(STEP);
    assert_eq!((camera.place(), camera.margin()), (there, 9.25));
    assert_eq!(camera.drawn_from(1.0), there);
    let view = camera.view(None);
    assert_eq!((view.picture.center(), view.margin), (there, 9.25));
    // Once it follows her again it works its margin out itself.
    step(&mut camera, &going(at, EAST));
    assert_ne!(camera.margin(), 9.25);
    camera.note_at(there, 9.25);
    camera.put_down(HOME);
    assert_eq!(camera.margin(), 6.5);
}

/// A recording's camera and a look at a place are steady: it is where it wants to be in every step, with its lead, while the
/// one she plays with trails her.
#[test]
fn a_steady_one_trails_her_by_nothing() {
    let trails = |is_steady: bool| {
        let mut camera = camera();
        camera.be_steady(is_steady);
        let her = walk(&mut camera, HOME, EAST, 40);
        let lead = camera.offset;
        (her + lead - camera.place()).x()
    };
    assert!(trails(false) > 5.0, "{} px", trails(false));
    assert_eq!(trails(true), 0.0);
}
