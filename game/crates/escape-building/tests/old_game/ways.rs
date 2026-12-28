//! The two ways through each city, held to the old game's word for word: each step, the streets, the ground carried and
//! marked, the mouths of the courts and the line of the log. `OLD_GAME_ANSWERS` names a folder of the large set in place
//! of the small one in `answers/`.

use base::{Cell, CitySizes, Json, OrderedMap, StreetId, StreetLattice, Vec2};
use escape_building::EscapeRoute;
use facts::{CityMap, CityNow, CityState, DayWalk, Today};
use std::path::{Path, PathBuf};

/// What a city asks of its sizes whose streets have tiles of another size than its blocks: `UNEVEN` of the script
/// `game/recordings/facts/city_file.gd`.
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];

#[test]
fn both_ways_out_of_every_city_are_the_old_games() {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    );
    let lines = text(&folder.join("ways.txt"));
    let mut cities = 0;
    for line in lines.lines() {
        let words: Vec<&str> = line.splitn(3, ' ').collect();
        let [seed, sizes, old] = words[..] else {
            panic!("no seed, sizes and way in {line}");
        };
        let map = city(&folder, seed, sizes == "uneven");
        // The city as its maker leaves it, with its calm blocks read.
        let mut today = Today::new(&map);
        today.recompute_calm(&map, &CityState::new());
        let now = CityNow {
            map: &map,
            today: &today,
        };
        let ours = said(&map, &EscapeRoute::through(now));
        for (index, (ours, old)) in ours.split(' ').zip(old.split(' ')).enumerate() {
            assert_eq!(ours, old, "city {seed}, word {index}");
        }
        assert_eq!(ours.len(), old.len(), "city {seed}: one goes on");
        cities += 1;
    }
    assert!(cities >= 2, "only {cities} cities were asked about");
    println!("{cities} cities");
}

fn said(map: &CityMap, route: &EscapeRoute) -> String {
    let walk = route.walk();
    let street = |key: StreetId| {
        let rect = map
            .street_network()
            .by_key(key)
            .expect("a street")
            .tile_rect();
        format!(
            "{},{},{},{}",
            rect.position.x, rect.position.y, rect.size.x, rect.size.y
        )
    };
    let mut words = vec![
        "start".to_string(),
        place(walk.start),
        "in".to_string(),
        walk.starts_in.map_or("none".to_string(), street),
    ];
    for end in &walk.ends {
        words.extend(["end".to_string(), place(*end)]);
    }
    for chain in route.chains() {
        words.push(format!(
            "chain {} {} {}",
            chain.exit.name(),
            chain.stops,
            chain.is_whole
        ));
        words.extend(chain.nodes.iter().map(i64::to_string));
        words.push("cells".to_string());
        words.extend(chain.cells.iter().map(|at| cell(*at)));
    }
    words.push("streets".to_string());
    words.extend(walk.streets.iter().map(|key| street(*key)));
    words.push("mouths".to_string());
    words.extend(walk.end_tiles.iter().map(|at| cell(*at)));
    let walk = DayWalk::Escape(Box::new(walk.clone()));
    let size = map.size_in_tiles();
    let (mut carried, mut marked) = (0_i64, 0_i64);
    for y in 0..size.y {
        for x in 0..size.x {
            let put = |sum: i64| (sum * 31 + i64::from(y) * 1000 + i64::from(x)) % 1_000_000_007;
            if walk.carries_a_route(Cell::new(x, y)) {
                carried = put(carried);
            }
            if walk.marks_the_curb_at(Cell::new(x, y)) {
                marked = put(marked);
            }
        }
    }
    words.push(format!("carried {carried} marked {marked}"));
    words.push(format!("says {}", route.summary(7).replace(' ', "_")));
    words.join(" ")
}

fn cell(at: Cell) -> String {
    format!("{},{}", at.x, at.y)
}

fn place(at: Vec2) -> String {
    [at.x, at.y]
        .iter()
        .flat_map(|part| part.to_le_bytes())
        .map(|byte| format!("{byte:02x}"))
        .collect()
}

fn text(path: &Path) -> String {
    std::fs::read_to_string(path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
}

fn city(folder: &Path, seed: &str, is_uneven: bool) -> CityMap {
    let asked: OrderedMap<String, String> = UNEVEN
        .iter()
        .filter(|_| is_uneven)
        .map(|(name, said)| (name.to_string(), said.to_string()))
        .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    let file = Json::parse(&text(&folder.join(format!("city-{seed}.json"))))
        .unwrap_or_else(|why| panic!("{seed}: {why:?}"));
    CityMap::of_a_file(
        file.get("value").expect("a city's file has a value"),
        &lattice,
        &lattice.ground_rule(),
    )
    .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why))
}
