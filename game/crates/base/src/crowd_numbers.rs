//! The crowd's numbers that others hold something against: how far a bump reaches, how a car brakes, how a walker waits.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/crowd/crowd.gd`, `src/world/give_way.gd`, `src/crowd/car_strategy.gd`, `src/crowd/lane_mover.gd`, `src/crowd/walker_strategy.gd`, `src/crowd/clear_ground.gd`,
//! `src/crowd/long_turn.gd`, `src/world/navigator.gd`, `src/crowd/car_turn.gd`, `src/crowd/car_strike.gd`.

use crate::floats::minf;
use crate::{Cell, StreetSection, Vec2, VehicleFootprint, tuning, vehicle_footprint};

/// How long a vehicle is on the ground, in px, from which it turns with its back wheels behind.
pub(crate) const LONGER_THAN: f64 = 128.0;

/// Speed of the deflection a contact gives the player. Well under `tuning::WALK_SPEED`, so a bump knocks her
/// off her line without steering her.
pub const BUMP_SHOVE_SPEED: f64 = 55.0;

/// How much of the separation the player takes; the pedestrian takes the rest. She is pushing a pram and they
/// are not, and being shoved by strangers must never take the verb away.
pub const BUMP_PLAYER_SHARE: f64 = 0.3;

pub const BUMP_INNER_RADIUS: f64 = 30.0;

/// Tight, for the reason every crowd radius is tight: the jolt is a body's own source, so it takes the same
/// shoulder from `field::falloff` as everything else, and a wide one charges a bump she is walking away from
/// for most of its tail. The cost at the moment of contact is set by the intensity.
pub const BUMP_OUTER_RADIUS: f64 = 62.0;

/// Centre-to-centre distance at which the player and a pedestrian are touching.
///
/// It has to be **under half a lane spacing**, and that is the whole of why it is 14 rather than a body's
/// width. The only line with no contact on it is the midline between two lanes; at 18 there is no such line
/// anywhere on a two-tile pavement, and walking the arterial costs eleven bumps in forty seconds however
/// carefully it is done. At 14, holding that line takes the same walk down to two, which is the difference
/// between a toll and a decision.
///
/// **How *wide* that clear line is matters as much as whether it exists**, and it is the half that is easy to
/// leave unchecked. With lanes a tile apart it is `32 - 2 × 14` — four pixels, something a player is
/// occasionally on rather than something she can aim at, worth 15.3 contacts down an arterial lane centre
/// against the midline's none. The fix belongs in `CrowdLanes::SIDEWALK_LANE_SPREAD`, which moves the lanes
/// apart, and deliberately **not** here: this number is what makes a contact mean *walking into somebody*, and
/// buying the line by shrinking it would make one require a near-perfect overlap.
pub const BUMP_RADIUS: f64 = 14.0;

pub const BUMP_DURATION: f64 = 1.2;

/// A contact is not a write to the baby's excitement meter — it agitates the *person* she walked into, and the
/// crowd sums them like any other body. Excitement stays a pure query; a bump startles the agent, never the
/// meter — the invariant the **events** skill and `docs/MECHANICS.md` hold.
///
/// **A contact is about eleven points of a hundred-point meter**, so four or five of them lose a day on the
/// crowd alone. It is the single most expensive instant on a pavement and it must not be the only thing in the
/// game with an opinion: at sixteen points the crowd supplies nearly all of the excitement in a lost day and
/// the authored content is decoration.
///
/// Read it with `tuning::CROWD_YIELD_DISTANCE`: people get out of her way, so a contact is what carelessness
/// costs, and it costs less when it happens because it is not the whole game.
pub const BUMP_INTENSITY: f64 = 18.0;

/// How far along the street from the paint somebody may be and still be crossing at it. Whether she wants to is
/// `CrosswalkWish`'s answer.
pub const CAR_ZEBRA_WAIT_RADIUS: f64 = 56.0;

/// **The junction box a body at `along` travelling `direction` is in or coming to**, as its index along the
/// axis: inside a corridor the one it is in, in the block band between two the one that lies the way it is
/// pointing.
pub fn box_index(crossing: &StreetSection, along: f64, direction: f64) -> i64 {
    let along_tile = crossing.coordinate_at(along);
    let index = crossing.index_at(along_tile);
    if crossing.offset_at(along_tile) < 0 && direction > 0.0 {
        return index + 1;
    }
    index
}

/// The world coordinate of box `index`'s near edge for a body travelling `direction`: its low edge going up the
/// axis, its high edge going down.
pub fn box_near_edge(crossing: &StreetSection, index: i64, direction: f64) -> f64 {
    if direction > 0.0 {
        crossing.start_px(index)
    } else {
        crossing.end_px(index)
    }
}

/// How far from a nose `nose` ahead of its centre at `along` to the near edge of the box it comes to
/// (`box_index()`): negative once the nose is inside.
pub fn distance_to_box(crossing: &StreetSection, along: f64, direction: f64, nose: f64) -> f64 {
    let edge = box_near_edge(crossing, box_index(crossing, along, direction), direction);
    (edge - along) * direction - nose
}

/// The junction a body in the corridor `corridor` (the street it drives along) comes to at box `index`, as
/// `TrafficSignals` and the crowd's holds key it.
pub fn junction_at(index: i64, corridor: i64, vertical: bool) -> Cell {
    if vertical {
        Cell::new(corridor as i32, index as i32)
    } else {
        Cell::new(index as i32, corridor as i32)
    }
}

/// **The line a car holds at**, for something `distance` ahead of its nose it gives way at: `short` of it
/// (`tuning::CAR_STOP_LINE_SPARE` for the crowd's cars, `tuning::CAR_STOP_LINE_SETBACK` for the events'), so
/// the car stops a little before the paint or the box rather than on it. Not clamped: one already nearer is a
/// negative room.
pub fn stop_line(distance: f64, short: f64) -> f64 {
    distance - short
}

/// How hard a car speeds up, in px/s each second: what its horn counts the way it covers by while it speeds up
/// (`travel_speeding_up()`).
pub const CAR_ACCELERATE: f64 = 150.0;

/// The speed a car stands from at once when she could be in its way, in px/s: a px a tick, so slow that nobody
/// sees it stop dead. It goes past her at least this fast or not at all: braking down to nothing beside her
/// instead, it takes ten seconds and more over a crosswalk she stands near the edge of, and the street behind
/// it waits for as long.
pub const CRAWLS_AT: f64 = 30.0;

/// The deceleration a car *aims* at when it eases up to a stop line, as opposed to `tuning::CAR_BRAKE`, which
/// is the hardest it can push. Giving way has to be **visible from the kerb**, which is why the looking starts
/// at `tuning::CAR_ZEBRA_SIGHT` rather than at the line, and why the approach is shaped by a gentle rate with
/// only the emergency using the hard one.
///
/// The relationship, and the one `tests/crowd_rig.gd` states: `sqrt(2 · CAR_ZEBRA_APPROACH_BRAKE ·
/// tuning::CAR_ZEBRA_SIGHT) >= tuning::CAR_SPEED.y` — the fastest car in the city begins easing at the moment
/// the zebra comes into sight, rather than holding speed and then grabbing the brake at the last legal instant.
///
/// **Getting this wrong in the obvious way makes no car ever stop**: shaping the approach with
/// `tuning::CAR_BRAKE` itself puts the onset of braking and the commit point at the *same* moment, so a car
/// glides up to the line at full speed, decides it can no longer stop, and drives through. The test that
/// catches it is the one that says *where* a car stops rather than whether.
pub const CAR_ZEBRA_APPROACH_BRAKE: f64 = 90.0;

/// How long it stands before a junction until whoever of the crowd is at a curb lets it go, in seconds
/// (`has_its_turn()`).
pub const STANDS_FOR_PEOPLE: f64 = 4.0;

/// How far short of a figure's body a car means to stand, in px: a few pixels, since a figure crossing in front
/// is gone a moment later and a car stopped a lane's length off it holds the street for nothing.
pub const FIGURE_SETBACK: f64 = 6.0;

/// Distance a car needs to stop from a given speed. Used by the crossing logic and asserted against
/// `tuning::CAR_ZEBRA_SIGHT` in `tests/crowd_rig.gd`.
pub fn braking_distance(speed: f64) -> f64 {
    speed * speed / (2.0 * tuning::CAR_BRAKE)
}

/// **Whether a car running up the screen where `vertical`, or across it, has room to stand clear of a junction
/// box, behind the car in front**: `far_side` is from its nose to the box's far side, `gap` from its middle to
/// the middle of the car in front (`INF` for none), as a queue measures one, and `pace` how fast that one goes.
/// So the road between the two is the gap less a car's length, and clear of the box is a car's length and the
/// least gap past its far side.
///
/// **A gap is a snapshot**, so the way the car in front still rolls counts as room too, but only once it is
/// past the box itself: counted sooner, a car follows it *into* the box. That way is no further than it goes in
/// one headway, and **no further than it rolls while it eases to a stand** (`CAR_ZEBRA_APPROACH_BRAKE`): one
/// that comes up slowly to the end of a queue stops sooner than a headway of its speed.
///
/// Where a caller has none of its own: `pace` is `0.0`.
pub fn has_room_past_a_box(vertical: bool, far_side: f64, gap: f64, pace: f64) -> bool {
    let car = VehicleFootprint::of(vehicle_footprint::CROWD_CAR);
    let mut room = gap - 2.0 * car.half_length(vertical);
    if room >= far_side {
        room += minf(
            pace * tuning::CAR_HEADWAY_TIME,
            pace * pace / (2.0 * CAR_ZEBRA_APPROACH_BRAKE),
        );
    }
    room >= far_side + car.least_gap(vertical)
}

/// How fast an agent closes on its lane centre. Slow enough that a corner reads as a turn.
pub const STEER_SPEED: f64 = 90.0;

pub const STANDS_IN_THE_BOX: i64 = 4;

/// How far a walker has to get from a hut before that hut may take it again, in px. *(Playtest 58, on her own
/// release: "it should work that she has a flag 'just spawned' that only resets once she leaves the area.")* A
/// walker comes out `WALKER_DOOR_STOP_DISTANCE` (40px) along its own lane and some 24px across from the hut's
/// centre line — about 47px away — so anything at or under that would clear the moment it was set and buy
/// nothing. Three tiles is comfortably past the whole door structure, so a walker turned round by the crowd's
/// own steering just past a door walks on instead of being inspected a second time.
pub const WALKER_DOOR_COOLDOWN_RADIUS: f64 = 96.0;

/// Seconds a held walker spends inside the hut, not drawn — the player's *inspection*. Shorter than her own
/// `event_catalogue::CHECKPOINT_DETAIN_SECONDS` (2s) on purpose and for the reason that number is itself short:
/// a walker is not the one being looked for, so the guard has less to do. One second is the recommendation
/// rather than a number the player gave, and the relationship is what matters — a walker's hold under hers, so
/// a player watching a door sees the crowd cycle through it faster than she is ever let through it herself.
pub const WALKER_DOOR_HOLD_SECONDS: f64 = 1.0;

/// And how much further back each walker behind the first one stands. Comfortably over `Crowd::BUMP_RADIUS`
/// (14px, where a crowd contact fires), so a line at a door is people standing near each other rather than
/// people standing inside each other — the separation between crowd bodies is positional everywhere else in
/// this file, and a queue placed at a spacing smaller than a body would be asking a brake to open a gap that is
/// not there.
pub const WALKER_DOOR_QUEUE_SPACING: f64 = 26.0;

/// How far short of a hut's own ground point the first walker in the line stops, in px. The hut's solid body is
/// `GroundShape::point(32.0)` and a walker's own is a 7px point, so 40 is the first round number clear of the
/// two of them touching — it stands beside the hut rather than inside its footprint, which is what the frame
/// reads as *waiting to be seen* rather than as *stuck on a building*. It is also where a walker is put back
/// down on the far side when it comes out, so the two sides of a door are symmetric.
pub const WALKER_DOOR_STOP_DISTANCE: f64 = 40.0;

/// How much faster somebody crossing in front of her walks to get out of the way. Enough to clear her line
/// inside the notice distance and not so much that a pavement breaks into a jog.
pub const YIELD_HURRY: f64 = 1.7;

/// A car travelling a vertical corridor may be on the tile.
pub const CAR_VERTICAL: i64 = 2;

/// A car travelling a horizontal corridor may be on the tile.
pub const CAR_HORIZONTAL: i64 = 4;

/// How far behind its middle a long vehicle's back wheels roll, in px of ground.
pub const BACK: f64 = 30.0;

/// Whether `vehicle` is one of them.
pub fn is_for(vehicle: &VehicleFootprint) -> bool {
    vehicle.on_the_ground().x() > LONGER_THAN
}

/// The share of its step something keeps, at the least, to be making ground: a slide along a wall met nearly
/// square-on keeps only a sliver. Asked of a chase (`reaches()`, `EventPursuit`), of a departure
/// (`EventDeparture`) and by how a chaser is drawn.
pub const MAKES_GROUND: f64 = 0.25;

/// An (along, cross) pair as a world point, for whichever axis is the along one.
pub fn world(vertical: bool, along: f64, cross: f64) -> Vec2 {
    if vertical {
        Vec2::new(cross, along)
    } else {
        Vec2::new(along, cross)
    }
}

/// Whether a car at `centre`, pointing along `heading` at `speed`, strikes somebody standing at `here`.
pub fn hits(centre: Vec2, heading: Vec2, speed: f64, here: Vec2) -> bool {
    speed >= tuning::CAR_STRIKE_MIN_SPEED
        && VehicleFootprint::of(vehicle_footprint::CROWD_CAR)
            .front_covers(centre, heading, here, 1.0)
}

#[cfg(test)]
mod tests;
