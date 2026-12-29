//! The ground as a list to draw: from the city and the day's ground to the pieces that lie there, in order.
//!
//! [`Ground`] is made with a day's city. Asked for a picture, it lays each square of tiles the view reaches the
//! first time it is seen, keeps it, and writes what of it the view shows on the list. Nothing is laid again until
//! the ground itself changes ([`Ground::repaint`]). The root makes a new [`Ground`] each day, since what it keeps is
//! of that day's city, and calls [`Ground::repaint`] when the day's walk is grown and its curbs turn yellow.
//!
//! # The pictures of the ground, and how the bake puts them together
//!
//! A piece names its picture by a number and, for grass, a variant, which `paint::Pictures::of_the_ground` turns
//! into a picture of the sheets. What stands behind each:
//!
//! - **A floor or an edge** (0, 7, 13, 14, 15, 18, 19, 20, 30, 32, 33, 35, 36, 37, variant 0): the whole region that
//!   `assets/ground_tileset.tres` names for that number.
//! - **The mountain** (34, variant 0): the region 35 names, `illustrated/city-edge/mountain`, without its lowest 32 px,
//!   640 by 352. 35, the mountain's foot, is the whole of it, 640 by 384.
//! - **Grass and forest** (12 and 17, variants 0 to 7, the two numbers sharing one set of pictures): a 32 px tile
//!   put together from `tiles/layers/grass_base` with `variant % 3` clumps blended over it, as
//!   `GroundLayers._grass_variant()` does: one random generator seeded with the hash of the text
//!   `grass-variant:<variant>`, and for each clump which of `tiles/layers/grass_feature_a`, `_b`, `_c`
//!   (`randi_range(0, 2)`), then its corner, `x` then `y`, each `randi_range(0, 32 - size)` of the clump's used
//!   part, so that the clump lies whole inside the tile. The used part is what `Image.get_used_rect()` gives: the
//!   least rectangle round every pixel with some alpha.
//! - **The family of the models** (`100 + i`, variant 0): the region `illustrated/ground/<name>` of the `i`th name
//!   of `rows::ground_kit::names()`.
//! - **A curb with the route's yellow** (`rows::ground_kit::tinted_source_of()`, variant 0, past the family's own
//!   numbers): that curb's picture with every pixel of `rows::ground_kit::tinted_part()` that has some alpha moved
//!   toward `base::palette::ROUTE_KERB_TINT` by 0.45, its own alpha kept.
//!
//! Every other number is never a picture: the curb, crack and doorstep numbers lie on the floor of another number.

mod ground;
mod paving;
mod pieces;
mod region;
mod source;

#[cfg(test)]
mod fakes;

pub use ground::{Ground, GroundAsk};
