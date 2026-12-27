//! Who makes the judge, the ground and the rules asked by themselves, in the middle of a dawn.

use crate::judge::Judge;
use crate::row_ground::{DaysSites, RowGround};
use crate::rules::{
    DoorClearance, FixtureGround, KeptRoad, MainRoadOpen, NobodyHidden, OneNotice, OneSidewalkOpen,
    PacingOpening, ParkGround, RouteGround, RouteLine, RouteSidewalk, Rule, SharedGround,
    UnusedCalm, WalkOpen, WayAcross,
};
use crate::walk_ground::WalkGround;
use base::{Cell, CellRect, Vec2};
use facts::{CityNow, Corridor};
use ports::{DrawnBoxes, GroundForRows, MakesTheRules, RoomOnTheStreet, RulesAsk, StreetRule};
use rows::EventDef;
use std::rc::Rc;

/// Makes what judges by the rules of the street. The root makes one for a day.
#[derive(Clone)]
pub struct StreetRules {
    pictures: Rc<dyn DrawnBoxes>,
    sites: DaysSites,
}

impl StreetRules {
    /// Handed what answers the boxes of the pictures on the screen.
    pub fn new(pictures: Rc<dyn DrawnBoxes>) -> Self {
        Self {
            pictures,
            sites: DaysSites::default(),
        }
    }

    /// With the day's loudspeaker masts, each by its name and its foot, and the row they stand as, which says where another
    /// could.
    #[must_use]
    pub fn with_masts(mut self, row: &Rc<EventDef>, masts: &[(String, Vec2)]) -> Self {
        self.sites.mast_row = Some(Rc::clone(row));
        self.sites.masts = masts.to_vec();
        self
    }

    /// With the tiles before a wall somebody may paste a poster on.
    #[must_use]
    pub fn with_poster_walls(mut self, tiles: &[Cell]) -> Self {
        self.sites.posters = tiles.to_vec();
        self
    }
}

impl MakesTheRules for StreetRules {
    fn ground(
        &self,
        city: CityNow<'_>,
        corridor: Option<&Corridor>,
        from_her_door: bool,
    ) -> Rc<dyn GroundForRows> {
        let sites = self.sites.clone();
        Rc::new(RowGround::new(city, corridor, from_her_door, sites))
    }

    /// The rules in the order they are asked: those about the ground first, the walk after them since it is dear, and the
    /// pictures last, so that they are read only of a candidate all others allow.
    fn room(&self, city: CityNow<'_>, asked: &RulesAsk<'_>) -> Box<dyn RoomOnTheStreet> {
        let corridor = asked.corridor.cloned().map(Rc::new);
        let mut rules: Vec<Box<dyn Rule>> = vec![
            Box::new(UnusedCalm(asked.leave_alone.to_vec())),
            Box::new(DoorClearance(asked.doors.to_vec())),
        ];
        if asked.keeps_the_main_road_open {
            rules.push(Box::new(MainRoadOpen));
        }
        if let Some(fires) = asked.fires.filter(|fires| !fires.is_empty()) {
            rules.push(Box::new(KeptRoad(fires.clone())));
        }
        rules.push(Box::new(FixtureGround));
        rules.push(Box::new(ParkGround));
        rules.push(Box::new(SharedGround::default()));
        rules.push(Box::new(RouteLine));
        rules.push(Box::new(WayAcross));
        rules.push(Box::new(RouteSidewalk::new(corridor.clone())));
        rules.push(Box::new(PacingOpening(corridor.clone())));
        rules.push(Box::new(RouteGround::new(corridor.clone(), None)));
        if let Some(corridor) = &corridor
            && asked.keeps_her_walk_open.is_none()
        {
            rules.push(Box::new(OneSidewalkOpen(Rc::clone(corridor))));
        }
        if asked.notices_one_at_a_time {
            rules.push(Box::new(OneNotice));
        }
        if let Some((standing, walk)) = asked.keeps_her_walk_open {
            rules.push(Box::new(WalkOpen(WalkGround::new(city, standing, walk))));
        }
        if asked.judges_what_is_drawn {
            rules.push(Box::new(NobodyHidden(Rc::clone(&self.pictures))));
        }
        Box::new(Judge::new(corridor, rules))
    }

    fn park_ground(&self, _city: CityNow<'_>) -> Box<dyn StreetRule> {
        Box::new(ParkGround)
    }

    fn off_the_routes(
        &self,
        _city: CityNow<'_>,
        corridor: Option<&Corridor>,
        home_street: CellRect,
    ) -> Box<dyn StreetRule> {
        let corridor = corridor.cloned().map(Rc::new);
        Box::new(RouteGround::new(corridor, Some(home_street)))
    }
}

#[cfg(test)]
mod tests;
