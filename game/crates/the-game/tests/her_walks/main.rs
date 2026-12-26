//! Her step, her slide, the camera and the baby's meter against walks of the old game with held keys, step by step.
//!
//! It stands in the root and not in `her`, since it takes two parts: her step is `her`'s and her slide is `slide`'s. What is
//! recorded, and how, says `recordings/her/ask.sh`.
//!
//! Each walk is played on from its own beginning and never put back on the old game's place, so that what a step differs by
//! is carried into all after it. **Until she first touches something she is the old game's to the bit**, and her camera
//! with her where the angles are the old machine's (`base/old-game-angles`); from then on within [`BOUND`]. Her velocity, her
//! stride and the baby's meters hang on no wall and stay the same bits throughout.

use base::Vec2;
use facts::map::world_map::OpenGround;
use her::{Baby, Her, HerMakeup};
use ports::{
    ExcitementSources, GroundForTheBaby, HerFigure, HerKeys, HerOrder, Solid, SolidOf, SolidShape,
    TakesOrders,
};
use slide::BodySlide;

const STEP: f64 = 1.0 / 30.0;
/// How far she, her camera and its margin may be from the old game's, in px. Measured over these walks: 0.046, of which
/// one corner gives nearly all and the rest 0.007.
const BOUND: f64 = 0.1;
/// How far the camera may be off before she has touched anything, in px: by the old machine's angles it is the same bits,
/// and by those of the page a last digit of the way she faces, carried on, comes to 0.0016.
const CAMERA_BY_OTHER_ANGLES: f64 = 0.002;
const WALKS: &str = include_str!("answers/walks.answers");

struct Recorded {
    name: String,
    from: Vec2,
    solid: Vec<Solid>,
    steps: Vec<Step>,
}

struct Step {
    keys: HerKeys,
    place: Vec2,
    velocity: Vec2,
    facing: Vec2,
    camera: Vec2,
    margin: f64,
    excitement: f64,
    sleepiness: f64,
    ground: GroundForTheBaby,
    stride: f64,
}

fn bytes<const N: usize>(hex: &str) -> [u8; N] {
    std::array::from_fn(|at| u8::from_str_radix(&hex[at * 2..at * 2 + 2], 16).expect("hex"))
}
fn number(hex: &str) -> f64 {
    f64::from_le_bytes(bytes(hex))
}
fn place(hex: &str) -> Vec2 {
    Vec2 {
        x: f32::from_le_bytes(bytes(&hex[..8])),
        y: f32::from_le_bytes(bytes(&hex[8..])),
    }
}

fn walks() -> Vec<Recorded> {
    let mut walks: Vec<Recorded> = Vec::new();
    for line in WALKS.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        match words[0] {
            "walk" => walks.push(Recorded {
                name: words[1].to_owned(),
                from: place(words[2]),
                solid: Vec::new(),
                steps: Vec::new(),
            }),
            "solid" => walks.last_mut().expect("a walk").solid.push(solid(&words)),
            "step" => walks.last_mut().expect("a walk").steps.push(step(&words)),
            other => panic!("a line of another kind: {other}"),
        }
    }
    walks
}

fn solid(words: &[&str]) -> Solid {
    let (axis, shape) = match words[1] {
        "box" => (place(words[3]), SolidShape::Rectangle(place(words[4]))),
        "disc" => (Vec2::new(1.0, 0.0), SolidShape::Disc(number(words[3]))),
        "pole" => (
            place(words[3]),
            SolidShape::Capsule(number(words[4]), number(words[5])),
        ),
        "outline" => (
            place(words[3]),
            SolidShape::Outline(words[4..].iter().map(|at| place(at)).collect()),
        ),
        other => panic!("a shape of another kind: {other}"),
    };
    Solid {
        at: place(words[2]),
        axis,
        shape,
        of: SolidOf::City,
    }
}

fn step(words: &[&str]) -> Step {
    Step {
        keys: HerKeys {
            way: place(words[1]),
            runs: words[2] == "1",
        },
        place: place(words[3]),
        velocity: place(words[4]),
        facing: place(words[5]),
        camera: place(words[6]),
        margin: number(words[7]),
        excitement: number(words[8]),
        sleepiness: number(words[9]),
        ground: GroundForTheBaby {
            quiets: number(words[10]),
            lulls: number(words[11]),
            is_an_alley: words[13] == "1",
        },
        stride: number(words[12]),
    }
}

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

#[test]
fn she_walks_as_in_the_old_game() {
    let world = OpenGround::new(base::GroundRule::shipped());
    let mut held_up = 0;
    let walks = walks();
    assert_eq!(walks.len(), 6);
    for walk in &walks {
        let mut her = mother(walk.from);
        let mut baby = Baby::new(0.0, false);
        let mut told = Vec::new();
        let (mut before, mut has_touched) = (walk.from, false);
        for (index, step) in walk.steps.iter().enumerate() {
            let at = format!("{}, step {index}", walk.name);
            let now = her.step(STEP, &step.keys, &world, &BodySlide, &walk.solid);
            let nobody: &mut [&mut dyn ExcitementSources] = &mut [];
            baby.step(STEP, &now, &world, &step.ground, nobody, &mut told);
            her.note_the_camera();
            her.end_the_step();

            let is_held_up = step.place.distance_to(before + step.velocity * STEP) > 0.05;
            before = step.place;
            has_touched |= is_held_up;
            held_up += usize::from(is_held_up);
            let camera = her.camera();
            if has_touched {
                assert!(now.place.distance_to(step.place) < BOUND, "{at}");
                assert!(camera.place().distance_to(step.camera) < BOUND, "{at}");
                assert!((camera.margin() - step.margin).abs() < BOUND, "{at}");
            } else {
                assert_eq!(now.place, step.place, "{at}");
                let near = |off: f64| off <= CAMERA_BY_OTHER_ANGLES;
                assert!(near(camera.place().distance_to(step.camera)), "{at}");
                assert!(near((camera.margin() - step.margin).abs()), "{at}");
            }
            assert_eq!(now.velocity, step.velocity, "{at}");
            assert!(now.facing.distance_to(step.facing) < 1e-6, "{at}");
            assert_eq!(her.seen().stride, step.stride, "{at}");
            assert_eq!(baby.now().excitement, step.excitement, "{at}");
            assert_eq!(baby.now().sleepiness, step.sleepiness, "{at}");
        }
    }
    assert!(held_up > 1000, "{held_up} steps in which she was held up");
}
