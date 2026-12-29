//! The recipes beside the old game's answers (`game/recordings/scene-recipes/ask.sh`): what each changed recipe is refused
//! for, and the city of every recipe, to the bit. The parts that make a city, its routes, its regions and its fixtures are
//! the real ones, since a recipe's city is theirs with the file's choices in it and nothing else shows that it is the old
//! game's. `OLD_GAME_ANSWERS` names the folder of the large set.

mod built;
mod played;
mod refusals;
mod stood;

use base::{CitySizes, Json, Random, RunTrace, StreetLattice, hash::hash_text};
use facts::{CityDraft, CityNow, LessonWalk, RouteTree, TutorialRoute};
use ports::CityChecks;
use rows::day_spec::TutorialWalk;
use rows::tutorial_lessons::layout_for;
use rows::{EventCatalogue, PictureSizes};
use scene_recipes::{BuiltWith, Recipe, SceneCity, WalkWords};
use std::path::PathBuf;
use std::rc::Rc;

/// The walk scripts the old game reads no walk out of, among those the recipes and their changes hold.
const NO_WALKS: [&str; 5] = ["fly", "n", "north,3", "5", "n3q"];

/// The seed the old game's stand-in run is started on, which every recipe's own is.
const RUN_SEED: i64 = 11;

struct Walks;

impl WalkWords for Walks {
    fn reads(&self, script: &str) -> bool {
        !NO_WALKS.contains(&script)
    }
}

/// What the root hands the maker of a city.
struct Checks;

impl CityChecks for Checks {
    fn runs_routes(&self, city: CityNow<'_>) -> RouteTree {
        routes::routes_for_the_run(city)
    }
    fn lesson_route(&self, city: CityNow<'_>, walk: &LessonWalk) -> Option<TutorialRoute> {
        routes::lesson_route(city, walk, &layout_for(TutorialWalk::None))
    }
    fn assign_regions(&self, city: &mut CityDraft, draws: &mut Random) {
        closures_and_regions::assign_regions(city, draws);
    }
}

struct Game {
    rows: EventCatalogue,
    sizes: PictureSizes,
}

impl Game {
    fn new() -> Self {
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let baked = Json::parse(&file("game/crates/rows/data/picture_sizes.json"));
        let baked = baked.expect("the bake's own file");
        Self {
            rows: EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice),
            sizes: PictureSizes::read(&baked).expect("the pictures' sizes"),
        }
    }

    /// What the old `load_recipe()` answers: the recipe read and then built.
    fn loads(
        &self,
        path: &str,
        text: Option<&str>,
        args: &[String],
    ) -> Result<SceneCity, Vec<String>> {
        let recipe = Recipe::read(&self.rows, &Walks, path, text, args)?;
        recipe.build(self.with(), &mut RunTrace::new())
    }

    fn with(&self) -> BuiltWith<'_> {
        BuiltWith {
            rows: &self.rows,
            sizes: &self.sizes,
            checks: &Checks,
        }
    }
}

/// The old game's answers of the name `name`.
fn answers(name: &str) -> String {
    let small = || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers");
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(small, PathBuf::from);
    let path = folder.join(name);
    std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
}

/// A file of the repository.
fn file(name: &str) -> String {
    let path = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join("../../..")
        .join(name);
    std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
}

/// A long text as the small set holds it.
fn short(text: &str) -> String {
    let length = text.chars().count();
    if length > 160 {
        format!("{length} {}", hash_text(text))
    } else {
        text.to_owned()
    }
}

fn written(value: &Json) -> String {
    value.write("", false)
}
