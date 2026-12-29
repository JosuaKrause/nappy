//! Her step, the baby's meter and the camera.
//!
//! The root calls, in the order of [`ports::CITY_STEP`]: [`Her::step`], [`Baby::step`], [`Her::note_the_camera`]; carries
//! orders out through [`ports::TakesOrders`]; and calls [`Her::end_the_step`] at [`ports::StepPart::CameraDrawnTo`].
//! When it plays a recording it asks [`ports::TakesHerPlace`] in place of her step and of the camera's note.

mod baby;
mod camera;
mod mother;

pub use baby::Baby;
pub use camera::{Camera, longest_lead_for};
pub use mother::{Her, HerMakeup, press_for};
