//! The harbor's water: one picture of it, worked out by the painter, and the pieces of it the ground lays.

use crate::{DrawList, Drawn, Layer, Shape};
use base::{Rect, Vec2, floats};

/// The harbor at the foot of the sea wall. **The water is one picture as long as the pattern goes round and as deep as
/// it changes away from the wall**, and every tile lays its piece of it; farther out it lies on its head and back again,
/// so that no line shows where it begins anew. The painter works the picture out, at the list's second and as wide as
/// its view, whenever a piece of it is on the list, and at no other time. Replaces what is laid of
/// `src/city/harbor_water.gd` (`region_for()`, `stone_region_for()`), `src/city/scenery_water.gd` and
/// `src/city/sea_wall_splash.gd`; the wave's six shaders and when a picture is made anew are the painter's.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Harbor {
    /// The y of the wall's foot, where the water begins: the south edge of the map's last row of ground.
    pub foot: f64,
}

/// Which of the two pictures.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum HarborPicture {
    /// The water, and above the foot what splashes over the wall.
    Water,
    /// How wet the wall's stone still is from the waves before.
    WetStone,
}

impl Harbor {
    /// The pattern goes round after so many px along the wall.
    pub const AROUND: f64 = 1280.0;
    /// The picture's depth from the wall's foot down.
    pub const DEEP: f64 = 200.0;
    /// How far up the wall the splash and the wet stone reach.
    pub const UP: f64 = 28.0;

    /// Where on its picture a piece of the world lies: along the wall it goes round, and its upper edge is [`Self::UP`]
    /// over the foot.
    pub fn region_for(self, piece: Rect) -> Rect {
        Rect::at(
            Vec2::new(
                floats::fposmod(piece.position.x(), Self::AROUND),
                piece.position.y() - self.foot + Self::UP,
            ),
            piece.size,
        )
    }

    /// Lays the water of one tile, cut where the picture turns over.
    pub fn lay_water(self, tile: Rect, list: &mut DrawList) {
        let mut band = floats::floori((tile.position.y() - self.foot) / Self::DEEP);
        let mut left = tile;
        while left.has_area() {
            let top = self.foot + band as f64 * Self::DEEP;
            let foot = floats::minf(left.end().y(), top + Self::DEEP);
            let piece = Rect::at(
                left.position,
                Vec2::new(left.size.x(), foot - left.position.y()),
            );
            let is_upside_down = band % 2 == 1;
            let from = if is_upside_down {
                self.foot + top + Self::DEEP - piece.end().y()
            } else {
                self.foot + piece.position.y() - top
            };
            let on_picture = Rect::at(Vec2::new(piece.position.x(), from), piece.size);
            list.add(Drawn::new(
                Layer::Ground,
                tile.end().y(),
                Shape::Harbor {
                    picture: HarborPicture::Water,
                    part: self.region_for(on_picture),
                    on: piece,
                    is_upside_down,
                },
            ));
            let next = piece.end().y();
            left = Rect::new(
                left.position.x(),
                next,
                left.size.x(),
                left.end().y() - next,
            );
            band += 1;
        }
    }

    /// Lays the wet stone and the splash on the wall over this tile, over what is laid of the wall itself.
    pub fn lay_on_the_wall(self, tile: Rect, list: &mut DrawList) {
        let strip = Rect::new(
            tile.position.x(),
            self.foot - Self::UP,
            tile.size.x(),
            Self::UP,
        );
        for picture in [HarborPicture::WetStone, HarborPicture::Water] {
            list.add(Drawn::new(
                Layer::Ground,
                strip.end().y(),
                Shape::Harbor {
                    picture,
                    part: self.region_for(strip),
                    on: strip,
                    is_upside_down: false,
                },
            ));
        }
    }
}

#[cfg(test)]
mod tests;
