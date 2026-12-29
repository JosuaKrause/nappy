use super::*;

fn page(query: &str) -> RunConfig {
    RunConfig::parse(&[], query, false, false, None, false)
}

#[test]
fn the_cap_is_read_from_the_query() {
    let cap = |query| dpr_cap(&page(query));
    assert_eq!(cap("?debug=1&dpr=1.5"), Some(1.5));
    assert_eq!(cap("debug=1&dpr=2"), Some(2.0));
    assert_eq!(cap("?dpr=1&debug=1&seed=4"), Some(1.0));
    assert_eq!(cap("?debug=1&dpr=1.23456"), Some(1.235));
    assert_eq!(cap("?debug=1&dpr=0.25"), Some(0.25));
    for none in [
        "?debug=1",
        "?debug=1&dpr=abc",
        "?debug=1&dpr=",
        "?debug=1&dpr=0",
        "?debug=1&dpr=0.1",
        "?debug=1&dpr=-1",
    ] {
        assert_eq!(cap(none), None, "{none}");
    }
}

#[test]
fn the_first_cap_decides_also_where_it_says_nothing() {
    assert_eq!(dpr_cap(&page("?debug=1&dpr=x&dpr=2")), None);
}

#[test]
fn a_page_that_shows_no_figures_is_not_asked() {
    assert_eq!(dpr_cap(&page("?dpr=1.5")), None);
}

#[test]
fn the_browser_says_whether_there_are_fingers() {
    assert!(has_touch(&page(""), true));
    assert!(!has_touch(&page(""), false));
}
