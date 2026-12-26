//! How long the work done ahead of its turn may take of one picture's time. The shell's clock counts it.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/events/simulation/events_ahead.gd`, `src/city/scenery_residency.gd`.

/// **The wall clock a frame works ahead for at most**, in microseconds, counted from the start of
/// `draw_what_comes_near()`, so the tick's own taking and drawing spend it first. Working ahead takes a step
/// where any is left and stops at the first step that ends past it, so a frame's `unit_draw` is at most this
/// and one step, or a unit drawn at once. The scenery queue's own figure (`SceneryResidency::BUDGET_USEC`). A
/// clock decides only whether a draw was ready, never what it is or when it counts (`UnitDraw`), so the day is
/// the same on every machine.
pub const WORK_AHEAD_BUDGET_USEC: i64 = 2000;

/// Soft CPU preparation limit: finish the current job or ground quadrant. Drawing the laid ground and the
/// water's redraw are separate; guards are synchronous. Each update runs at least one job, so the queue always
/// advances, and whatever is left waits for the next frame's update under a budget of its own, and so on, never
/// dumped whole into one frame. *(2026-10-03, the player, on keeping it for ground mode 1: "if we keep the 2ms
/// budget then it also should apply to the next frame and so on".)*
pub const BUDGET_USEC: i64 = 2000;

