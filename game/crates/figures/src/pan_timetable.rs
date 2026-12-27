//! When and where each car of an opening camera's way is put down, for the whole way, laid out before it begins. The
//! camera outruns the traffic, so the day's own cars would leave its picture empty; its way is known, and so are the
//! lanes and how fast a car goes, so which car is in the picture when is arithmetic.
//!
//! Replaces `src/crowd/pan_timetable.gd`.
//!
//! **For every moment of the way it holds cars enough to choose from**: each on a stretch of its lane that stands open
//! today, in the picture at that moment, and put down out of sight just before it drives in, or under the cut the way
//! begins with. What cannot be known ahead (another car on the spot, a light that holds one up) is asked once, when an
//! entry's moment has come: one that is not needed or has no room then is left out, and a later one stands for the same
//! seconds.

use base::Vec2;
use base::{
    Random, Rect, StreetLattice, VehicleFootprint, crowd_numbers, floats, sort, tuning,
    vehicle_footprint,
};
use facts::CityNow;
use facts::map::crowd_lanes::{CrowdLanes, LaneRun, lanes_of_the_cars};
use ports::{CameraWay, LaneKey, LanePlaces, PanOverTheCity, PannedCar};

/// The seconds between two moments the way is laid out at.
const MOMENT: f64 = 0.2;
/// How many cars it plans for a moment, so that a car that is left out has another behind it.
const PLANNED_AT_A_MOMENT: u32 = 5;
/// How many cars it tries on each lane that crosses the picture before it takes the one that is in it longest.
const TRIED_ON_A_LANE: u32 = 3;
/// How far inside the picture's edge a car counts as in it, in px.
const VIEW_ROOM: f64 = 20.0;
/// How far outside the picture a car stands when it is put down, so that nothing of it shows, in px; and as it is
/// planned, further out, for the steps the entries before it take.
const UNSEEN_ROOM: f64 = 80.0;
const PLANNED_ROOM: f64 = 120.0;

/// The cars of a shot. Made empty, and laid out by [`PanOverTheCity::plan`].
#[derive(Default)]
pub struct PanTimetable {
    way: Option<Box<dyn CameraWay>>,
    /// The picture at each moment, and how many entries are in it.
    pictures: Vec<Rect>,
    planned: Vec<u32>,
    /// In the order they are put down.
    entries: Vec<PannedCar>,
    asked: usize,
}

/// What the laying out goes by, lent for the one call.
struct Laying<'a, 'c> {
    city: CityNow<'c>,
    way: &'a dyn CameraWay,
    places: &'a dyn LanePlaces,
    /// The room each car has in its lane, ahead and behind, in px.
    room_in_a_lane: f64,
    lattice: &'c StreetLattice,
    footprint: VehicleFootprint,
}

fn moment_of(seconds: f64) -> usize {
    usize::try_from(floats::roundi(seconds / MOMENT)).unwrap_or(0)
}

fn picture_of(way: &dyn CameraWay, moment: f64) -> Rect {
    Rect::at(
        way.point_at(moment) - tuning::VIEW_HALF_EXTENT,
        tuning::VIEW_HALF_EXTENT * 2.0,
    )
}

impl PanTimetable {
    fn shows(&self, at: Vec2, moment: usize) -> bool {
        self.pictures[moment].grow(-VIEW_ROOM).has_point(at)
    }

    /// Of the cars tried on each lane that crosses the picture at a moment, the one that is in the picture at the most
    /// moments still short of cars, each weighed by chance so that no two ways are alike. `None` where no lane has room
    /// for one.
    fn longest_in_view_at(
        &self,
        laying: &Laying<'_, '_>,
        moment: usize,
        draws: &mut Random,
    ) -> Option<PannedCar> {
        let shown = self.pictures[moment].grow(-VIEW_ROOM);
        let mut best = None;
        let mut most = 0.0;
        for vertical in [true, false] {
            let (start, end) = (shown.position, shown.end());
            let (across, along) = if vertical {
                ((start.x(), end.x()), (start.y(), end.y()))
            } else {
                ((start.y(), end.y()), (start.x(), end.x()))
            };
            for lane in lanes_of_the_cars(laying.lattice, vertical, across.0, across.1) {
                for _ in 0..TRIED_ON_A_LANE {
                    let speed = draws.randf_range(tuning::CAR_SPEED.x(), tuning::CAR_SPEED.y());
                    let roll = draws.randf();
                    let Some(place) = laying.places.place_within(laying.city, lane, along, roll)
                    else {
                        break;
                    };
                    let Some(entry) = self.entry_through(laying, lane, speed, place, moment) else {
                        continue;
                    };
                    let worth = self.worth_of(&entry) * draws.randf_range(0.5, 1.0);
                    if worth > most {
                        most = worth;
                        best = Some(entry);
                    }
                }
            }
        }
        best
    }

    /// How many moments that are short of cars an entry is in the picture at.
    fn worth_of(&self, entry: &PannedCar) -> f64 {
        let count = (moment_of(entry.enters)..=moment_of(entry.leaves))
            .filter(|&covered| self.planned[covered] < PLANNED_AT_A_MOMENT)
            .count();
        count as f64
    }

    /// The entry of a car on `lane` at `speed` that is `place` along it at a moment, in the picture then: put down as late
    /// as it still stands out of the picture and in no junction, or at the beginning. `None` where its street does not
    /// stand open from there to the picture, where another entry has its place in the lane, or where the shot has no room
    /// for it.
    fn entry_through(
        &self,
        laying: &Laying<'_, '_>,
        lane: LaneRun,
        speed: f64,
        place: f64,
        moment: usize,
    ) -> Option<PannedCar> {
        let across = CrowdLanes::lane_center(
            laying.lattice.streets(lane.vertical),
            lane.corridor,
            lane.offset,
        );
        let step = lane.direction * speed * MOMENT;
        // Where it is along its lane so many moments from `moment`.
        let place_at = |other: usize| place + step * (other as i64 - moment as i64) as f64;
        let point_at = |other: usize| lane.point(place_at(other), across);
        let mut since = moment;
        while since > 0
            && (self.pictures[since]
                .grow(PLANNED_ROOM)
                .has_point(point_at(since))
                || !stops_before_a_junction(laying, lane, place_at(since), speed))
        {
            since -= 1;
        }
        let mut enters = moment;
        while enters > since && self.shows(point_at(enters - 1), enters - 1) {
            enters -= 1;
        }
        let mut leaves = moment;
        while leaves + 1 < self.pictures.len() && self.shows(point_at(leaves + 1), leaves + 1) {
            leaves += 1;
        }
        let from = place_at(since);
        let (open_from, open_to) = open_round(laying, lane, place, from, place_at(leaves));
        if from < open_from || from > open_to {
            return None;
        }
        // Where its street is shut further on it turns off before it leaves the picture.
        while leaves > moment && (place_at(leaves) < open_from || place_at(leaves) > open_to) {
            leaves -= 1;
        }
        let entry = PannedCar {
            lane,
            across,
            speed,
            along: from,
            since: since as f64 * MOMENT,
            enters: enters as f64 * MOMENT,
            leaves: leaves as f64 * MOMENT,
        };
        if !self.has_its_place(laying, &entry) {
            return None;
        }
        let velocity = lane.heading() * speed;
        let drives = laying.way.lets_a_car_drive(
            entry.point_at(entry.since),
            velocity,
            entry.since,
            entry.enters,
        );
        drives.then_some(entry)
    }

    /// Whether no other entry is within the room a car has in its lane when the later of the two is put down.
    fn has_its_place(&self, laying: &Laying<'_, '_>, entry: &PannedCar) -> bool {
        let lane = LaneKey::of(entry.lane);
        self.entries.iter().all(|other| {
            if LaneKey::of(other.lane) != lane {
                return true;
            }
            let both = floats::maxf(other.since, entry.since);
            (other.along_at(both) - entry.along_at(both)).abs() >= laying.room_in_a_lane
        })
    }
}

/// Whether a car put down there stands in no junction and can still stop before the next: one that cannot has the
/// junction's box, and whoever crosses there has it mostly, so it would be refused when its moment comes.
fn stops_before_a_junction(laying: &Laying<'_, '_>, lane: LaneRun, along: f64, speed: f64) -> bool {
    let crossing = laying.lattice.cross_streets(lane.vertical);
    let nose = laying.footprint.half_length(lane.vertical);
    let under_the_nose = crossing.coordinate_at(along - nose * lane.direction);
    crossing.street_at(under_the_nose) < 0
        && crowd_numbers::distance_to_box(crossing, along, lane.direction, nose)
            >= crowd_numbers::braking_distance(speed)
}

/// The open stretch of `lane` that `place` is on, as far as two other px along it and one px over: a place held in a
/// `Vec2` is held less exactly than it is worked out, so one at the very end of its own bounds would lie past them.
/// Nothing is between the two ends where no stretch holds it.
fn open_round(
    laying: &Laying<'_, '_>,
    lane: LaneRun,
    place: f64,
    one: f64,
    other: f64,
) -> (f64, f64) {
    let least = floats::minf(floats::minf(one, other), place) - 1.0;
    let most = floats::maxf(floats::maxf(one, other), place) + 1.0;
    let bounds = Vec2::new(least, most);
    laying
        .places
        .stretches_within(laying.city, lane, (bounds.x(), bounds.y()))
        .into_iter()
        .find(|&(from, to)| place >= from && place <= to)
        .unwrap_or((f64::INFINITY, f64::NEG_INFINITY))
}

impl PanOverTheCity for PanTimetable {
    fn plan(
        &mut self,
        city: CityNow<'_>,
        way: &dyn CameraWay,
        places: &dyn LanePlaces,
        room_in_a_lane: f64,
        draws: &mut Random,
    ) {
        let laying = Laying {
            city,
            way,
            places,
            room_in_a_lane,
            lattice: city.map.lattice(),
            footprint: VehicleFootprint::of(vehicle_footprint::CROWD_CAR),
        };
        let moments = floats::ceili(way.ends_at() / MOMENT).max(0);
        self.pictures = (0..moments)
            .map(|moment| picture_of(way, moment as f64 * MOMENT))
            .collect();
        self.planned = vec![0; self.pictures.len()];
        self.entries.clear();
        self.asked = 0;
        for moment in 0..self.pictures.len() {
            while self.planned[moment] < PLANNED_AT_A_MOMENT {
                let Some(entry) = self.longest_in_view_at(&laying, moment, draws) else {
                    break;
                };
                self.entries.push(entry);
                for planned in &mut self.planned[moment_of(entry.enters)..=moment_of(entry.leaves)]
                {
                    *planned += 1;
                }
            }
        }
        sort::sort_custom(&mut self.entries, |a, b| a.since < b.since);
        self.way = Some(way.kept());
    }

    fn picture_at(&self, moment: f64) -> Rect {
        // Before a shot is laid out there is no camera to ask.
        self.way
            .as_deref()
            .map_or_else(Rect::default, |way| picture_of(way, moment))
    }

    fn is_unseen(&self, at: Vec2, moment: f64) -> bool {
        !self.picture_at(moment).grow(UNSEEN_ROOM).has_point(at)
    }

    /// The entry whose moment has come by `now` and that has not been asked for yet. Each is handed out once, and one
    /// whose time in the picture is over by then not at all.
    fn next(&mut self, now: f64) -> Option<PannedCar> {
        while let Some(&entry) = self.entries.get(self.asked) {
            if entry.since > now {
                break;
            }
            self.asked += 1;
            if entry.leaves > now {
                return Some(entry);
            }
        }
        None
    }
}

#[cfg(test)]
mod old_game;
#[cfg(test)]
mod tests;
