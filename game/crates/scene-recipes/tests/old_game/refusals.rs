//! Each changed recipe of `refusals.cases` is refused in the old game's words, in its order, and what the old game takes is
//! taken.

use crate::{Game, answers, file};
use base::{Json, OrderedMap};

/// Where the script puts each case down for the old game, which names the file it cannot read.
const ASKED: &str = "user://asked-recipe.json";

fn record(value: &Json) -> OrderedMap<String, Json> {
    value.as_record().expect("a record").clone()
}

/// `recipe` with `change` made on what holds the last word of `path`.
fn at(recipe: &mut Json, path: &[Json], change: &dyn Fn(&mut Json, &Json)) {
    let (word, rest) = path.split_first().expect("a path has a word");
    if rest.is_empty() {
        return change(recipe, word);
    }
    let next = match recipe {
        Json::List(list) => list.get_mut(word.as_f64().expect("a place in a list") as usize),
        Json::Record(record) => record.get_mut(&word.as_str().expect("a field's name").to_owned()),
        _ => None,
    };
    at(next.expect("the path is in the file"), rest, change);
}

fn put(holder: &mut Json, word: &Json, value: &Json) {
    match holder {
        Json::List(list) => {
            list[word.as_f64().expect("a place in a list") as usize] = value.clone()
        }
        Json::Record(record) => {
            record.insert(
                word.as_str().expect("a field's name").to_owned(),
                value.clone(),
            );
        }
        _ => panic!("{word:?} is in nothing"),
    }
}

fn changed(case: &Json, whole: &OrderedMap<String, Json>) -> Json {
    let name = case.get("of").and_then(Json::as_str).expect("a recipe");
    let mut recipe = whole.get(&name.to_owned()).cloned().unwrap_or_else(|| {
        Json::parse(&file(&format!("scene-recipes/{name}.json"))).expect("a recipe is JSON")
    });
    let paths = |of: &str| {
        let list = case.get(of).and_then(Json::as_list).unwrap_or_default();
        list.iter()
            .map(|path| path.as_list().expect("a path").to_vec())
            .collect::<Vec<_>>()
    };
    for path in paths("take") {
        at(&mut recipe, &path, &|holder, word| {
            let Json::Record(record) = holder else {
                panic!("{word:?} is in no record");
            };
            record.erase(&word.as_str().expect("a field's name").to_owned());
        });
    }
    for path in paths("put") {
        let (value, path) = path.split_last().expect("a path and a value");
        at(&mut recipe, path, &|holder, word| put(holder, word, value));
    }
    recipe
}

/// The text of the changed recipe `case` names a file of.
pub(crate) fn put_down(case: &Json, whole: Json) -> Json {
    let name = case.get("of").and_then(Json::as_str).expect("a recipe");
    let mut files = OrderedMap::new();
    files.insert(name.to_owned(), whole);
    changed(case, &files)
}

#[test]
fn each_changed_recipe_is_refused_in_the_old_words() {
    let game = Game::new();
    let cases = file("game/recordings/scene-recipes/refusals.cases");
    let mut lines = cases
        .lines()
        .map(|line| Json::parse(line).expect("a line of JSON"));
    let whole = record(&lines.next().expect("the recipes written out"));
    let said = answers("refusals.lines");
    let said: Vec<&str> = said.lines().collect();
    let mut different = Vec::new();
    let mut asked = 0;
    for (index, case) in lines.enumerate() {
        let words = |of: Option<&Json>| {
            let list = of.and_then(Json::as_list).unwrap_or_default();
            list.iter()
                .map(|word| word.as_str().expect("a text").to_owned())
                .collect::<Vec<_>>()
        };
        let args = words(case.get("args"));
        let text = match case.get("text") {
            Some(text) => text.as_str().map(str::to_owned),
            None => Some(changed(&case, &whole).write("", false)),
        };
        let answer = game.loads(ASKED, text.as_deref(), &args).err();
        let answer = answer.unwrap_or_default();
        let expected = words(Some(&Json::parse(said[index]).expect("a line of JSON")));
        asked += 1;
        if answer != expected {
            let case = case.write("", false);
            different.push(format!(
                "{} {}\n   old {expected:?}\n   new {answer:?}",
                index + 1,
                case.chars().take(300).collect::<String>()
            ));
        }
    }
    assert_eq!(asked, said.len(), "every case has its answer");
    assert!(
        different.is_empty(),
        "{} of {asked} differ:\n{}",
        different.len(),
        different.join("\n")
    );
}
