//! The timetable held to the old game, shot by shot and to the bit: what `game/recordings/figures/pan.gd` wrote down of
//! camera ways over lanes that stand open by a rule written there and here. `OLD_GAME_ANSWERS` names another folder of
//! answers, the large set.

use super::*;
use crate::old_game::Reader;
use base::{CitySizes, StreetLattice};
use facts::map::city_draft::CityDraft;
use facts::map::today::Today;

/// A straight way, which has no room for a car that would come from far behind its start.
#[derive(Clone, Copy)]
pub(super) struct Way {
    pub(super) start: Vec2,
    pub(super) pace: Vec2,
    pub(super) lasts: f64,
    pub(super) is_full: bool,
}

impl CameraWay for Way {
    fn now(&self) -> f64 {
        0.0
    }
    fn point_at(&self, moment: f64) -> Vec2 {
        self.start + self.pace * moment
    }
    fn ends_at(&self) -> f64 {
        self.lasts
    }
    fn lets_a_car_drive(&self, from: Vec2, velocity: Vec2, since: f64, until: f64) -> bool {
        !self.is_full
            && !(from.x() < self.start.x() - 250.0 && velocity.x() > 0.0)
            && until - since < 5.0
    }
    fn kept(&self) -> Box<dyn CameraWay> {
        Box::new(*self)
    }
}

/// Every lane of a corridor that is a fifth is shut whole, every even one has a band dug up, and the rest is open.
pub(super) struct Places;

impl LanePlaces for Places {
    fn stretches_within(
        &self,
        _city: CityNow<'_>,
        lane: LaneRun,
        bounds: (f64, f64),
    ) -> Vec<(f64, f64)> {
        if lane.corridor % 5 == 3 {
            return Vec::new();
        }
        if lane.corridor % 2 == 1 {
            return vec![bounds];
        }
        [
            (bounds.0, floats::minf(bounds.1, 2000.0)),
            (floats::maxf(bounds.0, 2300.0), bounds.1),
        ]
        .into_iter()
        .filter(|stretch| stretch.0 < stretch.1)
        .collect()
    }
    fn place_within(
        &self,
        _city: CityNow<'_>,
        lane: LaneRun,
        bounds: (f64, f64),
        roll: f64,
    ) -> Option<f64> {
        (lane.corridor % 5 != 3).then_some(bounds.0 + (bounds.1 - bounds.0) * roll)
    }
}

/// What is compared of an entry.
type Line = (bool, i64, i64, [u64; 6], Vec2);

fn line(entry: &PannedCar) -> Line {
    let numbers = [
        entry.lane.direction,
        entry.speed,
        entry.since,
        entry.enters,
        entry.leaves,
        entry.along_at(entry.since),
    ];
    (
        entry.lane.vertical,
        entry.lane.corridor,
        entry.lane.offset,
        numbers.map(f64::to_bits),
        entry.point_at(entry.enters),
    )
}

fn read_line(read: &mut Reader) -> Line {
    let vertical = read.byte() == 1;
    let (corridor, offset) = (read.small(), read.small());
    let numbers = std::array::from_fn(|_| read.number().to_bits());
    (vertical, corridor, offset, numbers, read.place())
}

#[test]
fn the_old_game_lays_the_same_cars_out() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let map = CityDraft::drawn(&lattice, &["."])
        .expect("a map of one tile")
        .finish();
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let mut read = Reader::of("pan.bin");
    let (mut shots, mut cars, mut handed) = (0, 0, 0);
    let mut timetable = PanTimetable::default();
    while read.has_more() {
        let number = read.small();
        let seed = read.whole();
        let state = read.whole();
        let way = Way {
            start: read.place(),
            pace: read.place(),
            lasts: read.number(),
            is_full: false,
        };
        let room = read.number();
        let mut draws = Random::new(seed);
        // One timetable lays out shot after shot: nothing of the last one stays.
        timetable.plan(city, &way, &Places, room, &mut draws);
        assert_eq!(draws.state(), state, "the draws of shot {number}");
        let count = u16::from_le_bytes([read.byte(), read.byte()]);
        let expected: Vec<Line> = (0..count).map(|_| read_line(&mut read)).collect();
        let entries: Vec<Line> = timetable.entries.iter().map(line).collect();
        assert_eq!(entries, expected, "the entries of shot {number}");
        cars += entries.len();
        let mut now = 0.0;
        while now < way.lasts + 1.0 {
            while read.byte() == 1 {
                let next = timetable.next(now);
                assert_eq!(
                    next.as_ref().map(line),
                    Some(read_line(&mut read)),
                    "{number}"
                );
                handed += 1;
            }
            assert_eq!(timetable.next(now), None, "shot {number} at {now}");
            assert_eq!(timetable.picture_at(now), read.rect(), "shot {number}");
            let beside = read.place();
            assert_eq!(
                timetable.is_unseen(beside, now),
                read.byte() == 1,
                "shot {number} at {now}"
            );
            now += 0.37;
        }
        shots += 1;
    }
    assert!(
        shots >= 4 && cars > 30 && handed > 20,
        "{shots}, {cars}, {handed}"
    );
}
