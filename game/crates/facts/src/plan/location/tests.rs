//! What a location on no street takes, and who holds it.

use crate::below::*;

const BEAT: PlanId = PlanId(1);
const OTHER: PlanId = PlanId(2);

fn alley() -> Location {
    let tiles = CellRect::new(4, 4, 2, 3);
    Location::new(
        None,
        0,
        tiles,
        Vec2::ZERO,
        View::OffTheRoute,
        true,
        LocationKind::Alley,
        CellRect::new(4, 4, 2, 9),
    )
}

#[test]
fn a_beat_given_back_opens_the_place_again() {
    let mut place = alley();
    place.take_for_her_walk(BEAT);
    assert_eq!(place.beat(), Some(BEAT));
    assert!(!place.is_open());
    place.give_back(OTHER);
    assert!(place.is_taken(), "another's giving back changes nothing");
    place.give_back(BEAT);
    assert!(place.is_open() && place.beat().is_none());
}

#[test]
fn what_is_put_over_a_beat_ends_it() {
    let mut place = alley();
    place.take_for_her_walk(BEAT);
    place.take(OTHER);
    assert_eq!(place.beat(), None);
    place.give_back(BEAT);
    assert!(place.is_taken());
}

#[test]
fn a_place_drawn_empty_is_not_drawn_again() {
    let mut place = alley();
    place.record(None);
    assert!(place.is_drawn() && !place.is_taken() && !place.is_open());
}

#[test]
fn a_place_on_no_street_is_part_of_the_whole_it_was_told() {
    let place = alley();
    assert_eq!(place.part_of(), CellRect::new(4, 4, 2, 9));
    assert_eq!(place.run(), place.part_of());
    assert!(place.takes(TileType::Alley) && !place.takes(TileType::Sidewalk));
}

fn on_a_street(section: i64, key: Cell) -> Location {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let street = Segment::new(&lattice, key, true);
    Location::new(
        Some(street),
        section,
        CellRect::at(street.tile_rect().position, Cell::new(3, 2)),
        Vec2::new(7.0, 9.0),
        View::RouteAdjacent,
        true,
        LocationKind::Sidewalk,
        CellRect::default(),
    )
}

#[test]
fn a_place_on_a_street_is_part_of_that_street_and_runs_on_over_its_ends() {
    let place = on_a_street(1, Cell::new(3, 3));
    let street = *place.segment().expect("it is on one");
    assert_eq!(place.part_of(), street.tile_rect());
    assert_eq!(place.run(), street.run_rect());
    assert_ne!(place.run(), place.part_of());
    assert_eq!(place.tiles().size, Cell::new(3, 2));
    assert_eq!(
        (place.center(), place.view()),
        (Vec2::new(7.0, 9.0), View::RouteAdjacent)
    );
}

/// The two sidewalks of one stretch of a street are of one section.
#[test]
fn a_section_is_a_stretch_of_one_street() {
    let place = on_a_street(1, Cell::new(3, 3));
    assert!(place.shares_a_section_with(&on_a_street(1, Cell::new(3, 3))));
    assert!(!place.shares_a_section_with(&on_a_street(2, Cell::new(3, 3))));
    assert!(!place.shares_a_section_with(&on_a_street(1, Cell::new(4, 3))));
    assert!(!place.shares_a_section_with(&alley()));
}

#[test]
fn each_kind_of_place_takes_the_ground_it_is_made_of() {
    let all = [
        TileType::Building,
        TileType::Sidewalk,
        TileType::Road,
        TileType::Crossing,
        TileType::Park,
        TileType::Square,
        TileType::Alley,
        TileType::Courtyard,
        TileType::Home,
    ];
    let taken_by = |kind: LocationKind| -> Vec<TileType> {
        let ground = CellRect::new(0, 0, 1, 1);
        let place = Location::new(
            None,
            0,
            ground,
            Vec2::ZERO,
            View::OffTheRoute,
            true,
            kind,
            ground,
        );
        assert_eq!(place.kind(), kind);
        all.into_iter().filter(|tile| place.takes(*tile)).collect()
    };
    let not_the_road = all
        .into_iter()
        .filter(|tile| ![TileType::Road, TileType::Crossing].contains(tile));
    assert_eq!(
        taken_by(LocationKind::Sidewalk),
        not_the_road.collect::<Vec<_>>()
    );
    assert_eq!(taken_by(LocationKind::Section), [TileType::Road]);
    assert_eq!(taken_by(LocationKind::Alley), [TileType::Alley]);
    assert_eq!(
        taken_by(LocationKind::Open),
        [TileType::Park, TileType::Square]
    );
    assert_eq!(
        taken_by(LocationKind::Junction),
        [TileType::Sidewalk, TileType::Road, TileType::Crossing]
    );
}

#[test]
fn a_place_that_is_not_to_be_had_is_never_open() {
    let ground = CellRect::new(0, 0, 1, 1);
    let kind = LocationKind::Open;
    let shut = Location::new(
        None,
        0,
        ground,
        Vec2::ZERO,
        View::OffTheRoute,
        false,
        kind,
        ground,
    );
    assert!(!shut.is_available() && !shut.is_open() && !shut.is_taken());
    let mut place = alley();
    assert!(place.is_available() && place.is_open());
    place.record(Some(OTHER));
    assert!(place.is_drawn() && place.is_taken() && place.beat().is_none());
    place.record(None);
    assert!(
        place.is_taken(),
        "a draw that finds nothing leaves who holds it"
    );
}

#[test]
fn a_place_the_wall_holds_is_taken_and_names_no_plan() {
    let mut place = alley();
    assert!(place.is_open() && !place.is_the_walls());
    place.take_for_the_wall();
    assert!(place.is_the_walls() && place.is_taken() && !place.is_open());
}
