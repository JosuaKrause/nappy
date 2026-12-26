//! Where a curb and its lines lie, both ways along both directions of street.

use super::CurbGrounds;
use crate::walkers::tests::bare_streets;
use base::{Cell, Vec2};
use facts::CrowdLanes;

#[test]
fn the_curb_is_so_far_ahead_either_way_and_the_lines_are_the_lanes_own() {
    let map = bare_streets();
    let grounds = CurbGrounds::new(&map);
    for runs_up in [false, true] {
        let ground = grounds.along(runs_up);
        let walked = map.lattice().streets(runs_up);
        let crossed = map.lattice().cross_streets(runs_up);
        let near = crossed.middle_px(3) - crossed.road_px() * 0.5;
        assert_eq!(ground.road_px(), crossed.road_px());
        assert_eq!(ground.distance_to_the_curb(3, near - 40.0, 1.0), 40.0);
        let past = near + crossed.road_px() + 40.0;
        assert_eq!(ground.distance_to_the_curb(3, past, -1.0), 40.0);
        assert_eq!(
            ground.distance_to_the_curb(3, near - 40.0, -1.0),
            -40.0 - crossed.road_px()
        );
        assert_eq!(
            ground.distance_to_the_curb(3, near, 0.0),
            -crossed.road_px(),
            "no way is backward"
        );
        let expected = if runs_up {
            Cell::new(2, 3)
        } else {
            Cell::new(3, 2)
        };
        assert_eq!(ground.junction(3, 2), expected);
        let lanes = walked.sidewalk_lanes();
        let sides = [Some(0), Some(0), None, None, Some(1), Some(1)];
        let asked = [
            lanes[0],
            lanes[1],
            walked.road_start(),
            walked.road_end() - 1,
            lanes[2],
            lanes[3],
        ];
        assert_eq!(asked.map(|lane| ground.sidewalk_of(lane)), sides);
        assert_eq!(ground.sidewalk_of(lanes[3] + 1), None);
        for (sidewalk, first) in [(0, lanes[0]), (1, lanes[2])] {
            assert_eq!(ground.first_lane(sidewalk), first);
            let line = |lane| CrowdLanes::walker_lane_center(walked, 2, lane, lanes);
            assert_eq!(ground.line(2, sidewalk, 0), line(first));
            assert_eq!(ground.line(2, sidewalk, 1), line(first + 1));
            assert_eq!(
                ground.middle_line(2, sidewalk),
                (line(first) + line(first + 1)) / 2.0
            );
            let band = Vec2::new(
                walked.start_px(2) + walked.px_of(first),
                walked.start_px(2) + walked.px_of(first + 2),
            );
            assert_eq!(ground.band(2, sidewalk), band);
        }
    }
}
