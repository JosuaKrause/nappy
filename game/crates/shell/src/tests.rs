//! What the page's HTML says by itself, which no code of the program writes.

use rows::texts;

/// Every text the HTML holds, in its order, without the style, the scripts and the comments, is one of the catalogue's:
/// the loading line before the program is there, the newer version's line, the button and the links, and what a browser
/// without script shows.
#[test]
fn what_is_written_in_the_page_is_the_catalogues() {
    let mut shown = include_str!("../page/index.html").to_owned();
    for (from, to) in [
        ("<!--", "-->"),
        ("<style", "</style>"),
        ("<script", "</script>"),
    ] {
        while let Some((before, rest)) = shown.split_once(from) {
            let after = rest.split_once(to).expect("it ends").1;
            shown = format!("{before}{after}");
        }
    }
    let written: Vec<&str> = shown
        .split('<')
        .filter_map(|tag| tag.split_once('>'))
        .map(|(_, text)| text.trim())
        .filter(|text| !text.is_empty())
        .collect();
    assert_eq!(
        written,
        [
            texts::PAGE_TITLE,
            texts::PAGE_LOADING,
            texts::PAGE_NEWER,
            texts::START_TIMES_SAVE,
            texts::PAGE_FIRST_LOOK,
            texts::PAGE_SAVE_FIGURES,
            texts::PAGE_SAVE_LOG,
            texts::PAGE_NEEDS_JAVASCRIPT,
        ]
    );
}
