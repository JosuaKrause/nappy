//! Her step, her slide, the camera and the baby's meter against walks of the old game with held keys, step by step.
//!
//! It stands in the root and not in `her`, since it takes two parts: her step is `her`'s and her slide is `slide`'s. What is
//! recorded, and how, says `recordings/her/ask.sh`: six walks through a city, and nine past things put up for them, with
//! what is done to her at a hut, a door and by a shove.
//!
//! Each walk is played on from its own beginning and never put back on the old game's place, so that what a step differs by
//! is carried into all after it. **With the old machine's angles (`the-game/old-game-angles` beside `base`'s) everything is
//! the old game's bits at every step.** The large set, twenty walks of two minutes, is held to that alone.
//!
//! With the page's angles, as the check runs, the way she faces is a last digit off now and then, and the stroller before
//! her stands by it. In these walks her place is the same bits even so and the camera is within [`BY_OTHER_ANGLES`]. **That
//! is measured over these walks and no promise for others**: at a corner one digit decides whether she stands or slips
//! past, and two of the twenty long walks are 8 px off for a moment, the camera 33 px, and the same again at the end.

mod recorded;

use base::{Vec2, tuning::PLAYER_BODY_RADIUS};
use facts::{WorldMap, map::world_map::OpenGround};
use her::{Baby, Her, HerMakeup};
use ports::{ExcitementSources, GroundForTheBaby, HerFigure, HerOrder, Slide, TakesOrders};
use recorded::{Step, Walk, walks};
use slide::BodySlide;

const STEP: f64 = 1.0 / 30.0;
const HAS_THE_OLD_ANGLES: bool = cfg!(feature = "old-game-angles");
/// How far the camera may be off with the page's angles, in px, and its margin, which goes by the camera's steps and what
/// they grew. The most in these walks is 0.0005 and 0.0037.
const BY_OTHER_ANGLES: f64 = 0.001;
const MARGIN_BY_OTHER_ANGLES: f64 = 0.005;

fn mother(from: Vec2) -> Her {
    let makeup = HerMakeup {
        figure: HerFigure {
            is_the_father: false,
            is_carrying: false,
        },
        step_rate: Vec2::new(1.0, 1.0),
        lead_grows: Vec2::new(
            base::tuning::CAMERA_LEAD_GROWS_ACROSS_MOST,
            base::tuning::CAMERA_LEAD_GROWS_DOWN,
        ),
    };
    let mut her = Her::new(makeup, from, Vec2::new(0.0, 1.0));
    her.carry_out(&[HerOrder::ResetAt(from, Vec2::new(0.0, 1.0))]);
    her
}

/// Whether something stood in her way in `step`, or somebody moved her, `before` being where she was.
fn is_held_up(step: &Step, before: Vec2) -> bool {
    step.place.distance_to(before + step.velocity * STEP) > 0.05
}

/// Plays `walk` and holds each step to the old game's; in how many steps she was held up.
fn play(walk: &Walk) -> usize {
    let world = OpenGround::new(base::GroundRule::shipped());
    let mut her = mother(walk.from);
    let mut baby = Baby::new(0.0, false);
    let mut told = Vec::new();
    let (mut before, mut held_up) = (walk.from, 0);
    for (index, step) in walk.steps.iter().enumerate() {
        let at = format!("{}, step {index}", walk.name);
        her.carry_out(&step.orders);
        let now = her.step(STEP, &step.keys, &world, &BodySlide, &walk.solid);
        let ground = step.meters.as_ref().map(|city| city.ground);
        let nobody: &mut [&mut dyn ExcitementSources] = &mut [];
        let ground = ground.unwrap_or(GroundForTheBaby::ORDINARY);
        baby.step(STEP, &now, &world, &ground, nobody, &mut told);
        her.note_the_camera();
        her.end_the_step();

        held_up += usize::from(is_held_up(step, before));
        before = step.place;
        let camera = her.camera();
        assert_eq!(now.velocity, step.velocity, "{at}");
        assert_eq!(now.place, step.place, "{at}");
        let off = camera.place().distance_to(step.camera);
        let margin_off = (camera.margin() - step.margin).abs();
        if HAS_THE_OLD_ANGLES {
            assert_eq!(
                (now.facing, off, margin_off),
                (step.facing, 0.0, 0.0),
                "{at}"
            );
        } else {
            assert!(now.facing.distance_to(step.facing) < 1e-6, "{at}");
            assert!(
                off < BY_OTHER_ANGLES && margin_off < MARGIN_BY_OTHER_ANGLES,
                "{at}"
            );
        }
        if let Some(city) = &step.meters {
            assert_eq!(her.seen().stride, city.stride, "{at}");
            assert_eq!(baby.now().excitement, city.excitement, "{at}");
            assert_eq!(baby.now().sleepiness, city.sleepiness, "{at}");
        }
    }
    held_up
}

#[test]
fn she_walks_as_in_the_old_game() {
    let walks = walks();
    let held_up: Vec<usize> = walks.iter().map(play).collect();
    // The way through the park's gate alone touches nothing.
    let through: Vec<&usize> = held_up.iter().filter(|steps| **steps == 0).collect();
    assert!(walks.len() > 1 && through.len() <= 1, "{held_up:?}");
}

/// Each slide asked from the old game's own place, with the way she faced there: no angle has a part in it, so it is held
/// to the bit whatever the build. Up to the first order, since a shove, and being led, is no slide of hers.
#[test]
fn each_slide_ends_where_the_old_games_did() {
    let along_from = OpenGround::new(base::GroundRule::shipped()).goes_along_a_wall_from();
    let mut asked = 0;
    for walk in walks() {
        let mut from = walk.from;
        let of_her_own = |step: &&Step| step.orders.is_empty();
        for (index, step) in walk.steps.iter().take_while(of_her_own).enumerate() {
            let stroller = Some(step.facing * PLAYER_BODY_RADIUS);
            let by = step.velocity * STEP;
            let slid = BodySlide.slide(from, stroller, by, &walk.solid, along_from);
            assert_eq!(slid.to, step.place, "{}, step {index}", walk.name);
            from = step.place;
            asked += 1;
        }
    }
    assert!(asked > 4000, "{asked}");
}
