use super::*;

const HER: SheetId = SheetId(0);
const HOUSE: SheetId = SheetId(1);

fn sheets() -> Sheets {
    let file = |address: &str| SheetFile {
        address: address.to_owned(),
    };
    Sheets::new(vec![file("her.png"), file("house.png")])
}

fn fetch(sheet: SheetId, address: &str) -> SheetOrder {
    SheetOrder::Fetch(sheet, address.to_owned())
}

#[test]
fn a_sheet_is_fetched_once_when_it_is_first_named() {
    let mut sheets = sheets();
    sheets.name(&[HER], 0.0);
    sheets.name(&[HER], 16.0);
    assert_eq!(sheets.take_orders(), [fetch(HER, "her.png")]);
    assert!(!sheets.is_here(HER));
    assert_eq!(sheets.now().coming, 1);
    sheets.came(HER, 100, 50);
    sheets.name(&[HER], 32.0);
    assert!(sheets.is_here(HER) && sheets.take_orders().is_empty());
    assert_eq!((sheets.now().held, sheets.now().bytes), (1, 100 * 50 * 4));
}

#[test]
fn a_sheet_nobody_draws_from_goes_after_a_while_and_comes_again() {
    let mut sheets = sheets();
    sheets.name(&[HER], 0.0);
    sheets.came(HER, 10, 10);
    sheets.take_orders();
    sheets.tidy(STAYS_MS);
    assert!(sheets.is_here(HER));
    sheets.tidy(STAYS_MS + 1.0);
    assert_eq!(sheets.take_orders(), [SheetOrder::LetGo(HER)]);
    assert_eq!((sheets.now().bytes, sheets.now().most_bytes), (0, 400));
    sheets.name(&[HER], STAYS_MS + 2.0);
    assert_eq!(sheets.take_orders(), [fetch(HER, "her.png")]);
}

#[test]
fn what_the_day_needs_stays_until_another_day() {
    let mut sheets = sheets();
    sheets.need(&[HER, HOUSE], 0.0);
    assert_eq!(sheets.ready(), (0, 2));
    sheets.came(HER, 10, 10);
    assert_eq!(sheets.ready(), (1, 2));
    sheets.came(HOUSE, 10, 10);
    sheets.take_orders();
    sheets.tidy(STAYS_MS * 10.0);
    assert!(sheets.take_orders().is_empty());
    sheets.need(&[HOUSE], STAYS_MS * 10.0);
    sheets.let_go_of_the_rest();
    sheets.tidy(STAYS_MS * 10.0);
    assert_eq!(sheets.take_orders(), [SheetOrder::LetGo(HER)]);
}

#[test]
fn one_that_does_not_come_is_asked_for_twice_and_then_after_a_while() {
    let mut sheets = sheets();
    sheets.name(&[HER], 0.0);
    sheets.take_orders();
    sheets.did_not_come(HER, "no net", 100.0);
    assert_eq!(sheets.take_orders(), [fetch(HER, "her.png")]);
    assert!(
        sheets.take_problems().is_empty(),
        "one slip is not worth a line"
    );
    sheets.did_not_come(HER, "no net", 200.0);
    sheets.name(&[HER], 200.0 + AGAIN_AFTER_MS - 1.0);
    assert!(sheets.take_orders().is_empty());
    assert_eq!(sheets.take_problems(), ["her.png did not load: no net"]);
    sheets.name(&[HER], 200.0 + AGAIN_AFTER_MS);
    assert_eq!(sheets.take_orders(), [fetch(HER, "her.png")]);
}

/// She may be far from what is drawn from it, and nobody names it there.
#[test]
fn what_the_day_needs_is_asked_for_again_though_nobody_draws_from_it() {
    let mut sheets = sheets();
    sheets.need(&[HER, HOUSE], 0.0);
    sheets.came(HOUSE, 10, 10);
    let mut now = 0.0;
    let mut waits = Vec::new();
    for _ in 0..6 {
        sheets.did_not_come(HER, "no net", now);
        sheets.take_orders();
        assert!(sheets.did_not_come(HER, "no net", now));
        let from = now;
        while sheets.take_orders().is_empty() {
            now += 500.0;
            sheets.tidy(now);
        }
        waits.push(now - from);
    }
    assert_eq!(
        waits,
        [5_000.0, 10_000.0, 20_000.0, 40_000.0, 40_000.0, 40_000.0]
    );
    sheets.came(HER, 10, 10);
    sheets.tidy(now + STAYS_MS);
    assert!(sheets.take_orders().is_empty() && sheets.missing() == 0);
}

/// One that was here and went is as one that never failed.
#[test]
fn a_sheet_that_came_starts_its_waits_anew() {
    let mut sheets = sheets();
    for from in [0.0, 100_000.0] {
        sheets.name(&[HER], from);
        assert!(!sheets.did_not_come(HER, "no net", from), "one slip");
        assert!(sheets.did_not_come(HER, "no net", from));
        sheets.take_orders();
        sheets.name(&[HER], from + AGAIN_AFTER_MS);
        assert_eq!(sheets.take_orders(), [fetch(HER, "her.png")]);
        sheets.came(HER, 10, 10);
        sheets.tidy(from + 60_000.0);
        sheets.take_orders();
    }
}

#[test]
fn a_lost_surface_asks_for_what_was_there_and_nothing_else() {
    let mut sheets = sheets();
    sheets.name(&[HER], 0.0);
    sheets.came(HER, 10, 10);
    sheets.take_orders();
    sheets.all_are_lost();
    assert_eq!(sheets.take_orders(), [fetch(HER, "her.png")]);
    assert!(!sheets.is_here(HER));
}

#[test]
fn a_number_no_file_answers_to_stops_nothing() {
    let mut sheets = sheets();
    let nobody = SheetId(9);
    sheets.name(&[nobody], 0.0);
    sheets.came(nobody, 10, 10);
    sheets.did_not_come(nobody, "no net", 0.0);
    assert!(sheets.take_orders().is_empty() && !sheets.is_here(nobody));
}

#[test]
fn what_is_held_from_the_start_is_fetched_by_itself_waited_for_and_never_let_go() {
    let mut sheets = sheets().holding(Some(HOUSE));
    sheets.tidy(0.0);
    assert_eq!(sheets.take_orders(), [fetch(HOUSE, "house.png")]);
    sheets.need(&[HER], 0.0);
    assert_eq!(sheets.ready(), (0, 2));
    sheets.did_not_come(HOUSE, "no net", 1.0);
    sheets.did_not_come(HOUSE, "no net", 2.0);
    sheets.take_orders();
    sheets.tidy(2.0 + AGAIN_AFTER_MS);
    assert_eq!(sheets.take_orders(), [fetch(HOUSE, "house.png")]);
    sheets.came(HOUSE, 8, 8);
    assert_eq!(sheets.ready(), (1, 2));
    sheets.tidy(STAYS_MS * 10.0);
    assert!(sheets.take_orders().is_empty() && sheets.is_here(HOUSE));
}

/// The start waits for no sheet that failed twice, and the page says so until it is there, however often it is asked for.
#[test]
fn a_sheet_the_day_needs_is_missing_from_its_second_failure_until_it_comes() {
    let mut sheets = sheets();
    sheets.need(&[HER], 0.0);
    sheets.name(&[HOUSE], 0.0);
    sheets.did_not_come(HER, "no net", 1.0);
    assert_eq!(sheets.missing(), 0);
    sheets.did_not_come(HER, "no net", 2.0);
    sheets.did_not_come(HOUSE, "no net", 2.0);
    sheets.did_not_come(HOUSE, "no net", 2.0);
    assert_eq!(sheets.missing(), 1);
    sheets.name(&[HER], 2.0 + AGAIN_AFTER_MS);
    assert_eq!(sheets.missing(), 1);
    sheets.came(HER, 8, 8);
    assert_eq!(sheets.missing(), 0);
}

#[test]
fn a_sheet_drawn_from_in_every_picture_is_never_let_go() {
    let mut sheets = sheets();
    sheets.name(&[HER], 0.0);
    sheets.came(HER, 10, 10);
    sheets.take_orders();
    let mut now = 0.0;
    while now <= STAYS_MS * 3.0 {
        sheets.name(&[HER], now);
        sheets.tidy(now);
        now += 1000.0;
    }
    assert!(sheets.take_orders().is_empty() && sheets.is_here(HER));
}

/// She turns a corner and comes back: a sheet fetched twice in that time costs more than one held.
#[test]
fn a_sheet_left_for_ten_seconds_is_still_there() {
    let mut sheets = sheets();
    sheets.name(&[HER], 0.0);
    sheets.came(HER, 10, 10);
    sheets.take_orders();
    sheets.tidy(10_000.0);
    sheets.name(&[HER], 10_000.0);
    assert!(sheets.take_orders().is_empty() && sheets.is_here(HER));
}

/// Those nobody asked for are among them: the start of the page says what it left for later.
#[test]
fn what_is_still_to_come_is_all_that_is_not_here() {
    let mut sheets = sheets();
    sheets.name(&[HER], 0.0);
    assert_eq!(sheets.still_to_come(), ["her.png", "house.png"]);
    sheets.came(HER, 10, 10);
    assert_eq!(sheets.still_to_come(), ["house.png"]);
}

/// A day's sheets are many, and a slow line that sends one after another would leave the last of them unheard past what a
/// fetch is given: they are asked for a few at a time, in the day's order, and what a picture draws waits for none of them.
#[test]
fn of_what_the_day_needs_a_few_are_on_their_way_at_once() {
    let names: Vec<String> = (0..AT_ONCE + 3).map(|line| format!("{line}.png")).collect();
    let files = names.iter().map(|name| SheetFile {
        address: name.clone(),
    });
    let mut sheets = Sheets::new(files.collect());
    let sheet = |line: usize| SheetId(u16::try_from(line).expect("a few"));
    let asked = |line: usize| fetch(sheet(line), &names[line]);
    let day: Vec<SheetId> = (0..AT_ONCE + 2).map(sheet).collect();
    sheets.need(&day, 0.0);
    let first: Vec<SheetOrder> = (0..AT_ONCE).map(asked).collect();
    assert_eq!(sheets.take_orders(), first);
    sheets.tidy(1.0);
    assert!(sheets.take_orders().is_empty());

    // One that a picture draws from does not wait its turn, and takes a place of the few.
    sheets.name(&[sheet(AT_ONCE + 1)], 2.0);
    assert_eq!(sheets.take_orders(), [asked(AT_ONCE + 1)]);
    sheets.came(sheet(0), 8, 8);
    sheets.tidy(3.0);
    assert!(sheets.take_orders().is_empty());
    sheets.came(sheet(1), 8, 8);
    sheets.tidy(4.0);
    assert_eq!(sheets.take_orders(), [asked(AT_ONCE)]);
    assert_eq!((sheets.ready(), sheets.missing()), ((2, AT_ONCE + 2), 0));
}

/// What waited its turn while another day began is not asked for any more.
#[test]
fn what_is_held_back_for_its_turn_is_still_waited_for() {
    let mut sheets = sheets();
    sheets.need(&[HER, HOUSE], 0.0);
    assert_eq!(sheets.ready(), (0, 2));
    sheets.take_orders();
    sheets.tidy(STAYS_MS * 10.0);
    assert!(sheets.take_orders().is_empty());
}

/// A line of which nothing comes: each fetch is given up after 30 s, twice, and asked for again a little later. Twice as many
/// silent sheets as there are places would hand these to each other for ever.
#[test]
fn a_sheet_never_asked_for_goes_before_those_that_failed() {
    let file = |number: usize| SheetFile {
        address: format!("{number}"),
    };
    let mut sheets = Sheets::new((0..31).map(file).collect());
    let day: Vec<SheetId> = (0..31).map(SheetId).collect();
    let is_silent = |sheet: SheetId| sheet.0 < 13;
    sheets.need(&day, 0.0);
    let mut coming: Vec<(SheetId, f64)> = Vec::new();
    let mut now = 0.0;
    while sheets.ready().0 < 18 {
        assert!(now < 400_000.0, "{:?} never came", sheets.still_to_come());
        for order in sheets.take_orders() {
            if let SheetOrder::Fetch(sheet, _) = order {
                let takes = if is_silent(sheet) { 30_000.0 } else { 1_000.0 };
                coming.push((sheet, now + takes));
            }
        }
        now += 500.0;
        let (over, on): (Vec<_>, Vec<_>) = coming.into_iter().partition(|(_, at)| now >= *at);
        coming = on;
        for (sheet, _) in over {
            if is_silent(sheet) {
                sheets.did_not_come(sheet, "nothing came", now);
            } else {
                sheets.came(sheet, 1, 1);
            }
        }
        sheets.tidy(now);
    }
}

/// Whoever waits tells a slow line from a silent one by these. A sheet that failed twice is not arriving, whatever comes of
/// it.
#[test]
fn the_pieces_of_what_is_needed_are_counted_until_it_fails() {
    let mut sheets = sheets();
    sheets.need(&[HER], 0.0);
    sheets.a_piece_came(HOUSE);
    assert_eq!(sheets.pieces(), 0, "nobody waits for this one");
    sheets.a_piece_came(HER);
    sheets.a_piece_came(HER);
    assert_eq!(sheets.pieces(), 2);
    sheets.did_not_come(HER, "no net", 0.0);
    sheets.a_piece_came(HER);
    assert_eq!(sheets.pieces(), 3, "one slip");
    sheets.did_not_come(HER, "no net", 0.0);
    sheets.a_piece_came(HER);
    assert_eq!(sheets.pieces(), 3);
    sheets.came(HER, 1, 1);
    sheets.a_piece_came(HER);
    assert_eq!(sheets.pieces(), 4);
}

/// From one day to the next only what is new is fetched, what both show stays, and what the new day cannot show goes at once,
/// but for what the picture behind the day's screen is still drawn from.
#[test]
fn a_new_day_fetches_what_is_new_and_lets_go_of_what_it_cannot_show() {
    let file = |address: &str| SheetFile {
        address: address.to_owned(),
    };
    let files = ["both", "yesterday", "behind the screen", "new"];
    let mut sheets = Sheets::new(files.map(file).to_vec());
    let [both, yesterday, behind, new] = [0, 1, 2, 3].map(SheetId);
    sheets.need(&[both, yesterday, behind], 0.0);
    for sheet in [both, yesterday, behind] {
        sheets.came(sheet, 10, 10);
    }
    sheets.take_orders();

    sheets.need(&[both, new], 1_000.0);
    sheets.let_go_of_the_rest();
    sheets.name(&[behind], 1_000.0);
    sheets.tidy(1_000.0);
    let orders = [fetch(new, "new"), SheetOrder::LetGo(yesterday)];
    assert_eq!(sheets.take_orders(), orders);
    assert!(sheets.is_here(both) && sheets.is_here(behind));
    sheets.tidy(1_001.0 + STAYS_MS);
    assert_eq!(sheets.take_orders(), [SheetOrder::LetGo(behind)]);
}

/// The title asks for what it shows alone, and the day behind it for the rest a moment later: what was held for the run
/// before is not fetched again.
#[test]
fn what_was_needed_stays_a_while_until_a_day_says_otherwise() {
    let mut sheets = sheets();
    sheets.need(&[HER, HOUSE], 0.0);
    sheets.came(HER, 10, 10);
    sheets.came(HOUSE, 10, 10);
    sheets.take_orders();
    sheets.need(&[HOUSE], 100_000.0);
    sheets.tidy(100_000.0);
    sheets.need(&[HER, HOUSE], 103_000.0);
    sheets.let_go_of_the_rest();
    sheets.tidy(103_000.0);
    assert!(sheets.take_orders().is_empty());
}
