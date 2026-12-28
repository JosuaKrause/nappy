//! The city of every recipe is the old game's: what the maker fixes of it, and what the scene lays on it.

use crate::{Game, answers, file, short, written};
use base::{Json, Vec2};
use facts::CityMap;
use facts::record::{CITY_FORM, Recorded};
use scene_recipes::SceneCity;
use std::collections::BTreeMap;

fn whole(number: i64) -> Json {
    Json::Whole(number)
}

fn text(of: &str) -> Json {
    Json::Text(of.to_owned())
}

fn bits(number: f64) -> Json {
    Json::Text(format!("{:016x}", number.to_bits()))
}

fn place(at: Vec2) -> Json {
    Json::List(vec![bits(at.x()), bits(at.y())])
}

fn cell(at: base::Cell) -> Json {
    Json::List(vec![whole(at.x.into()), whole(at.y.into())])
}

fn cells(of: base::CellRect) -> Json {
    let (at, size) = (of.position, of.size);
    let numbers = [at.x, at.y, size.x, size.y];
    Json::List(numbers.map(|number| whole(number.into())).to_vec())
}

fn all<T>(of: impl IntoIterator<Item = T>, each: impl Fn(T) -> Json) -> Json {
    Json::List(of.into_iter().map(each).collect())
}

fn hex(map: &CityMap) -> Json {
    let size = map.size_in_tiles();
    let tiles = base::CellRect::new(0, 0, size.x, size.y).cells();
    Json::Text(
        tiles
            .map(|tile| format!("{:02x}", map.laid_tile(tile) as u8))
            .collect(),
    )
}

/// A word of a file as the old enum spells it.
fn named(of: &Json, field: &str) -> Json {
    let word = of.get(field).and_then(Json::as_str).expect("a word");
    text(&word.to_uppercase())
}

fn number(of: &Json, field: &str, otherwise: f64) -> f64 {
    of.get(field)
        .map_or(otherwise, |value| value.as_f64().expect("a number"))
}

fn listed_place(of: &Json) -> Json {
    let at = of.get("at").and_then(Json::as_list).expect("a place");
    let part = |index: usize| at[index].as_f64().expect("a number");
    place(Vec2::new(part(0), part(1)))
}

fn of(built: &SceneCity) -> Vec<(String, String)> {
    let map = built.map();
    let city = map.to_json();
    let mut said: Vec<(String, Json)> = CITY_FORM
        .fields
        .iter()
        .map(|field| {
            let value = city.get(field.name).expect("a field of the form");
            (field.name.to_owned(), value.clone())
        })
        .collect();
    let mut say = |name: &str, value: Json| said.push((name.to_owned(), value));
    let scene = map.scene().expect("a recipe's city has a scene");
    let nothing = facts::Stretch::default();
    let stretch = map.stretch().unwrap_or(&nothing);
    say(
        "window",
        if scene.has_exterior {
            cells(scene.window)
        } else {
            Json::Null
        },
    );
    say("shown", hex(map));
    say("whole", hex(&map.whole_city()));
    let mut tiles: Vec<base::Cell> = stretch.tiles.keys().copied().collect();
    tiles.sort_by_key(|tile| (tile.y, tile.x));
    say("stretch", all(tiles, cell));
    let pair = |one: Json, other: Json| Json::List(vec![one, other]);
    say(
        "cracks",
        all(stretch.cracks.iter(), |(at, crack)| {
            pair(cell(*at), cell(*crack))
        }),
    );
    say(
        "buildings",
        all(&stretch.buildings, |(lot, look)| {
            let look = Json::List(vec![
                named(look, "district"),
                whole(number(look, "variant", 0.0) as i64),
                whole(number(look, "height", 0.0) as i64),
                named(look, "condition"),
            ]);
            pair(cells(*lot), look)
        }),
    );
    say(
        "props",
        all(&stretch.props, |prop| {
            Json::List(vec![
                named(prop, "kind"),
                listed_place(prop),
                whole(number(prop, "variant", 0.0) as i64),
                bits(number(prop, "scale", 1.0)),
            ])
        }),
    );
    say(
        "litter",
        all(&stretch.litter, |piece| {
            let kind = piece.get("kind").and_then(Json::as_str).expect("a word");
            pair(text(kind), listed_place(piece))
        }),
    );
    say(
        "closures",
        all(&scene.closures, |closure| {
            let street = closure.street_key().expect("a street");
            let at = street.junction;
            pair(
                text(&format!("{:?}", closure.kind()).to_uppercase()),
                Json::List(vec![
                    whole(at.x.into()),
                    whole(at.y.into()),
                    whole(street.runs_up.into()),
                ]),
            )
        }),
    );
    say("trees", all(scene.trees.iter().copied(), cell));
    say(
        "anchors",
        all(built.anchors().iter(), |(name, at)| {
            pair(text(name), place(*at))
        }),
    );
    say(
        "violations",
        all(built.broken_guarantees(), |why| text(why)),
    );
    said.into_iter()
        .map(|(name, value)| (name, written(&value)))
        .collect()
}

#[test]
fn each_recipes_city_is_the_old_games() {
    let game = Game::new();
    let said = answers("built.lines");
    let mut old: BTreeMap<&str, Vec<(&str, &str)>> = BTreeMap::new();
    for line in said.lines() {
        let mut parts = line.splitn(3, '\t');
        let mut part = || parts.next().expect("a file, a quantity and its text");
        let name = part();
        old.entry(name).or_default().push((part(), part()));
    }
    let is_small = !said.lines().any(|line| line.len() > 400);
    let mut different = Vec::new();
    for (name, old) in &old {
        let recipe = file(&format!("scene-recipes/{name}.json"));
        let built = game
            .loads(name, Some(&recipe), &[])
            .unwrap_or_else(|why| panic!("{name}: {why:?}"));
        let new = of(&built);
        assert_eq!(new.len(), old.len(), "{name}: as many quantities");
        for ((quantity, new), (old_quantity, old)) in new.iter().zip(old) {
            assert_eq!(quantity, old_quantity, "{name}");
            let new = if is_small { short(new) } else { new.clone() };
            if new != **old {
                let from = new
                    .bytes()
                    .zip(old.bytes())
                    .take_while(|(a, b)| a == b)
                    .count();
                let near = |text: &str| {
                    let from = from.saturating_sub(40);
                    text.chars().skip(from).take(160).collect::<String>()
                };
                different.push(format!(
                    "{name} {quantity} at {from}\n   old {}\n   new {}",
                    near(old),
                    near(&new)
                ));
            }
        }
    }
    let folder = concat!(env!("CARGO_MANIFEST_DIR"), "/../../../scene-recipes");
    let recipes = std::fs::read_dir(folder)
        .expect("the recipes' folder")
        .filter(|entry| {
            let path = entry.as_ref().expect("a file of it").path();
            path.extension().is_some_and(|end| end == "json")
        });
    assert_eq!(old.len(), recipes.count(), "every recipe has its city");
    assert!(different.is_empty(), "{}", different.join("\n"));
}
