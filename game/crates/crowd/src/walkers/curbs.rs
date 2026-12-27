//! The places at the curbs where people wait: `ports::CurbLines`. Replaces `src/crowd/curb_places.gd`.

use super::curb_ground::{CurbGround, CurbGrounds};
use base::{Cell, OrderedMap};
use facts::{CityMap, CityNow, StreetNetwork, TrafficSignals};
use ports::{Curb, CurbLines, CurbPlace, WalkerId};
use std::rc::Rc;

/// Who stands in each row, by file.
type Rows = [[Option<WalkerId>; 2]; Curbs::ROWS as usize];

#[derive(Clone, Debug)]
pub struct Curbs {
    grounds: Rc<CurbGrounds>,
    main: i64,
    /// By the street that crosses the main road there: whether somebody who wants over the main road has red.
    red: Vec<bool>,
    taken: OrderedMap<Curb, Rows>,
    holds: OrderedMap<WalkerId, (Curb, CurbPlace)>,
}

impl Curbs {
    pub const ROW: f64 = 22.0;
    pub const BEHIND_THE_CORNER: f64 = 14.0;
    pub const ROWS: u32 = 5;

    pub fn new(map: &CityMap, grounds: &Rc<CurbGrounds>) -> Self {
        Self {
            grounds: Rc::clone(grounds),
            main: map.main_road_corridor(),
            red: vec![false; usize::try_from(StreetNetwork::junction_count().y).unwrap_or(0)],
            taken: OrderedMap::new(),
            holds: OrderedMap::new(),
        }
    }
    /// How many px before the curb this row stops, and from how many somebody has to think of it. A walker, who holds the
    /// ground himself, asks these; everybody else the trait.
    pub fn row_stops_before(ground: &CurbGround, row: u32) -> f64 {
        if row < CurbGround::CORNER_ROWS {
            return ground.row_px(row);
        }
        ground.corner_px()
            + Self::BEHIND_THE_CORNER
            + Self::ROW * f64::from(row - CurbGround::CORNER_ROWS)
    }
    pub fn reach_of(ground: &CurbGround) -> f64 {
        Self::row_stops_before(ground, Self::ROWS - 1) + Self::ROW
    }
    /// Whether anybody stands in `file` in one of these rows.
    fn is_taken_in(&self, at: Curb, file: u32, rows: std::ops::Range<u32>) -> bool {
        self.taken.get(&at).is_some_and(|there| {
            rows.into_iter()
                .any(|row| there[row as usize][file as usize].is_some())
        })
    }
}

impl CurbLines for Curbs {
    fn take(&mut self, who: WalkerId, at: Curb, file: u32, within: f64) -> Option<CurbPlace> {
        if let Some((curb, place)) = self.holds.get(&who)
            && *curb == at
        {
            return Some(*place);
        }
        let ground = self.grounds.along(at.runs_up);
        let rows = self.taken.get_or_insert_with(at, Rows::default);
        let mut corner_is_full = true;
        for row in 0..Self::ROWS {
            if row == CurbGround::CORNER_ROWS && !corner_is_full {
                return None;
            }
            for file in [file, 1 - file] {
                if rows[row as usize][file as usize].is_some() {
                    continue;
                }
                if row < CurbGround::CORNER_ROWS {
                    corner_is_full = false;
                    if within > ground.corner_px() {
                        continue;
                    }
                }
                if row == 0 || Self::row_stops_before(ground, row) <= within {
                    let place = CurbPlace { row, file };
                    rows[row as usize][file as usize] = Some(who);
                    self.holds.insert(who, (at, place));
                    return Some(place);
                }
            }
        }
        None
    }
    fn give_back(&mut self, who: WalkerId) {
        let Some((at, place)) = self.holds.erase(&who) else {
            return;
        };
        if let Some(rows) = self.taken.get_mut(&at) {
            rows[place.row as usize][place.file as usize] = None;
        }
    }
    fn has_somebody_in(&self, at: Curb, file: u32) -> bool {
        self.is_taken_in(at, file, 0..CurbGround::CORNER_ROWS)
    }
    fn has_somebody_before(&self, at: Curb, place: CurbPlace) -> bool {
        self.is_taken_in(at, place.file, 0..place.row)
    }
    fn has_somebody_behind(&self, at: Curb, place: CurbPlace) -> bool {
        self.is_taken_in(
            at,
            place.file,
            place.row + 1..(place.row + 2).min(CurbGround::CORNER_ROWS),
        )
    }
    fn stops_before(&self, at: Curb, place: CurbPlace) -> f64 {
        Self::row_stops_before(self.grounds.along(at.runs_up), place.row)
    }
    fn reach(&self, at: Curb) -> f64 {
        Self::reach_of(self.grounds.along(at.runs_up))
    }
    fn is_red(&self, junction: Cell, road_runs_up: bool) -> bool {
        road_runs_up
            && i64::from(junction.x) == self.main
            && usize::try_from(junction.y)
                .ok()
                .and_then(|street| self.red.get(street))
                .is_some_and(|red| *red)
    }
    fn a_step_goes_by(&mut self, _city: CityNow<'_>, lights: &TrafficSignals) {
        let main = i32::try_from(self.main).expect("a city has few streets");
        for (street, red) in (0..).zip(&mut self.red) {
            let at = Cell::new(main, street);
            *red = lights.is_signalled(at) && !lights.walk_is_open(at);
        }
    }
    fn empty(&mut self) {
        self.taken.clear();
        self.holds.clear();
    }
}

#[cfg(test)]
mod tests;
