//! Which in-game picture each hint shows.
//!
//! Replaces `src/player/hints/hint_picture.gd`, `src/player/hints/hint_pictures.gd` and what the hints asked of
//! `ThoughtPicture` and `EventPictures.thought_picture_of()`.

use crate::{Around, HintKind};
use base::{Cell, Color, Rect, Vec2, her_numbers, palette, sixteen_direction};
use rows::{
    barrier_kit, event_def, event_pictures, picture_names, picture_sizes, street_filling,
    tree_pictures,
};
use std::sync::LazyLock;

/// **What a thought bubble shows**: layers back to front, each a picture's name, the rectangle it fills in the whole
/// picture's own pixels and the color it is laid in, and the whole picture's size.
#[derive(Clone, Debug, Default, PartialEq)]
pub(crate) struct Picture {
    pub layers: Vec<(&'static str, Rect, Color)>,
    pub size: Vec2,
}

/// **The very thing a hint is about**, as a watcher names it; what it looks like is read here.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Subject {
    /// A thing as the screen-edge badge draws it: the barrier she is against, the door in sight.
    Badge(event_def::Look),
    /// A thing seen, as a thought shows it: the part of it that is the lesson.
    Thought(event_def::Look),
    /// A shut park's fence: its panels side by side with the park's sign on the middle one.
    ParksFence,
}

/// How many panels of its fence a shut park's picture stands side by side.
const FENCE_PANELS: usize = 3;
/// How many children the schoolchildren's thought stands side by side.
const SCHOOLCHILDREN_IN_A_THOUGHT: usize = 3;
/// The part of a closed street's barriers the bubble shows: the two across the road and the sign behind them.
const CLOSED_ROAD: Rect = Rect::new(82.0, 1.0, 126.0, 78.0);
/// The part of the chalk mark's picture the bubble shows: the paper boat and a pixel of margin round it. Public for
/// the bake's rules of the art, which read the mark's pixels and hold this to them.
pub const CHALK_DRAWING: Rect = Rect::new(3.0, 3.0, 26.0, 21.0);
/// How many times the chalk mark is laid, one over the other.
const CHALK_PASSES: usize = 2;
/// The crosswalk's glyphs for the way its street runs on the screen: `UPRIGHT` where it runs up the screen (she
/// crosses it left or right), `STACKED` where it runs across it; the stripes between their curbs, and the short band
/// the pram stands on.
const CROSSWALK_UPRIGHT: &str = "ui/hint_crosswalk_upright";
const CROSSWALK_STACKED: &str = "ui/hint_crosswalk_stacked";
const CROSSWALK_BAND_UPRIGHT: &str = "ui/hint_crosswalk_band_upright";
const CROSSWALK_BAND_STACKED: &str = "ui/hint_crosswalk_band_stacked";
/// The line the pram's lower edge is on, in the band's canvas.
const PRAM_FOOT_UPRIGHT: f64 = 39.0;
const PRAM_FOOT_STACKED: f64 = 40.0;
/// The ways the pram faces on the two bands, east and south of the sixteen.
const PRAM_FACES_UPRIGHT: usize = 0;
const PRAM_FACES_STACKED: usize = 4;
/// Where the sleeping mark's canvas stands from the pram's, in the picture of the walk home.
const SLEEPING_MARK_AT: Vec2 = Vec2::new(30.0, -4.0);

/// The names a picture is asked by are held once for the game's life, since a bubble holds them and what composes
/// them answers with a new text each time.
struct Names {
    badges: Vec<[Vec<String>; 2]>,
    barrier: String,
    pram: Vec<String>,
}

static NAMES: LazyLock<Names> = LazyLock::new(|| Names {
    badges: picture_sizes::LOOKS
        .iter()
        .map(|look| {
            [barrier_kit::Force::Police, barrier_kit::Force::Army]
                .map(|force| event_pictures::silhouette_of(*look, force))
        })
        .collect(),
    barrier: street_filling::barrier(true, false).picture(),
    pram: (0..sixteen_direction::WAYS.len())
        .map(|way| picture_names::stroller_region(i64::try_from(way).expect("one of sixteen")))
        .collect(),
});

/// The pictures of `look`'s badge, back to front.
pub(crate) fn badge(look: event_def::Look, force: barrier_kit::Force) -> &'static [String] {
    let army = usize::from(matches!(force, barrier_kit::Force::Army));
    picture_sizes::LOOKS
        .iter()
        .position(|one| *one == look)
        .map_or(&[], |place| &NAMES.badges[place][army])
}

/// Parts laid one by one, in the coordinates they were placed in.
#[derive(Default)]
struct Parts {
    names: Vec<(&'static str, Rect)>,
    around: Rect,
}

impl Parts {
    fn add(&mut self, name: &'static str, at: Rect) {
        self.around = if self.names.is_empty() {
            at
        } else {
            self.around.merge(at)
        };
        self.names.push((name, at));
    }

    /// Its foot (the middle of its bottom edge) at `foot`.
    fn standing(&mut self, name: &'static str, size: Vec2, foot: Vec2) {
        let corner = foot - Vec2::new(size.x() * 0.5, size.y());
        self.add(name, Rect::at(corner, size));
    }

    /// To the right of the parts so far, edge to edge, on the ground line.
    fn beside(&mut self, name: &'static str, size: Vec2) {
        let left = if self.names.is_empty() {
            0.0
        } else {
            self.around.end().x()
        };
        self.standing(name, size, Vec2::new(left + size.x() * 0.5, 0.0));
    }

    /// Over the parts so far, on their ground line at their middle.
    fn before_the_middle(&mut self, name: &'static str, size: Vec2) {
        self.standing(name, size, Vec2::new(self.around.center().x(), 0.0));
    }
}

/// The parts of `subject`, back to front, each at the size it was drawn at.
fn parts_of(subject: Subject, around: &Around<'_>) -> Parts {
    let size = |name: &str| event_pictures::native_size(around.sizes, name);
    let mut parts = Parts::default();
    let overlaid = |parts: &mut Parts, names: &[&'static str]| {
        let Some(first) = names.first() else {
            return;
        };
        let canvas = size(first);
        for name in names {
            parts.add(name, Rect::at(Vec2::ZERO, canvas));
        }
    };
    match subject {
        Subject::ParksFence => {
            for _ in 0..FENCE_PANELS {
                parts.beside(
                    picture_names::FENCE_ACROSS,
                    size(picture_names::FENCE_ACROSS),
                );
            }
            parts.before_the_middle(
                picture_names::MOUNTED_SIGN,
                size(picture_names::MOUNTED_SIGN),
            );
        }
        Subject::Thought(event_def::Look::DogWalker) => {
            overlaid(&mut parts, &[picture_names::WALKED_DOG]);
        }
        Subject::Thought(event_def::Look::Schoolchildren) => {
            for i in 0..SCHOOLCHILDREN_IN_A_THOUGHT {
                let child = if i % 2 == 0 {
                    event_pictures::SCHOOLCHILD_A
                } else {
                    event_pictures::SCHOOLCHILD_B_BY_VIEW
                        .iter()
                        .find(|(view, _)| *view == "side")
                        .map_or(event_pictures::SCHOOLCHILD_A, |(_, picture)| *picture)
                };
                parts.beside(child, size(child));
            }
        }
        Subject::Thought(look) | Subject::Badge(look) => {
            let names: Vec<&'static str> = badge(look, around.force)
                .iter()
                .map(String::as_str)
                .collect();
            overlaid(&mut parts, &names);
        }
    }
    parts
}

/// A picture as it is on the sheets and at its own size; `None` where it is not on them.
fn on_the_sheets(around: &Around<'_>, name: &str) -> Option<Vec2> {
    around
        .pictures
        .find(name)
        .map(|id| around.pictures.region(id).size)
}

fn alone(around: &Around<'_>, name: &'static str) -> Option<Picture> {
    let size = on_the_sheets(around, name)?;
    Some(Picture {
        layers: vec![(name, Rect::at(Vec2::ZERO, size), Color::WHITE)],
        size,
    })
}

/// The crosswalk's `band` with the pram standing on it at its own size, centered across the band.
fn pram_on(around: &Around<'_>, band: &'static str, way: usize, foot: f64) -> Option<Picture> {
    let pram = NAMES.pram[way].as_str();
    let ground = on_the_sheets(around, band)?;
    let body = on_the_sheets(around, pram)?;
    let at = Vec2::new((ground.x() - body.x()) * 0.5, foot - body.y());
    Some(Picture {
        layers: vec![
            (band, Rect::at(Vec2::ZERO, ground), Color::WHITE),
            (pram, Rect::at(at, body), Color::WHITE),
        ],
        size: ground,
    })
}

/// The pram in profile with the sleeping mark beside it, as the street shows the baby asleep.
fn sleeping_pram(around: &Around<'_>) -> Option<Picture> {
    let name = NAMES.pram[PRAM_FACES_UPRIGHT].as_str();
    let body = on_the_sheets(around, name)?;
    let mark = on_the_sheets(around, her_numbers::BABY_ZZZ)?;
    let pram = Rect::at(Vec2::new(0.0, -SLEEPING_MARK_AT.y().min(0.0)), body);
    let zzz = Rect::at(pram.position + SLEEPING_MARK_AT, mark);
    Some(Picture {
        layers: vec![
            (name, pram, Color::WHITE),
            (her_numbers::BABY_ZZZ, zzz, Color::WHITE),
        ],
        size: pram.merge(zzz).size,
    })
}

/// A closed street's barriers across the road with the sign behind them.
fn closure(around: &Around<'_>) -> Option<Picture> {
    let name = NAMES.barrier.as_str();
    let barriers = on_the_sheets(around, name)?;
    Some(Picture {
        layers: vec![(
            name,
            Rect::at(-CLOSED_ROAD.position, barriers),
            Color::WHITE,
        )],
        size: CLOSED_ROAD.size,
    })
}

/// The chalk mark in the outline's near-black, since chalk cannot be seen on the bubble's paper, laid twice because
/// one pass at its own opacity is faint.
fn chalk_mark(around: &Around<'_>) -> Option<Picture> {
    let mark = on_the_sheets(around, picture_names::MARK)?;
    let layer = (
        picture_names::MARK,
        Rect::at(-CHALK_DRAWING.position, mark),
        palette::OUTLINE,
    );
    Some(Picture {
        layers: vec![layer; CHALK_PASSES],
        size: CHALK_DRAWING.size,
    })
}

/// **The picture hint `kind` shows**, over `subject` where the watcher has one; `None` where neither answers, and no
/// bubble goes up. `across` is the step across the street for the two crosswalk hints, which lays the stripes the way
/// their street runs on the screen; zero, where none is known, lays them upright.
pub(crate) fn picture_of(
    around: &Around<'_>,
    kind: HintKind,
    subject: Option<Subject>,
    across: Cell,
) -> Option<Picture> {
    if let Some(subject) = subject {
        let parts = parts_of(subject, around);
        if !parts.names.is_empty() {
            let mut picture = Picture {
                layers: Vec::with_capacity(parts.names.len()),
                size: parts.around.size,
            };
            for (name, at) in parts.names {
                around.pictures.find(name)?;
                let at = Rect::at(at.position - parts.around.position, at.size);
                picture.layers.push((name, at, Color::WHITE));
            }
            return Some(picture);
        }
    }
    match kind {
        HintKind::WayToPark | HintKind::BackToRoute => alone(around, tree_pictures::region(0)),
        HintKind::UseZebra if across.y != 0 => pram_on(
            around,
            CROSSWALK_BAND_STACKED,
            PRAM_FACES_STACKED,
            PRAM_FOOT_STACKED,
        ),
        HintKind::UseZebra => pram_on(
            around,
            CROSSWALK_BAND_UPRIGHT,
            PRAM_FACES_UPRIGHT,
            PRAM_FOOT_UPRIGHT,
        ),
        HintKind::CrossStreet if across.y != 0 => alone(around, CROSSWALK_STACKED),
        HintKind::CrossStreet => alone(around, CROSSWALK_UPRIGHT),
        HintKind::TurnBack => closure(around),
        HintKind::ChalkMark => chalk_mark(around),
        HintKind::HeadHome => sleeping_pram(around),
        HintKind::WalkWide | HintKind::WalkThroughHut | HintKind::TurnHere => None,
    }
}

/// The names of the pram's four pictures, for a suite that has to put them on its sheets.
#[cfg(test)]
pub(crate) fn test_pram_names() -> Vec<String> {
    NAMES.pram.clone()
}

#[cfg(test)]
mod tests;
