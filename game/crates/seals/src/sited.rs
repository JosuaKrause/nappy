//! One seal as it was placed: the street it was asked for, its picture and its bodies; and what it marks on the day.

use crate::ground::cross_section;
use crate::pictures::{Candidate, Strength};
use base::{Cell, StreetId};
use facts::map::street_network::Segment;
use facts::{CityMap, EventPlan, HeldFor, Today};

/// What the seals of a day write on it: the streets they hold and the sidewalk tiles they take.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct SealMarks {
    pub held: Vec<(StreetId, HeldFor)>,
    pub soft: Vec<Cell>,
}

impl SealMarks {
    /// Writes them on the day's ground.
    pub(crate) fn write_on(&self, today: &mut Today, holds_streets: bool) {
        if holds_streets {
            for &(key, why) in &self.held {
                today.hold_segment(key, why);
            }
        }
        for &tile in &self.soft {
            today.seal_soft_tile(tile);
        }
    }
}

/// One seal: its street, its picture and the bodies that stand for it.
#[derive(Clone, Debug)]
pub struct SitedSeal {
    pub(crate) segment: Segment,
    pub(crate) candidate: Candidate,
    pub(crate) bodies: Vec<EventPlan>,
}

impl SitedSeal {
    pub(crate) fn new(segment: Segment, candidate: Candidate, bodies: Vec<EventPlan>) -> Self {
        Self {
            segment,
            candidate,
            bodies,
        }
    }

    pub fn bodies(&self) -> &[EventPlan] {
        &self.bodies
    }

    pub fn candidate(&self) -> Candidate {
        self.candidate
    }

    /// Why it holds its street: it is sealed, and shut by noise where a body of it shuts one so.
    pub(crate) fn holds_its_street_for(&self) -> Vec<HeldFor> {
        let mut whys = vec![HeldFor::Seal];
        if self
            .bodies
            .iter()
            .any(|body| body.row().shuts_a_street_by_its_noise())
        {
            whys.push(HeldFor::Noise);
        }
        whys
    }

    /// Writes down that it holds its street.
    pub(crate) fn hold(&self, marks: &mut SealMarks) {
        let key = self.segment.key();
        for why in self.holds_its_street_for() {
            marks.held.push((key, why));
        }
    }

    /// Marks its street as it stands whole, as a recipe's seal does.
    pub fn stand_whole(&self, map: &CityMap, today: &mut Today) {
        let mut marks = SealMarks::default();
        if self.candidate.strength == Strength::Hard {
            self.hold(&mut marks);
        } else {
            self.shut_the_sidewalk(map, &mut marks, true);
            self.shut_the_sidewalk(map, &mut marks, false);
        }
        marks.write_on(today, true);
    }

    /// Takes the sidewalk tiles of one side where a body of it stands on them.
    pub(crate) fn shut_the_sidewalk(&self, map: &CityMap, marks: &mut SealMarks, near: bool) {
        for body in &self.bodies {
            let tile = map.grid().tile_at(body.placed_at());
            let along = if self.segment.is_horizontal() {
                tile.x
            } else {
                tile.y
            };
            let across = sidewalk_band(map, &self.segment, near, along);
            if across.contains(&tile) {
                marks.soft.extend(across);
            }
        }
    }
}

/// The tiles of one sidewalk across `segment` at `along`: the near one, or the far one.
fn sidewalk_band(map: &CityMap, segment: &Segment, near: bool, along: i32) -> Vec<Cell> {
    let tiles = cross_section(segment, Some(along));
    let section = segment.section(map.lattice());
    if near {
        tiles[..section.road_start() as usize].to_vec()
    } else {
        tiles[section.road_end() as usize..].to_vec()
    }
}

#[cfg(test)]
mod tests;
