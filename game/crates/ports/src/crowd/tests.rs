use super::{Curb, CurbLines, CurbPlace, FakeCrowd, FakeTraffic, HutLines, InLine, LaneKey};
use crate::WalkerId;
use facts::{GateId, LaneRun};

#[test]
fn the_hut_of_a_test_takes_one_at_a_time_and_frees_only_when_they_leave() {
    let (hut, first, second) = (
        GateId(0),
        InLine::Walker(WalkerId(1)),
        InLine::Walker(WalkerId(2)),
    );
    let mut street = FakeCrowd::default();
    street.join(hut, first);
    street.join(hut, second);
    assert!(!street.admit(hut, second), "the second in the line waits");
    assert!(street.admit(hut, first));
    assert_eq!(street.place_of(hut, second), Some(0));
    assert!(!street.admit(hut, second), "somebody is inside");
    assert_eq!(street.committed(hut), 2, "the one inside counts too");
    street.leave(hut, first);
    assert!(street.admit(hut, second));
}

#[test]
fn no_two_lanes_or_ways_of_one_share_a_number() {
    let mut met = Vec::new();
    for (corridor, lane) in [(0, 0), (0, 1), (1, 0), (11, 7)] {
        for (vertical, direction) in [(false, 1.0), (false, -1.0), (true, 1.0), (true, -1.0)] {
            let run = LaneRun {
                vertical,
                corridor,
                offset: lane,
                direction,
            };
            let key = LaneKey::of(run);
            assert!(!met.contains(&key), "{run:?}");
            met.push(key);
        }
    }
    // ((0 + 1) * 64 + 0 + 1) * 2 + 1, by four, and 2 for the way that grows: the old game's number.
    assert_eq!(met[2], LaneKey(131 * 4 + 2));
}

#[test]
fn a_curb_of_a_test_gives_the_own_file_first_and_no_place_he_is_already_past() {
    let at = Curb {
        runs_up: false,
        road: 1,
        street: 0,
        forward: true,
        first_lane: 0,
    };
    let mut street = FakeTraffic::default();
    let mut take = |who, within| street.take(WalkerId(who), at, 1, within);
    let place = |row, file| Some(CurbPlace { row, file });
    assert_eq!(take(0, 0.0), place(0, 1));
    assert_eq!(take(1, 0.0), place(0, 0));
    assert_eq!(take(2, 10.0), None, "the next row lies behind him");
    assert_eq!(take(2, 40.0), place(1, 1));
    assert_eq!(take(2, 0.0), place(1, 1), "it is his while he waits");
    let his = CurbPlace { row: 1, file: 1 };
    assert!(street.has_somebody_before(at, his) && !street.has_somebody_behind(at, his));
    street.give_back(WalkerId(0));
    assert!(!street.has_somebody_before(at, his) && street.has_somebody_in(at, 1));
}
