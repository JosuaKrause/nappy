//! The shade of three made cities beside the old game's own, to the bit: on every roof and on every square of ground. The
//! roofs, and what each thing on them throws, are the old game's as well, so that no other part is asked.
//! `game/recordings/houses/ask.sh` wrote both, and its answers stand with the crate `houses`; `OLD_GAME_ANSWERS` names the
//! folder of a large set, which says what differs.

use super::HousesShade;
use base::hash::hash_text;
use base::{Cell, CellRect, CitySizes, Json, OrderedMap, StreetLattice, TileGrid, Vec2};
use facts::{AuthoredScene, CityDraft, CityMap, Stretch};
use paint::{Roof, RoofOutlines, RoofThing, Shade, Shades};
use std::path::{Path, PathBuf};

/// The last stands on streets whose tiles are of another size than its blocks': `UNEVEN` of the facts' `city_file.gd`.
const CITIES: [(i64, bool); 3] = [(4242, false), (4245, false), (4247, true)];
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];

fn crates() -> &'static Path {
    let here = Path::new(env!("CARGO_MANIFEST_DIR"));
    here.parent().expect("a crate stands beside the others")
}

fn read(path: &Path) -> String {
    std::fs::read_to_string(path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
}

fn answers(name: &str) -> Vec<String> {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || crates().join("houses/tests/old_game/answers"),
        PathBuf::from,
    );
    read(&folder.join(name))
        .lines()
        .map(str::to_owned)
        .collect()
}

/// The map of an authored scene as far as the shade asks for it: the city the old game built for the recipe, in the
/// window or on the stretch the scene shows. Outside a stretch there is no ground for a shade to fall on.
fn scene_city(name: &str) -> CityMap {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").expect("a large set");
    let file = Json::parse(&read(&Path::new(&folder).join(format!("{name}.json"))));
    let file = file.expect("the old game's own file");
    let of = |field: &str| file.get(field).unwrap_or_else(|| panic!("{name}: {field}"));
    let numbers = |of: &Json| -> Vec<i32> {
        let of = of.as_list().unwrap_or_default();
        of.iter()
            .map(|number| number.as_i64().expect("a whole number") as i32)
            .collect()
    };
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let value = of("city").get("value").expect("a file holds a value");
    let mut city = CityDraft::of_a_file(value, &lattice, &lattice.ground_rule())
        .unwrap_or_else(|why| panic!("{name}: {} {}", why.at, why.why));
    let mut scene = AuthoredScene::default();
    if let [x, y, across, down] = numbers(of("window"))[..] {
        scene.window = CellRect::new(x, y, across, down);
        scene.has_exterior = true;
    }
    if let Some(runs) = of("stretch").as_list() {
        let mut stretch = Stretch::default();
        for run in runs {
            let run = numbers(run);
            for x in run[1]..=run[2] {
                let tile = Cell::new(x, run[0]);
                stretch.tiles.insert(tile, city.laid().laid_tile(tile));
            }
        }
        scene.stretch = Some(stretch);
        scene.dawn_tiles = city.tiles_snapshot();
    }
    if scene.has_exterior || scene.stretch.is_some() {
        city.lay_a_scene(scene);
    }
    city.finish()
}

fn grid_of(seed: i64, is_uneven: bool) -> TileGrid {
    let asked: OrderedMap<String, String> = UNEVEN
        .iter()
        .filter(|_| is_uneven)
        .map(|(name, said)| (name.to_string(), said.to_string()))
        .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    let file = crates().join(format!("facts/tests/old_game/answers/city-{seed}.json"));
    let file = Json::parse(&read(&file)).expect("the facts' own file");
    let value = file.get("value").expect("a file holds a value");
    let map = CityMap::of_a_file(value, &lattice, &lattice.ground_rule());
    map.unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why))
        .grid()
        .clone()
}

// ------------------------------------------------------------------------------------------------- the values of a line

fn whole(word: &str) -> i32 {
    word.parse()
        .unwrap_or_else(|_| panic!("{word:?} is no whole number"))
}

fn cells(word: &str) -> CellRect {
    let of: Vec<i32> = word.split(',').map(whole).collect();
    CellRect::new(of[0], of[1], of[2], of[3])
}

fn listed(word: &str) -> impl Iterator<Item = &str> {
    word.split(';')
        .filter(|entry| *entry != "-" && !entry.is_empty())
}

fn bytes(word: &str) -> Vec<u8> {
    let pair = |at: usize| u8::from_str_radix(&word[at..at + 2], 16).expect("two digits of hex");
    (0..word.len()).step_by(2).map(pair).collect()
}

fn longs(word: &str) -> Vec<f64> {
    if word == "-" {
        return Vec::new();
    }
    let bytes = bytes(word);
    let (each, _) = bytes.as_chunks::<8>();
    each.iter().map(|one| f64::from_le_bytes(*one)).collect()
}

fn places(word: &str) -> Vec<Vec2> {
    let bytes = bytes(word);
    let (each, _) = bytes.as_chunks::<8>();
    let part = |four: &[u8]| f32::from_le_bytes([four[0], four[1], four[2], four[3]]);
    each.iter()
        .map(|one| Vec2 {
            x: part(&one[..4]),
            y: part(&one[4..]),
        })
        .collect()
}

fn written(outline: &[Vec2]) -> String {
    let bytes = outline
        .iter()
        .flat_map(|at| [at.x.to_le_bytes(), at.y.to_le_bytes()].concat());
    bytes.map(|byte| format!("{byte:02x}")).collect()
}

// ------------------------------------------------------------------------------------------------ what the old game says

/// What the old game threw of each thing: its picture's name, its scale, a duct's links, and the outlines.
struct Thrown(Vec<(String, f64, Option<u32>, Shade)>);

impl Thrown {
    fn read() -> Self {
        let lines = answers("outlines.txt");
        let thrown = lines.iter().filter(|line| line.starts_with("thrown "));
        let one = |line: &String| {
            let words: Vec<&str> = line.split(' ').collect();
            let shade = Shade(listed(words[4]).map(places).collect());
            let links = u32::try_from(whole(words[3])).ok();
            (words[1].to_owned(), longs(words[2])[0], links, shade)
        };
        Self(thrown.map(one).collect())
    }
}

impl RoofOutlines for Thrown {
    fn shadow_of(&self, picture: &str, scale: f64, links: Option<u32>) -> Shade {
        let mut thrown = self.0.iter();
        let found = thrown
            .find(|(name, of, joined, _)| name == picture && *of == scale && *joined == links);
        let found = found.unwrap_or_else(|| panic!("no answer for {picture} {scale} {links:?}"));
        found.3.clone()
    }
}

/// The roofs of the houses a file tells of, each under the lot its house's line names; a front yard has none.
fn roofs_of(houses: &str) -> Vec<Roof> {
    let mut roofs = Vec::new();
    let mut lot = CellRect::default();
    for line in answers(houses) {
        let words: Vec<&str> = line.split(' ').collect();
        match words[0] {
            "house" => lot = cells(words[2]),
            "roof" if words[1] != "-" => {
                let (first, end) = words[4].split_once(',').expect("a hall has two ends");
                roofs.push(Roof {
                    lot,
                    wall_rows: whole(words[1]),
                    goes_on: listed(words[2]).map(whole).collect(),
                    reaches_out: longs(words[3]),
                    hall: (whole(first), whole(end)),
                    piece_of: u32::try_from(whole(words[5])).ok(),
                    things: listed(words[6]).map(thing_of).collect(),
                });
            }
            "day" => break,
            _ => {}
        }
    }
    roofs
}

fn thing_of(entry: &str) -> RoofThing {
    let of: Vec<&str> = entry.split(',').collect();
    RoofThing {
        // The game's own names live as long as the program, and so do the few read here.
        picture: String::leak(of[0].to_owned()),
        scale: longs(of[1])[0],
        links: u32::try_from(whole(of[2])).ok(),
        foot: places(of[3])[0],
    }
}

// --------------------------------------------------------------------------------------------------------- the question

/// Goes past one long list of the file, and says where the new game's differs from it.
fn differs(lines: &[String], at: usize, mine: &[String]) -> Option<String> {
    let words: Vec<&str> = lines[at].split(' ').collect();
    let (count, sum) = (words[2], words[3]);
    if count == mine.len().to_string() && sum == hash_text(&mine.join("\n")).to_string() {
        return None;
    }
    let entries = lines[at + 1..].iter();
    let old: Vec<&str> = entries
        .take_while(|line| line.starts_with(' '))
        .map(|line| line.trim_start())
        .collect();
    let line = (0..old.len().max(mine.len()))
        .find(|line| old.get(*line).copied() != mine.get(*line).map(String::as_str))
        .unwrap_or(0);
    let (theirs, ours) = (old.get(line), mine.get(line));
    let what = format!(
        "{} {}: {line} of {count}, here {}",
        words[0],
        words[1],
        mine.len()
    );
    Some(format!("{what}\n    old {theirs:?}\n    new {ours:?}"))
}

/// Asks the shade of a city or a scene what its file of shades asked the old one, and gives how many outlines were
/// compared.
fn compare(name: &str, houses: &str, grid: &TileGrid, falls_on: impl Fn(Cell) -> bool) -> usize {
    let lines = answers(name);
    let lots: Vec<CellRect> = lines[0]
        .split_once(' ')
        .map(|(_, lots)| listed(lots).map(cells).collect())
        .expect("the lots stand first");
    let shade = HousesShade::of(&lots, &roofs_of(houses), &Thrown::read(), grid, falls_on);
    let mut wrong = Vec::new();
    let mut asked = 0;
    for (at, line) in lines.iter().enumerate().skip(1) {
        let words: Vec<&str> = line.split(' ').collect();
        let mine: Vec<String> = match words[0] {
            "on_roof" => {
                let dark = shade.on_roof(cells(words[1]));
                dark.0.iter().map(|one| written(one)).collect()
            }
            // The tiles a house shades lie apart from each other, so that no order of them shows.
            "tiles" => {
                let mut tiles = split_patch(&shade, words[1]).0;
                tiles.sort();
                tiles
            }
            "fallen" => split_patch(&shade, words[1]).1,
            _ => continue,
        };
        asked += mine.len();
        wrong.extend(differs(&lines, at, &mine));
    }
    let told: Vec<&String> = wrong.iter().take(8).collect();
    assert!(
        wrong.is_empty(),
        "{name}: {} differ\n{told:#?}",
        wrong.len()
    );
    asked
}

#[test]
fn the_shade_of_three_cities_is_the_old_games() {
    for (seed, is_uneven) in CITIES {
        let asked = compare(
            &format!("shades-{seed}.txt"),
            &format!("houses-{seed}.txt"),
            &grid_of(seed, is_uneven),
            |_| true,
        );
        assert!(asked > 1000, "{seed}: only {asked} outlines were compared");
    }
}

/// Only a large set has a scene's shade, since a square is written for the whole map.
#[test]
fn the_shade_of_the_authored_scenes_is_the_old_games() {
    let Some(folder) = std::env::var_os("OLD_GAME_ANSWERS") else {
        return;
    };
    let files = std::fs::read_dir(folder).expect("the folder of a large set");
    let scenes: Vec<String> = files
        .filter_map(|file| {
            let name = file.expect("a file of the folder").file_name();
            Some(name.to_str()?.strip_suffix("-shades.txt")?.to_owned())
        })
        .filter(|name| name.starts_with("scene-"))
        .collect();
    assert!(!scenes.is_empty(), "a large set has its scenes");
    let mut asked = 0;
    for name in scenes {
        let map = scene_city(&name);
        // A scene that shows a park alone has no shade to compare, so they are counted together.
        asked += compare(
            &format!("{name}-shades.txt"),
            &format!("{name}.txt"),
            map.grid(),
            |tile| !map.is_void(tile),
        );
    }
    assert!(asked > 1000, "only {asked} outlines were compared");
}

/// The square of ground of this name: the tiles its houses shade, and after them what falls there from the roofs.
fn split_patch(shade: &HousesShade, name: &str) -> (Vec<String>, Vec<String>) {
    let (x, y) = name.split_once(',').expect("a square has two numbers");
    let square = Cell::new(whole(x), whole(y));
    if !shade.patches.has_cell(square) {
        return (Vec::new(), Vec::new());
    }
    let at = square - shade.patches.position;
    let patch = (at.y * shade.patches.size.x + at.x) as usize;
    let area = CellRect::at(square * super::PATCH, Cell::new(super::PATCH, super::PATCH));
    let mut tiles = super::ground::tiles_in(&shade.lots, area);
    tiles.full.retain(|tile| !shade.is_void(*tile));
    tiles.triangles.retain(|tile| !shade.is_void(*tile));
    let of_the_houses = tiles.full.len() + tiles.triangles.len();
    let mut all: Vec<String> = shade
        .on_patch(patch)
        .iter()
        .map(|(_, one)| written(one))
        .collect();
    let fallen = all.split_off(of_the_houses);
    (all, fallen)
}
