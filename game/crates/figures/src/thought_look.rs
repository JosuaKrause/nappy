//! The bubble over her head: one hint's picture and at most one sign beside it, in a paper-white cloud.
//!
//! Replaces `src/player/hints/thought_bubble.gd` and the turning of `src/city/scenery_drawer.gd`.
//!
//! **One scale for every layer of a picture, never above 1, with the aspect kept**: the whole picture fits its box. A
//! picture so wide that fitting its width would take it under `LEAST_SCALE` is cut to its middle instead, unless its
//! height takes it under that anyway. **A sign is laid at its own size, never scaled**, in a seat beside the picture,
//! the pair centered on the paper, or on the picture where the sign says so.

use base::{Color, Rect, Vec2, floats};
use paint::{DrawList, Drawn, Layer, Look, PictureId, Pictures, Shape, Turn};
use ports::{HerSeen, SignSeen, ThoughtSeen};

const FRAME: &str = "ui/thought_bubble";
/// From her place to the frame's bottom-center anchor, the trailing dot's foot.
const FOOT_HEIGHT: f64 = 50.0;
/// The cloud's paper, 44 by 20 px, centered this far from the foot.
const PAPER_CENTER: Vec2 = Vec2::new(0.0, -28.0);
const PAPER: Vec2 = Vec2::new(44.0, 20.0);
/// A sign's seat is at least this wide, and this far from the picture.
const SIGN_SEAT: f64 = 14.0;
const SIGN_GAP: f64 = 2.0;
/// The box a picture is fitted in when it stands alone.
const PICTURE_ALONE: Vec2 = Vec2::new(34.0, 20.0);
/// The smallest a picture is drawn at for its width.
const LEAST_SCALE: f64 = 0.4;

/// What the bubble is drawn from: the thought, and her, over whose head it stands. Lent for one picture.
#[derive(Clone, Copy, Debug)]
pub struct ThoughtOverHer<'a> {
    pub her: &'a HerSeen,
    pub thought: &'a ThoughtSeen,
}

/// The look of the bubble. The frame is found once; a picture's layers change with the thought and are asked by name.
#[derive(Clone, Debug)]
pub struct ThoughtLook {
    frame: Option<PictureId>,
}

impl ThoughtLook {
    pub fn new(pictures: &dyn Pictures) -> Self {
        Self {
            frame: pictures.find(FRAME),
        }
    }
}

/// The bubble's place and colors in one picture, and what it lays.
struct Laid<'a> {
    at: Vec2,
    tint: Color,
    pictures: &'a dyn Pictures,
}

impl Laid<'_> {
    fn lay(&self, list: &mut DrawList, what: Shape, tint: Color) {
        let tint = Color {
            r: tint.r * self.tint.r,
            g: tint.g * self.tint.g,
            b: tint.b * self.tint.b,
            a: tint.a * self.tint.a,
        };
        list.add(Drawn::new(Layer::Warning, self.at.y(), what).tinted(tint));
    }

    /// Lays every layer of the picture at the middle `center` of `box_size`, by one scale for all of them.
    fn picture(&self, list: &mut DrawList, thought: &ThoughtSeen, center: Vec2, box_size: Vec2) {
        let size = thought.size;
        let fit = fit(size, box_size);
        let kept = floats::minf(size.x(), box_size.x() / fit);
        let shown = Rect::at(
            Vec2::new((size.x() - kept) * 0.5, 0.0),
            Vec2::new(kept, size.y()),
        );
        for &(name, layer, tint) in &thought.layers {
            let part = layer.intersection(shown);
            if !part.has_area() {
                continue;
            }
            let Some(picture) = self.pictures.find(name) else {
                continue;
            };
            let whole = self.pictures.region(picture).size;
            let middle = shown.position + shown.size * 0.5;
            let on = Rect::at(
                self.at + (center + (part.position - middle) * fit),
                part.size * fit,
            );
            let what = if part == layer {
                Shape::picture(picture, on)
            } else {
                let ratio = whole / layer.size;
                let from = Rect::at((part.position - layer.position) * ratio, part.size * ratio);
                Shape::Part {
                    picture,
                    part: from,
                    on,
                }
            };
            self.lay(list, what, tint);
        }
    }

    /// Lays the sign at its own size, turned as it says, centered on `middle`.
    fn sign(&self, list: &mut DrawList, sign: SignSeen, middle: Vec2) {
        let Some(picture) = self.pictures.find(sign.picture) else {
            return;
        };
        let size = self.pictures.region(picture).size;
        let laid = turned(size, sign.quarter_turns);
        let corner = (middle - laid * 0.5).round();
        // A turned picture is laid unturned about the middle of the box it fills turned.
        let on = Rect::at(self.at + (corner + laid * 0.5 - size * 0.5), size);
        let turn = Turn {
            angle: f64::from(sign.quarter_turns % 4) * std::f64::consts::FRAC_PI_2,
            is_mirrored: false,
        };
        self.lay(list, Shape::Picture { picture, on, turn }, Color::WHITE);
    }
}

/// The size a picture of `size` fills after so many quarter turns.
fn turned(size: Vec2, quarter_turns: u8) -> Vec2 {
    if quarter_turns % 2 == 0 {
        size
    } else {
        Vec2::new(size.y(), size.x())
    }
}

/// The scale a picture of `size` is laid at in `box_size`: never above 1, aspect kept, a width under `LEAST_SCALE` cut
/// instead of shrunk, unless its height takes it under that anyway: then it is whole.
fn fit(size: Vec2, box_size: Vec2) -> f64 {
    let by_height = box_size.y() / size.y();
    let least = if by_height >= LEAST_SCALE {
        LEAST_SCALE
    } else {
        0.0
    };
    floats::minf(
        1.0,
        floats::minf(by_height, floats::maxf(box_size.x() / size.x(), least)),
    )
}

impl<'a> Look<ThoughtOverHer<'a>> for ThoughtLook {
    fn draw(
        &self,
        over: &ThoughtOverHer<'a>,
        between: f64,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        let ThoughtOverHer { her, thought } = *over;
        if !her.is_shown {
            return;
        }
        // It hangs over her and goes into the dark of a tunnel with what else does, and it leaves by fading.
        let left = (1.0 - floats::clampf(her.in_the_dark, 0.0, 1.0)) as f32;
        let strength = floats::clampf(thought.strength, 0.0, 1.0) as f32;
        let laid = Laid {
            at: her.place_before.lerp(her.place, between),
            tint: Color {
                r: left,
                g: left,
                b: left,
                a: left * strength,
            },
            pictures,
        };
        let foot = Vec2::new(0.0, -FOOT_HEIGHT);
        if let Some(frame) = self.frame {
            let size = pictures.region(frame).size;
            let corner = foot - Vec2::new(size.x() * 0.5, size.y());
            let on = Rect::at(laid.at + corner, size);
            laid.lay(list, Shape::picture(frame, on), Color::WHITE);
        }
        let center = foot + PAPER_CENTER;
        let Some(sign) = thought.sign else {
            laid.picture(list, thought, center, PICTURE_ALONE);
            return;
        };
        if sign.is_on_the_picture {
            laid.picture(list, thought, center, PICTURE_ALONE);
            laid.sign(list, sign, center);
            return;
        }
        let Some(picture) = pictures.find(sign.picture) else {
            laid.picture(list, thought, center, PICTURE_ALONE);
            return;
        };
        let seat = floats::maxf(
            SIGN_SEAT,
            turned(pictures.region(picture).size, sign.quarter_turns).x(),
        );
        let box_size = Vec2::new(PAPER.x() - SIGN_GAP - seat, PAPER.y());
        let width = {
            let fit = fit(thought.size, box_size);
            floats::minf(thought.size.x(), box_size.x() / fit) * fit
        };
        let left = center.x() - (width + SIGN_GAP + seat) * 0.5;
        let (picture_left, seat_middle) = if sign.sits_left {
            (left + seat + SIGN_GAP, left + seat * 0.5)
        } else {
            (left, left + width + SIGN_GAP + seat * 0.5)
        };
        let middle = Vec2::new(picture_left + width * 0.5, center.y());
        laid.picture(list, thought, middle, box_size);
        laid.sign(list, sign, Vec2::new(seat_middle, center.y()));
    }
}

#[cfg(test)]
mod old_game;
#[cfg(test)]
mod tests;
