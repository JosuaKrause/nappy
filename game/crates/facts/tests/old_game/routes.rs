//! A day's routes, the ground they grew on, a lesson day's walk and the bodies of a region's wall beside the old game's, to
//! the bit: the cities and the trees `game/recordings/facts/routes.gd` wrote, read here, and asked what it asked
//! (`routes_questions.gd`), in the same order.
//!
//! `OLD_GAME_ANSWERS` names another folder than the checked-in one.

mod files;
mod questions;

use crate::asking::{Answers, Asking, Inputs};
use base::{
    Cell, CellRect, CitySizes, Json, OrderedMap, OrderedSet, RunTrace, StreetLattice, tuning,
};
use facts::{
    CityMap, CityNow, CityState, Corridor, DawnWishes, Mover, ReachabilityGrid, RouteTree, Today,
    TutorialRoute, WorldMap,
};
use files::Folder;
use questions::City;
use rows::{DaySpec, EventCatalogue, day_spec::TutorialWalk};
use std::rc::Rc;

/// The days on which both walks are asked: `ASKED_OF_THE_WALKS` of the old game's side.
const ASKED_OF_THE_WALKS: [i64; 3] = [1, 2, 12];

/// The day the tree the city was made against stands under: `RouteTree.REFERENCE_DAY`.
const NO_DAY: i64 = 0;

#[test]
fn a_days_routes_answer_as_the_old_game_does() {
    let folder = Folder::of_the_old_game();
    let mut asking = Asking::of("routes");
    let mut trees = 0;
    for (seed, lattice) in folder.cities() {
        let map = folder.city(seed, &lattice);
        let found = folder.routes(seed);
        let mut lines = found.iter();
        let city = City::new(
            &map,
            EventCatalogue::new(
                &EventCatalogue::shipped_charger_timing(),
                &Rc::new(lattice.clone()),
            ),
        );
        let walks: Vec<Option<TutorialRoute>> = (0..2)
            .map(|_| lines.next().expect("a city's walks come first"))
            .map(|line| files::walk(line).map(|laid| TutorialRoute::laid(laid, &map)))
            .collect();
        let today = Today::new(&map);
        let now = CityNow {
            map: &map,
            today: &today,
        };
        asking.ask(&format!("a wall {seed} 0"), |i, o| city.wall(i, o, now));
        asking.ask(&format!("a wall in an alley {seed} 0"), |i, o| {
            city.alley_wall(i, o);
        });
        asking.ask(&format!("the rows made to stand {seed} 0"), |_, o| {
            city.sealed_rows(o);
        });
        for line in lines {
            let (day, routes) = files::day_of(line);
            let today = if day == NO_DAY {
                Today::new(&map)
            } else {
                dawn(&map, seed, day, &walks)
            };
            let now = CityNow {
                map: &map,
                today: &today,
            };
            if day == NO_DAY {
                the_grid_reaches_what_a_walk_does(now, seed);
            }
            ask_of_a_day(&mut asking, &city, now, (seed, day), routes, &walks);
            trees += 1;
        }
    }
    asking.finish();
    println!("{trees} trees");
}

fn ask_of_a_day(
    asking: &mut Asking,
    city: &City<'_>,
    now: CityNow<'_>,
    (seed, day): (i64, i64),
    routes: &Json,
    walks: &[Option<TutorialRoute>],
) {
    let mut ask = |name: &str, question: &mut dyn FnMut(&mut Inputs, &mut Answers)| {
        asking.ask(&format!("{name} {seed} {day}"), question);
    };
    let (grown, found) = files::routes(routes);
    let grid = Rc::new(ReachabilityGrid::build(now, Some(Mover::ground())));
    let her_grid = ReachabilityGrid::build(now, None);
    let corridor = Corridor::new(found.clone(), Rc::clone(&grid), now.map);
    let tree = RouteTree::grown(grown, Rc::clone(&grid), corridor, now.map);
    assert_eq!(tree.corridor().found(), &found);
    ask("the grid of the routes", &mut |_, o| {
        city.whole_grid(o, &grid)
    });
    ask("the grid she walks", &mut |_, o| {
        city.whole_grid(o, &her_grid)
    });
    ask("a flood", &mut |i, o| city.flood(i, o, &her_grid));
    ask("the tree", &mut |_, o| city.tree(o, &tree, &grid));
    ask("every tile of the tree", &mut |_, o| {
        city.tree_by_rows(o, &tree)
    });
    ask("the way ahead", &mut |i, o| city.ahead(i, o, &tree));
    ask("the corridor", &mut |_, o| {
        city.whole_corridor(o, tree.corridor())
    });
    ask("a view of ground", &mut |i, o| {
        city.view(i, o, tree.corridor())
    });
    if ASKED_OF_THE_WALKS.contains(&day) {
        for (walk, which) in walks.iter().zip(["first", "second"]) {
            let Some(walk) = walk else { continue };
            ask(&format!("the {which} walk"), &mut |_, o| {
                city.whole_walk(o, now, walk);
            });
            ask(&format!("a step of the {which} walk"), &mut |i, o| {
                city.walk(i, o, walk);
            });
        }
    }
}

/// The grid is the tile graph contracted, so that any tile it answers otherwise for than a walk from tile to tile does is a
/// fault of the contraction. Asked with nothing blocked and round the ground of twelve blocked squares.
fn the_grid_reaches_what_a_walk_does(now: CityNow<'_>, seed: i64) {
    let grid = ReachabilityGrid::build(now, None);
    let size = now.size_in_tiles();
    let from = now.grid().tile_at(now.map.doorstep_world_position());
    let mut i = Inputs::of(&format!("what a walk reaches {seed}"));
    let squares = (0..12).flat_map(|_| {
        let x = i.whole(0, i64::from(size.x) - 1) as i32;
        let at = Cell::new(x, i.whole(0, i64::from(size.y) - 1) as i32);
        CellRect::at(at, Cell::new(5, 5)).cells()
    });
    let squares: OrderedSet<Cell> = squares.filter(|tile| *tile != from).collect();
    for blocked in [OrderedSet::new(), squares] {
        let walked = now.walk_field(from, &blocked);
        let reached = grid.flood(&[from], &blocked);
        for (tile, steps) in CellRect::at(Cell::ZERO, size).cells().zip(&walked) {
            assert_eq!(grid.reaches(tile, &reached), *steps >= 0, "{seed} {tile:?}");
            assert_eq!(
                grid.node_at(tile) >= 0,
                now.passable(tile, Mover::lattice())
            );
        }
    }
}

/// The ground of `day`, with the calm areas used up and the park fenced that the old game's side chose.
fn dawn(map: &CityMap, seed: i64, day: i64, walks: &[Option<TutorialRoute>]) -> Today {
    let mut state = CityState::new();
    state.begin_day(map.plans_by_block(), day, &mut RunTrace::new());
    let act = tuning::act_for_day(day);
    let mut today = Today::new(map);
    let mut wishes = DawnWishes {
        act,
        day,
        ..DawnWishes::default()
    };
    today.repaint(map, &state, &wishes, &mut RunTrace::new());
    let mut i = Inputs::of(&format!("the dawn {seed} {day}"));
    let calm = today.calm_blocks_now().to_vec();
    let used = i.whole(0, 2);
    wishes.spent_calm = calm
        .iter()
        .copied()
        .filter(|_| i.whole(1, 3) <= used)
        .collect::<Vec<Cell>>();
    if !calm.is_empty() && i.whole(0, 3) == 0 {
        wishes.fenced = Some((i.one_of(&calm), act));
    }
    today.repaint(map, &state, &wishes, &mut RunTrace::new());
    // Which walk a day has is the old game's to choose before it grows the tree; asked here so that a walk whose park is
    // used up is told apart as it does.
    let walk = match DaySpec::for_day(day, tuning::DAY_LENGTH_SECONDS).tutorial_walk() {
        TutorialWalk::None => None,
        TutorialWalk::First => walks[0].as_ref(),
        TutorialWalk::Second => walks[1].as_ref(),
    };
    if let Some(walk) = walk {
        let used = wishes.spent_calm.contains(&walk.park_block());
        assert_eq!(walk.has_its_park_among(&wishes.spent_calm), used);
    }
    today
}

/// The sizes of the cities whose streets have tiles of another size than their blocks: `UNEVEN` of the old game's side.
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];

fn lattice_of(sizes: &str) -> StreetLattice {
    let asked: OrderedMap<String, String> = UNEVEN
        .iter()
        .filter(|_| sizes == "uneven")
        .map(|(name, said)| (name.to_string(), said.to_string()))
        .collect();
    StreetLattice::new(&CitySizes::read(&asked), None)
}
