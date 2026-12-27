//! Her own street door: shut, open, sealed. Replaces `HomeDoor` and `_spawn_home()` of `src/city/city.gd`.

use base::{Rect, Vec2, palette};
use facts::{CityMap, RunState};
use paint::{DrawList, Drawn, Layer, Pictures, Shape};
use rows::city_kit::{self, BAY, Part};

/// The scar of the run that says her door is sealed.
const SEALED: &str = "sealed_door";
/// How much of the opening in the wall the window over the leaf takes, which nobody comes out through.
const LIGHT_OVER_IT: f64 = 7.0;

/// Her door stands in her house's wall, is no part of it, and is drawn right over it: it is added after every house, and of
/// two things with their feet on one line the later lies over the other.
#[derive(Clone, Debug)]
pub(crate) struct HomeDoor {
    /// The middle of its foot, at the back of the notch her steps are in.
    foot: Vec2,
    /// Where the shadow of her two gardens lies, on the ground under whoever walks there; none where she has none.
    shadow_at: Option<Vec2>,
    is_open: bool,
    is_sealed: bool,
}

impl HomeDoor {
    /// Her door in the city, none in a scene that does not show it.
    pub(crate) fn of(map: &CityMap) -> Option<Self> {
        let home = map.grid().tile_at(map.home_world_position());
        let is_shown = if map.has_stretch() {
            map.in_stretch(home)
        } else {
            map.scene()
                .is_none_or(|scene| !scene.has_exterior || scene.window.has_cell(home))
        };
        let steps = map.grid().rect_of(map.home_tile_rect());
        let span = crate::put_up::her_door_span(map);
        let has_gardens = !map.front_yard_lots().is_empty();
        is_shown.then(|| Self {
            foot: Vec2::new((span.x() + span.y()) * 0.5, steps.position.y()),
            shadow_at: has_gardens
                .then(|| Vec2::new(steps.center().x() - BAY * 2.5, steps.end().y())),
            is_open: false,
            is_sealed: false,
        })
    }

    /// Shut, and sealed where the run says so: each dawn, since a day begun again gives its seal back.
    pub(crate) fn begin_the_day(&mut self, run: &RunState) {
        self.is_open = false;
        self.is_sealed = run.attempt_spend().has_scar(SEALED);
    }

    /// The raid seals it, shut.
    pub(crate) fn seal(&mut self) {
        self.is_open = false;
        self.is_sealed = true;
    }

    pub(crate) fn swing(&mut self, is_open: bool) {
        self.is_open = is_open;
    }

    /// The way through its open leaf, from under the light over it down to the foot of the wall.
    pub(crate) fn doorway(&self) -> Rect {
        let opening = city_kit::her_door(true, false, false).openings()[0].grow_individual(
            0.0,
            -LIGHT_OVER_IT,
            0.0,
            0.0,
        );
        let corner = self.foot + opening.position - Vec2::new(BAY * 0.5, 0.0);
        Rect::at(corner, opening.size)
    }

    fn part(&self, is_powered: bool) -> Part {
        city_kit::her_door(self.is_open, self.is_sealed, !is_powered)
    }

    /// Two pictures, looked up anew each time: the lamps behind its panes go with the city's.
    pub(crate) fn draw(&self, pictures: &dyn Pictures, list: &mut DrawList) {
        if let Some(at) = self.shadow_at {
            let part = city_kit::her_gardens_shadow();
            let shadow = laid(&part, at, Layer::GroundMarks, pictures);
            if let Some(shadow) = shadow {
                add_if_seen(shadow.tinted(palette::SHADOW), list);
            }
        }
        let part = self.part(list.now().is_powered);
        let west = self.foot - Vec2::new(BAY * 0.5, 0.0);
        if let Some(door) = laid(&part, west, Layer::Entities, pictures) {
            let feet = self.foot.y();
            add_if_seen(Drawn { feet, ..door }, list);
        }
    }
}

/// A part of the kit with its ground point at `at`.
fn laid(part: &Part, at: Vec2, layer: Layer, pictures: &dyn Pictures) -> Option<Drawn> {
    let picture = pictures.find(part.picture())?;
    let what = Shape::by_its_point(picture, part.ground_point(), at, pictures);
    Some(Drawn::new(layer, at.y(), what))
}

fn add_if_seen(drawn: Drawn, list: &mut DrawList) {
    if let Shape::Picture { on, .. } = drawn.what
        && list.shows(on)
    {
        list.add(drawn);
    }
}

#[cfg(test)]
mod tests;
