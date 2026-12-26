//! Replaces `src/events/data/parts/charger_timing.gd`.

/// The least and the most a run may draw the notice radii at against their written ones (`DevFlags` refuses a
/// factor outside them). Near the least, the waiting dog's radius comes down to its own stand-off, which the
/// catalogue's pursuit contract refuses (`tuning::unfair_in_pursuit()`). The most is the edge of the grid
/// `tests/probes/charger_warning.gd` walks: every waiting charger stays fair to it at every warning the flag
/// accepts, and nothing past it has been walked (the alley robber then notices her within 252px, his field
/// 272px).
pub const LEAST_REACH: f64 = 1.05;

pub const MOST_REACH: f64 = 1.4;

/// **How every charger's warning and notice are played in a run**: how long a charger warns before it charges,
/// and how far its notice reaches against the radius its row is written with. The catalogue builds its rows
/// from one of these (`EventCatalogue::new()`): the shipped one (`EventCatalogue::shipped_charger_timing()`),
/// or the one a run asks for with `--chargers` or `?chargers=` (`RunConfig::charger_timing()`), so other
/// numbers can be played on the released page without a rebuild (minty-dolphin #834).
///
/// **What it reaches**: every charger that waits for her warns inside its one radius for `warning()`
/// (`PursuitSpec::warns_for()`: the waiting dog, the alley robber and every man drawn as him, the hunting
/// roadblock's guard), a door's crossing warns for it (`CheckpointController`), and every notice radius a
/// charger is set off by is drawn at `notice()` of its written one (`EventDef::notice_within()`: those three,
/// and the hunting vans that let their men out and the investigating patrol car that lets its man out,
/// `EventDef::at_heat()`). **What it does not**: the masked man on the escape's stairs, whom a place sets off,
/// the exception to the regular warning (curly-moose #803); and the heads-up of a man who gets out beside her
/// or is sent at her, `tuning::WARNING_ALONE_MAX`, already at the floor `tuning::OFFSCREEN_WARNING_MIN` every
/// charger's warning is held to.
#[derive(Clone, Debug)]
pub struct ChargerTiming {
    /// Seconds a charger warns before it charges; see `warning()`. Starts as `0.0`.
    warning: f64,
    /// The factor every written notice radius is drawn at; see `notice()`. Starts as `1.0`.
    reach: f64,
}

impl ChargerTiming {
    /// A timing warning for `warning` seconds with every notice radius at `reach` times its written one.
    pub fn of(warning: f64, reach: f64) -> Self {
        Self { warning, reach }
    }

    /// **How long a charger warns before it charges**, in seconds: a charger that waits for her, from the frame
    /// it notices her inside its one radius, and a door's guard, from the frame she crosses its line. Back out
    /// first, nothing comes; still in when it has run, he charges.
    pub fn warning(&self) -> f64 {
        self.warning
    }

    /// **The radius a charger written to notice her within `written` px notices her within**, in px.
    pub fn notice(&self, written: f64) -> f64 {
        written * self.reach
    }

    /// **How far a charger's field reaches**, in px, for a field written to reach `written_outer` around a
    /// notice written at `written_notice`: it grows or shrinks by as much as the notice does, so she feels him
    /// as far before he notices her as the row is written for, and he never notices her from outside his own
    /// field (`tuning::unfair_in_pursuit()`).
    pub fn field_reach(&self, written_outer: f64, written_notice: f64) -> f64 {
        written_outer + self.notice(written_notice) - written_notice
    }

    /// Whether `other` plays every charger exactly as this one does.
    pub fn same_as(&self, other: &ChargerTiming) -> bool {
        base::floats::is_equal_approx(self.warning, other.warning())
            && base::floats::is_equal_approx(self.notice(1.0), other.notice(1.0))
    }
}
