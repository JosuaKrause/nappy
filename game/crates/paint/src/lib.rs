//! The list of what is drawn, the layers, the sheets, shadows and the halo.
//!
//! **How a picture comes about.** Each step the owner of a thing makes a value of what is to be seen. For each picture a
//! [`Look`] of every such value writes on one [`DrawList`]; the root sorts it; the painter turns it into few draws. So
//! no thing draws itself, no part names the painter, and a test reads the list.
//!
//! **What is not here:** loading a sheet and letting go of it (the shell), the shaders' text and the calls (the
//! painter), breaking a text into lines (the text's part).

mod layer;
mod list;
mod looks;
mod sheets;
mod shine;

pub use layer::Layer;
pub use list::{DrawList, Drawn, Shape, Turn};
pub use looks::{
    FakeLook, FakeShades, HALO_PLACES, HaloNow, Look, Overhangs, RoofOutlines, Shade, Shades,
    Shadow, caret, cast, slice_feet, trace_halo,
};
pub use sheets::{FakePictures, PictureId, Pictures, Region, SheetId};
pub use shine::{Shine, Water};
