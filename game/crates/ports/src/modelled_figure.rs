//! A man or a dog that is drawn from a model: which picture of him shows for his pose, his way and the ground he covered,
//! and where it lies. The looks of events, the officers of the cordon and the tables of pictures all ask it, so it stands
//! here once. Replaces `src/world/modelled_figure.gd`.
//!
//! **Which way of eight** a figure is drawn in is its owner's to keep ([`base::eight_direction`]), and the ground is what
//! its owner counts for it ([`crate::EventSeen::travelled`]). The names answered are those of [`rows::PictureSizes`] and
//! of the table of sheets.

//!
//! **One figure is one set of data**: the word its files carry, where the ground is on its pictures and its shadows, its
//! gaits, and the poses it is the same from both sides in, which are drawn mirrored going west. A shadow is never
//! mirrored: it would fall toward the light.
//!
//! **A gait's picture is the ground covered, never the time**, so that whoever is slowed steps slower and whoever is
//! stopped does not step. **Walking, he is drawn where the picture that shows belongs**, so that a foot going sideways
//! stays where it was put down until it lifts.

use crate::{LooksTo, StandsNow, StandsOn};
use base::{Cell, CellRect, Rect, Stride, Vec2, angles, eight_direction, floats, tuning};
use rows::{PictureSizes, picture_sizes::PictureSize};

/// The eight ways as the pictures' names spell them, from the east clockwise.
pub const WAYS_IN_WORDS: [&str; 8] = [
    "east",
    "south-east",
    "south",
    "south-west",
    "west",
    "north-west",
    "north",
    "north-east",
];

/// The figures there are.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum ModelledFigure {
    Policeman,
    Robber,
    Guard,
    Shouter,
    DogWalker,
    WalkedDog,
    LooseDog,
    ChargingDog,
}

/// What one does. A figure has pictures for some of them only.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum FigurePose {
    Standing,
    Alert,
    Lunging,
    Walking,
    Running,
    Holding,
    Creeping,
    Fleeing,
    Jogging,
    Sitting,
    Rising,
    WalkingBarking,
    RunningBarking,
    AlertBarking,
    Ranting,
}

/// The two parts of a dog's bound in which it is in the air, from and to as shares of a cycle: after its hind legs have
/// pushed off and after its forelegs have, as its pictures' own script has them.
const DOG_FLIES: [Vec2; 2] = [Vec2::new(0.315, 0.47), Vec2::new(0.795, 1.0)];
/// The ground one walk of a man covers, in px: what the model's own legs cover, as the pictures show it from the side.
const WALK_CYCLE: f64 = 38.0;
/// The same of his sprint, three steps a second at what chases her goes at, and of the jog a roadblock's man leaves at.
const SPRINT_CYCLE: f64 = 2.0 * tuning::PURSUER_SPEED / 3.0;
const JOG_CYCLE: f64 = tuning::PURSUER_SPEED / 1.07;
/// The ground one bound covers, in px across the screen, of the dog that comes at her and of the loose one; and what their
/// legs cover of it, the rest being flown.
const CHARGE_CYCLE: f64 = tuning::PURSUER_SPEED / 2.0;
const LOOSE_DOG_CYCLE: f64 = 56.2;
const CHARGING_DOGS_LEGS: f64 = 65.12;
const LOOSE_DOGS_LEGS: f64 = 45.14;
/// Seconds a sitting dog takes over one breath, and one round of its warning.
const DOG_BREATH: f64 = 2.0;
const DOG_WARNS: f64 = 0.8;
/// How high the camera looks down at the street, in degrees, which shortens the ground up and down the screen.
const CAMERA_DEGREES: f64 = 40.0;

/// One gait as pictures: how many there are of him and of his shadow, the ground a cycle covers and how it is drawn.
#[derive(Clone, Copy)]
struct Gait {
    pictures: i64,
    shadows: i64,
    /// px a cycle, or seconds for what is done on the spot.
    ground: f64,
    keeps_the_foot_down: bool,
    /// How many pictures on the mirrored picture is from the one that shows going the other way: half a cycle, so that
    /// the same leg is forward, or none for who does something of his own with his arms.
    mirrored_on: i64,
    /// A cycle covers less of the map up and down the screen than across it.
    as_seen: bool,
    /// Its picture is picked for the moment that is drawn.
    between_two: bool,
    /// What the legs cover in a cycle, for a bound that is flown farther.
    legs: Option<f64>,
}

impl Gait {
    const fn new(pictures: i64, shadows: i64, ground: f64, keeps_the_foot_down: bool) -> Self {
        Self {
            pictures,
            shadows,
            ground,
            keeps_the_foot_down,
            mirrored_on: pictures >> 1,
            as_seen: false,
            between_two: keeps_the_foot_down,
            legs: None,
        }
    }
    const fn walk() -> Self {
        Self::new(32, 16, WALK_CYCLE, true)
    }
    /// In 8 pictures half of one is 7 px of ground or more, so a man drawn on the ground of each would jump along.
    const fn run(ground: f64) -> Self {
        Self::new(8, 8, ground, false)
    }
    /// What is done on the spot, whose pictures follow the clock: a round of them takes `seconds`.
    const fn in_place(pictures: i64, shadows: i64, seconds: f64) -> Self {
        Self::new(pictures, shadows, seconds, false).going_on_as_he_turns()
    }
    const fn going_on_as_he_turns(mut self) -> Self {
        self.mirrored_on = 0;
        self
    }
    const fn as_the_camera_sees_it(mut self) -> Self {
        self.as_seen = true;
        self
    }
    const fn drawn_between_two(mut self) -> Self {
        self.between_two = true;
        self
    }
    /// A dog's bound over `ground` px whose legs cover `legs` of them: all the rest is covered while no paw is down, so
    /// that one that is down still stays where it was put.
    const fn bound(ground: f64, legs: f64) -> Self {
        let mut gait = Self::new(24, 12, ground, false)
            .as_the_camera_sees_it()
            .going_on_as_he_turns()
            .drawn_between_two();
        gait.legs = Some(legs);
        gait
    }

    fn stride(&self) -> Stride {
        Stride::new(self.pictures, self.ground)
    }
    fn shadow_stride(&self) -> Stride {
        Stride::new(self.shadows, self.ground)
    }

    /// How much of the map a px of the ground his legs cover is, going this way.
    fn share(&self, way: u8) -> f64 {
        if self.as_seen { ground_seen(way) } else { 1.0 }
    }

    /// How far into a cycle `ground` px of his legs' have brought him, 0 to 1.
    fn into_a_cycle(self, ground: f64) -> f64 {
        let Some(legs) = self.legs else {
            return floats::fposmod(ground / self.ground, 1.0);
        };
        let mut in_the_air = 0.0;
        for flight in DOG_FLIES {
            in_the_air += flight.y() - flight.x();
        }
        let flies = 1.0 + (self.ground / legs - 1.0) / in_the_air;
        // In shares of what the legs cover in a cycle, which the flights are `flies` times as many of.
        let mut left = floats::fposmod(ground, self.ground) / legs;
        let mut share = 0.0;
        for flight in DOG_FLIES {
            let (from, to) = (flight.x(), flight.y());
            if left < from - share {
                return share + left;
            }
            left -= from - share;
            if left < (to - from) * flies {
                return from + left / flies;
            }
            left -= (to - from) * flies;
            share = to;
        }
        share + left
    }

    /// How far on from where he is the picture of `stride` that shows belongs, in px along the way he goes.
    fn ahead(&self, stride: Stride, ground: f64) -> f64 {
        if self.keeps_the_foot_down {
            stride.to_its_picture(ground / stride.ground()) * stride.ground()
        } else {
            0.0
        }
    }
}

/// Everything that is one figure's own.
struct Figure {
    /// The word every file of his carries.
    word: &'static str,
    /// How far below the ground he stands on his pictures end, and where on his shadows' canvas that ground is, in px,
    /// as the render writes them beside the pictures.
    below_the_ground: f64,
    ground_on_the_shadow: Vec2,
    gaits: &'static [(FigurePose, Gait)],
    same_from_both_sides: &'static [FigurePose],
    /// He has pictures of himself breathing out and with his weight on either leg, with his head turned too, and his
    /// eyes are seen to shut. The robber does not look about: his turning away would say he is about something.
    breathes: bool,
    looks_about: bool,
    blinks: bool,
}

use FigurePose as P;

const POLICEMAN: Figure = Figure {
    word: "policeman",
    below_the_ground: 7.0,
    ground_on_the_shadow: Vec2::new(35.0, 6.0),
    gaits: &[
        (P::Walking, Gait::walk()),
        (P::Running, Gait::run(SPRINT_CYCLE)),
        (P::Holding, Gait::walk()),
        (P::Jogging, Gait::run(JOG_CYCLE)),
    ],
    same_from_both_sides: &[],
    breathes: true,
    looks_about: true,
    blinks: true,
};
/// He reaches with the near hand, so his reach changes arms with the mirror; the bag he runs away with is on one side.
const ROBBER: Figure = Figure {
    word: "robber",
    below_the_ground: 7.0,
    ground_on_the_shadow: Vec2::new(35.0, 6.0),
    gaits: &[
        (P::Walking, Gait::walk()),
        (P::Running, Gait::run(SPRINT_CYCLE)),
        (P::Creeping, Gait::walk()),
        (P::Fleeing, Gait::run(SPRINT_CYCLE)),
    ],
    same_from_both_sides: &[
        P::Standing,
        P::Alert,
        P::Lunging,
        P::Walking,
        P::Running,
        P::Creeping,
    ],
    breathes: true,
    looks_about: false,
    blinks: false,
};
const GUARD: Figure = Figure {
    word: "guard",
    below_the_ground: 7.0,
    ground_on_the_shadow: Vec2::new(37.0, 6.0),
    gaits: &[
        (P::Walking, Gait::walk()),
        (P::Running, Gait::run(SPRINT_CYCLE)),
        (P::Holding, Gait::walk()),
        (P::Jogging, Gait::run(JOG_CYCLE)),
    ],
    same_from_both_sides: &[
        P::Standing,
        P::Alert,
        P::Lunging,
        P::Walking,
        P::Running,
        P::Holding,
        P::Jogging,
    ],
    breathes: true,
    looks_about: true,
    blinks: false,
};
/// The old man who mutters over one walk and rants over two, one hand up, so mirrored he goes on in the same picture.
const SHOUTER: Figure = Figure {
    word: "shouter",
    below_the_ground: 7.0,
    ground_on_the_shadow: Vec2::new(38.0, 7.0),
    gaits: &[
        (
            P::Walking,
            Gait::new(32, 16, ModelledFigure::SHUFFLE_CYCLE, true).going_on_as_he_turns(),
        ),
        (
            P::Ranting,
            Gait::new(
                ModelledFigure::RANT_WALKS as i64 * 32,
                ModelledFigure::RANT_WALKS as i64 * 16,
                ModelledFigure::RANT_WALKS as f64 * ModelledFigure::SHUFFLE_CYCLE,
                true,
            )
            .going_on_as_he_turns(),
        ),
    ],
    same_from_both_sides: &[P::Walking, P::Ranting],
    breathes: false,
    looks_about: false,
    blinks: false,
};
const DOG_WALKER: Figure = Figure {
    word: "dog-walker",
    below_the_ground: 6.0,
    ground_on_the_shadow: Vec2::new(27.0, 6.0),
    gaits: &[(
        P::Walking,
        Gait::new(32, 16, 34.91, true).as_the_camera_sees_it(),
    )],
    same_from_both_sides: &[],
    breathes: false,
    looks_about: false,
    blinks: false,
};
const WALKED_DOG: Figure = Figure {
    word: "walked-dog",
    below_the_ground: 10.0,
    ground_on_the_shadow: Vec2::new(24.0, 9.0),
    gaits: &[
        (
            P::Walking,
            Gait::new(32, 16, 19.27, true).as_the_camera_sees_it(),
        ),
        (
            P::WalkingBarking,
            Gait::new(32, 16, 19.27, true).as_the_camera_sees_it(),
        ),
    ],
    same_from_both_sides: &[P::Walking, P::WalkingBarking],
    breathes: false,
    looks_about: false,
    blinks: false,
};
/// A bound is not the same half a cycle on, so a loose dog's mirrored picture is the same one.
const LOOSE_DOG: Figure = Figure {
    word: "loose-dog",
    below_the_ground: 10.0,
    ground_on_the_shadow: Vec2::new(24.0, 9.0),
    gaits: &[
        (P::Running, Gait::bound(LOOSE_DOG_CYCLE, LOOSE_DOGS_LEGS)),
        (
            P::RunningBarking,
            Gait::bound(LOOSE_DOG_CYCLE, LOOSE_DOGS_LEGS),
        ),
    ],
    same_from_both_sides: &[P::Running, P::RunningBarking],
    breathes: false,
    looks_about: false,
    blinks: false,
};
const CHARGING_DOG: Figure = Figure {
    word: "charging-dog",
    below_the_ground: 13.0,
    ground_on_the_shadow: Vec2::new(33.0, 13.0),
    gaits: &[
        (P::Running, Gait::bound(CHARGE_CYCLE, CHARGING_DOGS_LEGS)),
        (
            P::Jogging,
            Gait::new(24, 12, 41.36, false)
                .as_the_camera_sees_it()
                .drawn_between_two(),
        ),
        (P::Sitting, Gait::in_place(8, 1, DOG_BREATH)),
        (
            P::Rising,
            Gait::in_place(6, 3, ModelledFigure::DOG_STANDS_UP),
        ),
        (P::Alert, Gait::in_place(8, 1, DOG_WARNS)),
        (P::AlertBarking, Gait::in_place(2, 1, DOG_WARNS)),
    ],
    same_from_both_sides: &[
        P::Running,
        P::Jogging,
        P::Sitting,
        P::Rising,
        P::Alert,
        P::AlertBarking,
    ],
    breathes: false,
    looks_about: false,
    blinks: false,
};

/// The word a pose carries in the name of its pictures.
fn word_of(pose: FigurePose) -> &'static str {
    match pose {
        P::Standing => "stand",
        P::Alert => "alert",
        P::Lunging => "lunge",
        P::Walking => "walk",
        P::Running => "sprint",
        P::Holding => "hold",
        P::Creeping => "creep",
        P::Fleeing => "flee",
        P::Jogging => "jog",
        P::Sitting => "sit",
        P::Rising => "rise",
        P::WalkingBarking => "walk-bark",
        P::RunningBarking => "sprint-bark",
        P::AlertBarking => "alert-bark",
        P::Ranting => "rant",
    }
}

/// The part of a picture's canvas that is not empty, without the empty px the bake keeps round it wherever the canvas
/// has one, and the canvas. Nothing of either for a name the table has not.
fn drawn_part(named: &str, sizes: &PictureSizes) -> (Rect, Vec2) {
    let size = sizes.picture(named).unwrap_or(PictureSize {
        native: Cell::new(0, 0),
        drawn: CellRect::new(0, 0, 0, 0),
    });
    let (at, held, canvas) = (size.drawn.position, size.drawn.size, size.native);
    let from = |at: i32| i32::from(at > 0);
    let to = |end: i32, canvas: i32| i32::from(end < canvas);
    let (from_x, from_y) = (from(at.x), from(at.y));
    let part = Rect::new(
        f64::from(at.x + from_x),
        f64::from(at.y + from_y),
        f64::from(held.x - from_x - to(at.x + held.x, canvas.x)),
        f64::from(held.y - from_y - to(at.y + held.y, canvas.y)),
    );
    (part, Vec2::new(f64::from(canvas.x), f64::from(canvas.y)))
}

impl ModelledFigure {
    /// The ground of one cycle of the shouter's shuffle, in px, and how many walks one rant lasts.
    pub const SHUFFLE_CYCLE: f64 = 30.0;
    pub const RANT_WALKS: u32 = 2;
    /// Seconds the charging dog takes to stand up.
    pub const DOG_STANDS_UP: f64 = 0.25;

    fn figure(self) -> &'static Figure {
        match self {
            Self::Policeman => &POLICEMAN,
            Self::Robber => &ROBBER,
            Self::Guard => &GUARD,
            Self::Shouter => &SHOUTER,
            Self::DogWalker => &DOG_WALKER,
            Self::WalkedDog => &WALKED_DOG,
            Self::LooseDog => &LOOSE_DOG,
            Self::ChargingDog => &CHARGING_DOG,
        }
    }

    fn gait(self, pose: FigurePose) -> Option<&'static Gait> {
        let gaits = self.figure().gaits;
        gaits.iter().find(|one| one.0 == pose).map(|one| &one.1)
    }

    /// The ground his legs have covered once he has gone `covered` px over the map this way.
    fn legs_ground(self, pose: FigurePose, way: u8, covered: f64) -> f64 {
        self.gait(pose)
            .map_or(covered, |gait| covered / gait.share(way))
    }

    /// The name of one picture without its folder; `how` is what stands after its pose.
    fn file(self, pose: FigurePose, way: u8, frame: u32, how: &str) -> String {
        let word = word_of(pose);
        let way = WAYS_IN_WORDS[usize::from(way)];
        if self.gait(pose).is_some() {
            format!("{word}{how}_{way}_{frame}")
        } else {
            format!("{word}{how}_{way}")
        }
    }

    /// What the name of a standing picture says after its pose: which leg the weight is on, whether the breath is out and
    /// what the head does, of what he has pictures of. **Mirrored, his left is the picture's right.** From the side no
    /// weight shows, since the hips go away from the viewer.
    fn how_he_stands(self, way: u8, stands: StandsNow) -> String {
        let figure = self.figure();
        let mut words = String::new();
        if !figure.breathes {
            return words;
        }
        let is_turned_round = self.is_mirrored(P::Standing, way);
        let down = eight_direction::way(i64::from(way)).y();
        if stands.weight != StandsOn::Both && !floats::is_zero_approx(down) {
            let is_left = (stands.weight == StandsOn::Left) != is_turned_round;
            words += if is_left { "_on_left" } else { "_on_right" };
        }
        if stands.breathes_out {
            words += "_out";
        }
        if figure.looks_about && stands.looks != LooksTo::Ahead {
            let is_left = (stands.looks == LooksTo::Left) != is_turned_round;
            words += if is_left {
                "_looks_left"
            } else {
                "_looks_right"
            };
        } else if figure.blinks && stands.has_its_eyes_shut && down > -0.1 {
            words += "_blinks";
        }
        words
    }

    /// The picture's name: `way` of eight, and what he has covered in px, or for a pose that runs in its place the seconds
    /// of it. One who stands shows how he holds himself where his figure moves in a stand.
    pub fn picture(
        self,
        pose: FigurePose,
        way: u8,
        covered: f64,
        stands: Option<StandsNow>,
    ) -> String {
        let word = self.figure().word;
        let is_mirrored = self.is_mirrored(pose, way);
        let drawn = if is_mirrored {
            eight_direction::mirror_of(i64::from(way)) as u8
        } else {
            way
        };
        let file = match stands {
            Some(stands) if pose == P::Standing => {
                self.file(pose, drawn, 0, &self.how_he_stands(way, stands))
            }
            _ => {
                let mut frame = self.frame(pose, self.legs_ground(pose, way, covered));
                if is_mirrored && let Some(gait) = self.gait(pose) {
                    frame = ((i64::from(frame) + gait.mirrored_on) % gait.pictures) as u32;
                }
                self.file(pose, drawn, frame, "")
            }
        };
        format!("illustrated/{word}/{file}")
    }
    /// The picture drawn is the one of the way across, turned round.
    pub fn is_mirrored(self, pose: FigurePose, way: u8) -> bool {
        self.figure().same_from_both_sides.contains(&pose)
            && eight_direction::is_mirrored(i64::from(way))
    }
    /// The number of the picture in its cycle, 0 where the pose has one alone.
    pub fn frame(self, pose: FigurePose, covered: f64) -> u32 {
        self.gait(pose).map_or(0, |gait| {
            gait.stride().picture_at(gait.into_a_cycle(covered)) as u32
        })
    }
    /// The feet are passing each other in it, for the bob of whoever is drawn by hand beside him.
    pub fn is_passing(self, pose: FigurePose, covered: f64) -> bool {
        self.gait(pose).is_some_and(|gait| {
            let a_step = gait.stride().pictures_of_a_step();
            2 * (i64::from(self.frame(pose, covered)) % a_step) >= a_step
        })
    }
    /// The pose is drawn between two steps, by [`base::DrawnStep::between_ticks`], and not at the step alone.
    pub fn steps_between_two(self, pose: FigurePose) -> bool {
        self.gait(pose).is_some_and(|gait| gait.between_two)
    }
    /// The px of one cycle as they are seen going this way, and how far into a cycle what he covered is, 0 to 1.
    pub fn ground_of_a_cycle(self, pose: FigurePose, way: u8) -> f64 {
        self.gait(pose)
            .map_or(0.0, |gait| gait.ground * gait.share(way))
    }
    pub fn into_a_cycle(self, pose: FigurePose, way: u8, covered: f64) -> f64 {
        self.gait(pose).map_or(0.0, |gait| {
            gait.into_a_cycle(self.legs_ground(pose, way, covered))
        })
    }

    /// From the picture's foot to his place on the ground.
    pub fn foot(self) -> Vec2 {
        Vec2::new(0.0, self.figure().below_the_ground)
    }
    /// How far the picture is moved so that the foot he stands on keeps its place.
    pub fn off_his_ground(self, pose: FigurePose, way: u8, covered: f64) -> Vec2 {
        self.gait(pose).map_or(Vec2::ZERO, |gait| {
            let ahead = gait.ahead(gait.stride(), self.legs_ground(pose, way, covered));
            eight_direction::way(i64::from(way)) * ahead * gait.share(way)
        })
    }
    /// His long shadow's picture, and where its upper left corner lies from his place. A walk has fewer shadows than
    /// pictures, so the shadow is laid on the ground its own picture belongs on. A bark has no shadow baked, so whoever
    /// draws a barking dog asks for the silent pose's.
    pub fn shadow(self, pose: FigurePose, way: u8, covered: f64) -> (String, Vec2) {
        let figure = self.figure();
        let (frame, off) = self.gait(pose).map_or((0, Vec2::ZERO), |gait| {
            let stride = gait.shadow_stride();
            let into = self.into_a_cycle(pose, way, covered);
            let ahead = gait.ahead(stride, self.legs_ground(pose, way, covered));
            let off = eight_direction::way(i64::from(way)) * ahead * gait.share(way);
            (stride.picture_at(into) as u32, off)
        });
        let file = self.file(pose, way, frame, "");
        let name = format!("illustrated/long-shadows/{}_{file}", figure.word);
        (name, off - figure.ground_on_the_shadow)
    }
    /// The box any picture of him can fill about where he is: the canvas of the first of his gaits' pictures, grown by the
    /// farthest a picture is ever moved on to keep his foot where it was put down. Replaces `ModelledFigure.box()`.
    pub fn box_about(self, sizes: &PictureSizes) -> Rect {
        let named = self.picture(self.first_gait(), 0, 0.0, None);
        let (_, canvas) = drawn_part(&named, sizes);
        let corner = Vec2::new(
            -canvas.x() * 0.5,
            self.figure().below_the_ground - canvas.y(),
        );
        Rect::at(corner, canvas).grow(self.farthest_moved_on(Gait::stride))
    }
    /// The box any shadow of him can fill about where he is: what his long shadows reach at most. Replaces
    /// `ModelledFigure.shadow_box()`.
    pub fn shadow_box_about(self, sizes: &PictureSizes) -> Rect {
        let (named, _) = self.shadow(self.first_gait(), 0, 0.0);
        let (_, canvas) = drawn_part(&named, sizes);
        let corner = -self.figure().ground_on_the_shadow;
        Rect::at(corner, canvas).grow(self.farthest_moved_on(Gait::shadow_stride))
    }
    fn first_gait(self) -> FigurePose {
        self.figure().gaits[0].0
    }
    /// The farthest any gait's picture is moved on from where he is, either way: half of what one picture is shown for.
    fn farthest_moved_on(self, pictures: fn(&Gait) -> Stride) -> f64 {
        self.figure()
            .gaits
            .iter()
            .filter(|(_, gait)| gait.keeps_the_foot_down)
            .map(|(_, gait)| {
                let stride = pictures(gait);
                0.5 * stride.ground() / stride.pictures() as f64
            })
            .fold(0.0, floats::maxf)
    }
    /// The ground of the picture that is not empty, round his place; and the shadow's.
    pub fn filled(self, pose: FigurePose, way: u8, covered: f64, sizes: &PictureSizes) -> Rect {
        let named = self.picture(pose, way, covered, None);
        let (mut part, canvas) = drawn_part(&named, sizes);
        if self.is_mirrored(pose, way) {
            let turned = Vec2::new(canvas.x() - part.end().x(), part.position.y());
            part = Rect::at(turned, part.size);
        }
        let below = self.figure().below_the_ground;
        let corner = Vec2::new(-canvas.x() * 0.5, below - canvas.y());
        let moved = corner + self.off_his_ground(pose, way, covered);
        Rect::at(part.position + moved, part.size)
    }
    pub fn shadow_filled(
        self,
        pose: FigurePose,
        way: u8,
        covered: f64,
        sizes: &PictureSizes,
    ) -> Rect {
        let (named, corner) = self.shadow(pose, way, covered);
        let (part, _) = drawn_part(&named, sizes);
        Rect::at(part.position + corner, part.size)
    }
}

/// How a px on the picture counts on the ground for one who goes this way of eight, for a figure whose steps were measured
/// as the camera sees them.
pub fn ground_seen(way: u8) -> f64 {
    let way = eight_direction::way(i64::from(way));
    let steep = angles::sin(floats::deg_to_rad(CAMERA_DEGREES));
    1.0 / Vec2::new(way.x(), way.y() / steep).length()
}

/// The ground a figure's legs covered. A figure of [`ground_seen`] that turns goes on in the same step, so what it covered
/// is stretched at each turn; its owner keeps one of these beside it and puts the answer into what is seen of it.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Legs {
    way: Option<u8>,
    on: f64,
}

impl Legs {
    /// The ground of the legs for so many px `covered` in all, going this way of eight now.
    pub fn ground(&mut self, covered: f64, way: u8) -> f64 {
        if self.way != Some(way) {
            if let Some(last) = self.way {
                self.on = (covered + self.on) * ground_seen(way) / ground_seen(last) - covered;
            }
            self.way = Some(way);
        }
        covered + self.on
    }
}

#[cfg(test)]
mod tests;
