//! The tables of the events' pictures and footprints: which picture an event shows, how large it is drawn and which
//! ground it covers.
//!
//! **Most of the names and boxes stand in `rows`**, since the judge, the core of an event and the looks all ask them
//! (`rows::event_pictures`, `rows::event_boxes`, `rows::look_boxes`). What is here is what needs more than a row: the
//! map and a day's plan (the boxes a placement asks about), the sizes of the sheets (the figures' boxes) and what an
//! event is doing now (the pose of a man who comes after her). The root hands all of it to the looks; nothing here
//! draws.
//!
//! Answers for `src/events/simulation/views/event_pictures.gd`, `event_looks.gd`, `pursuer_pose.gd`, `event_drawer.gd`,
//! `src/events/simulation/event_scenery.gd` and `placement_pictures.gd`. What `event_footprints.gd` answers stands in the
//! contracts and in the core of an event, the way of a checkpoint hut's doorway in `facts::hut_doorway` among them.

mod figures;
mod look_family;
mod placement;
mod pursuer;
mod sheets;
mod thought;

pub use figures::{figure_boxes, modelled, roadblock_man};
pub use look_family::{LookFamily, look_family};
pub use placement::PlacementPictures;
pub use pursuer::pursuer_pose;
pub use sheets::{SceneryLayer, can_paint_faded, scenery_layers};
pub use thought::thought_picture_of;

#[cfg(test)]
mod tests;
