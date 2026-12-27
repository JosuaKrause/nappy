use super::*;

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
