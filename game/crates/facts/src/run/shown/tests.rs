//! The shows of the thought bubbles, carried over from `tests/test_hint_ledger.gd`, and the walls and the pelican bag
//! as the state alone keeps them (`tests/test_posters.gd`, `tests/test_save.gd`).

use super::*;
use crate::record::record;

/// The same record as written to a file and read back, its numbers no longer whole ones.
fn through_a_file(data: &Json) -> Json {
    Json::parse(&data.write("", true)).expect("what was written is JSON")
}

fn ledger() -> HintLedger {
    HintLedger::new()
}

#[test]
fn a_hint_has_a_few_shows_and_then_none() {
    let mut hints = ledger();
    assert!(hints.has_shows_left("use_zebra", 2));
    hints.record_show("use_zebra", false);
    assert!(
        hints.has_shows_left("use_zebra", 2),
        "one show of two leaves one"
    );
    assert_eq!(hints.record_show("use_zebra", false), 2);
    assert!(
        !hints.has_shows_left("use_zebra", 2),
        "the limit is the last show"
    );
    assert!(
        hints.has_shows_left("walk_wide", 2),
        "another hint's shows are its own"
    );
}

#[test]
fn the_shows_left_count_down_to_none() {
    let mut hints = ledger();
    assert_eq!(hints.shows_left("use_zebra", 3), 3);
    hints.record_show("use_zebra", false);
    assert_eq!(hints.shows_left("use_zebra", 3), 2);
    hints.refund_show("use_zebra");
    assert_eq!(
        hints.shows_left("use_zebra", 3),
        3,
        "a show given back is left again"
    );
    for _ in 0..5 {
        hints.record_show("use_zebra", false);
    }
    assert_eq!(hints.shows_left("use_zebra", 3), 0, "never fewer than none");
    assert_eq!(hints.shows_left("walk_wide", 3), 3);
}

#[test]
fn a_refunded_show_is_not_counted() {
    let mut hints = ledger();
    hints.record_show("turn_back", false);
    hints.refund_show("turn_back");
    assert_eq!(hints.record_show("turn_back", false), 1);
    hints.refund_show("walk_wide");
    assert_eq!(
        hints.record_show("walk_wide", false),
        1,
        "a hint with none stays at none"
    );
    let mut new = ledger();
    new.refund_show("walk_wide");
    assert_eq!(
        new.to_data()
            .get("shown")
            .map(|shown| shown.write("", false)),
        Some(r#"{"walk_wide":0}"#.to_owned()),
        "the old game writes a hint never counted with 0"
    );
}

#[test]
fn a_show_that_stays_takes_none_of_the_days_other_shows_with_it() {
    let mut hints = ledger();
    hints.photograph();
    hints.record_show("head_home", false);
    hints.record_show("head_home", true);
    hints.give_back();
    assert_eq!(hints.shows_left("head_home", 3), 2);
}

#[test]
fn a_lost_attempt_gives_its_shows_back() {
    let mut hints = ledger();
    hints.record_show("way_to_park", false);
    hints.photograph();
    hints.record_show("way_to_park", false);
    hints.record_show("walk_wide", false);
    hints.give_back();
    assert!(
        hints.has_shows_left("way_to_park", 2),
        "the shows since the dawn are given back"
    );
    assert!(
        !hints.has_shows_left("way_to_park", 1),
        "the one before the dawn stays"
    );
    assert!(hints.has_shows_left("walk_wide", 1));
}

#[test]
fn a_show_that_stays_is_not_given_back_after_the_save_either() {
    let mut hints = ledger();
    hints.photograph();
    hints.record_show("head_home", true);
    hints.record_show("way_to_park", false);
    hints.give_back();
    assert!(!hints.has_shows_left("head_home", 1));
    assert!(hints.has_shows_left("way_to_park", 1));
    let mut restored = ledger();
    restored.restore(&through_a_file(&hints.to_data()));
    restored.give_back();
    assert!(!restored.has_shows_left("head_home", 1));
}

#[test]
fn the_ledger_survives_the_save() {
    let mut hints = ledger();
    hints.record_show("back_to_route", false);
    hints.record_show("back_to_route", false);
    hints.photograph();
    let mut restored = ledger();
    restored.restore(&through_a_file(&hints.to_data()));
    assert!(!restored.has_shows_left("back_to_route", 2));
    restored.give_back();
    assert!(
        !restored.has_shows_left("back_to_route", 2),
        "and so does its photograph"
    );
    let mut fresh = ledger();
    fresh.restore(&record([]));
    assert!(
        fresh.has_shows_left("back_to_route", 1),
        "a save from before the bubbles has none shown"
    );
}

/// A save holding ids no hint asks for any more loads as it loads any: they stay as counts nobody asks for.
#[test]
fn a_save_holding_the_ids_of_a_removed_line_loads() {
    let saved = Json::parse(
        r#"{"shown":{"glow_line":1,"glow_line_cross":1,"back_to_route":2},"dawn_shown":{"glow_line":1,"back_to_route":1}}"#,
    )
    .expect("the text is JSON");
    let mut hints = ledger();
    hints.restore(&saved);
    assert!(!hints.has_shows_left("back_to_route", 2));
    assert!(hints.has_shows_left("way_to_park", 1));
    hints.give_back();
    assert!(hints.has_shows_left("back_to_route", 2) && !hints.has_shows_left("back_to_route", 1));
}

#[test]
fn the_shows_under_a_lesson_are_named_by_what_follows_the_slash() {
    let mut hints = ledger();
    hints.record_show("seen/fire", false);
    hints.record_show("seen/fire", false);
    hints.record_show("seen/dog", false);
    hints.refund_show("seen/dog");
    hints.record_show("seen_elsewhere", false);
    let under: Vec<(String, i64)> = hints
        .shown_under("seen")
        .iter()
        .map(|(name, &shows)| (name.clone(), shows))
        .collect();
    assert_eq!(under, vec![("fire".to_owned(), 2)]);
}

#[test]
fn a_lost_day_puts_the_pelican_bag_back() {
    let mut bag = PelicanState::new();
    bag.count_a_draw();
    bag.photograph();
    bag.count_a_draw();
    let mut loaded = PelicanState::new();
    loaded.restore(&through_a_file(&bag.to_data()));
    assert_eq!(loaded.draws(), 2);
    loaded.give_back();
    assert_eq!(
        loaded.draws(),
        1,
        "a lost day after a resume goes back to the dawn's count"
    );
    loaded.restore(&record([]));
    assert_eq!(
        loaded.draws(),
        0,
        "a save from before the bag loads at none"
    );
}

const RULES: i64 = 0;
const LEADER: i64 = 1;
const CURFEW: i64 = 2;
const UNIFORM: i64 = 3;

fn at(x: i32, y: i32) -> Cell {
    Cell { x, y }
}

#[test]
fn the_walls_survive_a_save_and_a_lost_day() {
    let mut walls = PosterState::new();
    walls.paste(at(3, 4), RULES, false, 1);
    walls.paste(at(3, 4), LEADER, true, -1);
    walls.mark_pasted_through(5);
    walls.photograph();
    assert!(walls.tear(at(3, 4), 2));
    assert!(!walls.tear(at(3, 4), 1), "a torn sheet is not torn again");
    walls.paste(at(9, 4), CURFEW, false, 1);
    for _ in 0..3 {
        walls.count_a_tear();
    }
    let cell = walls.sheet_at(at(3, 4)).expect("a sheet was pasted there");
    assert_eq!(
        (cell.under, cell.kind),
        (RULES, LEADER),
        "an offset sheet keeps the old one beneath"
    );
    assert_eq!(cell.side, -1, "shifted to the side it was pasted on");

    let mut loaded = PosterState::new();
    loaded.restore(&through_a_file(&walls.to_data()));
    assert_eq!(
        loaded, walls,
        "the walls survive a trip through a save file"
    );
    loaded.give_back();
    assert_eq!(loaded.cells().len(), 1, "the crew's sheet goes");
    assert!(loaded.has_intact_sheet(at(3, 4)), "and the tear");
    assert_eq!((loaded.tears_made(), loaded.pasted_through()), (0, 5));

    walls.paste(at(3, 4), UNIFORM, false, 1);
    let replaced = walls.sheet_at(at(3, 4)).expect("a sheet was pasted there");
    assert_eq!(
        replaced.under,
        PosterState::NONE,
        "pasted exactly over, it replaces"
    );
    assert!(!walls.is_torn(at(3, 4)));
}

#[test]
fn a_later_day_pasted_stays_recorded() {
    let mut walls = PosterState::new();
    walls.mark_pasted_through(5);
    walls.mark_pasted_through(3);
    assert_eq!(walls.pasted_through(), 5);
}

#[test]
fn walls_never_photographed_are_bare_when_given_back() {
    let mut walls = PosterState::new();
    walls.paste(at(1, 1), RULES, false, 1);
    walls.give_back();
    assert!(!walls.has_sheet(at(1, 1)));
}

#[test]
fn a_reset_forgets_the_dawn_with_the_rest() {
    let mut hints = ledger();
    hints.record_show("way_to_park", false);
    hints.photograph();
    hints.reset();
    hints.give_back();
    assert_eq!(hints, ledger());
    let mut bag = PelicanState::new();
    bag.count_a_draw();
    bag.photograph();
    bag.reset();
    bag.give_back();
    assert_eq!(bag, PelicanState::new());
    let mut walls = PosterState::new();
    walls.paste(at(1, 1), RULES, false, 1);
    walls.mark_pasted_through(4);
    walls.count_a_tear();
    walls.photograph();
    walls.reset();
    assert_eq!(walls, PosterState::new());
    walls.give_back();
    assert_eq!(walls, PosterState::new());
}

#[test]
fn a_day_lost_puts_the_walls_back_to_the_dawns_day_and_tears() {
    let mut walls = PosterState::new();
    walls.mark_pasted_through(2);
    walls.count_a_tear();
    walls.photograph();
    walls.mark_pasted_through(3);
    walls.count_a_tear();
    walls.give_back();
    assert_eq!((walls.pasted_through(), walls.tears_made()), (2, 1));
}

#[test]
fn a_tile_with_no_sheet_is_neither_whole_nor_torn() {
    let walls = PosterState::new();
    assert!(!walls.has_intact_sheet(at(2, 2)));
    assert!(!walls.is_torn(at(2, 2)));
    assert!(!walls.has_sheet(at(2, 2)));
}

#[test]
fn a_sheet_beneath_keeps_its_tear() {
    let mut walls = PosterState::new();
    walls.paste(at(1, 2), RULES, false, 1);
    walls.tear(at(1, 2), 3);
    walls.paste(at(1, 2), LEADER, true, 1);
    let sheet = walls.sheet_at(at(1, 2)).expect("a sheet");
    assert_eq!((sheet.under, sheet.under_tear), (RULES, 3));
    assert_eq!(sheet.tear, PosterState::INTACT, "the sheet on top is new");
}

/// The save writes -1 for no tear and for no sheet beneath.
#[test]
fn the_save_writes_no_tear_and_nothing_beneath_as_minus_one() {
    let mut walls = PosterState::new();
    walls.paste(at(1, 2), RULES, false, 1);
    let rows = walls.to_data();
    assert_eq!(
        rows.get("cells").map(|cells| cells.write("", false)),
        Some(r#"[{"x":1,"y":2,"k":0,"t":-1,"u":-1,"ut":-1,"s":1}]"#.to_owned())
    );
}

#[test]
fn a_row_of_a_save_that_lacks_a_field_is_left_out_and_an_empty_dawn_is_none() {
    let data = Json::parse(
        r#"{"cells":[{"x":1,"y":1,"k":0,"t":-1,"u":-1,"ut":-1},{"x":2,"y":1,"k":0,"t":-1,"u":-1,"ut":-1,"s":1}],"dawn":{}}"#,
    )
    .expect("the text is JSON");
    let mut walls = PosterState::new();
    walls.restore(&data);
    assert_eq!(walls.cells().len(), 1);
    assert!(walls.has_sheet(at(2, 1)));
    walls.give_back();
    assert_eq!(walls, PosterState::new(), "no dawn was photographed");
}
