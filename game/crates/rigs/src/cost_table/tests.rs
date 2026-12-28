//! The table: its rules about rows, its layout, and how a written one is held to a fresh one. The rows of the
//! catalogue are handed in as they are, plain values the table is of; no figure of theirs is written here, since
//! `tools/cost-table.sh --check` holds the file to them.

use super::*;
use rows::{EventDraft, FieldSpec, NoticeSpec, WarningSpec};

fn lattice() -> Rc<StreetLattice> {
    Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None))
}

fn row(set: impl FnOnce(&mut EventDraft)) -> Rc<EventDef> {
    let mut draft = EventDraft::new("a_row", &lattice());
    draft.warning = WarningSpec::lasting(2.0);
    draft.field = FieldSpec::of(20.0, 40.0, 150.0);
    set(&mut draft);
    draft.build()
}

fn small(title: &'static str, headers: &[&str], rows: &[(&str, &[&str])]) -> Table {
    Table {
        title,
        headers: strings(headers),
        rows: rows
            .iter()
            .map(|(id, cells)| ((*id).to_owned(), strings(cells)))
            .collect(),
    }
}

/// A file of one table, and what `moved()` says of it against `fresh`.
fn held(old: &str, fresh: Table) -> (Vec<String>, Vec<String>) {
    moved(
        old,
        &Costs {
            text: String::new(),
            tables: vec![fresh],
        },
    )
}

#[test]
fn a_column_is_as_wide_as_its_name_and_nine_at_least_and_the_numbers_stand_to_the_right() {
    let table = small("T", &["a", "walk_through_cost"], &[("one", &["1.0", "—"])]);
    assert_eq!(
        rendered(&table),
        "## T\n\n\
         | id                   |         a | walk_through_cost |\n\
         | -------------------- | --------- | ----------------- |\n\
         | one                  |       1.0 |                 — |\n"
    );
}

#[test]
fn a_cell_that_moved_is_named_with_its_old_and_new_figure() {
    let was = small("T", &["a", "b"], &[("one", &["1.0", "2.0"])]);
    let is = small("T", &["a", "b"], &[("one", &["1.0", "2.5"])]);
    let (lines, problems) = held(&rendered(&was), is);
    assert_eq!(lines, ["'T': one · b: 2.0 → 2.5"]);
    assert!(problems.is_empty());
}

#[test]
fn a_new_row_a_gone_row_and_a_new_column_are_named_and_columns_are_found_by_name() {
    let was = small("T", &["a"], &[("one", &["1.0"]), ("two", &["2.0"])]);
    let is = small(
        "T",
        &["b", "a"],
        &[("one", &["7.0", "1.0"]), ("three", &["3.0", "4.0"])],
    );
    let (lines, _) = held(&rendered(&was), is);
    assert_eq!(
        lines,
        [
            "'T': new column 'b'",
            "'T': new row 'three'",
            "'T': row 'two' is gone",
        ]
    );
}

#[test]
fn a_file_without_the_section_or_with_a_broken_row_is_a_problem() {
    let is = small("T", &["a"], &[("one", &["1.0"])]);
    let (lines, problems) = held("# nothing", is.clone());
    assert!(lines.is_empty());
    assert_eq!(problems, ["the file is missing the 'T' section entirely"]);
    let broken = "## T\n\n| id | a |\n| -- | - |\n| one | 1.0 | 9.0 |\n## U\n| x | y |\n";
    let (_, problems) = held(broken, is);
    assert_eq!(
        problems,
        ["'T': a row has 3 cells, wanted 2: regenerate it"]
    );
}

#[test]
fn a_row_on_no_day_or_heard_past_the_last_distance_is_refused() {
    let never = row(|draft| (draft.first_day, draft.last_day) = (90, 91));
    let why = check_the_rows(&[&never]).unwrap_err();
    assert!(why.contains("available on no day"), "{why}");
    let far = row(|draft| draft.field = FieldSpec::of(20.0, 40.0, DISTANCES[9]));
    let why = check_the_rows(&[&far]).unwrap_err();
    assert!(why.contains("widen the distances"), "{why}");
    assert_eq!(check_the_rows(&[&row(|_| {})]), Ok(()));
}

#[test]
fn every_table_has_every_row_in_the_catalogues_order_and_dashes_what_has_no_pass() {
    let lattice = lattice();
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let costs = costs_of(&rows, &lattice).expect("the game's own rows are a table");
    let ids: Vec<String> = rows.all().iter().map(|row| row.id().to_string()).collect();
    let titles: Vec<&str> = costs.tables.iter().map(|table| table.title).collect();
    assert_eq!(
        titles,
        [
            GEOMETRY,
            DISTANCE_AWAKE,
            DISTANCE_ASLEEP,
            PASS_AWAKE,
            PASS_ASLEEP
        ]
    );
    for table in &costs.tables {
        let listed: Vec<&String> = table.rows.iter().map(|(id, _)| id).collect();
        assert_eq!(listed, ids.iter().collect::<Vec<_>>(), "{}", table.title);
    }
    for table in &costs.tables[3..] {
        for (row, (id, cells)) in rows.all().iter().zip(&table.rows) {
            if row.pursues() || row.waits_for_her() {
                assert!(cells.iter().all(|cell| cell == DASH), "{id}");
            } else {
                assert_eq!(cells[0] == DASH, row.obstructs_within() > 0.0, "{id}");
                assert!(cells[1..].iter().all(|cell| cell != DASH), "{id}");
            }
        }
    }
    let (lines, problems) = moved(&costs.text, &costs);
    assert!(
        lines.is_empty() && problems.is_empty(),
        "{lines:?} {problems:?}"
    );
}

/// A row that waits for her is priced at a distance all the same, since that asks its data and no live event.
#[test]
fn a_sleeping_baby_feels_less_of_the_same_field() {
    let waits = row(|draft| draft.notice = Some(NoticeSpec::at(100.0)));
    let asleep = sensitivity_asleep();
    assert!(asleep > 0.0 && asleep < 1.0);
    let awake: f64 = at_distances(&waits, 1.0)[0].parse().unwrap();
    let sleeping: f64 = at_distances(&waits, asleep)[0].parse().unwrap();
    assert!(sleeping < awake, "{sleeping} {awake}");
}
