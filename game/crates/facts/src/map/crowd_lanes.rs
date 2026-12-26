//! Where the lanes of the crowd lie on a street, and how busy each street is.
//!
//! Replaces `src/crowd/crowd_lanes.gd`.

use base::hash::hash_text;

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

    /// How busy a precinct's sidewalk is against an ordinary street's. It is the other end of the same trade the main
    /// road is at: nothing on it can kill you, and there is a great deal more of it in your way.
    pub const PRECINCT_BUSYNESS: f64 = 3.6;

    /// How much busier the arterial is than an ordinary street, for people. The share is taken over the streets
    /// round the player, not over the city, so it buys much more traffic than the same number would over the whole
    /// map: a road she has to wait for is the hazard it is meant to be, and one that cannot be crossed at all and
    /// does not say so is not fine.
    pub const ARTERIAL_BUSYNESS: f64 = 5.0;

    /// How much busier the arterial is for cars. Lower than for people, since a road fills up sooner than a
    /// sidewalk: a car takes its own length and a gap of its lane.
    pub const ARTERIAL_CAR_BUSYNESS: f64 = 4.0;

    /// The lanes a walker may use in a corridor: the whole width of a precinct, the two footways of anything else.
    /// A precinct has no carriageway between its two footways, so every tile across it is somewhere a person may
    /// be; handed the street's own list, the middle of a pedestrianised street would stay empty, since those tiles
    /// are the carriageway on every other street.
    pub fn walkable_offsets(map: &CityMap, vertical: bool, index: i64, along_tile: i64) -> &[i64] {
        let street = map.lattice().streets(vertical);
        if map.street_kind(vertical, index, along_tile) == StreetKind::Pedestrian {
            return street.every_lane();
        }
        street.sidewalk_lanes()
    }

    /// Corridors per axis: one on each side of every block, so one more than there are blocks.
    pub fn corridor_count(axis_blocks: i64) -> i64 {
        axis_blocks + 1
    }

    /// World coordinate of the line of the lane named `offset` in corridor `index` (`StreetLane.line()`). Where a
    /// car drives, and where a sidewalk lane's own tile has its middle. A walker stands `SIDEWALK_LANE_SPREAD` off
    /// it — see `walker_lane_center`.
    /// Old name: `lane_centre`.
    pub fn lane_center(street: &StreetSection, index: i64, offset: i64) -> f64 {
        let lane = street
            .lane(offset)
            .expect("only an offset from a list of lanes is asked about");
        street.start_px(index) + lane.line()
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
        if offsets.len() != street.sidewalk_lanes().len() {
            return street.start_px(index) + street.axis().middle_of(offset);
        }
        let lane = street
            .lane(offset)
            .expect("only an offset from a list of lanes is asked about");
        let side = if lane.is_inner() {
            lane.curb_side()
        } else {
            -lane.curb_side()
        };
        Self::lane_center(street, index, offset) + Self::SIDEWALK_LANE_SPREAD * side
    }

    /// Corridor index a world coordinate falls in, or -1 when it is inside a block.
    pub fn corridor_at(street: &StreetSection, world_coordinate: f64) -> i64 {
        street.street_at(street.coordinate_at(world_coordinate))
    }

    /// The sidewalk lane nearest a world coordinate within corridor `index`. Used when a walker turns a corner: it
    /// keeps to the sidewalk it is already standing on rather than snapping across the road.
    pub fn nearest_sidewalk(street: &StreetSection, index: i64, world_coordinate: f64) -> i64 {
        let lanes = street.sidewalk_lanes();
        let mut best = lanes[0];
        let mut best_distance = f64::INFINITY;
        for &offset in lanes {
            let distance = (Self::lane_center(street, index, offset) - world_coordinate).abs();
            if distance < best_distance {
                best_distance = distance;
                best = offset;
            }
        }
        best
    }

    /// Which way traffic runs in a carriageway lane: +1 along the axis, -1 against it. The city drives on the
    /// right, and that is a rule about the side of the road relative to travel, not about the offset. It flips with
    /// the axis.
    pub fn road_direction(street: &StreetSection, offset: i64) -> f64 {
        if offset == positive_lane(street) {
            1.0
        } else {
            -1.0
        }
    }

    /// The inverse: which lane a car travelling `direction` along this axis belongs in. Written as the pair of one
    /// function so the two can never drift — a car that turns a corner picks its lane from its new direction, and a
    /// car that spawns picks its direction from its lane.
    pub fn road_lane(street: &StreetSection, direction: f64) -> i64 {
        let lanes = street.road_lanes();
        let positive = positive_lane(street);
        if direction > 0.0 {
            positive
        } else {
            lanes[0] + lanes[1] - positive
        }
    }

    /// The way the traffic of the lane beside the sidewalk tile `tile` goes, a unit step down, up or across the
    /// screen: the carriageway lane against that sidewalk's curb (`road_direction()`), the same from either of its
    /// two tiles. Zero where `map` gives the tile no one curb (`WorldMap.sidewalk_inward()`): a junction, the
    /// carriageway, a park, a square. What a parked vehicle is headed (`PlanBuilder.parked_heading()`).
    pub fn way_beside(map: &dyn WorldMap, tile: Cell) -> Vec2 {
        let inward = map.sidewalk_inward(tile);
        if inward == Cell::ZERO {
            return Vec2::ZERO;
        }
        let vertical = inward.x != 0;
        // The sidewalk whose buildings lie toward the start of the corridor is beside its first lane.
        let street = map
            .lattice()
            .expect("a map that gives a sidewalk a curb has streets")
            .streets(vertical);
        let lane = street.road_lanes()[usize::from(inward.x + inward.y >= 0)];
        let direction = Self::road_direction(street, lane);
        if vertical {
            Vec2::new(0.0, direction)
        } else {
            Vec2::new(direction, 0.0)
        }
    }

    /// The corridor the arterial runs down, for one axis.
    pub fn arterial_index(axis_blocks: i64) -> i64 {
        axis_blocks / 2
    }

    /// How busy a corridor is *for one kind of traffic*. A pedestrianized street is why this is not one number: it
    /// weighs `PRECINCT_BUSYNESS` for walkers, while for cars it keeps the weight it would have as any other street,
    /// since a precinct is only a stretch of one. So a car can be set down in such a street, and it diverts at the
    /// posts.
    pub fn busyness_for(map: &CityMap, vertical: bool, index: i64, cars: bool) -> f64 {
        for span in map.precinct_stretches() {
            if span.runs_up != vertical || span.corridor != index {
                continue;
            }
            // Walkers only. A precinct is three blocks of an otherwise ordinary street, so the cars keep their weight
            // and divert at the posts.
            if !cars {
                return Self::PRECINCT_BUSYNESS;
            }
        }
        busyness(map, vertical, index, cars)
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
        let low = i64::from(range_inclusive.x);
        let high = low.max(i64::from(range_inclusive.y));
        let mut total = 0.0;
        for index in low..=high {
            total += Self::busyness_for(map, vertical, index, cars);
        }
        if total <= 0.0 {
            return low;
        }
        let mut target = rng.randf() * total;
        for index in low..=high {
            target -= Self::busyness_for(map, vertical, index, cars);
            if target <= 0.0 {
                return index;
            }
        }
        high
    }

    /// A point on the sidewalk beside the north-south arterial, half way down the map. The one place the crowd's
    /// noise floor is highest, which makes it the place worth measuring.
    /// Old name: `arterial_pavement`.
    pub fn arterial_sidewalk(map: &CityMap) -> Vec2 {
        let up = map.lattice().up();
        let x = up.start_of(map.main_road_corridor()) + up.curb_lanes()[0];
        map.grid()
            .middle_of(Cell::new(x as i32, map.size_in_tiles().y / 2))
    }
}

/// The lane whose traffic goes toward the high end of the street (`CrowdLanes::road_direction()`).
fn positive_lane(street: &StreetSection) -> i64 {
    street.road_lanes()[usize::from(!street.runs_up())]
}

/// How busy a corridor is against an ordinary street, without the precincts. Seeded from the city rather than the day,
/// because it is a property of the city: the same street is busy every morning. It takes the map, since which corridor
/// is the main road is a fact about a city and not about an axis.
fn busyness(map: &CityMap, vertical: bool, index: i64, cars: bool) -> f64 {
    if map.is_main_road(vertical, index) {
        return if cars {
            CrowdLanes::ARTERIAL_CAR_BUSYNESS
        } else {
            CrowdLanes::ARTERIAL_BUSYNESS
        };
    }
    let axis = if vertical { "v" } else { "h" };
    let text = format!("busy:{}:{}:{}", map.city_seed(), axis, index);
    Random::new(hash_text(&text)).randf_range(0.5, 1.7)
}

/// How many lanes (and so how many corridors) the packed lane key tells apart; both are far fewer.
const LANE_KEY_SLOTS: i64 = 64;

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
    let mut found = Vec::new();
    let street = lattice.streets(vertical);
    let blocks = i64::from(if vertical {
        tuning::CITY_BLOCKS.x
    } else {
        tuning::CITY_BLOCKS.y
    });
    let last = street
        .index_at_px(to)
        .min(CrowdLanes::corridor_count(blocks) - 1);
    for index in street.index_at_px(from).max(0)..=last {
        for &offset in street.road_lanes() {
            let line = CrowdLanes::lane_center(street, index, offset);
            if line >= from && line <= to {
                found.push(LaneRun {
                    vertical,
                    corridor: index,
                    offset,
                    direction: CrowdLanes::road_direction(street, offset),
                });
            }
        }
    }
    found
}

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
    moved.length() >= step_length * base::crowd_numbers::MAKES_GROUND
}

#[cfg(test)]
mod tests;
