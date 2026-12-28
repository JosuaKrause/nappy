use super::*;

/// A browser's store that can be full, and can be closed to us.
#[derive(Clone, Debug, Default)]
struct Shelf {
    texts: BTreeMap<String, String>,
    room: usize,
    is_closed: bool,
}

impl Kept for Shelf {
    fn get(&self, name: &str) -> Result<Option<String>, String> {
        if self.is_closed {
            return Err("not allowed".to_owned());
        }
        Ok(self.texts.get(name).cloned())
    }
    fn set(&mut self, name: &str, text: &str) -> Result<(), String> {
        if self.is_closed || text.len() > self.room {
            return Err("full".to_owned());
        }
        self.texts.insert(name.to_owned(), text.to_owned());
        Ok(())
    }
    fn remove(&mut self, name: &str) -> Result<(), String> {
        if self.is_closed {
            return Err("not allowed".to_owned());
        }
        self.texts.remove(name);
        Ok(())
    }
}

/// A trial's store.
fn store(room: usize) -> KeptStore<Shelf> {
    let shelf = Shelf {
        room,
        ..Shelf::default()
    };
    KeptStore::new(shelf, true)
}

#[test]
fn a_text_is_there_for_the_next_call_and_the_next_visit() {
    let mut store = store(100);
    store.write("save.json", "{}");
    assert_eq!(store.read("save.json").as_deref(), Some("{}"));
    let settled = store.take_settled();
    assert_eq!(settled.len(), 1);
    assert_eq!(
        (settled[0].is_deletion, &settled[0].refused),
        (false, &None)
    );
    assert!(store.take_settled().is_empty(), "each is told once");
    let next = KeptStore::new(store.place.clone(), true);
    assert_eq!(next.read("save.json").as_deref(), Some("{}"));
}

#[test]
fn the_name_of_the_old_games_page_is_never_touched() {
    let mut store = store(100);
    store
        .place
        .texts
        .insert("save.json".to_owned(), "old".to_owned());
    assert_eq!(store.read("save.json"), None);
    store.write("save.json", "new");
    store.delete("save.json");
    assert_eq!(store.place.texts["save.json"], "old");
    assert_eq!(store.place.texts.len(), 1);
}

#[test]
fn a_full_store_says_so_and_the_text_stays_for_this_visit() {
    let mut store = store(3);
    store.write("save.json", "one");
    store.write("save.json", "longer");
    assert_eq!(store.read("save.json").as_deref(), Some("longer"));
    let refused: Vec<bool> = store
        .take_settled()
        .iter()
        .map(|one| one.refused.is_some())
        .collect();
    assert_eq!(refused, [false, true]);
    assert_eq!(
        store.place.texts.values().next().map(String::as_str),
        Some("one"),
        "what was kept is not lost"
    );
    store.write("save.json", "two");
    assert_eq!(store.read("save.json").as_deref(), Some("two"));
    assert!(store.not_kept.is_empty());
}

#[test]
fn a_closed_store_costs_no_play() {
    let mut store = store(100);
    store.place.is_closed = true;
    assert_eq!(store.read("save.json"), None);
    store.write("save.json", "one");
    assert_eq!(store.read("save.json").as_deref(), Some("one"));
    store.delete("save.json");
    assert_eq!(store.read("save.json"), None);
    let settled = store.take_settled();
    assert!(settled[1].is_deletion && settled[1].refused.is_some());
}

#[test]
fn a_text_that_could_not_be_deleted_is_gone_for_this_visit() {
    let mut store = store(100);
    store.write("save.json", "one");
    store.place.is_closed = true;
    store.delete("save.json");
    store.place.is_closed = false;
    assert_eq!(store.read("save.json"), None);
}

/// The names a save lies under in the browser, written out as text: the browser holds it, and another name would lose
/// every save there is.
#[test]
fn a_save_lies_in_the_browser_under_a_name_of_the_pages_own() {
    for (is_a_trial, name) in [(true, "nappy-rust-trial/save"), (false, "nappy-game/save")] {
        let shelf = Shelf {
            room: 100,
            ..Shelf::default()
        };
        let mut store = KeptStore::new(shelf, is_a_trial);
        store.write("save", "{}");
        let names: Vec<&str> = store.place.texts.keys().map(String::as_str).collect();
        assert_eq!(names, [name]);
    }
}

/// Neither reads, writes or deletes what a trial kept, nor what any try of this game left under the name a trial had
/// before it had one that says so.
#[test]
fn the_released_game_never_meets_what_a_trial_kept() {
    let mut tried = store(100);
    tried.write("save", "a try");
    let mut shelf = tried.place.clone();
    shelf
        .texts
        .insert("nappy-rust/save".to_owned(), "an older try".to_owned());
    let before = shelf.texts.clone();
    let mut released = KeptStore::new(shelf, false);
    assert_eq!(released.read("save"), None);
    released.write("save", "the player's");
    assert_eq!(released.read("save").as_deref(), Some("the player's"));
    released.delete("save");
    assert_eq!(released.place.texts, before);
}
