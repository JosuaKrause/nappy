//! The day's chalk mark on the ground: on offer it breathes, and once she has read it her line is under it for the rest of the
//! day. Replaces the drawing of `src/resistance/contact_point.gd`. **Nothing else of a task is drawn here**: what it rides on
//! looks like every other of its kind, or going near it would already say that this is the one.

use base::Vec2;
use base::{Color, Rect, angles};
use paint::{DrawList, Drawn, Layer, PictureId, Pictures, Shape};

const ON_OFFER: &str = "props/chalk_mark";
const READ: &str = "props/chalk_mark_touched";

/// The two pictures, found once.
pub(crate) struct ChalkMarks {
    on_offer: Option<PictureId>,
    read: Option<PictureId>,
}

/// Where the day's marks stand.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub(crate) struct MarksNow {
    pub on_offer: Option<Vec2>,
    /// For how many seconds it has been.
    pub pulsed: f64,
    pub read: Option<Vec2>,
}

impl ChalkMarks {
    pub fn new(pictures: &dyn Pictures) -> Self {
        Self {
            on_offer: pictures.find(ON_OFFER),
            read: pictures.find(READ),
        }
    }

    /// The pictures no sheet has.
    pub fn missing(&self) -> impl Iterator<Item = &'static str> {
        let both = [(self.on_offer, ON_OFFER), (self.read, READ)];
        both.into_iter()
            .filter_map(|(found, name)| found.is_none().then_some(name))
    }

    /// Under everything that stands on the ground, her too as she stands on it to read it.
    pub fn draw(&self, now: MarksNow, pictures: &dyn Pictures, list: &mut DrawList) {
        let breath = 0.75 + 0.25 * angles::sin(now.pulsed * 2.0);
        for (picture, at, strength) in [
            (self.read, now.read, 1.0),
            (self.on_offer, now.on_offer, breath),
        ] {
            let (Some(picture), Some(at)) = (picture, at) else {
                continue;
            };
            let size = pictures.region(picture).size;
            let shape = Shape::picture(picture, Rect::at(at - size * 0.5, size));
            let drawn = Drawn::new(Layer::GroundMarks, at.y(), shape);
            list.add(drawn.tinted(Color::WHITE.faded_to(strength)));
        }
    }
}

#[cfg(test)]
mod tests;
