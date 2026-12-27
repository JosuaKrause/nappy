//! **A child of the park walking on foot**, who got up to leave it: a step, both feet together, the other step and
//! together again, over the ground two of its steps cover.
//!
//! Replaces the part of `src/city/park_person_look.gd` that `src/resistance/park_leaver.gd` draws by.

use super::{
    Finder, GROUND_ON_FOOT, MIDDLE_OF_A_HEAD, PEOPLE, Piece, SHADOW_GROUND_ON_FOOT, SHADOWS, cast,
};
use crate::clock::AHEAD;
use crate::placed::CHILDREN;
use base::floats::fposmod;
use base::{Color, Rect, Vec2, eight_direction};
use paint::{DrawList, Drawn, Layer, Pictures, Shape};
use rows::park_seat::{EAST, NORTH, SOUTH, WEST};

/// The way a child on foot is drawn for each of the eight sectors.
const WAY_BY_SECTOR: [usize; 8] = [1, 1, 0, 2, 2, 2, 3, 1];
const WAYS: [&str; 4] = [SOUTH, EAST, WEST, NORTH];
/// The walk, as indices into [`POSES`].
const WALK: [usize; 4] = [0, 1, 2, 1];
const POSES: [&str; 3] = ["steps_1", "stands", "steps_2"];
const WALK_CYCLE: f64 = 26.0;
/// The frame of a child who has stopped, both feet together.
const STANDING_FRAME: usize = 1;
/// Where the middle of the head is, by way and pose.
const HEAD_AT: [[Vec2; 3]; 4] = [
    [
        Vec2::new(0.0, -16.0),
        Vec2::new(0.0, -16.0),
        Vec2::new(0.0, -16.0),
    ],
    [
        Vec2::new(1.0, -16.0),
        Vec2::new(1.0, -17.0),
        Vec2::new(1.0, -16.0),
    ],
    [
        Vec2::new(-1.0, -16.0),
        Vec2::new(-1.0, -17.0),
        Vec2::new(-1.0, -16.0),
    ],
    [
        Vec2::new(0.0, -17.0),
        Vec2::new(0.0, -17.0),
        Vec2::new(0.0, -17.0),
    ],
];

/// The frame of a child's walk after `ground` px of it, an index into [`WALK`].
fn walking_frame(ground: f64) -> usize {
    (fposmod(ground, WALK_CYCLE) / WALK_CYCLE * WALK.len() as f64) as usize % WALK.len()
}

/// A child on foot at the moment it is drawn.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Walking<'a> {
    pub who: &'a str,
    pub place: Vec2,
    /// The way it is turned.
    pub facing: Vec2,
    /// The ground its walk has covered, in px; `None` while it stops.
    pub walked: Option<f64>,
    pub coat: Color,
}

/// The pictures of one way and pose.
#[derive(Clone, Copy, Debug, Default)]
struct Step {
    coat: Option<Piece>,
    trim: [Option<Piece>; 2],
    head: [Option<Piece>; 2],
    shadow: Option<Piece>,
}

/// The pictures of both children walking, every way.
#[derive(Clone, Debug, Default)]
pub(crate) struct OnFoot {
    steps: [[Step; 3]; 4],
}

impl OnFoot {
    pub(crate) fn new(finder: &mut Finder<'_>) -> Self {
        let mut all = Self::default();
        for (way, word) in WAYS.iter().enumerate() {
            let heads =
                CHILDREN.map(|who| finder.find(&format!("{PEOPLE}/head_{word}_{who}_{AHEAD}")));
            for (number, pose) in POSES.iter().enumerate() {
                let step = &mut all.steps[way][number];
                step.coat = finder.piece(
                    &format!("{PEOPLE}/child_{word}_{pose}_coat"),
                    GROUND_ON_FOOT,
                );
                step.trim = CHILDREN.map(|who| {
                    finder.piece(
                        &format!("{PEOPLE}/child_{word}_{pose}_trim_{who}"),
                        GROUND_ON_FOOT,
                    )
                });
                step.head = heads.map(|head| {
                    head.map(|picture| Piece {
                        picture,
                        at: HEAD_AT[way][number] - MIDDLE_OF_A_HEAD,
                    })
                });
                step.shadow = finder.piece(
                    &format!("{SHADOWS}/park_child_{word}_{pose}"),
                    SHADOW_GROUND_ON_FOOT,
                );
            }
        }
        all
    }

    /// Writes the child on the list with its shadow: in the step its walk is at, or with both feet together while it
    /// stops.
    pub(crate) fn draw(&self, child: Walking<'_>, pictures: &dyn Pictures, list: &mut DrawList) {
        let Walking {
            who,
            place,
            facing,
            walked,
            coat,
        } = child;
        let Some(child) = CHILDREN.iter().position(|name| *name == who) else {
            return;
        };
        let way = WAY_BY_SECTOR[eight_direction::nearest(facing) as usize];
        let frame = walked.map_or(STANDING_FRAME, walking_frame);
        let step = &self.steps[way][WALK[frame]];
        cast(step.shadow, place, pictures, list);
        for (piece, tint) in [
            (step.coat, coat),
            (step.trim[child], Color::WHITE),
            (step.head[child], Color::WHITE),
        ] {
            if let Some(piece) = piece {
                let size = pictures.region(piece.picture).size;
                let what = Shape::picture(piece.picture, Rect::at(place + piece.at, size));
                list.add(Drawn::new(Layer::Entities, place.y(), what).tinted(tint));
            }
        }
    }
}

#[cfg(test)]
mod tests;
