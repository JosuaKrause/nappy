use super::*;
use crate::cars::tests::a_crosswalk::streets;

/// Round every corner: it leaves its lane where it says, comes out on the line of the other to the last digit and along
/// it, and its places are near each other and bend from one to the next by no more than its front wheels turn over.
#[test]
fn a_long_turn_leaves_its_lane_and_ends_on_the_line_of_the_other() {
    let ground = streets().ground;
    let mut lengths = Vec::new();
    for runs_up in [false, true] {
        for direction in [-1.0, 1.0] {
            for turning in [-1.0, 1.0] {
                for far in [false, true] {
                    let turn =
                        LongTurn::new(&ground, runs_up, direction, 1000.0, 2000.0, turning, far);
                    let points = turn.points.clone();
                    let (first, last) = (points[0], points[points.len() - 1]);
                    let (line, joins) = if runs_up {
                        (first.x(), last.y())
                    } else {
                        (first.y(), last.x())
                    };
                    let on = if runs_up { last.x() } else { last.y() };
                    assert_eq!((line, joins), (1000.0, 2000.0));
                    assert!((on - 1000.0) * turning > 40.0, "it comes out {on}");
                    for pair in points.windows(2) {
                        assert!(pair[0].distance_to(pair[1]) <= PLACES_EVERY + 1.5);
                    }
                    for three in points.windows(3) {
                        let one = three[0].direction_to(three[1]);
                        let two = three[1].direction_to(three[2]);
                        assert!(one.dot(two) > 0.6, "{far} {runs_up}: {}", one.dot(two));
                    }
                    let (at, _) = turn.along(turn.length() + 5.0);
                    assert_eq!(at, last, "it stays where it ends");
                    lengths.push(turn.length());
                }
            }
        }
    }
    for (runs_up, far) in [(false, false), (false, true), (true, false), (true, true)] {
        let turned: f64 = round(runs_up, far).iter().map(|arc| arc.0).sum();
        assert!((turned - 90.0).abs() < 0.01, "a quarter turn, {turned}");
    }
    assert!(lengths.iter().all(|long| *long > 100.0));
}
