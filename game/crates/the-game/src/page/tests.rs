use super::*;
use std::path::Path;

/// One that is named wrongly is never asked for, and nothing says so: she comes to a park and the page has not begun to fetch it.
#[test]
fn the_sheets_asked_for_ahead_are_sheets_of_the_bake() {
    let file =
        Path::new(env!("CARGO_MANIFEST_DIR")).join("../../../assets/atlases/membership.json");
    let file = std::fs::read_to_string(file).expect("the bake's own list");
    let file = base::Json::parse(&file).expect("the bake's own list");
    let groups = file.get("groups").and_then(base::Json::as_record);
    let groups = groups.expect("groups");
    for name in FIRST_SHEETS
        .iter()
        .chain(&LATER_SHEETS)
        .chain(&["mother", "father"])
    {
        assert!(groups.has(&(*name).to_owned()), "{name}");
    }
}
