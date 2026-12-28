//! The screens as a list to draw: HUD, title, pause, summary.
//!
//! **A screen is a list to draw, made from a value, and a press is answered as a value** ([`Pressed`]): no screen
//! changes anything of the game. What the day and the run are is handed in at each call. Everything is laid out in
//! the design box of 1280 by 720 px; a phone held upright turns the whole layer when it is painted, so a screen
//! only turns the places it is given back (a press, a place of the world).
//!
//! `GlyphWarmUp` and `ScratchCanvas` have nothing here: the letters are a baked sheet, so no first draw of a line
//! rasterizes anything. `QuitOption` is a flag handed to the title and the pause, false in a browser.

mod badges;
mod blast;
mod button;
mod halo;
mod hud;
mod hud_lines;
mod meter;
#[cfg(test)]
mod old_game;
mod pause;
mod save_sign;
mod summary;
mod text;
mod title;
mod way;
mod words;

pub use badges::{BadgeModel, Coming, DangerEdge, Subject};
pub use blast::{BlastLight, FlashRhythm};
pub use button::{ModeButton, Symbol};
pub use halo::ExcitementHalo;
pub use hud::{Hud, HudNow, HudSetup};
pub use hud_lines::{HudLines, Teach};
pub use meter::MeterBar;
pub use pause::Pause;
pub use save_sign::SaveSign;
pub use summary::SummaryScreen;
pub use text::{Paper, break_at_sentences};
pub use title::{Title, TitleOpens};
pub use way::{Camera, HomeArrow};
pub use words::{every_line, line_for};

/// What a press on a screen asks for. The root carries it out; the screen has changed nothing.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Pressed {
    /// The title: a run begins, or goes on. A key begins it with tap controls and says it was a key, so that a
    /// player at a keyboard is counted as one. `is_right` is the steering side of the joystick.
    Begin {
        mode: rows::controls_mode::Mode,
        is_right: bool,
        by_key: bool,
        is_hard: bool,
    },
    /// The summary's way on, with the number of the mode it was raised in.
    GoOn { raised_in: u32 },
    /// The pause is closed.
    Resume,
    /// The held button filled, or `R` in the pause: the run starts again.
    Restart,
    /// `Q`, where the game can quit itself.
    Quit,
}
