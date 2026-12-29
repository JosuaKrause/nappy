//! Who is stopped by what, and the record of what stands on a day's ground: the layers, the movers built of them, and
//! bodies counted in and out.

use super::*;
use base::CitySizes;

fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

fn cells(tiles: &[(i32, i32)]) -> Vec<Cell> {
    tiles.iter().map(|&(x, y)| Cell::new(x, y)).collect()
}

fn found(layer: &BlockedLayer, layers: i64) -> Vec<Cell> {
    layer.tiles_of(layers).iter().copied().collect()
}

/// Every layer is a bit of its own, since a mover is asked by each.
#[test]
fn the_layers_are_the_bits_of_the_old_game() {
    let layers = [
        Mover::GROUND,
        Mover::POSTS,
        Mover::CLOSED,
        Mover::SOFT_SEALS,
        Mover::BODIES,
        Mover::STREETS,
        Mover::LANES_UP,
        Mover::LANES_ACROSS,
        Mover::WALKER_GROUND,
        Mover::BODIES_THAT_STAY,
    ];
    assert_eq!(layers, [1, 2, 4, 8, 16, 32, 64, 128, 256, 512]);
    let today = Mover::CLOSED | Mover::SOFT_SEALS | Mover::BODIES;
    assert_eq!(Mover::TODAY, today);
    assert_eq!(
        Mover::ON_RECORD,
        today
            | Mover::LANES_UP
            | Mover::LANES_ACROSS
            | Mover::WALKER_GROUND
            | Mover::BODIES_THAT_STAY
    );
    assert_eq!(
        Mover::LEFT_FROM_INSIDE,
        today | Mover::WALKER_GROUND | Mover::BODIES_THAT_STAY
    );
}

#[test]
fn each_kind_of_mover_is_stopped_by_its_own_layers() {
    let built = Mover::GROUND | Mover::POSTS;
    let foot = built | Mover::TODAY;
    let put_down = built | Mover::CLOSED | Mover::SOFT_SEALS | Mover::BODIES_THAT_STAY;
    let car = built | Mover::CLOSED | Mover::BODIES | Mover::STREETS;
    assert_eq!(Mover::lattice().layers_blocked(), built);
    assert_eq!(Mover::ground().layers_blocked(), Mover::GROUND);
    assert_eq!(Mover::on_foot(0.0).layers_blocked(), foot);
    assert_eq!(Mover::put_down().layers_blocked(), put_down);
    assert_eq!(Mover::vehicle(0.0).layers_blocked(), car);
    assert_eq!(
        Mover::in_a_lane(true, built).layers_blocked(),
        built | Mover::LANES_UP
    );
    assert_eq!(
        Mover::in_a_lane(false, 0).layers_blocked(),
        Mover::LANES_ACROSS
    );
    assert!(Mover::vehicle(0.0).is_blocked_by(Mover::STREETS));
    assert!(!Mover::on_foot(0.0).is_blocked_by(Mover::STREETS));
    assert_eq!(Mover::new(built, 3.5).body_reach(), 3.5);
    assert_eq!(Mover::of(built).body_reach(), 0.0);
    assert_eq!(Mover::vehicle(9.0).body_reach(), 9.0);
}

/// A reach that is nothing but for its rounding is nothing.
#[test]
fn a_figure_with_as_good_as_no_reach_is_a_point() {
    assert_eq!(Mover::on_foot(0.000001).body_reach(), 0.0);
    assert_eq!(Mover::on_foot(-0.000001).body_reach(), 0.0);
    assert_eq!(Mover::on_foot(0.01).body_reach(), 0.01);
    assert_eq!(Mover::on_foot(12.0).body_reach(), 12.0);
}

#[test]
fn the_record_answers_each_layer_only_for_its_own_tiles() {
    let tile = Cell::new(3, 1);
    let mut layer = BlockedLayer::default();
    layer.lay_posts(&[tile]);
    assert!(layer.blocks(tile, Mover::POSTS));
    assert!(!layer.blocks(tile, !Mover::POSTS & Mover::ON_RECORD));
    assert!(!layer.blocks(Cell::new(1, 3), Mover::POSTS));
    layer.lay_posts(&[]);
    assert!(!layer.blocks(tile, Mover::POSTS));
    layer.replace_closed_tiles(cells(&[(3, 1)]).into_iter().collect());
    assert!(layer.blocks(tile, Mover::CLOSED));
    assert!(layer.todays_closed_tiles().has(&tile));
    layer.seal_soft_tile(Cell::new(4, 1));
    assert!(layer.blocks(Cell::new(4, 1), Mover::SOFT_SEALS));
    assert!(!layer.blocks(Cell::new(4, 1), Mover::CLOSED));
    layer.clear_soft_seals();
    assert!(layer.todays_soft_sealed_tiles().is_empty());
}

#[test]
fn a_body_is_counted_on_each_of_its_tiles_and_gives_them_back() {
    let lattice = lattice();
    let mut layer = BlockedLayer::default();
    let tiles = cells(&[(2, 2), (3, 2)]);
    let first = BodyOwner::Garbage(1);
    let second = BodyOwner::Garbage(2);
    let shut = ShutLanes::under(&lattice, &tiles);
    layer.obstruct(first, &tiles, Some(&shut), false);
    layer.obstruct(second, &tiles[..1], None, false);
    assert_eq!(layer.todays_body_tiles().get(&tiles[0]), Some(&2));
    assert!(layer.blocks(tiles[0], Mover::BODIES));
    assert!(layer.blocks(tiles[0], Mover::BODIES_THAT_STAY));
    assert!(layer.blocks(tiles[0], Mover::WALKER_GROUND));
    assert!(layer.blocks(tiles[0], Mover::LANES_UP));
    layer.release(first);
    assert!(layer.blocks(tiles[0], Mover::BODIES));
    assert!(!layer.blocks(tiles[1], Mover::BODIES));
    assert!(!layer.blocks(tiles[0], Mover::LANES_UP));
    layer.release(second);
    assert!(!layer.blocks(tiles[0], !0));
    assert!(layer.todays_body_tiles().is_empty());
}

/// A heap gives way to a figure put down on it, and nothing else of the record does.
#[test]
fn a_body_that_gives_way_is_not_among_those_that_stay() {
    let mut layer = BlockedLayer::default();
    let tiles = cells(&[(9, 9)]);
    let heap = BodyOwner::Garbage(1);
    layer.obstruct(heap, &tiles, None, true);
    assert!(layer.blocks(tiles[0], Mover::BODIES));
    assert!(!layer.blocks(tiles[0], Mover::BODIES_THAT_STAY));
    layer.obstruct(BodyOwner::Garbage(2), &tiles, None, false);
    layer.release(heap);
    assert!(layer.blocks(tiles[0], Mover::BODIES_THAT_STAY));
}

/// The version moves only when a tile enters or leaves a record, so a reader that built an answer knows whether it
/// still holds.
#[test]
fn the_version_moves_when_a_tile_enters_or_leaves_and_not_otherwise() {
    let mut layer = BlockedLayer::default();
    let tiles = cells(&[(9, 9)]);
    let (first, second) = (BodyOwner::Garbage(1), BodyOwner::Garbage(2));
    layer.obstruct(first, &tiles, None, false);
    let entered = layer.body_ground_changes();
    // Bodies, those that stay and the walkers' ground each took the tile in.
    assert_eq!(entered, 3);
    layer.obstruct(second, &tiles, None, false);
    assert_eq!(layer.body_ground_changes(), entered);
    layer.release(second);
    assert_eq!(layer.body_ground_changes(), entered);
    layer.release(BodyOwner::Garbage(7));
    assert_eq!(layer.body_ground_changes(), entered, "nobody has that one");
    layer.release(first);
    assert_eq!(layer.body_ground_changes(), entered + 3);
    layer.clear_bodies();
    assert_eq!(layer.body_ground_changes(), entered + 4);
}

/// Recording an owner again lets its old tiles go, and recording it on no tiles only lets them go.
#[test]
fn an_owner_recorded_again_leaves_no_tile_behind() {
    let mut layer = BlockedLayer::default();
    let owner = BodyOwner::Garbage(1);
    layer.obstruct(owner, &cells(&[(1, 1)]), None, false);
    layer.obstruct(owner, &cells(&[(2, 2)]), None, false);
    assert_eq!(found(&layer, Mover::BODIES), cells(&[(2, 2)]));
    let before = layer.body_ground_changes();
    layer.obstruct(owner, &[], None, false);
    assert!(layer.todays_body_tiles().is_empty());
    assert_eq!(layer.body_ground_changes(), before + 3);
}

/// What a flood reads: the record's tiles of the layers asked, the posts before the closed, the seals and the bodies.
#[test]
fn the_tiles_of_layers_come_layer_by_layer() {
    let mut layer = BlockedLayer::default();
    layer.lay_posts(&cells(&[(1, 0)]));
    layer.replace_closed_tiles(cells(&[(2, 0), (1, 0)]).into_iter().collect());
    layer.seal_soft_tile(Cell::new(3, 0));
    layer.obstruct(BodyOwner::Garbage(1), &cells(&[(4, 0)]), None, true);
    layer.obstruct(BodyOwner::Garbage(2), &cells(&[(5, 0)]), None, false);
    assert_eq!(
        found(&layer, Mover::ON_RECORD | Mover::POSTS),
        cells(&[(1, 0), (2, 0), (3, 0), (4, 0), (5, 0)])
    );
    assert_eq!(found(&layer, Mover::CLOSED), cells(&[(2, 0), (1, 0)]));
    assert_eq!(found(&layer, Mover::BODIES_THAT_STAY), cells(&[(5, 0)]));
    assert_eq!(found(&layer, Mover::GROUND), []);
}

#[test]
fn the_record_is_laid_into_a_grid_and_what_lies_outside_it_is_left_out() {
    let mut layer = BlockedLayer::default();
    layer.lay_posts(&cells(&[(1, 1), (-1, 0), (3, 0), (0, 2), (0, -1)]));
    layer.obstruct(BodyOwner::Garbage(1), &cells(&[(2, 1)]), None, false);
    let mut ground = vec![0; 6];
    layer.lay_out(&mut ground, 3, 2, Mover::POSTS, 7);
    assert_eq!(ground, [0, 0, 0, 0, 7, 0]);
    layer.lay_out(&mut ground, 3, 2, Mover::BODIES_THAT_STAY, 5);
    assert_eq!(ground, [0, 0, 0, 0, 7, 5]);
}

#[test]
fn a_new_day_lets_every_body_go() {
    let lattice = lattice();
    let mut layer = BlockedLayer::default();
    let tiles = cells(&[(2, 2), (3, 2)]);
    let shut = ShutLanes::under(&lattice, &tiles);
    assert!(!shut.up().is_empty() && !shut.across().is_empty());
    layer.obstruct(BodyOwner::Garbage(1), &tiles, Some(&shut), false);
    layer.obstruct(BodyOwner::Garbage(2), &tiles, Some(&shut), true);
    layer.clear_bodies();
    for tile in tiles.iter().chain(shut.up()).chain(shut.across()) {
        assert!(!layer.blocks(*tile, Mover::ON_RECORD), "{tile:?}");
    }
    assert!(layer.todays_body_tiles().is_empty());
    // And the same owner is recorded afresh.
    layer.obstruct(BodyOwner::Garbage(2), &tiles, None, false);
    assert!(layer.blocks(tiles[0], Mover::BODIES_THAT_STAY));
}

/// The answer by tile is what the records say: with bodies that share tiles and lanes, come, go, stand anew and give way,
/// posts, closed ground and seals laid and laid again, over ground on the map and off it.
#[test]
fn a_record_over_a_map_answers_as_its_records_do() {
    let lattice = lattice();
    let size = Cell::new(14, 11);
    let (mut by_tile, mut by_record) = (BlockedLayer::of_a_map(size), BlockedLayer::default());
    let mut draws = base::Random::new(3);
    let mut held = 0;
    for _ in 0..600 {
        let at = Cell::new(
            draws.randi_range(-2, 15) as i32,
            draws.randi_range(-2, 12) as i32,
        );
        let tiles: Vec<Cell> = CellRect::at(at, Cell::new(2, 2)).cells().collect();
        let owner = BodyOwner::Garbage(draws.randi_range(1, 6) as u32);
        let gives_way = draws.randf() < 0.3;
        let which = draws.randi_range(0, 12);
        for layer in [&mut by_tile, &mut by_record] {
            match which {
                0 => layer.lay_posts(&tiles),
                1 => layer.replace_closed_tiles(tiles.iter().copied().collect()),
                2 => layer.seal_soft_tile(at),
                3 => layer.clear_soft_seals(),
                4 => layer.clear_bodies(),
                5 | 6 => layer.release(owner),
                _ => {
                    let shut = ShutLanes::under(&lattice, &tiles);
                    layer.obstruct(owner, &tiles, Some(&shut), gives_way);
                }
            }
        }
        assert_eq!(
            by_tile.body_ground_changes(),
            by_record.body_ground_changes()
        );
        for tile in CellRect::new(-3, -3, size.x + 6, size.y + 6).cells() {
            for layer in (0..10).map(|bit| 1 << bit) {
                let is_held = by_record.blocks(tile, layer);
                assert_eq!(by_tile.blocks(tile, layer), is_held, "{tile:?} {layer}");
                held += usize::from(is_held);
            }
        }
    }
    assert!(held > 1000, "there was something to ask about");
}
