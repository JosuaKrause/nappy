//! Replaces `src/events/data/parts/day_switch.gd`.

use crate::{NoticeSpec, event_def};

/// **How a row is sited and noticed from the day after `after_day`**, for a row whose first appearance is
/// different from every later one: `charging_dog` is sited dead ahead of her on `tuning::RUN_TAUGHT_DAY`, the
/// run's lesson, and from the day after it is a place on the map that waits for her (`notice`). Siting and
/// notice change on the same day, so they are one switch.
///
/// Never a mutation of the shared row: `EventDef::spawn_mode_on()` and `EventDef::_notice_on()` answer by day,
/// and a placement that needs the later notice is handed a copy carrying it (`EventDef::for_day()`), as a
/// heated row is a copy.
#[derive(Clone, Debug)]
pub struct DaySwitch {
    /// The last day the row's own `spawn_mode` and `notice` answer for. Starts as `0`.
    after_day: i64,
    /// How the row is sited past `after_day`. Starts as `event_def::SpawnMode::Map`.
    spawn_mode: event_def::SpawnMode,
    /// How the row notices her past `after_day`, or `None` for no wait.
    notice: Option<NoticeSpec>,
}

impl DaySwitch {
    /// The switch past `day`: the row is sited as `mode` says and notices her as `how` says (`None` for no
    /// wait).
    pub fn after(day: i64, mode: event_def::SpawnMode, how: Option<NoticeSpec>) -> Self {
        Self {
            after_day: day,
            spawn_mode: mode,
            notice: how,
        }
    }

    /// The last day the row's own `spawn_mode` and `notice` answer for.
    pub fn after_day(&self) -> i64 {
        self.after_day
    }

    /// How the row is sited past `after_day()`.
    pub fn spawn_mode(&self) -> event_def::SpawnMode {
        self.spawn_mode.clone()
    }

    /// How the row notices her past `after_day()`, or `None` for no wait.
    pub fn notice(&self) -> Option<&NoticeSpec> {
        self.notice.as_ref()
    }
}
