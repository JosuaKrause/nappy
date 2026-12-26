//! The rules of `paving.rs`. One of `tests/test_ground_paving.gd`'s is here: a crossing is whole bars on the middle of
//! its road, on streets of every width. The rest of that suite is not carried over yet.

use super::*;
use crate::fakes::{Floors, Sheet, lattices, streets, three_streets};
use rows::ground_kit;

#[test]
fn a_crossing_is_whole_bars_on_the_middle_of_its_road() {
    let sheet = Sheet::of_the_ground_pictures();
    let floors = Floors::new(|_| tiles::ROAD);
    for lattice in lattices() {
        let city = streets(&lattice, three_streets(&lattice), |_| None);
        let asked = GroundAsk {
            city: city.so_far(),
            dressing: &floors,
            route: None,
            pictures: &sheet,
        };
        let mut paving = Paving::new(asked.city);
        let mut region = Region::default();
        for tile in lattice.box_rect(Cell::ONE).cells() {
            let rect = asked.city.map.grid().rect_of(CellRect::at(tile, Cell::ONE));
            paving.lay_on(&mut region, &asked, tile, rect, tiles::ROAD);
        }
        for (way, street, every) in [
            ("up", lattice.up(), BARS_UP),
            ("across", lattice.across(), BARS_ACROSS),
        ] {
            let named: Vec<i64> = ground_kit::names()
                .into_iter()
                .filter(|name| name.starts_with(&format!("crossing_{way}")))
                .map(source_of)
                .collect();
            let bars = region
                .pieces
                .iter()
                .filter(|piece| named.contains(&sheet.what(piece.picture).0))
                .map(|piece| piece.on)
                .reduce(Rect::merge)
                .expect("the box has crossings");
            let (wide, middle) = if way == "up" {
                (bars.size.x(), bars.center().x())
            } else {
                (bars.size.y(), bars.center().y())
            };
            let road = street.road_px();
            assert!(
                wide > road - every && wide <= road,
                "{way}: {wide} of {road}"
            );
            assert_eq!(wide % every, 0.0, "{way}: {wide}");
            assert!(
                (middle - street.middle_px(1)).abs() <= 0.5,
                "{way}: {middle}"
            );
        }
    }
}
