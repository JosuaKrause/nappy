//! Where along a lane one of a kind may be set down today: `ports::LanePlaces`. Replaces `src/crowd/lane_places.gd`.

use crate::kind::LaneKind;
use base::Vec2;
use facts::{CityNow, LaneRun, WorldMap};
use ports::{LaneNow, LanePlaces};

/// It asks one of the kind that joins no crowd, one turned across the picture and one turned up it, so that what may be
/// stood on is said once, by the kind.
pub struct Places {
    surveyors: [Box<dyn LaneKind>; 2],
}

impl Places {
    /// `makes` makes one of the kind.
    pub fn new(makes: impl Fn() -> Box<dyn LaneKind>) -> Self {
        let turned = |runs_up: bool| {
            let mut surveyor = makes();
            surveyor.run_along(runs_up);
            surveyor
        };
        Self {
            surveyors: [turned(false), turned(true)],
        }
    }

    fn may_be_set_down_on(&self, city: CityNow<'_>, lane: LaneRun, tile: i64) -> bool {
        let surveyor = &*self.surveyors[usize::from(lane.vertical)];
        let crossing = city.map.lattice().cross_streets(lane.vertical);
        let along = crossing.axis().middle_of(tile);
        let mut here = LaneNow {
            place: lane.point(along, 0.0),
            heading: lane.heading(),
            runs_up: lane.vertical,
            corridor: lane.corridor,
            lane: lane.offset,
            direction: lane.direction,
            ..super::body::nowhere()
        };
        here.lookahead_tiles = super::body::tiles_looked_ahead(city.map.lattice());
        here.center = surveyor.lane_center_here(city, &here);
        here.place = lane.point(along, here.center);
        surveyor.may_stand_here(city, &here)
            && surveyor.may_be_rolled_onto(city, &here, city.world_to_tile(here.place))
            && surveyor.can_go_on_from_here(city, &here)
    }
}

impl LanePlaces for Places {
    fn stretches_within(
        &self,
        city: CityNow<'_>,
        lane: LaneRun,
        bounds: (f64, f64),
    ) -> Vec<(f64, f64)> {
        let runs_up = lane.vertical;
        let extent: Vec2 = city.world_size();
        let limit = if runs_up { extent.y() } else { extent.x() };
        let reach = self.surveyors[usize::from(runs_up)].picture_reach(runs_up);
        // Every pair of places along a lane is kept in 32 bits, as in the old game.
        let (bounds, room) = (
            Vec2::new(bounds.0, bounds.1),
            Vec2::new(reach, limit - reach),
        );
        let (from, to) = (bounds.x().max(room.x()), bounds.y().min(room.y()));
        let stretch = |from: f64, to: f64| {
            let kept = Vec2::new(from, to);
            (kept.x(), kept.y())
        };
        let mut found = Vec::new();
        if to <= from {
            return found;
        }
        let along = city.map.lattice().cross_streets(runs_up);
        let size = city.size_in_tiles();
        let tiles = i64::from(if runs_up { size.y } else { size.x });
        let (first, last) = (
            along.coordinate_at(from).max(0),
            along.coordinate_at(to).min(tiles - 1),
        );
        let mut began = None;
        for tile in first..=last {
            if self.may_be_set_down_on(city, lane, tile) {
                began = began.or(Some(along.px_of(tile).max(from)));
            } else if let Some(from) = began.take() {
                found.push(stretch(from, along.px_of(tile)));
            }
        }
        if let Some(from) = began
            && to > from
        {
            found.push(stretch(from, to));
        }
        found
    }

    fn place_within(
        &self,
        city: CityNow<'_>,
        lane: LaneRun,
        bounds: (f64, f64),
        roll: f64,
    ) -> Option<f64> {
        let stretches = self.stretches_within(city, lane, bounds);
        let mut left = 0.0;
        for (from, to) in &stretches {
            left += (to - from) * roll;
        }
        for (from, to) in stretches {
            if left < to - from {
                return Some(from + left);
            }
            left -= to - from;
        }
        None
    }
}

#[cfg(test)]
mod tests;
