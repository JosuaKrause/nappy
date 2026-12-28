//! What a picture costs, split by system, and the developer's debug view.
//!
//! Two things, kept apart. Neither draws a lot, asks for anything that is not there or changes what it reads, so a
//! walk with them on and one with them off are equal to the bit.
//!
//! **What a picture cost.**
//! - [`Ledger`] decides which bucket each microsecond of a picture goes to and whether a closed picture is slow. It
//!   keeps the last [`CAPACITY`] pictures and the last slow one. The root charges it round each part's call through a
//!   [`Timed`] it lends for that call, the readout asks it for its line, the page for its file. It reads no clock.
//! - [`FrameWatch`] decides what the run log says once a second (`frame`, and `spike` where asked). It keeps the
//!   running second. The root hands it each picture.
//! - [`Trace`] keeps the raw intervals between presented pictures, with the counts of each.
//! - [`Graph`] keeps the last [`GRAPH_PICTURES`] lengths and their classes, and draws the bars.
//!
//! **The debug view.**
//! - [`Switches`] decides which of the seven layers and the day's map are on: from the run's configuration at the
//!   start, then by its keys.
//! - [`DayMap`] keeps her way through the day and draws the map over the screen.
//! - [`Readout`] makes the developer's column of lines a few times a second from what the root hands it.
//! - [`view`] draws fields, shadows, bodies, the day's routes and each event's way as lines through `paint`.
//! - [`Bursts`] decides whether a burst of pictures may start, names its frames and says when the next is due;
//!   [`Shots`] holds the day's allowance and names of the log's single pictures.
//!
//! Not carried over, since each was a way round Godot: the writer thread for pictures, the wait for a frame a covered
//! window does not draw and the read-back of the viewport (the page's `keep_the_picture` is all three), and the
//! `draw` signal the old recorder listened to for its counts ([`paint::DrawList::counts`] answers that).

mod burst;
mod graph;
mod ledger;
mod map;
#[cfg(test)]
mod old_game;
mod readout;
mod switches;
mod trace;
pub mod view;
#[cfg(test)]
mod walls;
mod watch;

pub use burst::{Bursts, Manifest, Shots, capture_context};
pub use graph::{GRAPH_PICTURES, Graph, PictureClass};
pub use ledger::{CAPACITY, Counter, Ledger, Row, Timed};
pub use map::{DayMap, MAP_KEY, MapNow};
pub use readout::{
    Abroad, GRAPH_AT, Ground, READOUT_TEXT, Readout, ReadoutNow, Window, draw_mode_note,
    draw_readout,
};
pub use switches::{DebugLayer, Switches};
pub use trace::{Sample, Trace};
pub use watch::{Costs, FrameWatch, Pictured};
