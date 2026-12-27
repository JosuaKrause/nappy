//! Where along a lane `Places` sets one of a kind down, asked of a kind that answers from what the case shuts.

use super::Places;
use crate::kind::LaneKind;
use crate::walkers::tests::bare_streets;
use base::{Cell, Color, GroundShape};
use facts::{CityMap, CityNow, LaneRun, Mover, Today, WorldMap};
use ports::{LaneBody, LaneNow, LanePlaces, Streets};
use std::cell::RefCell;
use std::rc::Rc;

/// The line of its lane, across the street, wherever it is asked.
const LINE: f64 = 400.0;
/// How far its picture reaches, up and down the picture and across it.
const REACH: (f64, f64) = (40.0, 20.0);
const STREET: i64 = 3;

/// The tiles along the lane each of its three answers is no for.
#[derive(Default)]
struct Shut {
    standing: RefCell<Vec<i64>>,
    rolled_onto: RefCell<Vec<i64>>,
    going_on: RefCell<Vec<i64>>,
}

struct Surveyor {
    shut: Rc<Shut>,
    runs_up: bool,
}

impl Surveyor {
    /// The tile along the lane it is asked about, which has to be on its line.
    fn tile(&self, city: CityNow<'_>, lane: &LaneNow) -> i64 {
        assert_eq!(
            lane.runs_up, self.runs_up,
            "asked of the one turned its way"
        );
        assert_eq!(lane.across(), LINE);
        let tile = city.world_to_tile(lane.place);
        i64::from(if lane.runs_up { tile.y } else { tile.x })
    }
}

impl LaneKind for Surveyor {
    fn run_along(&mut self, runs_up: bool) {
        self.runs_up = runs_up;
    }
    fn picture_reach(&self, runs_up: bool) -> f64 {
        assert_eq!(runs_up, self.runs_up, "the one turned that way is asked");
        if runs_up { REACH.0 } else { REACH.1 }
    }
    fn lane_center_here(&self, _: CityNow<'_>, _: &LaneNow) -> f64 {
        LINE
    }
    fn may_stand_here(&self, city: CityNow<'_>, lane: &LaneNow) -> bool {
        assert_eq!(lane.direction, 1.0, "the way the lane goes");
        !self.shut.standing.borrow().contains(&self.tile(city, lane))
    }
    fn may_be_rolled_onto(&self, city: CityNow<'_>, lane: &LaneNow, tile: Cell) -> bool {
        assert_eq!(tile, city.world_to_tile(lane.place));
        !self
            .shut
            .rolled_onto
            .borrow()
            .contains(&self.tile(city, lane))
    }
    fn can_go_on_from_here(&self, city: CityNow<'_>, lane: &LaneNow) -> bool {
        !self.shut.going_on.borrow().contains(&self.tile(city, lane))
    }

    fn mover(&self) -> Mover {
        unreachable!("a survey asks no such thing")
    }
    fn shape(&self) -> GroundShape {
        unreachable!("a survey asks no such thing")
    }
    fn nose(&self) -> f64 {
        unreachable!("a survey asks no such thing")
    }
    fn speeds(&self) -> (f64, f64) {
        unreachable!("a survey asks no such thing")
    }
    fn stride_length(&self) -> f64 {
        unreachable!("a survey asks no such thing")
    }
    fn coats(&self) -> &[Color] {
        unreachable!("a survey asks no such thing")
    }
    fn clear_ground_kind(&self, _: bool) -> i64 {
        unreachable!("a survey asks no such thing")
    }
    fn lane_offsets(&self, _: CityNow<'_>, _: &LaneNow, _: i64) -> Vec<i64> {
        unreachable!("a survey asks no such thing")
    }
    fn may_be_placed_on(&self, _: CityNow<'_>, _: &LaneNow, _: Cell) -> bool {
        unreachable!("a survey asks no such thing")
    }
    fn may_stand_on(&self, _: CityNow<'_>, _: &LaneNow, _: Cell) -> bool {
        unreachable!("a survey asks no such thing")
    }
    fn cannot_go_on(&self, _: CityNow<'_>, _: &LaneNow, _: bool, _: Cell) -> bool {
        unreachable!("a survey asks no such thing")
    }
    fn choose_a_lane(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>, _: f64) {
        unreachable!("a survey joins no crowd")
    }
    fn enter_at_an_end(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>, _: i64) -> bool {
        unreachable!("a survey joins no crowd")
    }
    fn has_left_the_map(&self, _: CityNow<'_>, _: &LaneNow, _: f64) -> bool {
        unreachable!("a survey joins no crowd")
    }
    fn on_recycled(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>) {
        unreachable!("a survey joins no crowd")
    }
    fn begin_step(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>, _: f64) -> bool {
        unreachable!("a survey takes no step")
    }
    fn give_way_on_the_step(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>, _: f64) {
        unreachable!("a survey takes no step")
    }
    fn divert(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>, _: f64) {
        unreachable!("a survey takes no step")
    }
    fn on_turned_round(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>) {
        unreachable!("a survey takes no step")
    }
}

struct Lane {
    map: CityMap,
    today: Today,
    shut: Rc<Shut>,
    places: Places,
    runs_up: bool,
}

impl Lane {
    fn new(runs_up: bool) -> Self {
        let map = bare_streets();
        let shut = Rc::new(Shut::default());
        let lent = Rc::clone(&shut);
        let places = Places::new(move || {
            Box::new(Surveyor {
                shut: Rc::clone(&lent),
                runs_up: false,
            })
        });
        Self {
            today: Today::new(&map),
            map,
            shut,
            places,
            runs_up,
        }
    }
    fn city(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }
    fn run(&self) -> LaneRun {
        LaneRun {
            vertical: self.runs_up,
            corridor: STREET,
            offset: self.map.lattice().streets(self.runs_up).road_lanes()[0],
            direction: 1.0,
        }
    }
    /// Where the tile of this number along the lane begins.
    fn px(&self, tile: i64) -> f64 {
        self.map.lattice().cross_streets(self.runs_up).px_of(tile)
    }
    fn length(&self) -> f64 {
        let size = self.city().world_size();
        if self.runs_up { size.y() } else { size.x() }
    }
    fn open(&self, from: f64, to: f64) -> Vec<(f64, f64)> {
        self.places
            .stretches_within(self.city(), self.run(), (from, to))
    }
    fn place(&self, bounds: (f64, f64), roll: f64) -> Option<f64> {
        self.places
            .place_within(self.city(), self.run(), bounds, roll)
    }
}

#[test]
fn a_shut_tile_parts_a_lane_whichever_of_the_three_shuts_it() {
    for runs_up in [true, false] {
        for which in 0..3 {
            let lane = Lane::new(runs_up);
            let shut = [
                &lane.shut.standing,
                &lane.shut.rolled_onto,
                &lane.shut.going_on,
            ][which];
            *shut.borrow_mut() = vec![12, 13];
            assert_eq!(
                lane.open(lane.px(10), lane.px(20)),
                [(lane.px(10), lane.px(12)), (lane.px(14), lane.px(20))],
                "answer {which}, up {runs_up}"
            );
        }
    }
}

/// A kind of the crowd is asked about today each time, so what is put down or taken away is seen at once.
#[test]
fn a_tile_shut_since_the_last_ask_is_seen() {
    let lane = Lane::new(true);
    let bounds = (lane.px(10), lane.px(20));
    assert_eq!(lane.open(bounds.0, bounds.1).len(), 1);
    lane.shut.standing.borrow_mut().push(15);
    assert_eq!(lane.open(bounds.0, bounds.1).len(), 2);
    lane.shut.standing.borrow_mut().clear();
    assert_eq!(lane.open(bounds.0, bounds.1).len(), 1);
}

#[test]
fn the_bounds_and_the_room_a_picture_wants_inside_the_map_cut_it() {
    for (runs_up, reach) in [(true, REACH.0), (false, REACH.1)] {
        let lane = Lane::new(runs_up);
        assert_eq!(lane.open(505.0, 731.0), [(505.0, 731.0)]);
        let length = lane.length();
        assert_eq!(lane.open(-900.0, length + 900.0), [(reach, length - reach)]);
        assert!(lane.open(-900.0, -100.0).is_empty(), "off the map");
        assert!(lane.open(length + 100.0, length + 900.0).is_empty());
        assert!(lane.open(731.0, 505.0).is_empty(), "no px at all");
        // The last tile the bounds come into is asked too.
        lane.shut.standing.borrow_mut().push(20);
        assert_eq!(
            lane.open(lane.px(18), lane.px(20) + 5.0),
            [(lane.px(18), lane.px(20))]
        );
    }
}

#[test]
fn a_roll_falls_on_the_open_px_alone_and_on_each_stretch_as_often_as_it_is_long() {
    let lane = Lane::new(true);
    *lane.shut.standing.borrow_mut() = vec![12, 13];
    let bounds = (lane.px(11), lane.px(17));
    let stretches = lane.open(bounds.0, bounds.1);
    let (first, second) = (
        stretches[0].1 - stretches[0].0,
        stretches[1].1 - stretches[1].0,
    );
    let mut on_the_first = 0;
    for roll in 0..1000 {
        let place = lane
            .place(bounds, f64::from(roll) / 1000.0)
            .expect("somewhere is open");
        let on = stretches
            .iter()
            .position(|(from, to)| place >= *from && place < *to);
        on_the_first += u32::from(on.expect("an open px") == 0);
    }
    let share = f64::from(on_the_first) / 1000.0;
    assert!((share - first / (first + second)).abs() <= 0.002, "{share}");
    assert_eq!(lane.place(bounds, 0.0), Some(lane.px(11)));
    assert_eq!(lane.place((lane.px(12), lane.px(14) - 1.0), 0.5), None);
    assert_eq!(lane.place(bounds, 1.0), None, "a roll is below 1");
}
