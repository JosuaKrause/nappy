//! Touches made into a direction, and the screen's orientation.
//!
//! [`Controls`] is the whole of it: keys, fingers and the mouse in ([`ports::ScreenInput`]), and out of it what her step is
//! handed ([`ports::HerKeys`]), what the screens read ([`ports::ControlsNow`]) and the buttons drawn. [`Glass`] is what it
//! needs of the camera, [`ReturnWindow`] says when nothing is heard, [`SoftArrival`] how much of the buttons shows.

mod display;
mod glass;
mod held;
mod mode;
mod return_window;
mod soft_arrival;
mod touch;

pub use display::{dpr_cap, has_touch};
pub use glass::Glass;
pub use mode::{Side, from_word, side_from_word, word_for};
pub use return_window::ReturnWindow;
pub use soft_arrival::SoftArrival;
pub use touch::{Asked, Controls, Now};
