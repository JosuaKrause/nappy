use super::*;
use base::{CitySizes, StreetLattice};
use facts::map::city_draft::CityDraft;
use ports::FakeCity;

/// A street running up the screen at the west of the map, the houses east of it: two sidewalks and the road between.
fn a_street() -> FakeCity {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let row = "..====..####";
    let rows = vec![row; 24];
    let draft = CityDraft::drawn(&lattice, &rows).expect("letters it knows");
    FakeCity::new(draft.finish())
}

fn doorway(map: &FakeCity, x: i32, y: i32) -> Cell {
    hut_doorway(Some(map), map.tile_to_world(Cell::new(x, y)))
}

#[test]
fn a_huts_doorway_faces_the_road_from_either_sidewalk() {
    let map = a_street();
    assert_eq!(doorway(&map, 1, 16), Cell::new(1, 0));
    assert_eq!(doorway(&map, 6, 16), Cell::new(-1, 0));
}

#[test]
fn off_a_sidewalk_and_without_a_map_it_faces_south() {
    let map = a_street();
    assert_eq!(doorway(&map, 3, 16), Cell::new(0, 1));
    assert_eq!(hut_doorway(None, Vec2::new(40.0, 40.0)), Cell::new(0, 1));
}

#[test]
fn a_huts_doorway_faces_the_road_of_a_street_across_the_screen_too() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    // The street across the lattice's top, and a column between the streets that run up the screen.
    let mut rows = vec!["................"; 2];
    rows.extend(["================"; 3]);
    rows.extend(["................"; 2]);
    let draft = CityDraft::drawn(&lattice, &rows).expect("letters it knows");
    let map = FakeCity::new(draft.finish());
    assert_eq!(doorway(&map, 12, 5), Cell::new(0, -1));
}
