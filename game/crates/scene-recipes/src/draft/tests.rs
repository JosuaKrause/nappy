use super::*;

#[test]
fn a_draft_s_base_is_the_whole_city_without_what_the_draft_writes() {
    let recipe = Json::parse(
        r#"{"name": "n", "extent": {"scope": "stretch"}, "stretch": {}, "context": {},
        "setup": {"day": 6, "actors": [], "posters": [], "route_bag": {}, "task": {}}}"#,
    )
    .expect("good JSON");
    let base = base_of(&recipe);
    let expected = Json::parse(
        r#"{"name": "n", "extent": {"scope": "full"}, "setup": {"day": 6, "task": {}}}"#,
    )
    .expect("good JSON");
    assert_eq!(base.write("", true), expected.write("", true));
    let bare = base_of(&Json::parse(r#"{"name": "n"}"#).expect("good JSON"));
    assert!(bare.get("setup").is_none());
}
