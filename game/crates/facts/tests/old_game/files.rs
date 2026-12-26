//! The files the old game wrote, and the cities among them. They stand in `answers/`; `OLD_GAME_ANSWERS` names the folder
//! of a larger set. `game/recordings/facts/ask.sh` writes both.

use base::{CitySizes, Json, OrderedMap, StreetLattice};
use facts::CityMap;
use std::path::PathBuf;

/// What a city asks of its sizes whose streets have tiles of another size than its blocks: `UNEVEN` of the script
/// `city_file.gd`.
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];

/// A city the old game made, read from its file.
#[derive(Clone)]
pub struct MadeCity {
    pub seed: i64,
    pub lattice: StreetLattice,
    pub map: CityMap,
    /// The city as the file has it.
    pub value: Json,
}

fn path(name: &str) -> PathBuf {
    std::env::var_os("OLD_GAME_ANSWERS")
        .map_or_else(
            || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
            PathBuf::from,
        )
        .join(name)
}

pub fn bytes(name: &str) -> Vec<u8> {
    let path = path(name);
    std::fs::read(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
}

pub fn text(name: &str) -> String {
    String::from_utf8(bytes(name)).unwrap_or_else(|why| panic!("{name}: {why}"))
}

/// The cities that `list` names: a line is a seed and the word for its sizes.
pub fn cities(list: &str) -> Vec<MadeCity> {
    text(list)
        .lines()
        .map(|line| {
            let (seed, sizes) = line.split_once(' ').expect("a seed and its sizes");
            city(seed.parse().expect("a seed is a number"), sizes)
        })
        .collect()
}

/// The city of `seed`, on the sizes that the word `sizes` says: `even` or `uneven`.
pub fn city(seed: i64, sizes: &str) -> MadeCity {
    assert!(["even", "uneven"].contains(&sizes), "no sizes {sizes:?}");
    let asked: OrderedMap<String, String> = UNEVEN
        .iter()
        .filter(|_| sizes == "uneven")
        .map(|(name, said)| (name.to_string(), said.to_string()))
        .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    let file = text(&format!("city-{seed}.json"));
    let file = Json::parse(&file).unwrap_or_else(|why| panic!("{seed}: {why:?}"));
    let value = file.get("value").expect("a file holds a value").clone();
    let map = CityMap::of_a_file(&value, &lattice, &lattice.ground_rule())
        .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why));
    MadeCity {
        seed,
        lattice,
        map,
        value,
    }
}
