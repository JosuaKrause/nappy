//! Reads the old game's files: a city with the sizes it stands on, and its ground on a day.

use base::{Cell, CitySizes, Json, OrderedMap, RunTrace, StreetLattice, tuning};
use facts::{CityMap, CityState, DawnWishes, Today};
use std::path::Path;

pub fn parsed(folder: &Path, name: &str) -> Json {
    let text = text(folder, name);
    Json::parse(&text).unwrap_or_else(|why| panic!("{name}: {why:?}"))
}

pub fn text(folder: &Path, name: &str) -> String {
    let path = folder.join(name);
    std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
}

pub fn of<'a>(value: &'a Json, name: &str) -> &'a Json {
    value.get(name).unwrap_or_else(|| panic!("no {name}"))
}

pub fn whole(value: &Json) -> i64 {
    value.as_i64().expect("a whole number")
}

pub fn cell(value: &Json) -> Cell {
    let parts = value.as_list().expect("two numbers");
    Cell::new(whole(&parts[0]) as i32, whole(&parts[1]) as i32)
}

pub fn cells(value: &Json) -> Vec<Cell> {
    value.as_list().expect("a list").iter().map(cell).collect()
}

/// The city of `seed`, on the sizes a record of words names; one that is missing is the game's own.
pub fn city(folder: &Path, seed: i64, sizes: &Json) -> CityMap {
    let asked: OrderedMap<String, String> = sizes
        .as_record()
        .expect("the sizes are a record")
        .iter()
        .map(|(name, said)| (name.clone(), said.as_str().expect("a size").to_string()))
        .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    let file = parsed(folder, &format!("city-{seed}.json"));
    CityMap::of_a_file(of(&file, "value"), &lattice, &lattice.ground_rule())
        .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why))
}

/// The ground of `day`, with the calm areas in `spent` used up and the park `fenced` fenced, in the act it was.
/// `state` is what the run has made of its blocks so far.
pub fn ground(
    map: &CityMap,
    mut state: CityState,
    day: i64,
    spent: Vec<Cell>,
    fenced: Option<(Cell, i64)>,
) -> Today {
    state.begin_day(map.plans_by_block(), day, &mut RunTrace::new());
    let wishes = DawnWishes {
        spent_calm: spent,
        fenced,
        act: tuning::act_for_day(day),
        day,
    };
    let mut today = Today::new(map);
    today.repaint(map, &state, &wishes, &mut RunTrace::new());
    today
}
