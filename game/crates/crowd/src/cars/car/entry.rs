//! Where a car comes in and where it is gone.

use super::super::on_the_street::coordinate;
use super::{Car, lane_key, queue_position};
use crate::kind::LaneKind;
use base::crowd_numbers::{box_near_edge, braking_distance, has_room_past_a_box, stop_line, world};
use base::floats::{maxf, minf};
use base::{Cell, Random, Vec2, tuning, vehicle_footprint::CROWD_CAR_LONG};
use facts::{CityNow, CrowdLanes, Moves, WorldMap};
use ports::{InALane, LaneBody, LaneNow, Streets};
use rows::city_edge_sizes::{BRIDGE_DECK_PX, DARK_FROM_PX, ROOF_PX};

/// How long a car is seen on the main road, which runs up the picture.
const LONG_ON_THE_MAIN_ROAD: f64 = CROWD_CAR_LONG * tuning::PICTURES_UP_THE_SCREEN;
/// How far past the north edge a car going into the tunnel is there: until all of it is in the dark.
const TUNNEL_ROOM: f64 = DARK_FROM_PX + LONG_ON_THE_MAIN_ROAD * 0.5;
/// How far past the south edge one is there: the bridge's deck less a car, so it never drives off its end.
const BRIDGE_RUN: f64 = BRIDGE_DECK_PX - LONG_ON_THE_MAIN_ROAD;
/// How far past the south edge one that comes onto the bridge is put at the least: further than the picture reaches for
/// anybody who stands at the map's edge.
const BRIDGE_ENTRY_LEAST: f64 = tuning::VIEW_HALF_EXTENT.y()
    + tuning::CAMERA_LOOK_AHEAD
    + tuning::CAMERA_LEAD_GROWS_DOWN
    + LONG_ON_THE_MAIN_ROAD
    + 24.0;

impl Car {
    /// Its street is picked among those of both ways together, each by how busy it is: with an even split of the two ways no
    /// weight could put more than half of the cars on the main road.
    pub(super) fn choose_one(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        let runs_up = picks_the_axis_by_weight(streets, body.draws());
        let map = streets.city.map;
        let within = corridors(streets, runs_up);
        let corridor = CrowdLanes::pick_corridor_in_range(body.draws(), map, runs_up, within, true);
        let street = self.sizes.street(runs_up);
        let side = usize::from(body.draws().randi_range(0, 1) == 1);
        let lane = street.road_lanes()[side];
        let (least, most) = self.speeds();
        let speed = body.draws().randf_range(least, most);
        let direction = CrowdLanes::road_direction(street, lane);
        self.run_along(runs_up);
        body.start_in_a_lane(InALane {
            runs_up,
            corridor,
            lane,
            direction,
            speed,
        });
    }
    /// How far past the map's edge a car on the main road may be put as it comes in: on the bridge's deck, or under the
    /// roof over the tunnel's mouth.
    pub(super) fn main_road_room(&self, city: CityNow<'_>, at_the_foot: bool) -> f64 {
        if at_the_foot {
            return BRIDGE_RUN;
        }
        let deep = city.map.outside_depth() as f64 * tuning::TILE_SIZE as f64;
        minf(deep, ROOF_PX) - self.sizes.nose.at(true)
    }
    /// Where along its street one that was rolled past the map's edge goes on to: into the tunnel's dark, or along the
    /// bridge out of the picture. `None` where it may stay.
    pub(super) fn hidden_entry(&self, city: CityNow<'_>, lane: &LaneNow) -> Option<f64> {
        if !self.is_on_the_main_road(city, lane) {
            return None;
        }
        let limit = coordinate(city.world_size(), lane.runs_up);
        let (at, direction) = (lane.along(), lane.direction);
        if direction > 0.0 && at < 0.0 {
            return Some(minf(at, -TUNNEL_ROOM));
        }
        (direction < 0.0 && at > limit).then(|| maxf(at, limit + BRIDGE_ENTRY_LEAST))
    }
    /// A tile past the edge for every street but the main road, whose road alone goes on out there: into the tunnel until it
    /// is in the dark, and as far as the bridge goes. One that is coming in keeps the room it came in with.
    pub(super) fn is_past_the_edge(&self, city: CityNow<'_>, lane: &LaneNow, limit: f64) -> bool {
        let at = lane.along();
        let mut north = tuning::TILE_SIZE as f64;
        let mut south = north;
        if self.is_on_the_main_road(city, lane) {
            north = if lane.direction > 0.0 {
                self.main_road_room(city, false)
            } else {
                TUNNEL_ROOM
            };
            south = BRIDGE_RUN;
        }
        at < -north || at > limit + south
    }
    pub(super) fn is_clear_of_a_long_car(&self, at: Vec2, heading: Vec2, moves: &Moves) -> bool {
        let half = self.sizes.streets.car.half_extents(heading);
        moves
            .road
            .is_clear_of_it(at, heading, half, tuning::CAR_STOP_LINE_SPARE)
    }
    /// Whether the car next ahead of where it is put leaves it room past the box it holds. True where it holds none. The
    /// index knows where a car is and not how fast it goes, so no speed counts.
    pub(super) fn can_leave_the_box_it_holds(
        &self,
        body: &dyn LaneBody,
        streets: &Streets<'_>,
    ) -> bool {
        let Some((junction, _, _)) = body.box_held() else {
            return true;
        };
        let lane = body.lane();
        let at = queue_position(lane);
        // A box's far side is the near edge of a car that comes the other way.
        let far_edge = self.edge_of(junction, lane, -lane.direction);
        let gap = streets
            .traffic
            .room_ahead(lane_key(lane), at)
            .unwrap_or(f64::INFINITY);
        let far_side = far_edge * lane.direction - at - self.nose();
        has_room_past_a_box(lane.runs_up, far_side, gap, 0.0)
    }
    fn edge_of(&self, junction: Cell, lane: &LaneNow, direction: f64) -> f64 {
        let index = if lane.runs_up { junction.y } else { junction.x };
        let crossing = self.sizes.crossing(lane.runs_up);
        box_near_edge(crossing, i64::from(index), direction)
    }
    /// One that comes in where the road is taken goes behind the last car of its lane, the one place that is free and moves
    /// nobody; and where a junction's box is there that it cannot leave or that another holds, short of its line.
    pub(super) fn go_behind_the_last(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
    ) {
        if self.has_room_here(body, streets) && self.is_clear_of_crossing_traffic(body, streets) {
            return;
        }
        let least_gap = self.sizes.least_gap.at(self.runs_up);
        if let Some(last) = streets.traffic.rearmost(lane_key(body.lane())) {
            self.go_back_to(body, streets, last - least_gap);
        }
        if self.can_leave_the_box_it_holds(body, streets)
            && self.is_clear_of_crossing_traffic(body, streets)
        {
            return;
        }
        let Some((junction, _, _)) = body.box_held() else {
            return;
        };
        let lane = body.lane();
        let edge = self.edge_of(junction, lane, lane.direction);
        let line = edge * lane.direction - self.nose() - braking_distance(lane.speed);
        self.go_back_to(body, streets, stop_line(line, tuning::CAR_STOP_LINE_SPARE));
    }
    /// It is put `at` along its queue, never ahead of where it was, and not on ground it could not have driven onto.
    fn go_back_to(&self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, at: f64) {
        let lane = body.lane();
        let target = minf(at, queue_position(lane)) * lane.direction;
        let there = world(lane.runs_up, target, lane.across());
        let tile = streets.city.world_to_tile(there);
        if !self.cannot_go_on(streets.city, lane, lane.runs_up, tile) {
            body.stand_along(target, streets);
        }
    }
    /// It is put down only where it can come away from again: with the road before it that a half turn takes, and where its
    /// street is shut further on, as much in the lane it would come back in.
    pub(super) fn can_come_away_from_here(&self, city: CityNow<'_>, lane: &LaneNow) -> bool {
        let up = lane.runs_up;
        let from = city.world_to_tile(world(up, lane.along(), lane.center));
        let step = one_tile(up, lane.direction);
        let needed = self.sizes.tiles_to_turn.at(up);
        for tiles in 1..=i64::from(lane.lookahead_tiles) {
            let ahead = from + step * tiles as i32;
            if city.is_cut_off(ahead) {
                return true;
            }
            // A street that ends at a junction ends at the curb across it, where nothing stops a car but its own turn.
            if self.cannot_go_on(city, lane, up, ahead)
                || city.in_bounds(ahead) && !Self::is_road(city, ahead)
            {
                return tiles > needed && !self.has_no_road_the_other_way(lane, city);
            }
        }
        true
    }
    /// Whether the lane it would turn back into has less road before it than a half turn needs.
    pub(super) fn has_no_road_the_other_way(&self, lane: &LaneNow, city: CityNow<'_>) -> bool {
        let up = lane.runs_up;
        let street = self.sizes.street(up);
        let back = CrowdLanes::road_lane(street, -lane.direction);
        let center = CrowdLanes::lane_center(street, lane.corridor, back);
        let from = city.world_to_tile(world(up, lane.along(), center));
        let step = one_tile(up, -lane.direction);
        (1..=self.sizes.tiles_to_turn.at(up))
            .any(|tiles| self.cannot_go_on(city, lane, up, from + step * tiles as i32))
    }
}

/// The step to the next tile along a street, going `direction`.
fn one_tile(runs_up: bool, direction: f64) -> Cell {
    let along = if runs_up { Cell::DOWN } else { Cell::RIGHT };
    along * if direction < 0.0 { -1 } else { 1 }
}

fn picks_the_axis_by_weight(streets: &Streets<'_>, draws: &mut Random) -> bool {
    let up = weight_of(streets, true);
    let total = up + weight_of(streets, false);
    if total <= 0.0 {
        return draws.randf() < 0.5;
    }
    draws.randf() * total < up
}

fn corridors(streets: &Streets<'_>, runs_up: bool) -> Cell {
    let (first, last) = streets.field.corridors(runs_up, None);
    Cell::new(first as i32, last as i32)
}

/// How much traffic the streets of the field that run so carry together.
fn weight_of(streets: &Streets<'_>, runs_up: bool) -> f64 {
    let (first, last) = streets.field.corridors(runs_up, None);
    let mut total = 0.0;
    for corridor in first..=last {
        total += CrowdLanes::busyness_for(streets.city.map, runs_up, corridor, true);
    }
    total
}
