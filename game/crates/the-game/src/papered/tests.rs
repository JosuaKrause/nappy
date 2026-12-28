//! The walls of a whole city the old game made, since what this holds is that the houses, the dressing, the run and the
//! posters are handed each other: what a dawn pastes is `the-event-manager`'s suite, where a tag goes `city-dressing`'s.

use super::*;
use crate::tried::{read, table};
use crate::{Day, Made, run_of, words};
use ports::Dressing as _;

/// A morning of this run, with so many tasks done, and the notes it left.
fn a_morning(query: &str) -> (City, RunState, Day, RunTrace) {
    let made = Made::of(&table()).expect("the table is read");
    let config = words::run_config(query);
    let text = read("facts/tests/old_game/answers/city-4242.json");
    let mut city = City::of_a_file(&text, &config, &made).expect("the city is read");
    let mut run = run_of(city.map.city_seed(), &config);
    let mut trace = RunTrace::new();
    let day = Day::dawn(&mut city, &mut run, &config, &made, None, &mut trace);
    (city, run, day, trace)
}

/// The first go up on the fourth morning, and a run begun later has every morning's.
#[test]
fn sheets_hang_from_the_day_they_come_and_a_crew_has_walls_to_stand_before() {
    let sheets = |query| {
        let (city, run, ..) = a_morning(query);
        city.houses.sheet_ground(run.posters()).len()
    };
    assert_eq!(sheets("day=3"), 0);
    let first = sheets("day=4");
    assert!(first > 50, "{first}");
    assert!(sheets("day=9") > first);
    let (.., day, _) = a_morning("day=6");
    let (_, _, ground, _) = day.planned.parts.expect("nothing lives yet");
    assert!(ground.posters_go_up_at().len() > 100);
}

/// A tag stands where the run has its place and as many tasks are done as it takes, and a dawn hangs no first sheet before
/// every other place, whatever was done: half of the tags are seen on bare wall.
#[test]
fn the_runs_tags_stand_by_the_tasks_done_and_keep_their_walls_bare() {
    let tagged = |city: &City| -> Vec<Cell> {
        let all = city.papered.for_tags().iter().copied();
        all.filter(|tile| city.dressing.tag_at(*tile).is_some())
            .collect()
    };
    let (none, run, ..) = a_morning("day=13&tasks=0");
    let (some, _, _, mut trace) = a_morning("day=13&tasks=4");
    assert_eq!(tagged(&none), []);
    let stand = tagged(&some);
    assert!(stand.len() > 5, "{}", stand.len());
    let says = format!("{} tags of the resistance stand", stand.len());
    assert!(trace.take().iter().any(|note| note.text == says));
    let bare: Vec<&Cell> = stand
        .iter()
        .filter(|tile| none.dressing.keeps_bare(**tile))
        .collect();
    assert!(!bare.is_empty());
    for tile in bare {
        assert!(!run.posters().has_sheet(*tile), "{tile:?}");
    }
}

/// An alley's mouth is the chalk mark's.
#[test]
fn no_tag_is_sprayed_near_an_alley() {
    let (city, ..) = a_morning("day=4");
    let map = city.now();
    let near = |tile: &Cell, reach: i32| {
        let wall = *tile + Cell::UP;
        let mut round = (-reach..=reach)
            .flat_map(|down| (-reach..=reach).map(move |across| wall + Cell::new(across, down)));
        round.any(|at| map.tile_at(at) == TileType::Alley)
    };
    let all = city.papered.for_tags();
    assert!(all.len() > 100, "{}", all.len());
    assert!(!all.iter().any(|tile| near(tile, 3)));
    assert!(
        all.iter().any(|tile| near(tile, 4)),
        "no wall is let go that need not be"
    );
}

/// She could not get to a sheet behind a heap: a dawn hangs none where one comes to lean, and where one hangs all the same
/// the heaps give way to it.
#[test]
fn no_large_heap_lies_before_a_sheet() {
    let (mut city, mut run, day, _) = a_morning("day=14");
    let bare = city
        .dressing
        .before_a_large_heap(&Today::new(&city.map), &city.houses.doorways());
    let is_hung = |tile: &Cell| run.posters().has_sheet(*tile);
    let walls = city.papered.tiles();
    assert!(bare.iter().filter(|tile| walls.contains(tile)).count() > 20);
    assert!(!bare.iter().any(is_hung));
    // Were every wall pasted, the heaps would have to lie elsewhere.
    let laid = city.dressing.laid().to_vec();
    for tile in &walls {
        run.posters_mut().paste(*tile, 0, false, 1);
    }
    let made = Made::of(&table()).expect("the table is read");
    day.lay(&mut city, &run, &made, day.planned.plan.plans());
    assert_ne!(city.dressing.laid(), laid);
}
