//! Where the street trees stand, on cities drawn for the case: every block one purpose, one lattice, and only the
//! streets the case leaves in it. Carries the street trees of `test_blocks.gd`; the trees of whole cities are held to
//! the old game's in `fixtures/tests.rs`.

use super::*;
use crate::fixtures::tests::{recorded, sizes};
use base::{CitySizes, OrderedMap, StreetSizes};
use facts::map::city_draft::{AuthoredScene, CityDraft};
use facts::map::city_map::PrecinctSpan;
use facts::{BlockPlan, map::street_network::Segment};

fn game() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

/// Blocks of eight tiles, sidewalks of two, and a road of so many tiles across the screen and up it.
fn of_two_widths(road_across: i64, road_up: i64) -> StreetLattice {
    let game = CitySizes::of_the_game();
    let street = |road: i64| StreetSizes::new(64, road * 32, 2, road);
    let sizes = CitySizes::new(
        Cell::ONE * 8,
        Cell::ONE * 32,
        &street(road_up),
        &street(road_across),
        2,
        game.archways(),
        game.roof_reach(),
    );
    StreetLattice::new(&sizes, None)
}

/// A city every street of which a run may take but for what `purpose` says: every block that, and none laid.
fn drawn(purpose: BlockPurpose, lattice: &StreetLattice, seed: i64) -> CityDraft {
    let mut draft = CityDraft::new(lattice, lattice.ground_rule());
    draft.generated_from(seed);
    for y in 0..CITY_BLOCKS.y {
        for x in 0..CITY_BLOCKS.x {
            draft.plan_block(Cell::new(x, y), BlockPlan::of(purpose));
        }
    }
    draft
}

/// Takes every street out of the lattice but those `stays` names.
fn leave_only(draft: &mut CityDraft, stays: impl Fn(StreetId) -> bool) {
    let streets: Vec<StreetId> = draft
        .laid()
        .street_segments()
        .iter()
        .map(Segment::key)
        .collect();
    for key in streets {
        if !stays(key) {
            draft.mark_street_absent(key);
        }
    }
}

fn of_line(line: i32, runs_up: bool) -> impl Fn(StreetId) -> bool {
    move |key| {
        let index = if runs_up {
            key.junction.x
        } else {
            key.junction.y
        };
        key.runs_up == runs_up && index == line
    }
}

#[test]
fn a_handful_of_runs_of_three_to_five_streets_carries_every_tree() {
    let mut directions = BTreeSet::new();
    let mut lengths = BTreeSet::new();
    let mut most = 0;
    for seed in 4242..4254 {
        let draft = drawn(BlockPurpose::Residential, &game(), seed);
        let runs = runs(draft.so_far());
        assert!(!runs.is_empty() && runs.len() <= 6);
        most = most.max(runs.len());
        let mut lined = BTreeSet::new();
        for run in &runs {
            directions.insert(run.horizontal);
            lengths.insert(run.length);
            for key in run.keys() {
                assert!(lined.insert(key), "{key:?} is in two runs");
                assert!(draft.laid().street_network().by_key(key).is_some());
            }
        }
        let trees = planted(draft.so_far(), sizes());
        assert!(!trees.is_empty());
        assert!(trees.iter().all(|tree| lined.contains(&tree.street())));
    }
    assert_eq!(directions.len(), 2, "runs across the screen and up it");
    assert_eq!(lengths.into_iter().collect::<Vec<_>>(), [3, 4, 5]);
    assert_eq!(most, 6);
}

#[test]
fn a_run_is_taken_whole_on_the_streets_that_are_left_or_not_at_all() {
    let mut line = drawn(BlockPurpose::Residential, &game(), 4242);
    leave_only(&mut line, of_line(4, false));
    let laid = runs(line.so_far());
    assert!(!laid.is_empty());
    assert!(laid.iter().all(|run| run.horizontal && run.index == 4));

    let mut two_streets = drawn(BlockPurpose::Residential, &game(), 4242);
    leave_only(&mut two_streets, |key| {
        of_line(4, false)(key) && [3, 4].contains(&key.junction.x)
    });
    assert!(runs(two_streets.so_far()).is_empty(), "two are too few");
    assert!(planted(two_streets.so_far(), sizes()).is_empty());
}

#[test]
fn trees_stand_before_housing_and_shops_and_never_between_two_calm_blocks() {
    let calm = drawn(BlockPurpose::Park, &game(), 4242);
    assert!(runs(calm.so_far()).is_empty());
    for purpose in [BlockPurpose::Residential, BlockPurpose::Commercial] {
        let mut half = drawn(purpose, &game(), 4242);
        for y in 0..CITY_BLOCKS.y {
            for x in (0..CITY_BLOCKS.x).step_by(2) {
                half.plan_block(Cell::new(x, y), BlockPlan::of(BlockPurpose::Forest));
            }
        }
        let laid = runs(half.so_far());
        assert!(!laid.is_empty(), "housing on one side is enough");
        // A street running across lies between two blocks of one column.
        let across = laid.iter().filter(|run| run.horizontal);
        for key in across.flat_map(|run| run.keys().collect::<Vec<_>>()) {
            assert!(
                key.junction.x % 2 == 1,
                "{key:?} has a forest on both sides"
            );
        }
    }
}

#[test]
fn no_run_goes_down_the_main_road() {
    let mut only_it = drawn(BlockPurpose::Residential, &game(), 4242);
    only_it.lay_main_road(5);
    leave_only(&mut only_it, of_line(5, true));
    assert!(runs(only_it.so_far()).is_empty());

    let mut beside = drawn(BlockPurpose::Residential, &game(), 4242);
    beside.lay_main_road(5);
    leave_only(&mut beside, |key| {
        key.runs_up && (4..=6).contains(&key.junction.x)
    });
    let laid = runs(beside.so_far());
    assert!(!laid.is_empty() && laid.iter().all(|run| run.index != 5));
}

/// A street is asked what it is in its own block, also where the streets of the two directions differ in width.
#[test]
fn a_run_stays_off_the_blocks_of_a_precinct() {
    let mut lined = BTreeSet::new();
    for seed in 4242..4254 {
        let mut draft = drawn(BlockPurpose::Residential, &of_two_widths(2, 3), seed);
        draft.add_precinct(PrecinctSpan {
            runs_up: true,
            corridor: 3,
            from_block: 6,
            to_block: 7,
        });
        leave_only(&mut draft, of_line(3, true));
        for run in runs(draft.so_far()) {
            lined.extend(run.keys().map(|key| key.junction.y));
        }
    }
    assert_eq!(
        lined.into_iter().collect::<Vec<_>>(),
        [0, 1, 2, 3, 4, 5, 8, 9, 10]
    );
}

/// The nearest two pits of one curb of one line, in px, of twelve cities.
fn nearest_pits(lattice: &StreetLattice, horizontal: bool) -> f64 {
    let mut nearest = f64::INFINITY;
    for seed in 4242..4254 {
        let draft = drawn(BlockPurpose::Residential, lattice, seed);
        let mut pits: Vec<(i32, f64)> = planted(draft.so_far(), sizes())
            .iter()
            .filter(|tree| tree.street().runs_up != horizontal)
            .map(|tree| {
                if horizontal {
                    (tree.tile().y, tree.place().x())
                } else {
                    (tree.tile().x, tree.place().y())
                }
            })
            .collect();
        pits.sort_by(|a, b| a.partial_cmp(b).expect("places are numbers"));
        for pair in pits.windows(2).filter(|pair| pair[0].0 == pair[1].0) {
            nearest = nearest.min(pair[1].1 - pair[0].1);
        }
    }
    nearest
}

/// Two lot-lengths of the run's own direction: with streets seven tiles wide up the screen and six across it, a run
/// across passes fifteen tiles a block and one up fourteen.
#[test]
fn two_pits_of_a_curb_are_two_lot_lengths_of_their_own_direction_apart() {
    let lattice = of_two_widths(2, 3);
    assert_eq!(nearest_pits(&lattice, true), 960.0);
    assert_eq!(nearest_pits(&lattice, false), 896.0);
}

/// So the last pit of one run and the first of the next keep two lot-lengths: whole blocks of it, three where a
/// lot-length is one block with the street that crosses there. A run that took the other direction's would keep two or
/// four, and so would one that counted tiles of 48 px as 32.
#[test]
fn two_runs_on_one_line_are_three_blocks_apart_or_more() {
    let wide: OrderedMap<String, String> = [("block", "14x10"), ("tile", "48x32")]
        .map(|(name, said)| (name.to_owned(), said.to_owned()))
        .into_iter()
        .collect();
    let wide = StreetLattice::new(&CitySizes::read(&wide), None);
    for (lattice, runs_up) in [
        (of_two_widths(2, 8), false),
        (of_two_widths(2, 8), true),
        (wide, false),
    ] {
        let mut nearest = i64::MAX;
        for seed in 4242..4266 {
            let mut draft = drawn(BlockPurpose::Residential, &lattice, seed);
            leave_only(&mut draft, of_line(4, runs_up));
            let laid = runs(draft.so_far());
            for run in &laid {
                for next in laid.iter().filter(|next| next.first > run.first) {
                    nearest = nearest.min(next.first - (run.first + run.length - 1));
                }
            }
        }
        assert_eq!(nearest, 3, "runs up: {runs_up}");
    }
}

/// On tiles 1 and 5 of a street up the screen that is seven wide and starts every fifteen, and on rows 1 and 4 of one
/// across that is six wide and starts every fourteen; along it a tile or more from either mouth.
#[test]
fn a_pit_is_on_the_tile_against_the_curb_and_off_the_mouths() {
    let lattice = of_two_widths(2, 3);
    let mut up = BTreeSet::new();
    let mut across = BTreeSet::new();
    let mut along = BTreeSet::new();
    for seed in 4242..4254 {
        let draft = drawn(BlockPurpose::Residential, &lattice, seed);
        for tree in planted(draft.so_far(), sizes()) {
            let street = tree.street();
            let tile = tree.tile();
            let at = Cell::new(
                tile.x - 15 * street.junction.x,
                tile.y - 14 * street.junction.y,
            );
            if street.runs_up {
                up.insert(at.x);
                along.insert(at.y - 6);
            } else {
                across.insert(at.y);
                along.insert(at.x - 7);
            }
            let middle = Vec2::new(f64::from(tile.x) + 0.5, f64::from(tile.y) + 0.5) * 32.0;
            assert_eq!(tree.place(), middle);
        }
    }
    assert_eq!(up.into_iter().collect::<Vec<_>>(), [1, 5]);
    assert_eq!(across.into_iter().collect::<Vec<_>>(), [1, 4]);
    let along: Vec<i32> = along.into_iter().collect();
    assert_eq!(along, [1, 2, 3, 4, 5, 6], "every tile but the mouths' two");
}

/// What shuts a side street on her first walks needs room on that sidewalk, so a tree stands there at an end alone; and
/// none stands on the tiles round her own door.
#[test]
fn her_first_walks_and_her_door_keep_their_sidewalks() {
    let mut beside = 0;
    for (seed, uneven) in [(4242, false), (4245, false), (4247, true)] {
        let (map, draft) = recorded(seed, uneven);
        let marked = map
            .tutorial_ground()
            .expect("a city has her first walks")
            .marked_streets();
        let home = map.home_tile_rect();
        let door = Cell::new(home.position.x, home.end().y);
        for tree in planted(draft.so_far(), sizes()) {
            let off = tree.tile() - door;
            assert!(off.x.abs().max(off.y.abs()) > 1, "beside the door");
            let street = tree.street();
            if street.runs_up || !marked.contains(&street) {
                continue;
            }
            beside += 1;
            let segment = map.street_network().by_key(street).expect("a street");
            let tiles = segment.tile_rect();
            let from_the_end =
                (tree.tile().x - tiles.position.x).min(tiles.end().x - 1 - tree.tile().x);
            assert!(from_the_end <= 1, "{:?}", tree.tile());
        }
    }
    assert!(beside > 0, "some such street has trees");
}

/// A scene that painted its own ground has the trees it lists and no lamp or light; one that did not moves those it names
/// from tile to tile, each still a tree of its street.
#[test]
fn a_scene_lists_its_own_trees_or_moves_the_citys() {
    let (_, mut draft) = recorded(4242, false);
    let of_the_city = planted(draft.so_far(), sizes());
    let moved = of_the_city[2].tile();
    let to = moved + Cell::new(3, 0);
    let mut one_moved = draft.clone();
    one_moved.lay_a_scene(AuthoredScene {
        tree_moves: [(moved, to)].into_iter().collect(),
        ..AuthoredScene::default()
    });
    let after = planted(one_moved.so_far(), sizes());
    let tiles = |trees: &[Fixture]| trees.iter().map(Fixture::tile).collect::<Vec<_>>();
    let mut wanted = tiles(&of_the_city);
    wanted[2] = to;
    assert_eq!(tiles(&after), wanted);
    assert_eq!(after[2].street(), of_the_city[2].street());
    assert_eq!(after[2].place(), draft.laid().grid().middle_of(to));

    let listed = [of_the_city[1].tile(), of_the_city[0].tile()];
    draft.lay_a_scene(AuthoredScene {
        dawn_tiles: draft.tiles_snapshot(),
        trees: listed.to_vec(),
        ..AuthoredScene::default()
    });
    let all = crate::fixtures::tests::laid_anew(&draft, &base::OrderedSet::new());
    assert_eq!(all.of_kind(Kind::StreetTree).len(), 2);
    for kind in [Kind::StreetLamp, Kind::TrafficLight, Kind::WalkLight] {
        assert!(
            all.of_kind(kind).is_empty(),
            "no {kind:?} but the scene's own"
        );
    }
    assert_eq!(tiles(&planted(draft.so_far(), sizes())), listed);
}

/// At the first tile where a pit may stand more than half of the sides begin.
#[test]
fn a_run_begins_on_its_first_tile_a_little_more_often_than_not() {
    let (mut first, mut all) = (0, 0);
    for seed in 4242..4302 {
        let draft = drawn(BlockPurpose::Residential, &game(), seed);
        let lattice = draft.laid().lattice().clone();
        let trees = planted(draft.so_far(), sizes());
        for run in runs(draft.so_far()) {
            all += lattice.streets(!run.horizontal).curb_lanes().len();
            let begins = lattice.cross_streets(!run.horizontal).end_of(run.first) + 1;
            let key = run.key(run.first);
            first += trees
                .iter()
                .filter(|tree| tree.street() == key)
                .filter(|tree| {
                    let along = if run.horizontal {
                        tree.tile().x
                    } else {
                        tree.tile().y
                    };
                    i64::from(along) == begins
                })
                .count();
        }
    }
    let share = first as f64 / all as f64;
    assert!((share - 0.55).abs() < 0.07, "{share}");
}

/// Her door is moved to where a tree would stand: none does, there or on the tiles round it.
#[test]
fn no_tree_stands_round_her_door() {
    let lattice = game();
    let bare = drawn(BlockPurpose::Residential, &lattice, 4242);
    let trees = planted(bare.so_far(), sizes());
    let mut kept = 0;
    for tree in trees.iter().filter(|tree| !tree.street().runs_up) {
        let mut with_her = drawn(BlockPurpose::Residential, &lattice, 4242);
        with_her.lay_home(base::CellRect::new(
            tree.tile().x + 1,
            tree.tile().y - 3,
            2,
            2,
        ));
        let now = planted(with_her.so_far(), sizes());
        for other in &now {
            let off = other.tile() - (tree.tile() + Cell::new(1, -1));
            assert!(off.x.abs().max(off.y.abs()) > 1, "{:?}", other.tile());
        }
        kept += 1;
    }
    assert!(kept > 0);
}
