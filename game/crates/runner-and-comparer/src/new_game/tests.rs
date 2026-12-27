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

/// Places are the engine's bytes, the lowest first: read the other way round everybody would stand at nought.
#[test]
fn what_was_sent_is_read_by_its_bits() {
    let at = Vec2::new(1.5, -2.0);
    let (bits, right) = ("0000c03f000000c0", "0000803f00000000");
    let text = format!(
        "0\tdraws\t624.0\t{bits}\n0\tspawns\tneighbor\t{bits}{right}{bits}{right}\n0\tgoes in\t0\t\n7\tretires\t1\t\n"
    );
    let sent = [
        (0, Sent::Draws { at, reach: 624.0 }),
        (
            0,
            Sent::Spawns {
                row: "neighbor".to_owned(),
                at,
                facing: Vec2::RIGHT,
                way: vec![at, Vec2::RIGHT],
            },
        ),
        (0, Sent::GoesIn(0)),
        (7, Sent::Retires(1)),
    ];
    assert_eq!(sent_of(&text), Some(sent.to_vec()));
    for wrong in [
        "0\tdraws\t624.0",
        "0\tspawns\trow\t00",
        "0\tdances\t0\t",
        "x\tgoes in\t0\t",
    ] {
        assert_eq!(sent_of(wrong), None, "{wrong}");
    }
}
