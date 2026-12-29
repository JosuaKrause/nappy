//! **What a picture's place on its sheet decides**: the layers of a partly animated figure, and whether a picture can be
//! painted faded.
//!
//! Replaces the layout of `src/events/simulation/event_scenery.gd` and `EventDrawer.can_paint_faded()`.

use base::{Rect, Vec2};
use rows::{PictureSizes, event_pictures, event_scenery_parts};

/// One layer of a partly animated picture: its still pixels, or a small part that moves.
#[derive(Clone, Debug, PartialEq)]
pub struct SceneryLayer {
    pub picture: String,
    /// The second frame of a part that moves, `None` for a part that stands still.
    pub picture_b: Option<String>,
    /// Where it lies from the figure's feet, unmirrored: one seen mirrored is turned left to right about them.
    pub rect: Rect,
}

/// The layers of `picture`, a figure standing on its feet, in the order they are painted; none for a picture that is not
/// cut into layers. Still pixels and moving ones are kept apart, so that a change of frame redraws the moving ones alone.
pub fn scenery_layers(sizes: &PictureSizes, picture: &str) -> Vec<SceneryLayer> {
    let stem = picture.rsplit('/').next().unwrap_or(picture);
    let size = event_pictures::native_size(sizes, picture);
    let top_left = -Vec2::new(size.x() * 0.5, size.y());
    let parts = event_scenery_parts::LAYERS
        .iter()
        .find(|(named, _)| *named == stem)
        .map_or(&[][..], |(_, parts)| *parts);
    parts
        .iter()
        .map(|&(part, x, y, wide, high, moves)| {
            let picture = format!("events/{part}");
            let picture_b = moves.then(|| format!("{picture}_b"));
            let from = Vec2::new(f64::from(x), f64::from(y));
            let rect = Rect::at(top_left + from, Vec2::new(f64::from(wide), f64::from(high)));
            SceneryLayer {
                picture,
                picture_b,
                rect,
            }
        })
        .collect()
}

/// Whether `picture` can be painted faded toward an edge: that draws by coordinates on the sheet, so the sheet has to
/// hold its whole canvas. No for a name no sheet has.
pub fn can_paint_faded(sizes: &PictureSizes, picture: &str) -> bool {
    sizes
        .picture(picture)
        .is_some_and(|size| size.drawn.size == size.native)
}

#[cfg(test)]
mod tests;
