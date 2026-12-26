//! One of the city's ordinary people as they are drawn: the modeled pedestrian in a coat of their own, one of two walks
//! by the ground covered or the pose of somebody who stands, over their long shadow.
//!
//! Replaces `src/crowd/walker_figure.gd` and what `src/crowd/walker_look.gd` draws of it.
//!
//! **A picture is the ground covered, never the time**: a slow walker steps slowly and one held still does not step at
//! all. **They are drawn where the picture that shows belongs**, so that a foot going sideways stays where it was put
//! down until it lifts.

use crate::picture::{Finder, Picture};
use base::{DrawnStep, Stride, Vec2, eight_direction, hash, whole};
use paint::{DrawList, Drawn, Pictures, SHADOW_WAYS, Shadow};
use ports::{CrowdSeen, LooksTo, StandsNow, StandsOn};

/// The two walks there are pictures of, by the word their files carry: one posed by hand and one fitted from a motion
/// library.
const WALKS: [&str; 2] = ["by_hand", "library"];
/// The pictures of one walk, evenly spaced over its two steps.
const WALK_PICTURES: i64 = 32;
/// The frames there are of one person: their walk's and those of standing still, which are the weight on both legs or on
/// one, the chest up or let out, and the head ahead or turned.
const ALL_FRAMES: usize = WALK_PICTURES as usize + 18;

/// The word a picture carries for where the weight is, for the breath and for the head, in the order of
/// [`StandsOn`] and [`LooksTo`].
const WEIGHTS: [&str; 3] = ["stand", "stand_on_left", "stand_on_right"];
const BREATHS: [&str; 2] = ["", "_out"];
const LOOKS: [&str; 3] = ["", "_looks_left", "_looks_right"];
/// The view in which the weight on one leg does not show, since the hips go away from the viewer.
const NO_WEIGHT_SHOWS: &str = "side";

/// The view each of the eight ways draws, in the order of [`base::eight_direction`].
const VIEW_BY_WAY: [&str; 8] = [
    "side",
    "front_diagonal",
    "front",
    "front_diagonal",
    "side",
    "back_diagonal",
    "back",
    "back_diagonal",
];

/// The ground one walking cycle, two steps, covers, in px: what the model's own legs cover as the pictures show it from
/// the side.
const CYCLE: f64 = 34.907;
/// How far below the person's ground point the canvas ends, in px.
const BELOW_THE_GROUND_POINT: f64 = 7.0;
/// Where on the canvas of a rendered shadow the person's ground point is, in px, as the render writes it beside the
/// pictures.
const GROUND_POINT_ON_THE_SHADOW: Vec2 = Vec2::new(26.0, 7.0);

/// The three layers of every pose, by way, then walk, then frame.
#[derive(Clone, Debug)]
pub(crate) struct WalkerLook {
    bodies: Vec<Option<Picture>>,
    trims: Vec<Option<Picture>>,
    shadows: Vec<Option<Picture>>,
}

/// Every pose of the views `words`, by way, walk and frame, as the words a picture's name ends in: `moves` adds the chest
/// and the weight of a stand, `looks` the head. **A mirrored way is the walk a step on**: the mirror swaps the legs, so
/// half a cycle later it has the same leg forward that the person has, and somebody who turns toward the west keeps their
/// step.
fn each_pose(words: &[&str; 8], moves: bool, looks: bool, mut take: impl FnMut(&str, String)) {
    for (way, word) in words.iter().enumerate() {
        let a_step_on = if eight_direction::is_mirrored(way as i64) {
            WALK_PICTURES >> 1
        } else {
            0
        };
        for walk in WALKS {
            for frame in 0..WALK_PICTURES {
                take(
                    word,
                    format!("{walk}_{}", (frame + a_step_on) % WALK_PICTURES),
                );
            }
            for weight in WEIGHTS {
                let shown = if moves && *word != NO_WEIGHT_SHOWS {
                    weight
                } else {
                    WEIGHTS[0]
                };
                for breath in BREATHS {
                    for look in LOOKS {
                        let breath = if moves { breath } else { "" };
                        let look = if looks { look } else { "" };
                        take(word, format!("{shown}{breath}{look}"));
                    }
                }
            }
        }
    }
}

impl WalkerLook {
    pub(crate) fn new(finder: &mut Finder<'_>) -> Self {
        let mut bodies = Vec::new();
        each_pose(&VIEW_BY_WAY, true, false, |view, pose| {
            let name = format!("illustrated/crowd-walkers/walker_{view}_body_{pose}");
            bodies.push(finder.find(&name));
        });
        let mut trims = Vec::new();
        each_pose(&VIEW_BY_WAY, true, true, |view, pose| {
            let name = format!("illustrated/crowd-walkers/walker_{view}_trim_{pose}");
            trims.push(finder.find(&name));
        });
        let mut shadows = Vec::new();
        each_pose(&SHADOW_WAYS, false, false, |way, pose| {
            shadows.push(finder.find(&format!("illustrated/long-shadows/walker_{way}_{pose}")));
        });
        Self {
            bodies,
            trims,
            shadows,
        }
    }

    /// The person with their ground point at `at`: shadow, coat and, over it, the head, hands, legs and shoes in their own
    /// colors.
    pub(crate) fn draw(
        &self,
        seen: &CrowdSeen,
        at: Vec2,
        between: f64,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        let way = i64::from(seen.way);
        let (frame, off) = if seen.is_standing {
            (standing_frame(seen.stands), Vec2::ZERO)
        } else {
            let stride = Stride::new(WALK_PICTURES, CYCLE);
            let shown = DrawnStep::between_ticks(seen.travelled, seen.covered_last_step, between);
            let off = eight_direction::way(way) * stride.to_its_picture(shown / CYCLE) * CYCLE;
            (stride.picture_after(shown) as usize, off)
        };
        let walk = whole::posmod(hash::hash_whole(seen.dress), WALKS.len() as i64) as usize;
        let pose = (usize::from(seen.way) * WALKS.len() + walk) * ALL_FRAMES + frame;
        if let Some(&Some(shadow)) = self.shadows.get(pose) {
            let corner = at + (off - GROUND_POINT_ON_THE_SHADOW);
            paint::cast(&[Shadow::Rendered(shadow.id, corner)], at, pictures, list);
        }
        let foot = at + (off + Vec2::new(0.0, BELOW_THE_GROUND_POINT));
        let is_mirrored = eight_direction::is_mirrored(way);
        let layers = [
            (self.bodies.get(pose), Some(seen.coat)),
            (self.trims.get(pose), None),
        ];
        for (picture, coat) in layers {
            let Some(&Some(picture)) = picture else {
                continue;
            };
            let drawn = Drawn::standing(picture.id, foot, None, is_mirrored, pictures);
            list.add(Drawn {
                // It sorts at where the person stands, not at the lower edge of the canvas.
                feet: at.y(),
                tint: coat.unwrap_or(drawn.tint),
                ..drawn
            });
        }
    }
}

/// The frame of somebody standing with their weight and their head so, and the breath let out or not. Their eyes are not
/// seen: the person of the crowd wears dark glasses.
fn standing_frame(stands: StandsNow) -> usize {
    let weight = match stands.weight {
        StandsOn::Both => 0,
        StandsOn::Left => 1,
        StandsOn::Right => 2,
    };
    let looks = match stands.looks {
        LooksTo::Ahead => 0,
        LooksTo::Left => 1,
        LooksTo::Right => 2,
    };
    let chest = weight * BREATHS.len() + usize::from(stands.breathes_out);
    WALK_PICTURES as usize + chest * LOOKS.len() + looks
}

#[cfg(test)]
mod tests;
