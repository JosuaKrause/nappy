use super::*;

#[test]
fn a_file_is_asked_for_where_the_page_says_it_lies() {
    let names = Names::read(
        r#"{"pictures.txt": "pictures.0a.txt", "sheets/ui.webp": "sheets/ui.1b.webp"}"#,
    );
    assert_eq!(names.of("sheets/ui.webp"), "sheets/ui.1b.webp");
    assert_eq!(names.of("pictures.txt"), "pictures.0a.txt");
}

/// A try-out page names nothing, and one that names a file wrongly still has the others.
#[test]
fn what_the_page_does_not_name_lies_under_its_own_name() {
    for text in ["{}", "", "no record", "[1]", r#"{"noise.png": 3}"#] {
        assert_eq!(Names::read(text).of("noise.png"), "noise.png", "{text}");
    }
}
