//! Carried over from `tests/test_fixture_sprite.gd`, the part of it that reads pixels: a street lamp stands on its
//! foot, turned its way. Where the foot lies is judged by the pictures' own pixels and never by the table alone.

use super::*;
use crate::city_kit::drawn_art::{self, Picture, SOLID};
use base::Cell;

/// The lowest row of `art` with a pixel more than half opaque, and the middle of those of the row two above it.
fn lowest_solid_row_and_middle(art: &Picture) -> (i64, f64) {
    let whole = (0, 0, art.width(), art.height());
    let low = art
        .rect_within(whole, SOLID)
        .expect("something solid")
        .end()
        .y() as i64
        - 1;
    let base = art
        .rect_within((0, low - 2, art.width(), 1), SOLID)
        .expect("a base over its lowest row");
    (low, (base.position.x() + base.end().x()) * 0.5)
}

/// The picture of its way is laid with its base centered on the place and its lowest solid row within a few px of
/// it, the arm reaching over the side it faces; its shadow is that way's and starts at the foot, running west and
/// south.
#[test]
fn a_lamp_stands_on_its_foot_turned_its_way() {
    let row = of(fixture::Kind::StreetLamp).expect("a lamp has a row");
    for way in [Cell::DOWN, Cell::RIGHT, Cell::UP, Cell::LEFT] {
        let named = row.picture(way, false);
        let foot = row.foot_on_picture(way);
        let art = drawn_art::picture(&named);
        let (low, middle) = lowest_solid_row_and_middle(&art);
        let below = low as f64 - foot.y();
        assert!(
            (0.0..=6.0).contains(&below),
            "{named}: its lowest solid row lies {below} px below its place"
        );
        let base = middle - foot.x();
        assert!(base.abs() <= 1.5, "{named}: its base is {base} px off it");
        let reach = art.width() as f64 * 0.5 - foot.x();
        let toward = f64::from(way.x);
        assert!(
            if way.x == 0 {
                reach.abs() <= 1.5
            } else {
                reach.abs() > 5.0 && reach.signum() == toward
            },
            "{named}: its arm does not reach toward {way:?}, its middle {reach} px beside the foot"
        );
        let lit = drawn_art::picture(&row.picture(way, true));
        assert_eq!(lit.size(), art.size(), "{named}: lit, on another canvas");
        let shadow = drawn_art::picture(&row.shadow(way));
        let corner = -row.foot_on_shadow();
        let end = corner + shadow.size();
        assert!(
            corner.x() < -50.0
                && (0.0..=10.0).contains(&end.x())
                && (-8.0..=0.0).contains(&corner.y())
                && end.y() > 50.0,
            "{named}: its shadow does not start at the foot and run west and south ({corner:?} to {end:?})"
        );
    }
}
