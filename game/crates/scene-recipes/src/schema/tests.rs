use super::*;
use crate::tests::catalogue;

fn errors(text: &str) -> Vec<String> {
    let data = Json::parse(text).expect("the test writes good JSON");
    validate(&data, catalogue().lattice())
}

/// A recipe that is right, with `more` written over or beside its fields.
fn with(more: &str) -> Vec<String> {
    let data = Json::parse(
        r#"{"version": 1, "name": "n", "seed": 1, "extent": {"scope": "full"}, "city": {"context_seed": 2}}"#,
    )
    .expect("good JSON");
    let more = Json::parse(more).expect("the test writes good JSON");
    let mut all = data.as_record().expect("an object").clone();
    for (key, value) in more.as_record().expect("an object").iter() {
        all.insert(key.clone(), value.clone());
    }
    validate(&Json::Record(all), catalogue().lattice())
}

fn refused(more: &str, said: &str) {
    let errors = with(more);
    assert!(
        errors.iter().any(|error| error == said),
        "{said}: {errors:?}"
    );
}

#[test]
fn a_right_recipe_is_accepted() {
    assert!(with("{}").is_empty(), "{:?}", with("{}"));
}

#[test]
fn what_is_wrong_at_the_top_is_told_alone() {
    let said = errors(r#"{"extent": 3, "odd": 1}"#);
    assert_eq!(
        said,
        [
            "recipe.odd: unsupported field",
            "recipe.version: expected 1",
            "recipe.name: expected a nonempty string",
            "recipe.seed: expected an integer",
            "recipe.extent: expected an object",
        ]
    );
    refused(r#"{"version": 2}"#, "recipe.version: expected 1");
    refused(r#"{"version": 1.5}"#, "recipe.version: expected 1");
    refused(
        r#"{"name": "  "}"#,
        "recipe.name: expected a nonempty string",
    );
    refused(r#"{"seed": 1.5}"#, "recipe.seed: expected an integer");
    refused(r#"{"kind": "x"}"#, "recipe.kind: expected city or escape");
    refused(
        r#"{"classification": "x"}"#,
        "recipe.classification: expected normal or fixture",
    );
    refused(
        r#"{"expected_violations": 1}"#,
        "recipe.expected_violations: expected an array",
    );
    let diagnostic = "recipe.expected_violations: empty, duplicate or non-string diagnostic";
    for codes in [r#"[""]"#, "[1]", r#"["a", "a"]"#] {
        refused(
            &format!(r#"{{"classification": "fixture", "expected_violations": {codes}}}"#),
            diagnostic,
        );
    }
    refused(
        r#"{"expected_violations": ["a"]}"#,
        "recipe.expected_violations: normal scenes cannot waive checks",
    );
    for field in [
        "city", "anchors", "setup", "playback", "stretch", "draft", "context",
    ] {
        refused(
            &format!(r#"{{"{field}": 1}}"#),
            &format!("recipe.{field}: expected an object"),
        );
    }
}

#[test]
fn the_extent_and_the_draft_are_held() {
    let cases = [
        (
            r#"{"extent": {"scope": "x"}}"#,
            "extent.scope: expected full, bounded or stretch",
        ),
        (
            r#"{"extent": {"scope": "full", "x": 1}}"#,
            "extent.x: unsupported field",
        ),
        (
            r#"{"extent": {"scope": "full", "bounds": [0, 0, 1, 1]}}"#,
            "extent.bounds: only a bounded scope has bounds",
        ),
        (
            r#"{"extent": {"scope": "bounded", "bounds": [0, 0, 1.5, 1]}}"#,
            "extent.bounds: expected [x,y,width,height] in integer tiles",
        ),
        (
            r#"{"extent": {"scope": "bounded", "bounds": [0, 0, 0, 1]}}"#,
            "extent.bounds: expected positive bounds inside the city lattice",
        ),
        (
            r#"{"extent": {"scope": "bounded", "bounds": [-1, 0, 5, 5]}}"#,
            "extent.bounds: expected positive bounds inside the city lattice",
        ),
        (
            r#"{"extent": {"scope": "stretch"}}"#,
            "stretch: a stretch scope and a stretch object come together",
        ),
        (
            r#"{"stretch": {}}"#,
            "stretch: a stretch scope and a stretch object come together",
        ),
        (
            r#"{"context": {}}"#,
            "context: saved city context belongs to a stretch",
        ),
        (
            r#"{"extent": {"scope": "stretch"}, "stretch": {"tiles": {"road": [[0, 0, 1]]}}}"#,
            "context: a stretch requires explicit saved city context; draft it first",
        ),
        (
            r#"{"draft": {"include": [[1]]}}"#,
            "draft.include: a list of tiles [x, y] whose ground the draft adds",
        ),
        (r#"{"draft": {"x": 1}}"#, "draft.x: unsupported field"),
    ];
    for (more, said) in cases {
        refused(more, said);
    }
    assert!(with(r#"{"extent": {"scope": "bounded", "bounds": [0, 0, 5, 5]}}"#).is_empty());
}

#[test]
fn the_city_s_pins_are_held() {
    let cases = [
        (
            r#"{}"#,
            "city.context_seed: explicit construction context is required",
        ),
        (
            r#"{"context_seed": 1, "x": 1}"#,
            "city.x: unsupported field",
        ),
        (
            r#"{"context_seed": 1, "tree_moves": 1}"#,
            "city.tree_moves: expected an array",
        ),
        (
            r#"{"context_seed": 1, "tree_moves": [1]}"#,
            "city.tree_moves: expected from/to tile objects",
        ),
        (
            r#"{"context_seed": 1, "tree_moves": [{"from": [1, 1]}]}"#,
            "city.tree_moves: from/to must be integer tile pairs",
        ),
        (
            r#"{"context_seed": 1, "main_road": 2}"#,
            "city.main_road: spine requires three corridors of clearance",
        ),
        (
            r#"{"context_seed": 1, "main_road": 9}"#,
            "city.main_road: spine requires three corridors of clearance",
        ),
        (
            r#"{"context_seed": 1, "lots": 1}"#,
            "city.lots: expected an array",
        ),
        (
            r#"{"context_seed": 1, "lots": [1]}"#,
            "city.lots: expected objects",
        ),
        (
            r#"{"context_seed": 1, "lots": [{"blocks": [0, 0, 1, 1], "purpose": "burnt_out"}]}"#,
            "city.lots: requires blocks [x,y,w,h] and a starting purpose",
        ),
        (
            r#"{"context_seed": 1, "lots": [{"blocks": [10, 0, 2, 1], "purpose": "park"}]}"#,
            "city.lots: footprint outside the block lattice",
        ),
        (
            r#"{"context_seed": 1, "lots": [{"blocks": [0, 0, 2, 1], "purpose": "civic"}]}"#,
            "city.lots: built purposes require single blocks",
        ),
        (
            r#"{"context_seed": 1, "lots": [{"blocks": [0, 0, 2, 1], "purpose": "courtyard"}]}"#,
            "city.lots: apartment complexes require a 2 by 2 footprint",
        ),
        (
            r#"{"context_seed": 1, "lots": [{"blocks": [0, 0, 3, 1], "purpose": "park"}]}"#,
            "city.lots: unsupported calm-zone footprint",
        ),
        (
            r#"{"context_seed": 1, "lots": [{"blocks": [0, 0, 1, 1], "purpose": "park"}, {"blocks": [0, 0, 1, 1], "purpose": "park"}]}"#,
            "city.lots: overlapping pins",
        ),
        (
            r#"{"context_seed": 1, "precincts": [[0, 11, 0, 2]]}"#,
            "city.precincts: exactly shore and inland spans are required",
        ),
        (
            r#"{"context_seed": 1, "precincts": [[0], [0]]}"#,
            "city.precincts: spans are [axis,corridor,start,end]",
        ),
        (
            r#"{"context_seed": 1, "precincts": [[2, 1, 0, 2], [0, 1, 0, 2]]}"#,
            "city.precincts: invalid precinct span",
        ),
        (
            r#"{"context_seed": 1, "precincts": [[0, 12, 0, 2], [0, 1, 0, 2]]}"#,
            "city.precincts: invalid precinct span",
        ),
        (
            r#"{"context_seed": 1, "precincts": [[0, 1, 9, 11], [0, 1, 0, 2]]}"#,
            "city.precincts: invalid precinct span",
        ),
        (
            r#"{"context_seed": 1, "precincts": [[0, 1, 0, 1], [0, 1, 0, 2]]}"#,
            "city.precincts: invalid precinct span",
        ),
        (
            r#"{"context_seed": 1, "layouts": 1}"#,
            "city.layouts: expected an array",
        ),
        (
            r#"{"context_seed": 1, "layouts": [1]}"#,
            "city.layouts: expected objects",
        ),
        (
            r#"{"context_seed": 1, "layouts": [{"block": [1, 1]}]}"#,
            "city.layouts: requires integer block and seed",
        ),
        (
            r#"{"context_seed": 1, "layouts": [{"block": [1, 1], "seed": 1}, {"block": [1, 1], "seed": 2}]}"#,
            "city.layouts: duplicate pin [1.0, 1.0]",
        ),
        (
            r#"{"context_seed": 1, "dead_ends": [{"segment": [1, 1, 0], "end": "c"}]}"#,
            "city.dead_ends: requires segment [x,y,axis] and end a or b",
        ),
        (
            r#"{"context_seed": 1, "closures": [{"segment": [1, 1, 0], "kind": "park"}]}"#,
            "city.closures: requires segment [x,y,axis] and an ordinary street closure kind",
        ),
        (
            r#"{"context_seed": 1, "power_station": 1}"#,
            "city.power_station: expected an object",
        ),
        (
            r#"{"context_seed": 1, "power_station": {}}"#,
            "city.power_station: requires blocks [x,y,2,1] and door_block [x,y]",
        ),
        (
            r#"{"context_seed": 1, "power_station": {"blocks": [1, 1, 1, 2], "door_block": [1, 1]}}"#,
            "city.power_station: requires two horizontal interior blocks",
        ),
        (
            r#"{"context_seed": 1, "power_station": {"blocks": [0, 1, 2, 1], "door_block": [1, 1]}}"#,
            "city.power_station: requires two horizontal interior blocks",
        ),
        (
            r#"{"context_seed": 1, "power_station": {"blocks": [9, 1, 2, 1], "door_block": [1, 1]}}"#,
            "city.power_station: requires two horizontal interior blocks",
        ),
    ];
    for (city, said) in cases {
        refused(&format!(r#"{{"city": {city}}}"#), said);
    }
    let good = r#"{"city": {"context_seed": 1, "main_road": 3,
        "precincts": [[0, 11, 0, 2], [1, 1, 8, 10]],
        "lots": [{"blocks": [0, 0, 2, 2], "purpose": "courtyard"}],
        "power_station": {"blocks": [8, 9, 2, 1], "door_block": [8, 9]}}}"#;
    assert!(with(good).is_empty(), "{:?}", with(good));
}

#[test]
fn anchors_name_a_landmark_or_one_position() {
    let cases = [
        (
            r#"{"": "doorstep"}"#,
            "anchors: names must be nonempty strings",
        ),
        (r#"{"a": "x"}"#, "anchors.a: unknown landmark"),
        (
            r#"{"a": 1}"#,
            "anchors.a: expected landmark string or position object",
        ),
        (
            r#"{"a": {}}"#,
            "anchors.a: choose exactly one position form",
        ),
        (
            r#"{"a": {"tile": [1, 1], "world": [1, 1]}}"#,
            "anchors.a: choose exactly one position form",
        ),
        (
            r#"{"a": {"tile": [1.5, 1]}}"#,
            "anchors.a.tile: expected two coordinates",
        ),
        (
            r#"{"a": {"junction": [1, 1]}}"#,
            "anchors.a.side: expected a junction sidewalk corner",
        ),
        (
            r#"{"a": {"tile": [1, 1], "side": "northeast"}}"#,
            "anchors.a.side: requires a junction",
        ),
    ];
    for (anchors, said) in cases {
        refused(&format!(r#"{{"anchors": {anchors}}}"#), said);
    }
    let good = r#"{"anchors": {"a": {"world": [1.5, 1]}, "b": "power_station_door"}}"#;
    assert!(with(good).is_empty());
}

#[test]
fn a_stretch_s_pieces_are_held() {
    let said = |stretch: &str| {
        let mut errors = Vec::new();
        super::stretch(&Json::parse(stretch).expect("good JSON"), &mut errors);
        errors
    };
    let tiles = r#""tiles": {"road": [[0, 0, 1]]}"#;
    let cases = [
        (
            "",
            "buildings",
            "[1]",
            "stretch.buildings: expected objects",
        ),
        (
            "",
            "buildings",
            r#"[{"lot": [0, 0, 1, 4], "district": "civic", "variant": 1, "height": 0, "condition": "burnt"}]"#,
            "stretch.buildings: requires lot [x,y,w,h], a district, an integer variant, a height in tiles and a condition",
        ),
        (
            "",
            "buildings",
            r#"[{"lot": [0, 0, 1, 4], "district": "civic", "variant": 1, "height": 3, "condition": "burnt"}]"#,
            "stretch.buildings: a height is whole floors of 2 tiles, or a front yard's one",
        ),
        (
            "",
            "trees",
            "[[1]]",
            "stretch.trees: a street tree is its pit tile [x,y]",
        ),
        ("", "props", "[1]", "stretch.props: expected objects"),
        (
            "",
            "props",
            r#"[{"kind": "street_tree", "at": [1, 1]}]"#,
            "stretch.props: requires a kind, at [x,y], an integer variant and a positive scale",
        ),
        (
            "",
            "props",
            r#"[{"kind": "sack", "at": [1, 1], "scale": 0}]"#,
            "stretch.props: requires a kind, at [x,y], an integer variant and a positive scale",
        ),
        ("", "litter", "[1]", "stretch.litter: expected objects"),
        (
            "",
            "litter",
            r#"[{"kind": "x", "at": [1, 1]}]"#,
            "stretch.litter: requires a kind (newspaper, papers, cup, can, bottle, bag, pizza_box, apple, drift_across, drift_up) and at [x,y]",
        ),
        (
            "",
            "cracks",
            "[[0, 0, 3, 0]]",
            "stretch.cracks: a crack is [x, y, level 0-2, pattern 0-1]",
        ),
        (
            "",
            "cracks",
            "[[0, 0, 0, 2]]",
            "stretch.cracks: a crack is [x, y, level 0-2, pattern 0-1]",
        ),
    ];
    for (_, field, value, expected) in cases {
        let errors = said(&format!(r#"{{{tiles}, "{field}": {value}}}"#));
        assert_eq!(errors, [expected]);
    }
    for field in ["buildings", "trees", "props", "litter", "cracks"] {
        let errors = said(&format!(r#"{{{tiles}, "{field}": 1}}"#));
        assert_eq!(errors, [format!("stretch.{field}: expected an array")]);
    }
    let shapes = "stretch.tiles: expected an object of tile type -> [y, x_from, x_to] runs";
    assert_eq!(said(r#"{"tiles": {}}"#), [shapes]);
    assert_eq!(said("{}"), [shapes]);
    assert_eq!(
        said(r#"{"tiles": {"building": []}, "x": 1}"#),
        [
            "stretch.x: unsupported field",
            "stretch.tiles.building: not a walkable tile type"
        ]
    );
    assert_eq!(
        said(r#"{"tiles": {"road": 1}}"#),
        ["stretch.tiles.road: expected an array of runs"]
    );
    assert_eq!(
        said(r#"{"tiles": {"road": [[0, 2, 1]]}}"#),
        ["stretch.tiles.road: a run is [y, x_from, x_to] with x_from <= x_to"]
    );
}

/// As the old `strip_edges()`: what is a space or less is taken off a name, and no other white space.
#[test]
fn a_name_of_nothing_but_spaces_is_no_name() {
    let empty = "recipe.name: expected a nonempty string";
    refused(r#"{"name": " \t\n\u0001 "}"#, empty);
    assert!(with(r#"{"name": "\u00a0"}"#).is_empty());
}
