//! The box what an event draws roughly fills, round its own place.

use base::floats::maxf;
use base::{Edge, Rect, VehicleFootprint};
use facts::BodyStance;
use rows::{PictureSizes, event_boxes};

/// As it stands on its street. Replaces `EventInstance.drawn_box()` and `EventFootprints.parked_box_of()`.
pub(super) fn drawn_box(sizes: &PictureSizes, stance: &BodyStance) -> Rect {
    if stance.row().body().stands_on_its_ground() {
        parked_box(sizes, stance)
    } else {
        event_boxes::drawn_box_of(sizes, stance.row(), stance.lies_vertically())
    }
}

/// Of what stands on its own ground: that ground, and as high over it as its pictures reach.
fn parked_box(sizes: &PictureSizes, stance: &BodyStance) -> Rect {
    if let Some(street_loop) = stance.street_loop() {
        let mut covers = Rect::default();
        for part in street_loop.parts() {
            let size = part
                .pictures()
                .first()
                .and_then(|name| sizes.picture(name))
                .map_or(base::Vec2::ZERO, |picture| picture.native.to_vec2());
            let canvas = Rect::at(-part.middle(), size);
            covers = if covers.has_area() {
                covers.merge(canvas)
            } else {
                canvas
            };
        }
        return covers;
    }
    let mut high = 0.0;
    for vehicle in stance.row().body().vehicles() {
        high = maxf(high, VehicleFootprint::of(vehicle).high_as_seen());
    }
    let ground = stance.footprint();
    if let Some(picture) = stance.filling_picture() {
        let above = picture.middle().y();
        high = maxf(0.0, above - (stance.center().y() - ground.position.y()));
    }
    Rect::at(ground.position - stance.center(), ground.size).grow_side(Edge::Top, high)
}

#[cfg(test)]
mod tests;
