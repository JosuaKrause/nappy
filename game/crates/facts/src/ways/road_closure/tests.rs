//! Where a crane may stand, what a closure says of itself, and the fence round a park.

use super::*;
use crate::map::today::drawn::{game_lattice, houses, streets};
use base::{Rect, StreetSide, StreetSizes, Vec2};

const AT: Cell = Cell::new(3, 4);

/// Houses all round, one lot covering them, and nothing standing.
fn city(lattice: &StreetLattice) -> CityDraft {
    let mut draft = houses(lattice);
    draft.add_building_lot(CellRect::at(Cell::ZERO, lattice.map_tiles()));
    draft
}

fn street(lattice: &StreetLattice, runs_across: bool) -> Segment {
    Segment::new(lattice, AT, runs_across)
}

/// Stands a street tree at `at`.
fn plant(draft: &mut CityDraft, lattice: &StreetLattice, at: Vec2) {
    let tree = Fixture::new(
        FixtureKind::StreetTree,
        at,
        lattice.grid().tile_at(at),
        street(lattice, true).key(),
        Vec2::ZERO,
    );
    draft.lay_fixtures(CityFixtures::new(&[tree], lattice.grid()));
}

#[test]
fn a_street_between_houses_takes_a_crane() {
    let lattice = game_lattice();
    let draft = city(&lattice);
    assert!(RoadClosure::takes_a_crane(
        draft.laid(),
        &street(&lattice, true)
    ));
    assert!(!RoadClosure::takes_a_crane(
        draft.laid(),
        &street(&lattice, false)
    ));
}

#[test]
fn a_pedestrian_street_takes_no_crane() {
    let lattice = game_lattice();
    let mut draft = city(&lattice);
    draft.add_precinct(PrecinctSpan {
        runs_up: false,
        corridor: i64::from(AT.y),
        from_block: i64::from(AT.x),
        to_block: i64::from(AT.x),
    });
    assert!(!RoadClosure::takes_a_crane(
        draft.laid(),
        &street(&lattice, true)
    ));
}

#[test]
fn a_way_in_anywhere_along_the_street_keeps_a_crane_away() {
    let lattice = game_lattice();
    let ground = street(&lattice, true).tile_rect();
    let mut draft = city(&lattice);
    for x in ground.position.x..ground.end().x {
        for y in [ground.position.y - 1, ground.end().y] {
            let tile = Cell::new(x, y);
            draft.set_tile(tile, TileType::Alley);
            assert!(
                !RoadClosure::takes_a_crane(draft.laid(), &street(&lattice, true)),
                "{tile:?}"
            );
            draft.set_tile(tile, TileType::Building);
        }
    }
}

#[test]
fn open_ground_deeper_under_the_arm_keeps_a_crane_away() {
    let lattice = game_lattice();
    let ground = street(&lattice, true).tile_rect();
    let mut draft = city(&lattice);
    draft.set_tile(
        Cell::new(ground.center().x, ground.position.y - 3),
        TileType::Alley,
    );
    assert!(!RoadClosure::takes_a_crane(
        draft.laid(),
        &street(&lattice, true)
    ));
}

#[test]
fn a_tree_on_its_ground_keeps_a_crane_away_and_one_beside_it_does_not() {
    let lattice = game_lattice();
    let segment = street(&lattice, true);
    let mut draft = city(&lattice);
    let middle = RoadClosure::of_a_street(ClosureKind::Crane, segment).cause_center(draft.laid());
    plant(&mut draft, &lattice, middle + Vec2::new(104.0, -96.0));
    assert!(!RoadClosure::takes_a_crane(draft.laid(), &segment));
    plant(&mut draft, &lattice, middle + Vec2::new(300.0, -96.0));
    assert!(RoadClosure::takes_a_crane(draft.laid(), &segment));
}

#[test]
fn a_fixtures_foot_on_its_ground_keeps_a_crane_away() {
    let lattice = game_lattice();
    let segment = street(&lattice, true);
    let mut draft = city(&lattice);
    let middle = RoadClosure::of_a_street(ClosureKind::Crane, segment).cause_center(draft.laid());
    let foot = Rect::at(middle + Vec2::new(100.0, -100.0), Vec2::new(8.0, 8.0));
    let side = StreetSide::new(&lattice, segment.key(), 0);
    let lamp = Fixture::on_a_side(FixtureKind::StreetLamp, foot, &side, Cell::RIGHT);
    draft.lay_fixtures(CityFixtures::new(&[lamp], lattice.grid()));
    assert!(!RoadClosure::takes_a_crane(draft.laid(), &segment));
}

#[test]
fn a_street_of_eight_tiles_is_too_short_for_a_crane() {
    let game = CitySizes::of_the_game();
    for (block, takes) in [(8_i64, false), (10, true)] {
        let sizes = CitySizes::new(
            Cell::new(block as i32, block as i32),
            Cell::new(32, 32),
            &StreetSizes::new(64, 64, 2, 2),
            &StreetSizes::new(64, 64, 2, 2),
            game.house_rows()
                .min((block - tuning::ALLEY_WIDTH_TILES) / 4 * 2),
            game.archways(),
            game.roof_reach(),
        );
        let lattice = StreetLattice::new(&sizes, None);
        let draft = city(&lattice);
        assert_eq!(
            RoadClosure::takes_a_crane(draft.laid(), &street(&lattice, true)),
            takes,
            "a street of {block} tiles"
        );
    }
}

#[test]
fn the_kinds_of_a_day_come_in_as_the_city_declines() {
    use ClosureKind::{Cordon, Crane, Crash, FallenTree, Roadworks, Rubble};
    assert_eq!(
        RoadClosure::kinds_on(1),
        [Roadworks, FallenTree, Crash, Crane]
    );
    assert_eq!(
        RoadClosure::kinds_on(4),
        [Roadworks, FallenTree, Crash, Cordon, Crane]
    );
    assert_eq!(
        RoadClosure::kinds_on(12),
        [Roadworks, FallenTree, Crash, Cordon, Rubble, Crane]
    );
}

#[test]
fn a_crane_takes_only_the_place_of_a_kind_act_one_names() {
    let takes: Vec<ClosureKind> = CLOSURE_KINDS
        .iter()
        .map(|row| row.kind)
        .filter(|&kind| RoadClosure::a_crane_may_take(kind))
        .collect();
    assert_eq!(takes, [ClosureKind::Roadworks, ClosureKind::Crash]);
}

#[test]
fn a_closure_says_its_kind_and_its_street() {
    let lattice = game_lattice();
    let closure = RoadClosure::of_a_street(ClosureKind::Crash, Segment::new(&lattice, AT, false));
    assert_eq!(closure.summary_words(), "accident v(3,4)");
    assert_eq!(closure.street_words(), "v(3,4)");
    assert!(closure.street_key().is_some_and(|key| key.runs_up));
    let across = RoadClosure::of_a_street(ClosureKind::Roadworks, street(&lattice, true));
    assert_eq!(across.summary_words(), "roadworks h(3,4)");
    assert!(!across.barrier_runs_across() && closure.barrier_runs_across());
}

/// The park of the block (3, 3), one whole lot of grass between four streets.
fn park() -> (CityDraft, Cell) {
    let lattice = game_lattice();
    let mut draft = streets(&lattice);
    let block = Cell::new(3, 3);
    let rect = lattice.block_rect(block);
    draft.fill_rect(rect, TileType::Park);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(rect);
    draft.carve_block(block, layout);
    (draft, block)
}

#[test]
fn a_park_is_fenced_on_its_four_sides_with_one_post_to_a_corner() {
    let (draft, block) = park();
    let map = draft.finish();
    let fence = ParkFence::fence(&map, block);
    assert_eq!(fence.len(), 4);
    let outward: Vec<Cell> = fence
        .iter()
        .filter_map(|closure| match closure.closed() {
            Closed::Park(fence) => Some(fence.outward()),
            Closed::Street(_) => None,
        })
        .collect();
    assert_eq!(outward, [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN]);
    let area = map.grid().rect_of(map.calm_area_rect(block));
    let posts: Vec<usize> = fence
        .iter()
        .map(|closure| closure.posts(&map).len())
        .collect();
    // The north and south runs own the four corners' posts.
    assert_eq!(posts, [0, 0, 2, 2]);
    let inset = tuning::CLOSURE_BARRIER_DEPTH * 0.5;
    let north = &fence[2];
    assert_eq!(north.kind(), ClosureKind::Park);
    assert!((north.barrier_width(&map) - (f64::from(area.size.x) - 2.0 * inset)).abs() < 1e-9);
    assert_eq!(
        north.mouth_centers(&map),
        [Vec2::new(area.center().x(), area.position.y() + inset)]
    );
    assert_eq!(north.cause_center(&map), area.center());
    assert_eq!(
        north.mouth_rects(),
        [north.tiles(&map), north.tiles(&map)]
            .map(|tiles| CellRect::at(tiles[0], Cell::new(tiles.len() as i32, 1)))
    );
    assert_eq!(north.street_key(), None);
    assert_eq!(north.summary_words(), "park closed h(3,3)");
    assert_eq!(fence[0].summary_words(), "park closed v(3,3)");
}

#[test]
fn a_court_is_fenced_at_its_archway_with_a_post_at_each_end() {
    let lattice = game_lattice();
    let mut draft = streets(&lattice);
    let block = Cell::new(3, 3);
    let rect = lattice.block_rect(block);
    let court = rect.grow(-3);
    let archway = CellRect::new(
        court.position.x + 1,
        court.end().y,
        2,
        rect.end().y - court.end().y,
    );
    draft.fill_rect(court, TileType::Courtyard);
    draft.fill_rect(archway, TileType::Alley);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(court);
    layout.carve_passage(archway);
    draft.carve_block(block, layout);
    let map = draft.finish();
    let fence = ParkFence::fence(&map, block);
    assert_eq!(fence.len(), 1);
    let run = &fence[0];
    assert_eq!(run.posts(&map).len(), 2);
    let Closed::Park(side) = run.closed() else {
        panic!("a fence shuts a park");
    };
    assert!(!side.start_turns_a_corner() && !side.end_turns_a_corner());
    let ends = side.rail_ends(&map);
    assert!(
        (f64::from(ends[1].x - ends[0].x) - (run.barrier_width(&map) - 2.0 * 4.6)).abs() < 1e-3
    );
}

#[test]
fn each_kind_has_its_name_its_first_day_its_share_and_who_offers_it() {
    use ClosureKind::{Cordon, Crane, Crash, FallenTree, Park, Roadworks, Rubble};
    let rows: Vec<(ClosureKind, &str, i64, f64, bool)> = CLOSURE_KINDS
        .iter()
        .map(|row| {
            (
                row.kind,
                RoadClosure::display_name(row.kind),
                row.first_day,
                row.weight,
                RoadClosure::offered_by_street(row.kind),
            )
        })
        .collect();
    assert_eq!(
        rows,
        [
            (Roadworks, "Roadworks", 1, 1.0, false),
            (FallenTree, "Fallen tree", 1, 0.6, true),
            (Crash, "Accident", 1, 0.8, false),
            (Cordon, "Cordoned off", 4, 1.4, false),
            (Rubble, "Collapsed", 12, 1.6, false),
            (Park, "Park closed", 1, 0.0, false),
            (Crane, "Crane", 1, 0.0, true),
        ]
    );
}

#[test]
fn a_cordon_is_first_drawn_on_day_four() {
    assert!(!RoadClosure::kinds_on(3).contains(&ClosureKind::Cordon));
    assert!(RoadClosure::kinds_on(4).contains(&ClosureKind::Cordon));
}

/// A crane's arm stands over seven tiles centered on the street's middle, so over the four columns before it and the
/// four after it.
#[test]
fn the_ground_under_a_cranes_arm_ends_four_tiles_either_side_of_the_middle() {
    let lattice = game_lattice();
    let ground = street(&lattice, true).tile_rect();
    let middle = ground.position.x + ground.size.x / 2;
    for (aside, takes) in [(-5, true), (-4, false), (3, false), (4, true)] {
        let mut draft = city(&lattice);
        draft.set_tile(
            Cell::new(middle + aside, ground.position.y - 3),
            TileType::Alley,
        );
        assert_eq!(
            RoadClosure::takes_a_crane(draft.laid(), &street(&lattice, true)),
            takes,
            "open ground {aside} tiles from the middle"
        );
    }
}

#[test]
fn a_street_along_the_north_edge_of_the_city_takes_no_crane() {
    let lattice = game_lattice();
    let segment = Segment::new(&lattice, Cell::new(3, 0), true);
    assert!(!RoadClosure::takes_a_crane(city(&lattice).laid(), &segment));
}

#[test]
fn ground_of_no_building_lot_under_the_arm_keeps_a_crane_away() {
    let lattice = game_lattice();
    let draft = houses(&lattice);
    assert!(!RoadClosure::takes_a_crane(
        draft.laid(),
        &street(&lattice, true)
    ));
}

#[test]
fn a_closure_covers_its_own_tiles_and_fits_only_a_window_that_holds_them_all() {
    let lattice = game_lattice();
    let segment = street(&lattice, true);
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, segment);
    let ground = segment.tile_rect();
    assert!(closure.covers_tile(ground.position));
    assert!(!closure.covers_tile(ground.position - Cell::ONE));
    assert!(!closure.covers_tile(ground.end()));
    assert!(closure.fits_within(ground));
    assert!(!closure.fits_within(CellRect::at(ground.position, ground.size - Cell::new(1, 0))));
}
