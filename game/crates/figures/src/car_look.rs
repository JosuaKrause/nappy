//! One of the crowd's cars as it is drawn: a body tinted in its paint, the trim, glass and lamps over it, and the wheels
//! on the road, which the body bobs over; a taxi's in its own pictures and its own yellow. Under it its long shadow, over
//! it its caret.
//!
//! Replaces `src/crowd/car_look.gd` and the caret `src/crowd/crowd_agent.gd` draws over a car.

use crate::picture::{Finder, Picture};
use base::{
    Vec2, VehicleFootprint, floats, hash, palette, rolling_wheels, tuning, vehicle_footprint, whole,
};
use paint::{DrawList, Drawn, Pictures, SHADOW_WAYS, Shadow};
use ports::CrowdSeen;
use rows::event_pictures::MARK_WIDTH;

/// The view each of the eight ways draws, in the order of [`base::eight_direction`]: the five the model is rendered in,
/// and the western ones their mirrors.
const VIEW_BY_WAY: [&str; 8] = [
    "side",
    "front_diagonal",
    "front",
    "front_diagonal",
    "side",
    "back_diagonal",
    "back",
    "back_diagonal",
];

/// How much empty canvas each of the eight ways' view leaves below its drawn content, in px, as the render leaves it: the
/// anchor adds it back, so what lands on the ground line is the picture's lowest row.
const CANVAS_BOTTOM_MARGIN: [f64; 8] = [0.0, 2.0, 2.0, 2.0, 0.0, 2.0, 2.0, 2.0];

/// How many of the cars the traffic brings in are taxis, one in so many.
const TAXI_ONE_IN: i64 = 10;

/// The speed a car's bob reaches its full height at.
const BOB_FULL_SPEED: f64 = tuning::CAR_TURN_SPEED;

/// Where on the canvas of a rendered shadow the middle of the car's ground line is, in px, as the render writes it beside
/// the pictures.
const GROUND_LINE_ON_THE_SHADOW: Vec2 = Vec2::new(53.0, 48.0);

/// How far below the ground under the car's middle its picture's lowest row is, in px, as the render writes it: heading
/// across the screen, halfway between and up it. It is a tire's foot, which stands in from the bumper.
const FOOT_ACROSS: f64 = 13.93;
const FOOT_ASLANT: f64 = 22.67;
const FOOT_UP: f64 = 22.54;

/// The caret: how high over the roof it stands, and how far it jumps with a burst. It is as wide as an event's.
const CARET_OVER_THE_ROOF: f64 = 14.0;
const CARET_SWELL: f64 = 10.0;
/// Where the southmost place of a car's ground is looked for: far down the picture.
const FAR_SOUTH: f64 = 10000.0;

/// The pictures of a car, by way, and of its wheels, by way and how far they have rolled; and the car's own footprint.
#[derive(Clone, Debug)]
pub(crate) struct CarLook {
    /// Of a car of the crowd and of a taxi, in that order.
    bodies: [[Option<Picture>; 8]; 2],
    trims: [[Option<Picture>; 8]; 2],
    wheels: [[Option<Picture>; 3]; 8],
    shadows: [Option<Picture>; 8],
    footprint: VehicleFootprint,
}

/// Whether the roll a car is dressed by makes it a taxi. The roll's high bits are mixed before they are counted, since the
/// low bits of a congruential generator repeat with a short period.
fn is_taxi(dress: i64) -> bool {
    whole::posmod(hash::hash_whole(dress >> 16), TAXI_ONE_IN) == 0
}

/// How far below the car's middle its picture meets the ground, heading along `heading`: where its nearest tire touches
/// the road. Read off the live heading and not off the way drawn, since a turn is continuous and the eight views are not:
/// the body would jump at each sector's boundary.
fn ground_line(footprint: &VehicleFootprint, heading: Vec2) -> f64 {
    let upright = footprint.heading_up(heading);
    let straight = floats::lerpf(FOOT_ACROSS, FOOT_UP, upright);
    straight + 4.0 * upright * (1.0 - upright) * (FOOT_ASLANT - (FOOT_ACROSS + FOOT_UP) * 0.5)
}

impl CarLook {
    pub(crate) fn new(finder: &mut Finder<'_>) -> Self {
        let mut layer = |family: &str, name: &str, layer: &str| {
            VIEW_BY_WAY
                .map(|view| finder.find(&format!("illustrated/{family}/{name}_{view}_{layer}")))
        };
        let bodies = [
            layer("crowd-car", "car", "body"),
            layer("crowd-taxi", "taxi", "body"),
        ];
        let trims = [
            layer("crowd-car", "car", "trim"),
            layer("crowd-taxi", "taxi", "trim"),
        ];
        let wheels = std::array::from_fn(|way| {
            let name = format!("illustrated/crowd-car/car_{}_wheels", VIEW_BY_WAY[way]);
            let is_seen_from_an_end = rolling_wheels::SEEN_FROM_AN_END.contains(&(way as i64));
            [0.0, 1.0, 2.0].map(|steps| {
                if is_seen_from_an_end && steps > 0.0 {
                    return None;
                }
                finder.find(&rolling_wheels::rolled(&name, steps * rolling_wheels::STEP))
            })
        });
        let shadows =
            SHADOW_WAYS.map(|way| finder.find(&format!("illustrated/long-shadows/car_{way}")));
        Self {
            bodies,
            trims,
            wheels,
            shadows,
            footprint: VehicleFootprint::of(vehicle_footprint::CROWD_CAR),
        }
    }

    /// The car with the ground under its middle at `at`: shadow, body, trim, wheels and the caret where one stands over it.
    pub(crate) fn draw(
        &self,
        seen: &CrowdSeen,
        at: Vec2,
        between: f64,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        let way = usize::from(seen.way) % VIEW_BY_WAY.len();
        // Wheels and bob both start over after so much road, so the two go on from one number.
        let travelled = floats::wrapf(seen.travelled, 0.0, rolling_wheels::CYCLE);
        let bob = rolling_wheels::lift(travelled, seen.velocity.length() / BOB_FULL_SPEED);
        let line = ground_line(&self.footprint, seen.heading);
        if let Some(shadow) = self.shadows[way] {
            let corner = at + (Vec2::new(0.0, line) - GROUND_LINE_ON_THE_SHADOW);
            paint::cast(&[Shadow::Rendered(shadow.id, corner)], at, pictures, list);
        }
        let anchor = Vec2::new(0.0, line + CANVAS_BOTTOM_MARGIN[way]);
        let taxi = usize::from(is_taxi(seen.dress));
        let rolled = if rolling_wheels::SEEN_FROM_AN_END.contains(&(way as i64)) {
            0
        } else {
            whole::posmod(
                floats::floori(travelled / rolling_wheels::STEP),
                rolling_wheels::PICTURES,
            ) as usize
        };
        let lifted = at + (anchor + Vec2::new(0.0, bob));
        // A taxi is yellow whatever paint it rolled. That it is one is known here alone, so here it takes the color.
        let coat = if is_taxi(seen.dress) {
            palette::TAXI_PAINT
        } else {
            seen.coat
        };
        // The wheels last and on the road: each tyre is drawn over the paint, and only the body rides the bob.
        let layers = [
            (self.bodies[taxi][way], lifted, Some(coat)),
            (self.trims[taxi][way], lifted, None),
            (self.wheels[way][rolled], at + anchor, None),
        ];
        let is_mirrored = base::eight_direction::is_mirrored(way as i64);
        for (picture, foot, paint) in layers {
            let Some(picture) = picture else {
                continue;
            };
            let drawn = Drawn::standing(picture.id, foot, None, is_mirrored, pictures);
            list.add(Drawn {
                feet: at.y(),
                tint: paint.unwrap_or(drawn.tint),
                ..drawn
            });
        }
        self.draw_caret(seen, at, between, list);
    }

    /// Doubled and red for a car whose way reaches her, so that it is never told by the color alone; it swells with the
    /// horn's own decay, read a share of a step further on so that it shrinks evenly. A car of which nothing is out of the
    /// dark at a tunnel's mouth yet has none.
    fn draw_caret(&self, seen: &CrowdSeen, at: Vec2, between: f64, list: &mut DrawList) {
        let Some(caret) = seen.caret else {
            return;
        };
        let heading = seen.heading;
        // Its ground as it lies when it runs up the screen or across it; the southmost of it comes out of the dark first.
        let shape = self.footprint.shape(heading.y().abs() > heading.x().abs());
        let foremost = shape.nearest_to(at + Vec2::new(0.0, FAR_SOUTH), at, heading);
        if list.overhangs().hides(foremost) {
            return;
        }
        let swell = seen.burst.swell(between / tuning::STEPS_PER_SECOND as f64);
        let height = self.footprint.high_as_seen()
            + 0.5 * self.footprint.southern_reach(heading)
            + CARET_OVER_THE_ROOF;
        let tip = at + Vec2::new(0.0, -(height + CARET_SWELL * swell));
        let color = if caret.is_lethal {
            palette::MARK_LETHAL
        } else {
            palette::MARK_COSTLY
        };
        let width = MARK_WIDTH * (0.55 + 0.45 * swell);
        paint::carets(
            tip,
            width,
            color,
            caret.is_hollow,
            caret.is_lethal,
            at.y(),
            list,
        );
    }
}

#[cfg(test)]
mod tests;
