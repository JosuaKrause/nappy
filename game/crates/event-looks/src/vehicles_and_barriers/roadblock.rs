//! A roadblock: its barriers across a sidewalk, the road or a whole street, cut into slices where they run down the
//! screen, the guards posted at them, the one who sets off after her and the one of the far side as he walks away.
//! Replaces `src/events/simulation/views/roadblock_look.gd`.

use crate::common::Stage;
use crate::people_and_animals::PoseOf;
use base::{Rect, Vec2, eight_direction, floats::ceili, tuning};
use facts::BodyStance;
use paint::{DrawList, Drawn, Layer, Look, PartOf, Pictures, Shape};
use ports::{EventPhase, EventSeen, FigurePose, ModelledFigure, PostsSeen};
use rows::barrier_kit::{self, Force, Piece};
use rows::event_boxes;

/// One piece of a barrier: which of the kit's, how far along the barrier's long side its middle lies from the body and
/// how long it is.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct PieceLaid {
    pub piece: Piece,
    pub along: f64,
    pub length: f64,
}

/// The pieces a barrier of this stance is made of, handed in by the root.
pub type PiecesOf = fn(&BodyStance) -> Vec<PieceLaid>;

/// How far a man posted beside the barrier stands behind it: a slice ends there, so that what runs farther down is over
/// him.
const BEHIND_A_MAN: f64 = 1.0;

/// See the module. Who holds the streets and who stands at them change with the day, so the root makes one a day.
#[derive(Clone, Copy, Debug)]
pub struct RoadblockLook {
    force: Force,
    man: ModelledFigure,
    pieces_on: PiecesOf,
    pose_of: PoseOf,
}

impl RoadblockLook {
    pub fn new(force: Force, man: ModelledFigure, pieces_on: PiecesOf, pose_of: PoseOf) -> Self {
        Self {
            force,
            man,
            pieces_on,
            pose_of,
        }
    }
}

impl Look<EventSeen> for RoadblockLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let stage = &mut stage;
        let Some(stance) = seen.stance.as_deref() else {
            return;
        };
        let pieces = (self.pieces_on)(stance);
        let barrier = Barrier {
            force: self.force,
            vertical: stage.runs_vertically(),
        };
        // Once a man has set off from it, he alone is what is after her.
        let the_rest = if has_set_off(seen) {
            PartOf::ItsSurroundings
        } else {
            PartOf::TheThing
        };
        let from = stage.list.drawn().len();
        barrier.slices(stage, &pieces);
        barrier.shadows(stage, &pieces);
        stage.list.all_are(from, the_rest);
        self.chaser(stage);
        stage.caret();
        let from = stage.list.drawn().len();
        self.posted(stage, barrier.vertical);
        stage.list.all_are(from, the_rest);
        let from = stage.list.drawn().len();
        self.far_guard(stage);
        stage.list.all_are(from, PartOf::ItsSurroundings);
    }
}

/// How the barrier of one event lies and whose it is.
struct Barrier {
    force: Force,
    vertical: bool,
}

impl Barrier {
    fn picture_of(&self, piece: &PieceLaid) -> barrier_kit::Picture {
        barrier_kit::piece(self.force, piece.piece, !self.vertical)
    }

    /// The middle of a piece from the body.
    fn middle_of(&self, piece: &PieceLaid) -> Vec2 {
        if self.vertical {
            Vec2::new(0.0, piece.along)
        } else {
            Vec2::new(piece.along, 0.0)
        }
    }

    /// The box a piece's picture covers, its barrier's body at `origin`; none for a picture the table has not.
    fn box_of(
        &self,
        stage: &Stage<'_>,
        piece: &PieceLaid,
        origin: Vec2,
    ) -> Option<(paint::PictureId, Rect)> {
        let its = self.picture_of(piece);
        let picture = stage.pictures.find(&its.picture())?;
        let size = stage.pictures.region(picture).size;
        let corner = origin + self.middle_of(piece) - its.middle();
        Some((picture, Rect::at(corner, size)))
    }

    /// Each piece whole across the screen; down the screen cut into runs no longer than a tile, each at its own end.
    fn slices(&self, stage: &mut Stage<'_>, pieces: &[PieceLaid]) {
        for piece in pieces {
            if !self.vertical {
                let foot = self.middle_of(piece);
                let node = stage.seen.body_place + foot;
                if let Some((picture, whole)) = self.box_of(stage, piece, -foot) {
                    let on = Rect::at(node + whole.position, whole.size);
                    add(stage, node.y(), Shape::picture(picture, on));
                }
                continue;
            }
            let mut from = piece.along - piece.length * 0.5;
            for to in ends_of(stage.seen, piece) {
                let foot = Vec2::new(0.0, to);
                let node = stage.seen.body_place + foot;
                let its_end = piece.along + piece.length * 0.5;
                let low = if from <= its_end - piece.length {
                    f64::NEG_INFINITY
                } else {
                    from
                };
                let high = if to >= its_end { f64::INFINITY } else { to };
                from = to;
                let Some((picture, whole)) = self.box_of(stage, piece, -foot) else {
                    continue;
                };
                // The band is told from the body; the slice's own origin is at its feet.
                let band_top = whole.position.y().max(low - foot.y());
                let band_end = whole.end().y().min(high - foot.y());
                if band_end <= band_top {
                    continue;
                }
                let shown = Rect::new(
                    whole.position.x(),
                    band_top,
                    whole.size.x(),
                    band_end - band_top,
                );
                let what = Shape::Part {
                    picture,
                    part: Rect::at(shown.position - whole.position, shown.size),
                    on: Rect::at(node + shown.position, shown.size),
                };
                add(stage, node.y(), what);
            }
        }
    }

    /// The pieces' shadows, cast from the body.
    fn shadows(&self, stage: &mut Stage<'_>, pieces: &[PieceLaid]) {
        let body = stage.seen.body_place;
        for piece in pieces {
            let here = self.picture_of(piece);
            let corner = self.middle_of(piece) - here.middle_of_the_shadow();
            stage.cast_picture_at(body, &here.shadow(), corner);
        }
    }
}

fn add(stage: &mut Stage<'_>, feet: f64, what: Shape) {
    stage.list.add(Drawn::new(Layer::Entities, feet, what));
}

/// Where the runs of a piece that lies down the screen end, from the body: a tile each at most, and one just behind
/// a man where a post stands there.
fn ends_of(seen: &EventSeen, piece: &PieceLaid) -> Vec<f64> {
    let shares = ceili(piece.length / tuning::TILE_SIZE as f64).max(1);
    let top = piece.along - piece.length * 0.5;
    let mut ends: Vec<f64> = (0..shares)
        .map(|share| top + piece.length / shares as f64 * (share + 1) as f64)
        .collect();
    let has_a_post = seen.posts.is_some() && !seen.row.look().guard_sides().is_empty();
    let reaches = ends.last().is_some_and(|last| *last > 0.0);
    if has_a_post && top < -BEHIND_A_MAN && reaches && !ends.contains(&-BEHIND_A_MAN) {
        ends.push(-BEHIND_A_MAN);
        ends.sort_by(f64::total_cmp);
    }
    ends
}

/// The posts while somebody stands there, and `None` for a roadblock without any.
fn posts(seen: &EventSeen) -> Option<&PostsSeen> {
    seen.posts.as_ref()
}

/// Whether one of its men is on his way after her.
fn has_set_off(seen: &EventSeen) -> bool {
    posts(seen).is_some_and(|posts| posts.chaser_side != 0)
        && seen.phase != EventPhase::BarrierAlone
}

impl RoadblockLook {
    /// The one who set off after her, at the event's place, in the pose for what he does.
    fn chaser(&self, stage: &mut Stage<'_>) {
        let seen = stage.seen;
        if !has_set_off(seen) {
            return;
        }
        let pose = (self.pose_of)(&seen.is, seen);
        let stands = seen.stands.first().copied();
        stage.cast_modelled(self.man, pose, seen.way, seen.travelled, Vec2::ZERO);
        stage.modelled(self.man, pose, seen.way, seen.travelled, Vec2::ZERO, stands);
    }

    /// Those still posted, each beside the barrier on their side, facing out from their post.
    fn posted(&self, stage: &mut Stage<'_>, vertical: bool) {
        let seen = stage.seen;
        let Some(posts) = posts(seen) else {
            return;
        };
        // The motions of the posts are the last in the event's list, in their order.
        let first = seen.stands.len().saturating_sub(posts.posted.len());
        for (at, &side) in posts.posted.iter().enumerate() {
            let side = i64::from(side);
            let node = seen.body_place + event_boxes::guard_post_offset(vertical, side);
            let heading = event_boxes::guard_post_heading(vertical, side);
            let way = eight_direction::nearest(heading) as u8;
            let stands = seen.stands.get(first + at).copied();
            let pose = FigurePose::Standing;
            stage.cast_modelled_at(node, self.man, pose, way, 0.0);
            stage.modelled_at(node, self.man, pose, way, 0.0, Vec2::ZERO, stands);
        }
    }

    /// The guard of the far side on his way off.
    fn far_guard(&self, stage: &mut Stage<'_>) {
        let Some(far) = posts(stage.seen).and_then(|posts| posts.far_guard) else {
            return;
        };
        let pose = FigurePose::Jogging;
        let at = far.place_before.lerp(far.place, stage.between);
        stage.cast_modelled_at(at, self.man, pose, far.way, far.travelled);
        stage.modelled_at(at, self.man, pose, far.way, far.travelled, Vec2::ZERO, None);
    }
}

#[cfg(test)]
mod tests;
