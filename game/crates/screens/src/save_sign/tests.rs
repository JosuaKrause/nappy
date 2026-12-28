use super::*;
use crate::text::tests::{drawn, pictures};
use paint::Pictures;

#[test]
fn it_shows_a_second_fades_and_is_struck_ten_seconds_by_the_newest_change_alone() {
    let mut sign = SaveSign::default();
    sign.hear(&Told::SaveWritten(1));
    sign.hear(&Told::SaveSettled {
        operation: 1,
        kept: true,
    });
    sign.step(0.5);
    assert_eq!(sign.alpha(), 1.0);
    sign.step(1.25);
    assert_eq!(sign.alpha(), 0.5);
    sign.hear(&Told::SaveWritten(2));
    sign.hear(&Told::SaveWritten(3));
    sign.hear(&Told::SaveSettled {
        operation: 3,
        kept: false,
    });
    sign.hear(&Told::SaveSettled {
        operation: 2,
        kept: true,
    });
    assert!(sign.is_struck);
    sign.step(9.0);
    assert_eq!(sign.alpha(), 1.0);
    sign.step(10.0);
    assert_eq!((sign.alpha(), sign.is_struck), (0.0, false));
}

/// The picture it draws, where, and how solid.
fn shown(sign: &SaveSign) -> Option<(String, Rect, f64)> {
    let shown = drawn(|paper, list| sign.draw(paper, list));
    shown.iter().find_map(|one| match &one.what {
        Shape::Picture { picture, on, .. } => Some((
            pictures().name(*picture).to_owned(),
            *on,
            f64::from(one.tint.a),
        )),
        _ => None,
    })
}

#[test]
fn a_change_not_kept_is_shown_struck_through_in_the_lower_right_and_fades() {
    let mut sign = SaveSign::default();
    assert_eq!(shown(&sign), None);
    sign.hear(&Told::SaveWritten(1));
    let (name, on, solid) = shown(&sign).expect("a disk");
    assert_eq!(name, "ui/save");
    assert_eq!(on, Rect::new(1208.0, 648.0, 48.0, 48.0));
    assert!((solid - 0.9).abs() < 1e-5);
    sign.hear(&Told::SaveSettled {
        operation: 1,
        kept: false,
    });
    assert_eq!(shown(&sign).expect("a disk").0, "ui/save_unavailable");
    sign.step(10.75);
    let (name, _, solid) = shown(&sign).expect("fading");
    assert_eq!(name, "ui/save_unavailable");
    assert!((solid - 0.45).abs() < 1e-5, "{solid}");
}

fn settled(operation: u32, kept: bool) -> Told {
    Told::SaveSettled { operation, kept }
}

#[test]
fn a_deletion_shows_the_disk_as_a_save_does() {
    let mut sign = SaveSign::default();
    sign.hear(&Told::SaveDeleted(1));
    assert_eq!(sign.alpha(), 1.0);
    sign.hear(&Told::SaveDeletionSettled {
        operation: 1,
        kept: false,
    });
    assert!(sign.is_struck());
    let mut sign = SaveSign::default();
    sign.hear(&Told::SaveDeleted(1));
    sign.hear(&Told::SaveDeletionSettled {
        operation: 1,
        kept: true,
    });
    sign.step(3.0);
    assert!(sign.is_idle());
}

#[test]
fn it_stands_as_long_as_a_change_is_unanswered_and_an_older_ones_answer_does_not_take_it_down() {
    let mut sign = SaveSign::default();
    sign.hear(&Told::SaveWritten(1));
    sign.hear(&Told::SaveWritten(2));
    sign.step(30.0);
    sign.hear(&settled(1, true));
    sign.step(30.0);
    assert_eq!(sign.alpha(), 1.0);
    sign.hear(&settled(2, true));
    sign.step(0.75);
    assert_eq!(sign.alpha(), 0.5);
}

#[test]
fn an_answer_to_a_change_it_never_saw_begin_shows_nothing() {
    let mut sign = SaveSign::default();
    sign.hear(&settled(7, false));
    assert!(sign.is_idle() && !sign.is_struck());
}

/// A change begun while the disk fades has it whole again, and one that is kept takes the strike off.
#[test]
fn a_change_while_it_fades_or_is_struck_begins_it_anew() {
    let mut sign = SaveSign::default();
    sign.hear(&Told::SaveWritten(1));
    sign.hear(&settled(1, true));
    sign.step(1.75);
    assert_eq!(sign.alpha(), 0.5);
    sign.hear(&Told::SaveWritten(2));
    assert_eq!(sign.alpha(), 1.0);
    sign.hear(&settled(2, false));
    sign.step(2.0);
    assert!(sign.is_struck());
    sign.hear(&Told::SaveWritten(3));
    sign.hear(&settled(3, true));
    assert!(!sign.is_struck());
    sign.step(2.5);
    assert!(sign.is_idle());
}
