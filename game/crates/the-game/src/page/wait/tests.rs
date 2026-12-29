use super::*;
use paint::SheetId;

/// So many are here, and so many pieces came of the rest.
struct Line {
    here: usize,
    pieces: u32,
}

impl DaySheets for Line {
    fn need(&mut self, _: &[SheetId], _: f64) {}
    fn let_go_of_the_rest(&mut self) {}
    fn name(&mut self, _: &[SheetId], _: f64) {}
    fn ready(&self) -> (usize, usize) {
        (self.here, 9)
    }
    fn missing(&self) -> usize {
        0
    }
    fn pieces(&self) -> u32 {
        self.pieces
    }
    fn take_problems(&mut self) -> Vec<String> {
        Vec::new()
    }
}

/// After how many seconds the wait is over, with a picture each `every` ms and `goes_on` changing the line before each.
fn is_over_after(every: f64, stands: bool, mut goes_on: impl FnMut(&mut Line, f64)) -> Option<f64> {
    let (mut wait, mut line) = (Wait::default(), Line { here: 3, pieces: 0 });
    let mut now = 5_000.0;
    while now < 1_000_000.0 {
        goes_on(&mut line, now - 5_000.0);
        if wait.is_over(&line, stands, now) {
            return Some((now - 5_000.0) / 1000.0);
        }
        now += every;
    }
    None
}

#[test]
fn it_is_over_at_once_where_everything_is_here() {
    assert_eq!(
        is_over_after(20.0, true, |line, _| line.here = 9),
        Some(0.0)
    );
}

#[test]
fn a_silent_line_is_waited_for_twenty_seconds_whether_or_not_anybody_stands_there() {
    for stands in [true, false] {
        assert_eq!(is_over_after(20.0, stands, |_, _| {}), Some(20.0));
    }
}

/// A slow line sends a piece now and then for minutes.
#[test]
fn a_line_that_sends_is_waited_for_until_all_is_here() {
    let slow = |line: &mut Line, since: f64| {
        line.pieces = (since / 1_500.0) as u32;
        line.here = if since < 180_000.0 { 3 } else { 9 };
    };
    assert_eq!(is_over_after(20.0, true, slow), Some(180.0));
}

/// Silences of 10 s with a piece between them: whoever stands there has seen 20 s of nothing before long.
#[test]
fn many_silences_are_one_wait() {
    let falters = |line: &mut Line, since: f64| line.pieces = (since / 10_000.0) as u32;
    let over = is_over_after(20.0, true, falters).expect("it ends");
    assert!((20.0..30.0).contains(&over), "{over}");
    assert_eq!(is_over_after(20.0, false, falters), None, "nobody waits");
}

/// A page behind another tab draws no picture for minutes and hears nothing meanwhile.
#[test]
fn a_page_that_was_hidden_does_not_blame_the_line() {
    let (mut wait, line) = (Wait::default(), Line { here: 3, pieces: 0 });
    assert!(!wait.is_over(&line, true, 0.0));
    assert!(!wait.is_over(&line, true, 600_000.0));
}
