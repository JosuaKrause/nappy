//! A walk by a script through the whole game.
//!
//! [`script`] is what `--walk` asks for, pressed for its times, [`planner`] finds the way to calm ground and home as the
//! old rig did and [`rig`] walks it. Both say what is held as a [`Press`], which whoever runs the game turns into her keys.

mod keys;
pub mod script;

pub use keys::Press;
pub use script::{Plan, Step, Walk, Walker};
