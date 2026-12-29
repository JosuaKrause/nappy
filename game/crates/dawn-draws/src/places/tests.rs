//! Rules of the book of places, on a city whose streets are its lattice's and whose ground is what a test lays.

use super::*;
use crate::tests::lattice;
use facts::map::city_draft::CityDraft;
use facts::{
    ClosureKind, EscapeWalk, FoundCorridor, HeldFor, Mover, ReachabilityGrid, RoadClosure, Today,
};
use std::rc::Rc;

const ON: PlacementView = PlacementView::OnTheRoute;
const BESIDE: PlacementView = PlacementView::RouteAdjacent;
const OFF: PlacementView = PlacementView::OffTheRoute;

fn key(x: i32, y: i32, runs_up: bool) -> StreetId {
    StreetId {
        junction: Cell::new(x, y),
        runs_up,
    }
}

fn segment(key: StreetId) -> Segment {
    Segment::new(&lattice(), key.junction, !key.runs_up)
}

/// Every street's road and sidewalks, with a square over the block (2, 2), and an alley through the block (4, 2).
fn drawn() -> CityDraft {
    let lattice = lattice();
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    let size = draft.so_far().size_in_tiles();
    let all = CellRect::at(Cell::ZERO, size);
    draft.fill_rect(all, TileType::Sidewalk);
    draft.fill_rect(square(), TileType::Square);
    draft.fill_rect(alley(), TileType::Alley);
    draft
}

fn square() -> CellRect {
    let block = lattice().block_rect(Cell::new(2, 2));
    CellRect::at(block.position, Cell::new(6, 5))
}

fn alley() -> CellRect {
    let block = lattice().block_rect(Cell::new(4, 2));
    CellRect::at(block.position, Cell::new(2, 10))
}

/// Routes along the street right of the junction (1, 1), which come to no other junction, and over the square's corner.
fn corridor(draft: &CityDraft) -> Corridor {
    let grid = Rc::new(ReachabilityGrid::build(
        draft.so_far(),
        Some(Mover::ground()),
    ));
    let mut node_depth = vec![9; grid.node_count() as usize];
    node_depth[grid.node_at(square().position) as usize] = 0;
    let corner = square().end() - Cell::new(1, 1);
    node_depth[grid.node_at(corner) as usize] = 1;
    let found = FoundCorridor {
        node_depth,
        segment_depth: [(key(1, 1, false), 0)].into_iter().collect(),
        junctions: vec![Cell::new(1, 1), Cell::new(2, 1)],
        ..FoundCorridor::default()
    };
    Corridor::new(found, grid, draft.laid())
}

fn places_of(book: &Book, kind: LocationKind) -> Vec<Location> {
    let all = book.all().into_iter().map(|id| book.place(id).clone());
    all.filter(|place| place.kind() == kind).collect()
}

/// The sections of one street, each with its number.
fn sections(book: &Book, street: StreetId) -> Vec<LocationId> {
    let mut all = book.all();
    all.retain(|id| {
        let place = book.place(*id);
        let is_its = place.segment().is_some_and(|on| on.key() == street);
        is_its && place.kind() == LocationKind::Section
    });
    all
}

#[test]
fn a_street_is_three_sections_the_middle_longer_each_with_two_sidewalks() {
    let draft = drawn();
    let book = Book::along(draft.so_far(), &[key(1, 1, false), key(1, 1, true)]);
    for (street, first) in [(key(1, 1, false), 0), (key(1, 1, true), 9)] {
        let ground = segment(street).tile_rect();
        let ids: Vec<LocationId> = (first..first + 9).map(LocationId).collect();
        let (sections, sidewalks) = ids.split_at(3);
        let lengths: Vec<i32> = sections
            .iter()
            .map(|id| book.place(*id).tiles().size)
            .map(|size| if street.runs_up { size.y } else { size.x })
            .collect();
        let wanted = if street.runs_up { [4, 4, 4] } else { [3, 4, 3] };
        assert_eq!(lengths, wanted, "a block of 12 and one of 10");
        let mut tiles: Vec<Cell> = Vec::new();
        for id in sections {
            assert_eq!(book.place(*id).kind(), LocationKind::Section);
            assert_eq!(book.place(*id).part_of(), ground);
            tiles.extend(book.place(*id).tiles().cells());
        }
        tiles.sort_unstable();
        let mut all: Vec<Cell> = ground.cells().collect();
        all.sort_unstable();
        assert_eq!(tiles, all, "the three are the street, each tile once");
        let bands = lattice().sidewalk_bands(ground, !street.runs_up);
        for (at, id) in sidewalks.iter().enumerate() {
            let place = book.place(*id);
            assert_eq!(place.kind(), LocationKind::Sidewalk);
            assert!(bands[at % 2].encloses(place.tiles()));
            for (section, its) in sections.iter().enumerate() {
                assert_eq!(
                    place.shares_a_section_with(book.place(*its)),
                    section == at / 2
                );
            }
        }
    }
    // Such a walk lays its streets on the route and no ground beside them.
    assert_eq!(book.all().len(), 18);
    assert!(book.all().iter().all(|id| book.place(*id).view() == ON));
    // Who may still be filled is asked sidewalks first, street by street.
    let open: Vec<u32> = book.open().iter().map(|id| id.0).collect();
    assert_eq!(open[..12], [3, 4, 5, 6, 7, 8, 0, 1, 2, 12, 13, 14]);
}

#[test]
fn a_walk_with_routes_lays_out_the_city_and_one_without_its_own_streets() {
    let draft = drawn();
    let street = key(3, 1, false);
    let walk = DayWalk::Escape(Box::new(EscapeWalk {
        streets: vec![street],
        tiles: OrderedSet::new(),
        street_tiles: OrderedSet::new(),
        end_tiles: OrderedSet::new(),
        starts_in: None,
        start: base::Vec2::ZERO,
        ends: Vec::new(),
        corridor: None,
    }));
    let book = Book::of(draft.so_far(), &walk);
    assert_eq!((book.all().len(), sections(&book, street).len()), (9, 3));
}

#[test]
fn each_street_is_in_the_view_the_routes_give_it_and_a_closed_or_held_one_offers_nothing() {
    let mut draft = drawn();
    let absent = key(5, 5, false);
    draft.mark_street_absent(absent);
    let corridor = corridor(&draft);
    let (held, shut) = (key(2, 1, false), key(6, 6, true));
    let mut today = Today::new(draft.laid());
    today.hold_segment(held, HeldFor::Seal);
    let closure = RoadClosure::of_a_street(ClosureKind::Crane, segment(shut));
    today.close_streets(draft.laid(), &[closure], &[]);
    let city = CityNow {
        map: draft.laid(),
        today: &today,
    };
    let mut book = Book::lay_out(city, &corridor);
    let in_view = |book: &Book, view, street| {
        let its = sections(book, street);
        let all = book.sections_in(view);
        all.iter().filter(|id| its.contains(id)).count()
    };
    let views = |book: &Book, street| [ON, BESIDE, OFF].map(|view| in_view(book, view, street));
    assert_eq!(views(&book, key(1, 1, false)), [3, 0, 0]);
    assert_eq!(views(&book, key(1, 1, true)), [0, 3, 0]);
    assert_eq!(views(&book, key(7, 7, false)), [0, 0, 3]);
    assert_eq!(views(&book, held), [0, 0, 0]);
    assert!(sections(&book, absent).is_empty());
    let left = in_view(&book, OFF, shut);
    let is_closed = |id: &LocationId| {
        let place = book.place(*id);
        place.tiles().cells().any(|tile| today.is_closed(tile))
    };
    let closed = sections(&book, shut)
        .iter()
        .filter(|id| is_closed(id))
        .count();
    assert!(
        closed > 0 && left == 3 - closed,
        "{closed} closed, {left} left"
    );
    // A section taken is offered no more; the two beside it are.
    let middle = sections(&book, key(1, 1, true))[1];
    book.assign(middle, PlanId(4));
    assert_eq!(views(&book, key(1, 1, true)), [0, 2, 0]);
    assert!(!book.sections_in(BESIDE).contains(&middle));
}

#[test]
fn the_ground_beyond_the_streets_has_places_of_its_own() {
    let mut draft = drawn();
    // A box all of whose streets are gone is the ground of what took them.
    for street in [
        key(7, 7, false),
        key(7, 7, true),
        key(6, 7, false),
        key(7, 6, true),
    ] {
        draft.mark_street_absent(street);
    }
    let corridor = corridor(&draft);
    let mut book = Book::lay_out(draft.so_far(), &corridor);
    let thirds = places_of(&book, LocationKind::Alley);
    let at = alley().position;
    let of = |from: i32, length: i32| CellRect::at(at + Cell::new(0, from), Cell::new(2, length));
    let tiles: Vec<CellRect> = thirds.iter().map(Location::tiles).collect();
    assert_eq!(tiles, [of(0, 3), of(3, 4), of(7, 3)]);
    assert!(
        thirds
            .iter()
            .all(|third| third.part_of() == alley() && third.view() == OFF)
    );
    // An open lot's cells are the city's own grid of four, and each knows its lot.
    let cells = places_of(&book, LocationKind::Open);
    let side = Cell::new(4, 4);
    for cell in &cells {
        assert_eq!(cell.tiles().size, side);
        assert!(cell.tiles().position.x % 4 == 0 && cell.tiles().position.y % 4 == 0);
        assert!(cell.tiles().intersects(square()));
        assert_eq!(cell.part_of(), square());
    }
    for tile in square().cells() {
        assert_eq!(
            cells
                .iter()
                .filter(|cell| cell.tiles().has_cell(tile))
                .count(),
            1
        );
    }
    let order: Vec<(i32, i32)> = cells
        .iter()
        .map(|cell| (cell.tiles().position.y, cell.tiles().position.x))
        .collect();
    assert!(order.is_sorted(), "row by row");
    let view_at = |tile| {
        let cell = cells.iter().find(|cell| cell.tiles().has_cell(tile));
        cell.expect("a cell").view()
    };
    assert_eq!(view_at(square().position), ON);
    assert_eq!(view_at(square().end() - Cell::new(1, 1)), BESIDE);
    // One box for each junction a street comes to, the last streets' far ends too, row by row.
    let boxes: Vec<CellRect> = places_of(&book, LocationKind::Junction)
        .iter()
        .map(Location::tiles)
        .collect();
    let mut wanted = Vec::new();
    let last = lattice().junction_at(draft.so_far().size_in_tiles() - Cell::new(1, 1));
    for y in 0..=last.y {
        for x in 0..=last.x {
            if (x, y) != (7, 7) {
                wanted.push(lattice().box_rect(Cell::new(x, y)));
            }
        }
    }
    assert_eq!(boxes, wanted);
    // A place of this ground is held by itself.
    let third = book.holding(at, TileType::Alley).expect("an alley's third");
    book.assign(third, PlanId(3));
    assert_eq!(book.held_by(third), Some(PlanId(3)));
    assert!(!book.open().contains(&third));
    assert_eq!(book.open().len(), book.all().len() - 1);
}

#[test]
fn a_park_has_places_and_one_on_a_closed_street_offers_nothing() {
    let mut draft = drawn();
    let block = lattice().block_rect(Cell::new(5, 4));
    let park = CellRect::at(block.position, Cell::new(8, 8));
    draft.fill_rect(park, TileType::Park);
    let corridor = corridor(&draft);
    let book = Book::lay_out(draft.so_far(), &corridor);
    let cells = places_of(&book, LocationKind::Open);
    let of_the_park = cells.iter().filter(|cell| cell.part_of() == park);
    assert!(of_the_park.count() >= 4);
    assert!(cells.iter().any(|cell| cell.part_of() == square()));
    // A cell of the square reaches over the street beside it, and that street closes.
    let mut today = Today::new(draft.laid());
    let beside = [key(2, 2, false), key(2, 2, true)];
    let closures = beside.map(|key| RoadClosure::of_a_street(ClosureKind::Crane, segment(key)));
    today.close_streets(draft.laid(), &closures, &[]);
    let city = CityNow {
        map: draft.laid(),
        today: &today,
    };
    let book = Book::lay_out(city, &corridor);
    let cells = places_of(&book, LocationKind::Open);
    let is_closed = |cell: &Location| cell.tiles().cells().any(|tile| today.is_closed(tile));
    assert!(cells.iter().any(is_closed), "a cell lies on closed ground");
    for cell in &cells {
        assert_eq!(cell.is_available(), !is_closed(cell), "{:?}", cell.tiles());
    }
}

#[test]
fn a_tile_names_the_place_of_its_ground() {
    let draft = drawn();
    let book = Book::lay_out(draft.so_far(), &corridor(&draft));
    let street = segment(key(1, 1, false)).tile_rect();
    let sidewalk = street.position;
    let held = |tile, kind| book.holding(tile, kind).map(|id| book.place(id).clone());
    let place = held(sidewalk, TileType::Sidewalk).expect("a sidewalk");
    assert_eq!(place.kind(), LocationKind::Sidewalk);
    assert!(place.tiles().has_cell(sidewalk));
    let road = street.center();
    let place = held(road, TileType::Road).expect("a road");
    assert_eq!(place.kind(), LocationKind::Section);
    assert!(place.run().intersects(lattice().box_rect(Cell::new(1, 1))));
    let cell = held(square().position, TileType::Square).expect("a cell");
    assert_eq!(cell.kind(), LocationKind::Open);
    assert!(
        held(square().position, TileType::Road).is_none(),
        "of that kind"
    );
    let inside = lattice().block_rect(Cell::new(6, 6)).position + Cell::new(3, 3);
    assert!(held(inside, TileType::Sidewalk).is_none());
}

fn one_street() -> Book {
    Book::along(drawn().so_far(), &[key(1, 1, false)])
}

#[test]
fn a_section_takes_its_sidewalks_and_a_sidewalk_closes_its_section() {
    // Dawn's gift and a unit's draw take a section alike.
    let mut assigned = one_street();
    assigned.assign(LocationId(1), PlanId(7));
    let mut drawn = one_street();
    drawn.record(LocationId(1), Some(PlanId(7)));
    for book in [&assigned, &drawn] {
        for id in 0..9 {
            let is_its = [1, 5, 6].contains(&id);
            assert_eq!(
                book.held_by(LocationId(id)),
                is_its.then_some(PlanId(7)),
                "{id}"
            );
            assert_eq!(book.place(LocationId(id)).is_open(), !is_its);
        }
    }
    assert!(drawn.place(LocationId(1)).is_drawn());
    let mut closed = one_street();
    closed.assign(LocationId(3), PlanId(2));
    for (id, is_open) in [(0, false), (1, true), (2, true), (3, false), (4, true)] {
        assert_eq!(closed.place(LocationId(id)).is_open(), is_open, "{id}");
    }
    assert!(!closed.place(LocationId(0)).is_taken());
    // What a unit draws on a sidewalk takes that place alone.
    let mut small = one_street();
    small.record(LocationId(3), Some(PlanId(2)));
    assert!(small.place(LocationId(0)).is_open() && small.place(LocationId(4)).is_open());
    assert_eq!(small.held_by(LocationId(3)), Some(PlanId(2)));
    // A section already held stays held as its sidewalk is taken.
    let mut both = one_street();
    both.assign(LocationId(0), PlanId(1));
    both.assign(LocationId(3), PlanId(2));
    assert_eq!(both.held_by(LocationId(0)), Some(PlanId(1)));
    assert!(!both.place(LocationId(0)).is_drawn());
}

#[test]
fn only_the_plan_that_holds_a_place_gives_it_back_and_a_draw_is_no_write() {
    let mut book = one_street();
    let place = LocationId(3);
    book.take_for_her_walk(place, PlanId(1));
    assert_eq!(book.place(place).beat(), Some(PlanId(1)));
    book.give_back(place, PlanId(9));
    assert_eq!(book.held_by(place), Some(PlanId(1)));
    book.give_back(place, PlanId(1));
    assert!(book.place(place).is_open());
    assert_eq!(book.held_by(place), None);
    assert_eq!(book.standing_writes(), 3);
    book.assign(place, PlanId(2));
    assert_eq!(book.standing_writes(), 4);
    book.record(LocationId(5), Some(PlanId(4)));
    book.record(LocationId(6), None);
    assert_eq!(book.standing_writes(), 4);
    assert_eq!(book.held_by(LocationId(6)), None);
    assert!(book.get(LocationId(9)).is_none() && book.held_by(LocationId(9)).is_none());
}

/// Two parks a tile apart share a cell of the grid of four: the cell is a part of the one met first, row by row.
#[test]
fn a_cell_over_two_lots_is_a_part_of_the_lot_of_its_first_tile() {
    let mut draft = drawn();
    let block = lattice().block_rect(Cell::new(5, 4)).position;
    let at = Cell::new((block.x + 3) / 4 * 4, (block.y + 3) / 4 * 4);
    let first = CellRect::at(at, Cell::new(1, 4));
    let second = CellRect::at(at + Cell::new(2, 0), Cell::new(1, 4));
    draft.fill_rect(first, TileType::Park);
    draft.fill_rect(second, TileType::Park);
    let book = Book::lay_out(draft.so_far(), &corridor(&draft));
    let cells = places_of(&book, LocationKind::Open);
    let over_both = cells.iter().find(|cell| cell.tiles().position == at);
    assert_eq!(over_both.expect("a cell there").part_of(), first);
}

/// A body of the region wall holds a place as dawn's gift does, but no plan of the day's list is it.
#[test]
fn a_wall_takes_a_place_as_dawn_does_and_no_plan_holds_it() {
    let mut book = one_street();
    book.hold_for_the_wall(LocationId(1));
    for id in 0..9 {
        let is_its = [1, 5, 6].contains(&id);
        let place = book.place(LocationId(id));
        assert_eq!(
            (place.is_the_walls(), place.is_taken()),
            (is_its, is_its),
            "{id}"
        );
        assert_eq!(place.is_open(), !is_its, "{id}");
        assert_eq!(book.held_by(LocationId(id)), None);
    }
    assert_eq!(book.standing_writes(), 1);
    assert!(!book.open().contains(&LocationId(5)));
    assert_eq!(book.sections_in(ON), [LocationId(0), LocationId(2)]);
    // On a sidewalk it closes the section to a draw, and leaves the other side open.
    let mut small = one_street();
    small.hold_for_the_wall(LocationId(3));
    assert!(small.place(LocationId(3)).is_the_walls());
    assert!(small.place(LocationId(0)).is_drawn() && !small.place(LocationId(0)).is_taken());
    assert!(small.place(LocationId(4)).is_open());
}

#[test]
fn every_street_of_the_city_is_laid_out_and_every_place_knows_its_middle() {
    let draft = drawn();
    let city = draft.so_far();
    let book = Book::lay_out(city, &corridor(&draft));
    for segment in city.map.street_segments() {
        assert_eq!(
            sections(&book, segment.key()).len(),
            3,
            "{:?}",
            segment.key()
        );
    }
    for id in book.all() {
        let place = book.place(id);
        let middle = city.tile_rect_to_world(place.tiles()).center();
        assert_eq!(place.center(), middle, "{:?}", place.tiles());
    }
    // The thirds of the alley are three places: none lies over another.
    let thirds = places_of(&book, LocationKind::Alley);
    for (one, other) in [(0, 1), (0, 2), (1, 2)] {
        assert!(!thirds[one].shares_a_section_with(&thirds[other]));
    }
}

/// The ground of a park is one lot however it has to be walked: left, right, up and down from its first tile.
#[test]
fn a_park_of_any_shape_is_one_lot() {
    let mut draft = drawn();
    let at = lattice().block_rect(Cell::new(5, 4)).position + Cell::new(1, 1);
    let shape = [(1, 0), (3, 0), (0, 1), (1, 1), (2, 1), (3, 1)];
    for (x, y) in shape {
        let tile = CellRect::at(at + Cell::new(x, y), Cell::new(1, 1));
        draft.fill_rect(tile, TileType::Park);
    }
    let found = lots(draft.so_far(), &[TileType::Park]);
    let tiles: Vec<usize> = found.values().map(Vec::len).collect();
    assert_eq!(tiles, [shape.len()]);
}
