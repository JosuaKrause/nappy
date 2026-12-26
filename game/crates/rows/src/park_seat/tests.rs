//! The ground a park's bench takes, carried over from `tests/test_park_seat.gd`: held to what the script that
//! rendered the benches wrote beside them, and to the pictures themselves.

use base::{Json, Rect, Vec2};

use super::*;
use crate::city_kit::drawn_art;

const BENCHES: &str = "illustrated/park-benches";
/// The point of the bench's and of a sitter's canvas that lies on the middle of the bench, as the old `ParkKit`
/// says (`BENCH_GROUND`, `SITTER_GROUND`).
const BENCH_GROUND: Vec2 = Vec2::new(25.0, 34.0);
const SITTER_GROUND: Vec2 = Vec2::new(21.0, 24.0);

#[test]
fn a_bench_is_solid_where_it_was_built() {
    let written = drawn_art::json(&format!("{BENCHES}/places.json"));
    let covers = written
        .get("covers")
        .and_then(Json::as_record)
        .expect("the ground of each bench");
    assert_eq!(
        covers.len(),
        FACES.len(),
        "the render wrote the ground of a bench for every way"
    );
    for (way, sides) in covers.iter() {
        let sides = drawn_art::numbers(Some(sides));
        let ground = Rect::new(sides[0], sides[1], sides[2] - sides[0], sides[3] - sides[1]);
        assert!(
            foot(way).is_equal_approx(ground),
            "a bench facing {way} is solid where it was built ({:?}, not {ground:?})",
            foot(way)
        );
    }
}

/// Neither the bench nor the coat of who sits there, in any pose, reaches past what is kept clear of trees. A
/// sheet keeps what is drawn of a picture and a clear pixel round it.
#[test]
fn what_it_is_drawn_over_holds_its_picture() {
    let poses = ["rests", "leans", "crosses"];
    for &(way, _) in FACES {
        let mut pictures = vec![(format!("{BENCHES}/bench_{way}"), BENCH_GROUND)];
        if way != SOUTH {
            for pose in poses {
                for layer in ["coat", "trim_brown"] {
                    let named = format!("{BENCHES}/sitter_{way}_{pose}_{layer}");
                    pictures.push((named, SITTER_GROUND));
                }
            }
        }
        for (named, ground) in pictures {
            let Some(kept) = drawn_art::picture(&named).drawn_rect() else {
                continue;
            };
            let over = Rect::at(kept.position - ground, kept.size);
            assert!(
                drawn(way).grow(1.0).encloses(over),
                "{named} is drawn over no more than is kept for a bench facing {way} ({over:?})"
            );
        }
    }
}
