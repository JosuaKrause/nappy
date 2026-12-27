//! How a thing's pixels are worked out: one line for each way, with the numbers it is given.

use base::Rect;

/// The harbor is no line here: it is a shape of its own ([`crate::Shape::Harbor`]), whose picture the painter works out.
///
/// None of them ends a call of the painter's but [`Shine::LossDrain`]: the others are numbers of each quad.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub enum Shine {
    /// The picture as it is, under its tint.
    #[default]
    Plain,
    /// `colors_by_number`: the picture's red is a line in this row of colors, so one picture is worn in many coats.
    ByNumber(u16),
    /// `excitement_halo`: the picture's outline alone, in the tint; drawn at each place of [`crate::HALO_PLACES`], each
    /// laid over the ones before it, so where they lie on each other the rim is more solid and its outer edge soft. Two
    /// things with one number are one halo.
    Halo(u32),
    /// The picture in its own colors under its tint, whatever light lies over the world ([`crate::PictureNow::light`]): a
    /// lamp's glass, and the lamps of a vehicle on a call. Laid over what is under it.
    InItsOwnColor,
    /// Added to what lies under it and never darker, whatever light lies over the world: the light a lamp lays on the ground,
    /// a fire's.
    Light,
    /// `doorway`, for somebody coming out of a house: of what is over the wall only what lies in this opening of the world
    /// is drawn. South of the opening's foot, which is the wall's, nothing hides them and all of it is drawn.
    Doorway(Rect),
    /// `loss_drain`: the colors of everything under it are gone by this share.
    LossDrain {
        drained: f64,
        /// How dark the picture's rim is, 0 to 1, and how much of its middle stays clear of that.
        rim: f64,
        clear: f64,
    },
}
