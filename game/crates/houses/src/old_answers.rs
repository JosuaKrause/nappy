//! The files the old game wrote, read line by line, and the cities they are of. `game/recordings/houses/ask.sh` writes them:
//! the small set stands in this crate's `tests/old_game/answers/`, and `OLD_GAME_ANSWERS` names the folder of a large one.

use base::hash::hash_text;
use base::{Cell, CellRect, CitySizes, Color, Json, OrderedMap, Rect, StreetLattice, Vec2};
use facts::{AuthoredScene, CityDraft, CityMap, Stretch};
use rows::PictureSizes;
use std::path::{Path, PathBuf};

/// The cities, the last on streets whose tiles are of another size than its blocks': `UNEVEN` of the facts' `city_file.gd`.
pub(crate) const SEEDS: [i64; 3] = [4242, 4245, 4247];
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];
/// How many differences of one file are told in full.
const TOLD: usize = 12;

fn crates() -> &'static Path {
    let here = Path::new(env!("CARGO_MANIFEST_DIR"));
    here.parent().expect("a crate stands beside the others")
}

fn read(path: &Path) -> String {
    std::fs::read_to_string(path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
}

/// The lines of one file, each by its words; `None` where the set has no such file.
pub(crate) fn lines_of(name: &str) -> Option<Vec<String>> {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || crates().join("houses/tests/old_game/answers"),
        PathBuf::from,
    );
    let path = folder.join(name);
    path.exists()
        .then(|| read(&path).lines().map(str::to_owned).collect())
}

pub(crate) fn city(seed: i64) -> CityMap {
    let is_uneven = seed % 3 == 2;
    let asked: OrderedMap<String, String> = UNEVEN
        .iter()
        .filter(|_| is_uneven)
        .map(|(name, said)| (name.to_string(), said.to_string()))
        .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    // A large set holds the cities it asks that the facts have no file of.
    let name = format!("city-{seed}.json");
    let asked_too =
        std::env::var_os("OLD_GAME_ANSWERS").map(|folder| Path::new(&folder).join(&name));
    let file = asked_too
        .filter(|file| file.exists())
        .unwrap_or_else(|| crates().join("facts/tests/old_game/answers").join(&name));
    let file = Json::parse(&read(&file)).expect("the facts' own file");
    let value = file.get("value").expect("a file holds a value");
    CityMap::of_a_file(value, &lattice, &lattice.ground_rule()).unwrap_or_else(|why| {
        panic!("{seed}: {} {}", why.at, why.why);
    })
}

// ------------------------------------------------------------------------------------------------- the authored scenes

/// The one scene of the small set, whose city stands with the small set of the facts.
const SCENE_OF_THE_SMALL_SET: &str = "task-12-swing";

/// The repository's folder of recipes, whose files are the old game's and the new one's alike.
fn recipes() -> PathBuf {
    crates().join("../../scene-recipes")
}

pub(crate) fn recipe(name: &str) -> Json {
    let file = read(&recipes().join(format!("{name}.json")));
    Json::parse(&file).expect("a recipe's own file")
}

/// The scenes this set holds: in a large one every recipe whose houses are not a plain city's, since it shows a part of
/// its city or furnishes a roof, as `game/recordings/houses/scenes.gd` picks them.
pub(crate) fn scenes() -> Vec<String> {
    if std::env::var_os("OLD_GAME_ANSWERS").is_none() {
        return vec![SCENE_OF_THE_SMALL_SET.to_owned()];
    }
    let is_asked = |name: &String| {
        let recipe = recipe(name);
        let scope = recipe.get("extent").and_then(|it| it.get("scope"));
        let setup = recipe.get("setup").expect("every recipe sets a day up");
        scope.and_then(Json::as_str) != Some("full") || setup.get("roof_fixtures").is_some()
    };
    let files = std::fs::read_dir(recipes()).expect("the recipes");
    let mut names: Vec<String> = files
        .filter_map(|file| {
            let name = file.expect("a file of the folder").file_name();
            Some(name.to_str()?.strip_suffix(".json")?.to_owned())
        })
        .filter(is_asked)
        .collect();
    names.sort();
    names
}

fn numbers(of: &Json) -> Vec<i32> {
    let of = of.as_list().unwrap_or_default();
    of.iter()
        .map(|number| number.as_i64().expect("a whole number") as i32)
        .collect()
}

fn cells_of(of: &Json) -> CellRect {
    let of = numbers(of);
    CellRect::new(of[0], of[1], of[2], of[3])
}

/// The map of a scene: the city the old game built for its recipe, with the window or the stretch it shows laid on it
/// here, and each house as the recipe's own file lists it.
pub(crate) fn scene_city(name: &str) -> CityMap {
    let file = format!("scene-{name}.json");
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || crates().join("facts/tests/old_game/answers"),
        PathBuf::from,
    );
    let file = Json::parse(&read(&folder.join(file))).expect("the old game's own file");
    let of = |field: &str| file.get(field).unwrap_or_else(|| panic!("{name}: {field}"));
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let value = of("city").get("value").expect("a file holds a value");
    let mut city = CityDraft::of_a_file(value, &lattice, &lattice.ground_rule())
        .unwrap_or_else(|why| panic!("{name}: {} {}", why.at, why.why));
    let mut scene = AuthoredScene::default();
    if *of("window") != Json::Null {
        scene.window = cells_of(of("window"));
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
        let listed = recipe(name);
        let listed = listed.get("stretch").and_then(|it| it.get("buildings"));
        let listed = listed.and_then(Json::as_list).expect("its houses");
        stretch.buildings = listed
            .iter()
            .map(|entry| {
                let lot = cells_of(entry.get("lot").expect("a house has a lot"));
                (lot, entry.clone())
            })
            .collect();
        scene.stretch = Some(stretch);
        scene.dawn_tiles = city.tiles_snapshot();
    }
    if scene.has_exterior || scene.stretch.is_some() {
        city.lay_a_scene(scene);
    }
    city.finish()
}

pub(crate) fn sizes() -> PictureSizes {
    let file = read(&crates().join("rows/data/picture_sizes.json"));
    PictureSizes::read(&Json::parse(&file).expect("the bake's own file")).expect("sizes")
}

// ------------------------------------------------------------------------------------------------- the values of a line

pub(crate) fn whole(word: &str) -> i64 {
    word.parse()
        .unwrap_or_else(|_| panic!("{word:?} is no whole number"))
}

pub(crate) fn wholes(word: &str) -> Vec<i64> {
    word.split(',').map(whole).collect()
}

/// The entries of a list, none for the sign of an empty one.
pub(crate) fn listed(word: &str) -> impl Iterator<Item = &str> {
    word.split(';').filter(|entry| *entry != "-")
}

fn bytes(word: &str) -> Vec<u8> {
    let pair = |at: usize| u8::from_str_radix(&word[at..at + 2], 16).expect("two digits of hex");
    (0..word.len()).step_by(2).map(pair).collect()
}

pub(crate) fn longs(word: &str) -> Vec<f64> {
    if word == "-" {
        return Vec::new();
    }
    let bytes = bytes(word);
    let (each, _) = bytes.as_chunks::<8>();
    each.iter().map(|one| f64::from_le_bytes(*one)).collect()
}

pub(crate) fn long(word: &str) -> f64 {
    longs(word)[0]
}

pub(crate) fn places(word: &str) -> Vec<Vec2> {
    let bytes = bytes(word);
    let (each, _) = bytes.as_chunks::<8>();
    each.iter()
        .map(|[a, b, c, d, e, f, g, h]| Vec2 {
            x: f32::from_le_bytes([*a, *b, *c, *d]),
            y: f32::from_le_bytes([*e, *f, *g, *h]),
        })
        .collect()
}

pub(crate) fn rect(word: &str) -> Rect {
    let found = places(word);
    Rect::at(found[0], found[1])
}

// ------------------------------------------------------------------------------------------------------ and their words

fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|byte| format!("{byte:02x}")).collect()
}

pub(crate) fn at(place: Vec2) -> String {
    hex(&[place.x.to_le_bytes(), place.y.to_le_bytes()].concat())
}

pub(crate) fn of_places(places: &[Vec2]) -> String {
    places.iter().map(|place| at(*place)).collect()
}

pub(crate) fn of_rect(rect: Rect) -> String {
    at(rect.position) + &at(rect.size)
}

pub(crate) fn of_color(color: Color) -> String {
    let parts = [color.r, color.g, color.b, color.a];
    hex(&parts.map(f32::to_le_bytes).concat())
}

pub(crate) fn of_long(number: f64) -> String {
    hex(&number.to_le_bytes())
}

pub(crate) fn of_longs(numbers: &[f64]) -> String {
    if numbers.is_empty() {
        return "-".to_owned();
    }
    numbers.iter().map(|number| of_long(*number)).collect()
}

pub(crate) fn of_cell(cell: Cell) -> String {
    format!("{},{}", cell.x, cell.y)
}

pub(crate) fn of_cells(cells: CellRect) -> String {
    of_cell(cells.position) + "," + &of_cell(cells.size)
}

pub(crate) fn of_list(entries: &[String]) -> String {
    if entries.is_empty() {
        return "-".to_owned();
    }
    entries.join(";")
}

// ------------------------------------------------------------------------------------------------------- the comparison

/// Goes through a file beside what the new game says, and keeps each line that differs.
pub(crate) struct Beside {
    name: String,
    lines: Vec<String>,
    next: usize,
    differ: Vec<String>,
}

impl Beside {
    pub(crate) fn of(name: &str) -> Option<Self> {
        Some(Self {
            lines: lines_of(name)?,
            name: name.to_owned(),
            next: 0,
            differ: Vec::new(),
        })
    }

    /// The next line, which has to begin with this word: its other words.
    pub(crate) fn line(&mut self, word: &str) -> Vec<String> {
        let line = self.lines.get(self.next).expect("the file goes on");
        self.next += 1;
        let mut words = line.split(' ').map(str::to_owned);
        assert_eq!(words.next().as_deref(), Some(word), "{}", self.name);
        words.collect()
    }

    /// How many entries the long list has that comes next.
    pub(crate) fn next_count(&self) -> i64 {
        let words: Vec<&str> = self.lines[self.next].split(' ').collect();
        whole(words[words.len() - 2])
    }

    /// Leaves out a long list that asks something else than the new game is asked here.
    pub(crate) fn pass_over(&mut self, word: &str) {
        self.line(word);
        self.go_past_the_entries();
    }

    /// Only a large set has a list's entries, each set in under its line.
    fn go_past_the_entries(&mut self) {
        let entries = self.lines[self.next..].iter();
        self.next += entries.take_while(|line| line.starts_with(' ')).count();
    }

    pub(crate) fn same(&mut self, what: &str, old: &str, new: &str) {
        if old != new {
            self.differ
                .push(format!("{what}\n    old {old}\n    new {new}"));
        }
    }

    /// A long list by its count and hash; of a large set, the first line of it that differs.
    pub(crate) fn summed(&mut self, what: &str, word: &str, new: &[String]) {
        let words = self.line(word);
        let (count, sum) = (whole(&words[words.len() - 2]), &words[words.len() - 1]);
        let from = self.next;
        self.go_past_the_entries();
        let is_same = count == new.len() as i64 && whole(sum) == hash_text(&new.join("\n"));
        if is_same {
            return;
        }
        let old: Vec<String> = self.lines[from..self.next]
            .iter()
            .map(|line| line.trim_start().to_owned())
            .collect();
        let first = (0..old.len().max(new.len())).find(|at| old.get(*at) != new.get(*at));
        let first = first.unwrap_or(0);
        let (left, right) = (old.get(first).cloned(), new.get(first).cloned());
        self.same(
            &format!("{what}: {word} {first} of {count}"),
            &left.unwrap_or_else(|| "nothing".to_owned()),
            &right.unwrap_or_else(|| "nothing".to_owned()),
        );
    }

    /// Fails with the first of what differs, and says how much does.
    pub(crate) fn all_the_same(self) {
        assert_eq!(self.next, self.lines.len(), "{} has more lines", self.name);
        let told: Vec<String> = self.differ.iter().take(TOLD).cloned().collect();
        assert!(
            told.is_empty(),
            "{}: {} differ\n{}",
            self.name,
            self.differ.len(),
            told.join("\n")
        );
    }
}
