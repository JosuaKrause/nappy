//! The walls just outside the map, so that nobody walks off the edge of the world. Nothing is drawn of them. Replaces
//! `_spawn_boundary()` of `src/city/city.gd`.

use base::{Rect, Vec2};
use facts::CityMap;
use ports::{Solid, SolidNearHer, SolidOf, SolidShape, SolidThings};

const THICK: f64 = 64.0;

/// The four walls round one city; none round an authored scene, whose own edges are the city's.
#[derive(Clone, Debug, Default)]
pub struct EdgeWalls(Vec<Rect>);

impl EdgeWalls {
    pub fn round(map: &CityMap) -> Self {
        if map.scene().is_some() || map.has_stretch() {
            return Self::default();
        }
        Self::round_ground(map.grid().start_of(map.size_in_tiles()))
    }

    /// Round ground that reaches from the beginning to `end`.
    fn round_ground(end: Vec2) -> Self {
        let (wide, high) = (end.x(), end.y());
        Self(vec![
            Rect::new(-THICK, -THICK, wide + THICK * 2.0, THICK),
            Rect::new(-THICK, high, wide + THICK * 2.0, THICK),
            Rect::new(-THICK, 0.0, THICK, high),
            Rect::new(wide, 0.0, THICK, high),
        ])
    }
}

impl SolidThings for EdgeWalls {
    fn solid_within(&self, within: Rect, out: &mut SolidNearHer) {
        out.extend(
            self.0
                .iter()
                .filter(|wall| wall.intersects(within))
                .map(|wall| Solid {
                    at: wall.center(),
                    axis: Vec2::RIGHT,
                    shape: SolidShape::Rectangle(wall.size * 0.5),
                    of: SolidOf::City,
                }),
        );
    }
}

#[cfg(test)]
mod tests;
