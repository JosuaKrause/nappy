//! Where a curb is and where people stand at it, on the streets of one direction. Replaces `src/crowd/curb_ground.gd`.
//! It never changes in a city, so one of each direction is made for it and shared by all who read it.

use base::{Cell, StreetSection, Vec2, crowd_numbers::world, floats::lerpf};
use facts::{CityMap, CityNow, CrowdLanes, Tile, WorldMap};

/// Both, for a street that runs across the picture and one that runs up it.
#[derive(Clone, Debug)]
pub struct CurbGrounds([CurbGround; 2]);

impl CurbGrounds {
    pub fn new(map: &CityMap) -> Self {
        Self([CurbGround::new(map, false), CurbGround::new(map, true)])
    }
    pub fn along(&self, runs_up: bool) -> &CurbGround {
        &self.0[usize::from(runs_up)]
    }
}

/// `road` is the road somebody comes to, by its number among those that cross his street, and `street` his own.
#[derive(Clone, Debug)]
pub struct CurbGround {
    runs_up: bool,
    walked: StreetSection,
    crossed: StreetSection,
    /// How far before the curb each of the corner's rows stands, and how far into the street each lane's line lies, on the
    /// near sidewalk and on the far one. In 32 bits, as the old game keeps them.
    rows: Vec2,
    lines: [Vec2; 2],
    first_lanes: [i64; 2],
}

impl CurbGround {
    /// The rows that stand on the corner; the others stand behind it.
    pub const CORNER_ROWS: u32 = 2;

    pub fn new(map: &CityMap, runs_up: bool) -> Self {
        let walked = map.lattice().streets(runs_up).clone();
        let crossed = map.lattice().cross_streets(runs_up).clone();
        let beside = crossed.sidewalk_lanes();
        let low = low_edge(&crossed, 0);
        let by_the_curb =
            low - CrowdLanes::walker_lane_center(&crossed, 0, crossed.curb_lanes()[0], beside);
        let by_the_wall = low - CrowdLanes::walker_lane_center(&crossed, 0, beside[0], beside);
        let row = |row: f64| {
            lerpf(
                by_the_curb,
                by_the_wall,
                (row + 0.5) / f64::from(Self::CORNER_ROWS),
            )
        };
        let rows = Vec2::new(row(0.0), row(1.0));
        let first_lanes = [0, walked.road_end()];
        let line = |lane: i64| {
            CrowdLanes::walker_lane_center(&walked, 0, lane, walked.sidewalk_lanes())
                - walked.start_px(0)
        };
        let lines = first_lanes.map(|first| Vec2::new(line(first), line(first + 1)));
        Self {
            runs_up,
            rows,
            lines,
            first_lanes,
            walked,
            crossed,
        }
    }
    pub fn junction(&self, road: i64, street: i64) -> Cell {
        let (road, street) = (index_32(road), index_32(street));
        if self.runs_up {
            Cell::new(street, road)
        } else {
            Cell::new(road, street)
        }
    }
    /// px to the road from `along` his street, below 0 on it and beyond.
    pub fn distance_to_the_curb(&self, road: i64, along: f64, direction: f64) -> f64 {
        let low = low_edge(&self.crossed, road);
        if direction > 0.0 {
            low - along
        } else {
            along - low - self.crossed.road_px()
        }
    }
    pub fn road_px(&self) -> f64 {
        self.crossed.road_px()
    }
    pub fn corner_px(&self) -> f64 {
        self.crossed.sidewalk_px()
    }
    pub fn row_px(&self, row: u32) -> f64 {
        if row == 0 {
            self.rows.x()
        } else {
            self.rows.y()
        }
    }
    /// Whether what his lane comes to there is a road at all, and not a precinct's paving.
    pub fn leads_over_a_road(&self, city: CityNow<'_>, road: i64, street: i64, lane: i64) -> bool {
        let at = world(
            self.runs_up,
            self.crossed.middle_px(road),
            CrowdLanes::lane_center(&self.walked, street, lane),
        );
        Tile::is_road(city.tile_at(city.world_to_tile(at)))
    }
    /// The sidewalk `lane` is on, 0 for the near one and 1 for the far one; `None` for a lane that is on neither.
    pub fn sidewalk_of(&self, lane: i64) -> Option<usize> {
        self.first_lanes
            .iter()
            .position(|first| lane == *first || lane == first + 1)
    }
    pub fn first_lane(&self, sidewalk: usize) -> i64 {
        self.first_lanes[sidewalk]
    }
    pub fn line(&self, street: i64, sidewalk: usize, file: u32) -> f64 {
        let lines = self.lines[sidewalk];
        self.walked.start_px(street) + if file == 0 { lines.x() } else { lines.y() }
    }
    pub fn middle_line(&self, street: i64, sidewalk: usize) -> f64 {
        (self.line(street, sidewalk, 0) + self.line(street, sidewalk, 1)) * 0.5
    }
    /// From where to where across the street a sidewalk lies.
    pub fn band(&self, street: i64, sidewalk: usize) -> Vec2 {
        let first = self.first_lanes[sidewalk];
        Vec2::ONE * self.walked.start_px(street)
            + Vec2::new(self.walked.px_of(first), self.walked.px_of(first + 2))
    }
}

fn low_edge(crossed: &StreetSection, road: i64) -> f64 {
    crossed.middle_px(road) - crossed.road_px() * 0.5
}

fn index_32(index: i64) -> i32 {
    i32::try_from(index).expect("a city has few streets")
}

#[cfg(test)]
mod tests;
