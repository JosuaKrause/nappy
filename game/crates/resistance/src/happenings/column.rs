//! Day 13's column on the main road, coming on her way: army trucks one behind the other in one lane, sent down it
//! toward the point level with her. Its badge goes up first, and the trucks are then made in their lane level with her
//! and just out of sight, their telegraph spent, and drive on past her and off the map. **It leaves nothing**: nothing
//! the column does closes a street.

use base::{Random, Vec2, floats::clampf, tuning};
use facts::{CityNow, CrowdLanes, EventId, WorldMap};
use ports::{AroundHer, Comes, ComesBy, Spawn, Warned, WarnedBy};
use rows::{EventDef, event_rules};
use std::rc::Rc;

/// The column comes once she is this close to the main road's middle, across it: about a screen's half width and a
/// block.
const WITHIN: f64 = 480.0;
/// How far into the day it comes wherever she is.
const BY: f64 = 100.0;
/// The row of one of its trucks.
const TRUCK: &str = "military_convoy";

/// Whether today still owes the column.
#[derive(Clone, Debug, Default)]
pub(super) struct Column {
    owed: bool,
}

impl Column {
    pub(super) fn of(owed: bool) -> Self {
        Self { owed }
    }

    /// Its warning was withdrawn: the lane had no place for it in time.
    pub(super) fn owe_again(&mut self) {
        self.owed = true;
    }

    /// Put up once she is near the main road and on her way, or late in the day wherever she is. It stays owed while the
    /// lane has no place for it out of her sight.
    pub(super) fn step(
        &mut self,
        walked: f64,
        elapsed: f64,
        chance: &mut Random,
        around: &mut AroundHer<'_>,
    ) {
        if !self.owed {
            return;
        }
        let Some(city) = around.on.ground.city() else {
            return;
        };
        if city.map.main_road_corridor() < 0 {
            return;
        }
        let spine = city
            .map
            .lattice()
            .up()
            .middle_px(city.map.main_road_corridor());
        let near = (around.her.place.x() - spine).abs() <= WITHIN;
        if !(near && walked >= event_rules::ON_HER_WAY_AFTER) && elapsed < BY {
            return;
        }
        self.owed = !send(chance, around);
    }
}

fn truck(around: &AroundHer<'_>) -> Rc<EventDef> {
    around
        .rows
        .by_id(TRUCK)
        .expect("the column's truck is a row of the catalogue")
}

/// The ends a truck's middle may stand at on the main road, half a tile in from the map's edges.
fn ends(world: &dyn WorldMap) -> (f64, f64) {
    let half = tuning::TILE_SIZE as f64 * 0.5;
    (half, world.world_size().y() - half)
}

/// The middle of the main road's lane a column coming `going` (1 south, -1 north) drives in; none with no main road.
fn lane_of(city: CityNow<'_>, going: f64) -> Option<f64> {
    let corridor = city.map.main_road_corridor();
    if corridor < 0 {
        return None;
    }
    let spine = city.map.lattice().up();
    let lane = CrowdLanes::road_lane(spine, going);
    Some(CrowdLanes::lane_center(spine, corridor, lane))
}

/// Puts up the column's warning, coming toward the point level with her from whichever end the day's stream picks.
/// Whether it is up.
fn send(chance: &mut Random, around: &mut AroundHer<'_>) -> bool {
    let def = truck(around);
    let mut going = if chance.randf() < 0.5 { 1.0 } else { -1.0 };
    let (top, bottom) = ends(&*around.on.ground);
    // About as far up the lane as the front truck is made, just out of sight.
    let lead = ports::lead_up_a_lane(rows::event_boxes::box_of(around.sizes, &def));
    let her = around.her.place;
    let behind = |way: f64| {
        if way > 0.0 {
            her.y() - top
        } else {
            bottom - her.y()
        }
    };
    // From the end with room for its place behind her, when only one end has it; with neither, from the end with more
    // road behind her. The main road leaves the map by a tunnel and a bridge, so a lead the map cannot hold starts at
    // its edge.
    if behind(going) < lead
        && (behind(-going) >= lead || behind(going) < (bottom - top) - behind(going))
    {
        going = -going;
    }
    let Some(lane_x) = around
        .on
        .ground
        .city()
        .and_then(|city| lane_of(city, going))
    else {
        return false;
    };
    let lane = Vec2::new(lane_x, 0.0);
    let heading = Vec2::new(0.0, going);
    let Some(place) = ports::in_its_lane(&def, her, lane, heading, (top, bottom), around) else {
        return false;
    };
    around.warnings.put_up(Warned {
        row: def.as_warned(),
        logged_name: def.id().to_owned(),
        is_the_pelican: false,
        by: WarnedBy::Resistance,
        way: ComesBy::ItsLane {
            lane,
            going: heading,
            low: top,
            high: bottom,
        },
        place,
        her,
        along: None,
    });
    let line = format!(
        "a column of {} trucks is coming down the main road {}",
        tuning::COLUMN_TRUCKS,
        if going > 0.0 { "south" } else { "north" }
    );
    around.trace.note("contact", line);
    true
}

/// The column's warning is over: the trucks are made level with where she is now, where the lane still has a place for
/// them out of her sight.
pub(super) fn comes(warning: &Warned, around: &mut AroundHer<'_>) -> Comes {
    let ComesBy::ItsLane {
        lane,
        going,
        low,
        high,
    } = warning.way
    else {
        return Comes::Never;
    };
    let def = truck(around);
    let her = around.her.place;
    match ports::in_its_lane(&def, her, lane, going, (low, high), around) {
        Some(place) => Comes::Came(bring(&def, place, lane.x(), going.y(), around)),
        None => Comes::NotYet,
    }
}

pub(super) fn bring_at(place: Vec2, going: f64, around: &mut AroundHer<'_>) -> Vec<EventId> {
    let def = truck(around);
    match around
        .on
        .ground
        .city()
        .and_then(|city| lane_of(city, going))
    {
        Some(lane_x) => bring(&def, place, lane_x, going, around),
        None => Vec::new(),
    }
}

/// The trucks, front first, the front one at `place` and the rest behind it up the road, each on its own way down the
/// lane to the road's end.
fn bring(
    def: &Rc<EventDef>,
    place: Vec2,
    lane_x: f64,
    going: f64,
    around: &mut AroundHer<'_>,
) -> Vec<EventId> {
    let (top, bottom) = ends(&*around.on.ground);
    let start = place.y();
    let far = if going > 0.0 { bottom } else { top };
    let row = def.as_warned();
    let mut brought = Vec::new();
    for i in 0..tuning::COLUMN_TRUCKS {
        let back = -going * tuning::COLUMN_SPACING * i as f64;
        let from = Vec2::new(lane_x, clampf(start + back, top, bottom));
        let to = Vec2::new(lane_x, far);
        let facing = facts::unplanned_heading(&*around.on.ground, &row, from);
        let asked = Spawn {
            route: vec![from, to],
            was_warned: true,
            aged: def.age_when_warned(),
            ..Spawn::at(&row, from, facing)
        };
        brought.push(around.events.spawn(&mut around.on, &asked));
    }
    let line = format!(
        "a column of {} trucks comes down the main road {}",
        tuning::COLUMN_TRUCKS,
        if going > 0.0 { "south" } else { "north" }
    );
    around.trace.note("contact", line);
    brought
}

pub(super) fn fits_at(city: CityNow<'_>, place: Vec2, going: f64) -> bool {
    let Some(lane_x) = lane_of(city, going) else {
        return false;
    };
    let (top, bottom) = ends(&city);
    let back = place.y() - going * tuning::COLUMN_SPACING * (tuning::COLUMN_TRUCKS - 1) as f64;
    base::floats::is_equal_approx(place.x(), lane_x)
        && place.y() >= top
        && place.y() <= bottom
        && back >= top
        && back <= bottom
}

#[cfg(test)]
mod tests;
