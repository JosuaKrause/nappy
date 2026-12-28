//! The list of what is drawn, the layers, the sheets, shadows and the halo.
//!
//! **How a picture comes about.** Each step the owner of a thing makes a value of what is to be seen. For each picture a
//! [`Look`] of every such value writes on one [`DrawList`]; the root sorts it; the painter turns it into few draws. So
//! no thing draws itself, no part names the painter, and a test reads the list. What all looks of one picture share, the
//! ground it shows, the light and the scenery's clock, is on the list too ([`PictureNow`]).
//!
//! **What is not here:** loading a sheet and letting go of it (the shell), the shaders' text and the calls (the
//! painter), breaking a text into lines (the text's part).

pub mod card;
pub mod cut;
mod harbor;
mod lamp;
mod layer;
mod letters;
mod list;
mod looks;
mod now;
pub mod shade;
mod sheets;
mod shine;

pub use harbor::{Harbor, HarborPicture};
pub use lamp::LampLight;
pub use layer::Layer;
pub use letters::{FakeLetters, Letter, Letters};
pub use list::{DrawList, Drawn, PartOf, Shape, Turn};
pub use looks::{
    FakeLook, HALO_COMES_IN, HALO_GOES_IN, HALO_MOST, HALO_PLACES, HaloNow, Look, Overhangs,
    SHADOW_OVAL_PICTURE, SHADOW_WAYS, Shadow, caret, carets, carets_rect, cast, lay_over_the_grey,
    slice_feet, trace_halo,
};
pub use now::{
    LAMPS_GLOW_AT_FIRST, LAMPS_GLOW_STEPS, LAMPS_LIT_BELOW, PictureNow, light_of_the_day,
    lit_by_a_blast, street_lamps_strength,
};
pub use shade::{FakeShades, Roof, RoofOutlines, RoofThing, Shade, Shades};
pub use sheets::{FakePictures, PictureId, Pictures, Region, SheetId};
pub use shine::Shine;
