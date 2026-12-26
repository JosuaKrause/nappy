//! A man or a dog that is drawn from a model: which picture of him shows for his pose, his way and the ground he covered,
//! and where it lies. The looks of events, the officers of the cordon and the tables of pictures all ask it, so it stands
//! here once. Replaces `src/world/modelled_figure.gd`.
//!
//! **Which way of eight** a figure is drawn in is its owner's to keep ([`base::eight_direction`]), and the ground is what
//! its owner counts for it ([`crate::EventSeen::travelled`]). The names answered are those of [`rows::PictureSizes`] and
//! of the table of sheets.

use crate::StandsNow;
use base::{Rect, Vec2};
use rows::PictureSizes;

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

impl ModelledFigure {
    /// The ground of one cycle of the shouter's shuffle, in px, and how many walks one rant lasts.
    pub const SHUFFLE_CYCLE: f64 = 30.0;
    pub const RANT_WALKS: u32 = 2;
    /// Seconds the charging dog takes to stand up.
    pub const DOG_STANDS_UP: f64 = 0.25;

    /// The picture's name: `way` of eight, and what he has covered in px, or for a pose that runs in its place the seconds
    /// of it. One who stands shows how he holds himself where his figure moves in a stand.
    pub fn picture(
        self,
        pose: FigurePose,
        way: u8,
        covered: f64,
        stands: Option<StandsNow>,
    ) -> String {
        let _ = (self, pose, way, covered, stands);
        todo!()
    }
    /// The picture drawn is the one of the way across, turned round.
    pub fn is_mirrored(self, pose: FigurePose, way: u8) -> bool {
        let _ = (self, pose, way);
        todo!()
    }
    /// The number of the picture in its cycle, 0 where the pose has one alone.
    pub fn frame(self, pose: FigurePose, covered: f64) -> u32 {
        let _ = (self, pose, covered);
        todo!()
    }
    /// The feet are passing each other in it, for the bob of whoever is drawn by hand beside him.
    pub fn is_passing(self, pose: FigurePose, covered: f64) -> bool {
        let _ = (self, pose, covered);
        todo!()
    }
    /// The pose is drawn between two steps, by [`base::DrawnStep::between_ticks`], and not at the step alone.
    pub fn steps_between_two(self, pose: FigurePose) -> bool {
        let _ = (self, pose);
        todo!()
    }
    /// The px of one cycle as they are seen going this way, and how far into a cycle what he covered is, 0 to 1.
    pub fn ground_of_a_cycle(self, pose: FigurePose, way: u8) -> f64 {
        let _ = (self, pose, way);
        todo!()
    }
    pub fn into_a_cycle(self, pose: FigurePose, way: u8, covered: f64) -> f64 {
        let _ = (self, pose, way, covered);
        todo!()
    }

    /// From the picture's foot to his place on the ground.
    pub fn foot(self) -> Vec2 {
        let _ = self;
        todo!()
    }
    /// How far the picture is moved so that the foot he stands on keeps its place.
    pub fn off_his_ground(self, pose: FigurePose, way: u8, covered: f64) -> Vec2 {
        let _ = (self, pose, way, covered);
        todo!()
    }
    /// His long shadow's picture, and where its upper left corner lies from his place.
    pub fn shadow(self, pose: FigurePose, way: u8, covered: f64) -> (String, Vec2) {
        let _ = (self, pose, way, covered);
        todo!()
    }
    /// The ground of the picture that is not empty, round his place; and the shadow's.
    pub fn filled(self, pose: FigurePose, way: u8, covered: f64, sizes: &PictureSizes) -> Rect {
        let _ = (self, pose, way, covered, sizes);
        todo!()
    }
    pub fn shadow_filled(
        self,
        pose: FigurePose,
        way: u8,
        covered: f64,
        sizes: &PictureSizes,
    ) -> Rect {
        let _ = (self, pose, way, covered, sizes);
        todo!()
    }
}

/// How a px on the picture counts on the ground for one who goes this way of eight, for a figure whose steps were measured
/// as the camera sees them.
pub fn ground_seen(way: u8) -> f64 {
    let _ = way;
    todo!()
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
