use super::*;

/// A flag that is let pass unread plays another day.
#[test]
fn the_flags_of_a_head_are_read_as_the_page_reads_its_address() {
    let said = "--seed 4242 --day 6 --meters 0 45 --invincible";
    assert_eq!(query_of(said), "seed=4242&day=6&meters=0,45&invincible");
    assert_eq!(query_of("-"), "");
}

/// A mark that is told under another number would name the wrong order in every report.
#[test]
fn an_order_is_told_by_its_line_and_its_numbers() {
    let up = HerOrder::Warn(Alert::Now, 0.35, AlertSource::Events);
    let said = [U8(12), F64(2.0), F64(0.35), F64(1.0), F64(0.0)];
    assert_eq!(an_order(&up), said);
    assert_eq!(bits(&[true, false, true]), U8(5));
}
