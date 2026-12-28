//! What a draft run plays: the recipe without the stretch it is about to write. Replaces `base_of()` of
//! `src/dev/scene_recipe_draft.gd`.

use base::{Json, OrderedMap};

/// What a draft writes into the setup, and so plays without.
const DRAFTED: [&str; 3] = ["actors", "posters", "route_bag"];

fn without(record: &OrderedMap<String, Json>, keys: &[&str]) -> OrderedMap<String, Json> {
    let mut kept = OrderedMap::new();
    for (key, value) in record.iter() {
        if !keys.contains(&key.as_str()) {
            kept.insert(key.clone(), value.clone());
        }
    }
    kept
}

/// `recipe` on the whole city, without its stretch, its saved city and what the draft fills in.
pub(crate) fn base_of(recipe: &Json) -> Json {
    let Some(record) = recipe.as_record() else {
        return recipe.clone();
    };
    let mut base = without(record, &["stretch", "context"]);
    let mut full = OrderedMap::new();
    full.insert("scope".to_owned(), Json::Text("full".to_owned()));
    base.insert("extent".to_owned(), Json::Record(full));
    if let Some(setup) = base.get(&"setup".to_owned()).and_then(Json::as_record) {
        let setup = without(setup, &DRAFTED);
        base.insert("setup".to_owned(), Json::Record(setup));
    }
    Json::Record(base)
}

#[cfg(test)]
mod tests;
