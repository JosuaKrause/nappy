//! How a thing's pixels are worked out: one line for each of the ten shaders, with the numbers it is given.

use base::{Rect, Vec2};

/// The painter draws what follows each other with the same line and the same numbers in one call.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub enum Shine {
    /// The picture as it is, under its tint.
    #[default]
    Plain,
    /// `colors_by_number`: the picture's red is a line in this row of colors, so one picture is worn in many coats.
    ByNumber(u16),
    /// `excitement_halo`: the picture's outline alone, in the tint; drawn at each place of [`crate::HALO_PLACES`], and
    /// where two of one halo lie on each other no brighter. Two things with one number are one halo.
    Halo(u32),
    /// Added to what lies under it and never darker: a lamp's light, and the lamps of a vehicle on a call.
    Light,
    /// `doorway`: only what lies inside this opening of the world is drawn.
    Doorway(Rect),
    /// `loss_drain`: the colors of everything under it are gone by this share.
    LossDrain(f64),
    /// `south_water`, `sea_wall_water`, `sea_wall_splash`: water at this second of the game.
    Water(Water, f64),
}

/// Which water. The marks that spread where the sea met the wall are kept in a surface of their own over the drawn
/// pictures (`sea_wall_now`, `sea_wall_mark`, `sea_wall_touch`), which is the painter's business; a wave that touches
/// is told it by [`Water::Touch`].
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Water {
    South,
    SeaWall,
    Splash,
    /// The sea touches the wall here, this strongly.
    Touch(Vec2, f64),
}
