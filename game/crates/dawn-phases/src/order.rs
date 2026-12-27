//! The order of a dawn. Replaces `EventScheduler.build_day()` of `src/events/model/event_scheduler.gd`.

use crate::{
    Given, Made, ambient, draw, kept_clean, masts, owed, roadblocks, scars, scripted, spoilers,
    tutorial,
};

/// One phase: reads what the day is given and what was made before it, and adds its own part.
type Phase = fn(&Given<'_>, &mut Made);

/// **The phases of a dawn, in the order they run**, which is the order rows enter the day's plan. The city's fixed parts
/// come first, each holding its place so that no draw happens there; the calm area kept clean is decided before anybody
/// asks the street's rules; the lessons and the roadblocks take their places before the draw; the last phase only counts.
const PHASES: [Phase; 14] = [
    ambient::stand_the_ambient_rows,
    scars::stand_the_scars,
    masts::stand_the_masts,
    masts::hold_the_walls_places,
    kept_clean::keep_one_calm_area_clean,
    roadblocks::stand_the_roadblocks,
    tutorial::stand_the_lessons,
    scripted::stand_the_scripted_rows,
    owed::owe_the_one_shots,
    spoilers::spoil_the_used_parks,
    owed::owe_the_moments,
    draw::prepare_the_draw,
    owed::owe_the_run_lesson,
    roadblocks::count_the_route_without_one,
];

/// **Plans the day `given` describes.** The same seed and day give the same plan, and nothing is read but what is given.
pub fn plan_the_dawn(given: &Given<'_>) -> Made {
    let mut made = Made::new(given);
    for phase in PHASES {
        phase(given, &mut made);
    }
    made
}

#[cfg(test)]
mod tests;
