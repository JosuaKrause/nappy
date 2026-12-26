//! Where the lanes of the crowd lie on a street, and how busy each street is.
//!
//! Replaces `src/crowd/crowd_lanes.gd`.

use crate::below::*;

/// The lane geometry of the street grid, for anything that travels along it. The city is a lattice of corridors,
/// each `sidewalk | road | sidewalk` across. A lane is a strip of one of those bands, running the length of a
/// corridor: a tile of a sidewalk, or half of the road whatever its width (`StreetLane`).
#[derive(Clone, Debug)]
pub struct CrowdLanes {}

impl CrowdLanes {
    /// How far each footway lane is pushed away from the middle of its own footway, in px. The careful line has to
    /// be wide enough to aim at. A contact fires inside `BUMP_RADIUS` of a lane centre, so with the lanes at their
    /// tiles' middles the line with no contact on it is a sidewalk tile less `2 * BUMP_RADIUS` wide: on a tile of
    /// 32, four pixels.
    pub const SIDEWALK_LANE_SPREAD: f64 = 8.0;

    /// The lanes a walker may use in a corridor: the whole width of a precinct, the two footways of anything else.
    /// A precinct has no carriageway between its two footways, so every tile across it is somewhere a person may
    /// be; handed the street's own list, the middle of a pedestrianised street would stay empty, since those tiles
    /// are the carriageway on every other street.
    pub fn walkable_offsets(
        map: &CityMap,
        vertical: bool,
        index: i64,
        along_tile: i64,
    ) -> Vec<i64> {
        todo!()
    }

    /// Corridors per axis: one on each side of every block, so one more than there are blocks.
    pub fn corridor_count(axis_blocks: i64) -> i64 {
        todo!()
    }

    /// World coordinate of the line of the lane named `offset` in corridor `index` (`StreetLane.line()`). Where a
    /// car drives, and where a sidewalk lane's own tile has its middle. A walker stands `SIDEWALK_LANE_SPREAD` off
    /// it — see `walker_lane_centre`.
    /// Old name: `lane_centre`.
    pub fn lane_center(street: &StreetSection, index: i64, offset: i64) -> f64 {
        todo!()
    }

    /// Where a walker in that lane actually walks: the lane's line, pushed away from the middle of its own footway
    /// so the two lanes of a sidewalk leave a gap between them worth aiming at: the inner lane toward its curb and
    /// the outer one toward the building fronts (`StreetLane.is_inner()`).
    /// Old name: `walker_lane_centre`.
    pub fn walker_lane_center(
        street: &StreetSection,
        index: i64,
        offset: i64,
        offsets: &[i64],
    ) -> f64 {
        todo!()
    }

    /// Corridor index a world coordinate falls in, or -1 when it is inside a block.
    pub fn corridor_at(street: &StreetSection, world_coordinate: f64) -> i64 {
        todo!()
    }

    /// The sidewalk lane nearest a world coordinate within corridor `index`. Used when a walker turns a corner: it
    /// keeps to the sidewalk it is already standing on rather than snapping across the road.
    pub fn nearest_sidewalk(street: &StreetSection, index: i64, world_coordinate: f64) -> i64 {
        todo!()
    }

    /// Which way traffic runs in a carriageway lane: +1 along the axis, -1 against it. The city drives on the
    /// right, and that is a rule about the side of the road relative to travel, not about the offset. It flips with
    /// the axis.
    pub fn road_direction(street: &StreetSection, offset: i64) -> f64 {
        todo!()
    }

    /// The inverse: which lane a car travelling `direction` along this axis belongs in. Written as the pair of one
    /// function so the two can never drift — a car that turns a corner picks its lane from its new direction, and a
    /// car that spawns picks its direction from its lane.
    pub fn road_lane(street: &StreetSection, direction: f64) -> i64 {
        todo!()
    }

    /// The way the traffic of the lane beside the sidewalk tile `tile` goes, a unit step down, up or across the
    /// screen: the carriageway lane against that sidewalk's curb (`road_direction()`), the same from either of its
    /// two tiles. Zero where `map` gives the tile no one curb (`WorldMap.sidewalk_inward()`): a junction, the
    /// carriageway, a park, a square. What a parked vehicle is headed (`PlanBuilder.parked_heading()`).
    pub fn way_beside(map: &dyn WorldMap, tile: Cell) -> Vec2 {
        todo!()
    }

    /// The corridor the arterial runs down, for one axis.
    pub fn arterial_index(axis_blocks: i64) -> i64 {
        todo!()
    }

    /// How busy a corridor is *for one kind of traffic*. A pedestrianised street is the whole reason this is not
    /// one number. There is no carriageway on it, so a car's weight there is zero — not low, zero, because a car
    /// that picks it has nowhere legal to be and diverts out on its first frame, which reads as cars appearing in a
    /// precinct and immediately leaving.
    pub fn busyness_for(map: &CityMap, vertical: bool, index: i64, cars: bool) -> f64 {
        todo!()
    }

    /// A corridor chosen in proportion to how busy it is, restricted to an inclusive range of corridor indices —
    /// the streets that are actually inside the crowd's field. This is what makes a route decision out of a grid: a
    /// uniform crowd would make every street equally loud, and then there would be nothing to choose between them.
    pub fn pick_corridor_in_range(
        rng: &mut Random,
        map: &CityMap,
        vertical: bool,
        range_inclusive: Cell,
        cars: bool,
    ) -> i64 {
        todo!()
    }

    /// A point on the sidewalk beside the north-south arterial, half way down the map. The one place the crowd's
    /// noise floor is highest, which makes it the place worth measuring.
    /// Old name: `arterial_pavement`.
    pub fn arterial_sidewalk(map: &CityMap) -> Vec2 {
        todo!()
    }
}

/// One lane the cars drive in along a street: the old `LaneRun`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct LaneRun {
    /// Whether the street runs up the screen.
    pub vertical: bool,
    pub corridor: i64,
    /// The lane's place across the street, in tiles from its first.
    pub offset: i64,
    /// 1 down or to the right, -1 up or to the left.
    pub direction: f64,
}

impl LaneRun {
    /// The world point `along` px along its street and `across` px across it.
    pub fn point(self, along: f64, across: f64) -> Vec2 {
        if self.vertical {
            Vec2::new(across, along)
        } else {
            Vec2::new(along, across)
        }
    }

    /// The way it goes, a unit step.
    pub fn heading(self) -> Vec2 {
        self.point(self.direction, 0.0)
    }
}

/// Every lane the cars drive in along one axis whose line lies between two places across it, both ways of each street,
/// in the order of the streets. The old `LaneRun.of_the_cars()`.
pub fn lanes_of_the_cars(
    lattice: &StreetLattice,
    vertical: bool,
    from: f64,
    to: f64,
) -> Vec<LaneRun> {
    todo!()
}

/// More lanes than any street has.
const LANE_KEY_SLOTS: i64 = 64;

/// A lane as one number, for a lane nobody is in yet as well: two lanes have the same only if they are the same. The old
/// `LaneMover.make_lane_key()`, `((corridor + 1) * 64 + lane + 1) * 2 + (1 where vertical)`, that times 4, and the sign
/// of the direction plus 1.
pub fn lane_key(vertical: bool, corridor: i64, lane: i64, direction: f64) -> i64 {
    let sign = if (direction as i64) > 0 {
        1
    } else if (direction as i64) < 0 {
        -1
    } else {
        0
    };
    (((corridor + 1) * LANE_KEY_SLOTS + lane + 1) * 2 + i64::from(vertical)) * 4 + sign + 1
}

/// Whether what `moved` in a step of `step_length` px is making ground: `base::crowd_numbers::MAKES_GROUND` of it at the
/// least. The old `Navigator.makes_ground()`.
pub fn makes_ground(moved: Vec2, step_length: f64) -> bool {
    todo!()
}
