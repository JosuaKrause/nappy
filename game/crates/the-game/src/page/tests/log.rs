//! The run's log on the page: what stands in it and in which order, which run it is of, and the file the page's link saves.

use super::*;

const HEAD: &str = "nappy run log  2026-01-31T17:05:09  version ";

fn evening(page: &Page) -> bool {
    page.front.stands() == Stands::Summary
}

fn is_out(page: &Page) -> bool {
    page.front.stands() == Stands::Nothing && is_walked(page)
}

/// Where the first line with `what` in it stands, from line `from` on.
fn line_with(lines: &[String], what: &str, from: usize) -> usize {
    let found = lines[from..].iter().position(|line| line.contains(what));
    found.map_or_else(|| panic!("no {what:?} in {lines:#?}"), |at| from + at)
}

/// The names under which the browser keeps the logs.
fn kept_logs(browser: &Browser) -> Vec<String> {
    let kept = browser.kept.borrow();
    let logs = kept.keys().filter(|name| name.contains("nappy-log-"));
    logs.cloned().collect()
}

#[test]
fn a_lost_day_stands_above_the_nerve_it_cost_and_the_next_dawn_under_its_own_header() {
    let (mut page, mut desk) = Desk::walked("day=5&daylight=0.01", WIDE, false);
    desk.until(&mut page, 600, evening);
    // The next day dawns behind the evening's screen, and nothing of it is written yet.
    for _ in 0..30 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    let evening_of = desk.page.lines.len();
    let reason = play_of(&page).evening().expect("it is over").title.clone();
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 300, is_out);
    let lines = &desk.page.lines;
    assert!(lines[0].starts_with(HEAD), "{}", lines[0]);
    let first = line_with(lines, "day 5  act 2  run seed 4242  city seed 4242", 0);
    let closed = line_with(lines, "  plan     closed: ", first);
    let start = line_with(lines, "  start    doorstep", closed);
    let lost = line_with(lines, "  lost     lost_timeout", start);
    assert!(
        lines[lost].contains(&format!(" — {reason} | ")),
        "{}",
        lines[lost]
    );
    let nerve = line_with(lines, "  nerve    spent a nerve on day 5", lost);
    let second = line_with(lines, "day 5  act 2", nerve);
    assert!(nerve < evening_of && second >= evening_of);
    let neighbor = |from| line_with(lines, "the neighbor leaves for work", from);
    assert!(neighbor(first) < start);
    assert!(neighbor(start) > second, "the second dawn is under its day");
    line_with(lines, "  start    doorstep", second);
}

fn heads(desk: &Desk) -> usize {
    let lines = desk.page.lines.iter();
    lines.filter(|line| line.starts_with(HEAD)).count()
}

/// The city is made anew, and stands.
fn stands_again(page: &mut Page, desk: &mut Desk) {
    while !matches!(page.stage, Some(Stage::Walked(_))) || evening(page) {
        assert!(desk.picture < 3000, "it never comes to a start");
        desk.show(page, 0, 0.0, &[]);
    }
}

#[test]
fn a_run_that_goes_back_to_its_checkpoint_goes_on_in_its_log() {
    let (mut page, mut desk) = Desk::walked("day=11&nerves=1&daylight=0.002", WIDE, false);
    desk.until(&mut page, 600, evening);
    desk.press(&mut page, Key::Space);
    stands_again(&mut page, &mut desk);
    assert_eq!(heads(&desk), 1);
    let back = line_with(&desk.page.lines, "out of nerves on day 11", 0);
    line_with(&desk.page.lines, "day 1  act 1", back);
}

#[test]
fn a_run_begun_anew_has_a_log_of_its_own() {
    let (mut page, mut desk) = Desk::open_at(table(), "", WIDE, false);
    stands_again(&mut page, &mut desk);
    desk.now += 2000.0;
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, |page| page.front.stands() != Stands::Title);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 900, is_out);
    desk.press(&mut page, Key::Escape);
    desk.press(&mut page, Key::Sign('R'));
    stands_again(&mut page, &mut desk);
    assert_eq!(heads(&desk), 2);
    // What throwing the last run away did is of that run.
    let deleted = line_with(&desk.page.lines, "deleted the save", 0);
    assert!(deleted < line_with(&desk.page.lines, HEAD, 1));
}

/// What the link saves: this run as it stands, behind those of the visits before, though the page was closed in mid-day.
#[test]
fn the_file_holds_the_runs_of_every_visit() {
    let browser = Browser::default();
    let visit = |query: &str| {
        let browser = browser.clone();
        let (mut page, mut desk) = Desk::open_in(browser, table(), query, WIDE, false);
        while !matches!(page.stage, Some(Stage::Walked(_))) {
            desk.show(&mut page, 0, 0.0, &[]);
        }
        desk.show(&mut page, 1, 0.0, &[]);
        (page, desk)
    };
    let (page, desk) = visit("day=5&no-title");
    let first = page.log_file(&desk.store).expect("this page keeps a log");
    assert_eq!(first, desk.page.lines.join("\n") + "\n");
    let (page, desk) = visit("day=6&no-title");
    let both = page.log_file(&desk.store).expect("this page keeps a log");
    let second = desk.page.lines.join("\n") + "\n";
    assert_eq!(both, format!("{first}\n{second}"));
    assert!(second.contains("day 6  act 2"));
    // What became of these writes is not said of the save.
    assert!(!kept_logs(&browser).is_empty());
    assert!(!both.contains("kept the save"));
}

/// The page's own link still has what the page knows.
#[test]
fn who_refuses_a_log_has_the_pages_own_lines_alone() {
    let (mut page, mut desk) = Desk::open("day=5&no-telemetry", WIDE, false);
    desk.sheets.problems.push("one did not load".to_owned());
    while !matches!(page.stage, Some(Stage::Walked(_))) {
        desk.show(&mut page, 0, 0.0, &[]);
    }
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(desk.page.lines[0], "one did not load");
    assert!(!desk.page.lines.iter().any(|line| line.contains("act 2")));
    assert_eq!(page.log_file(&desk.store), None);
    assert!(kept_logs(&desk.browser).is_empty());
}

/// What the page alone knows stands in the open log under its own kind: what did not load, and what no sheet has.
#[test]
fn what_the_page_alone_knows_stands_in_the_log() {
    let table = without(|line| line.starts_with("props/chalk_mark "));
    let (mut page, mut desk) = Desk::open_with(table, "day=5", WIDE, false);
    desk.sheets.problems.push("one did not load".to_owned());
    while !matches!(page.stage, Some(Stage::Walked(_))) {
        desk.show(&mut page, 0, 0.0, &[]);
    }
    desk.show(&mut page, 1, 0.0, &[]);
    let lines = &desk.page.lines;
    for said in [
        "  page     one did not load",
        "  page     no sheet has the picture props/chalk_mark",
    ] {
        assert!(
            lines.iter().any(|line| line.ends_with(said)),
            "{said}: {lines:#?}"
        );
    }
}
