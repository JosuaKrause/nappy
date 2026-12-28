use super::*;
use crate::tests::catalogue;
use base::OrderedMap;

/// A saved city that is right and holds nothing: the fields all there, one row of building for each row of tiles.
fn saved() -> OrderedMap<String, Json> {
    let lattice = catalogue().lattice().clone();
    let size = lattice.map_tiles();
    let junctions = (CITY_BLOCKS.x + 1) * (CITY_BLOCKS.y + 1);
    let list = |count: i32, value: &str| format!("[{}]", vec![value; count as usize].join(","));
    let row = format!(r#"[["building", {}]]"#, size.x);
    let mut text = format!(
        r#"{{"size": [{}, {}], "seed": 1, "main_road": 3, "home_block": [1, 1], "power_station_door_key": [0, 0, 0],
        "tiles": {}, "region_of_junction": {}, "region_has_calm": {}"#,
        size.x,
        size.y,
        list(size.y, &row),
        list(junctions, "-1"),
        list(REGION_COUNT as i32, "0"),
    );
    for field in RECTS {
        text += &format!(r#", "{field}": [0, 0, 0, 0]"#);
    }
    for field in RECT_LISTS {
        text += &format!(r#", "{field}": []"#);
    }
    for field in [
        "blocks",
        "zones",
        "precincts",
        "built_over",
        "boundary_wall_at_a",
        "trees",
        "absent_segments",
    ] {
        text += &format!(r#", "{field}": []"#);
    }
    text += "}";
    Json::parse(&text)
        .expect("good JSON")
        .as_record()
        .expect("an object")
        .clone()
}

fn errors(field: &str, value: &str) -> Vec<String> {
    let mut data = saved();
    data.insert(field.to_owned(), Json::parse(value).expect("good JSON"));
    validate(&Json::Record(data), catalogue().lattice())
}

fn refused(field: &str, value: &str, expected: &str) {
    let errors = errors(field, value);
    assert_eq!(errors, [expected], "{field} {value}");
}

#[test]
fn a_right_saved_city_is_accepted_and_every_field_is_owed() {
    let data = Json::Record(saved());
    assert_eq!(validate(&data, catalogue().lattice()), Vec::<String>::new());
    let none = validate(
        &Json::parse(r#"{"x": 1}"#).expect("good JSON"),
        catalogue().lattice(),
    );
    assert_eq!(none.len(), 1 + fields().len());
    assert_eq!(none[0], "context.x: unknown field");
    assert_eq!(none[1], "context.size: required");
}

#[test]
fn a_field_of_the_wrong_kind_is_refused() {
    for field in PAIRS {
        refused(
            field,
            "[1]",
            &format!("context.{field}: expected integer pair"),
        );
    }
    refused(
        "power_station_door_key",
        "[1]",
        "context.power_station_door_key: expected segment key",
    );
    refused("seed", "1.5", "context.seed: expected integer");
    refused("main_road", "1.5", "context.main_road: expected integer");
    for field in RECTS {
        refused(
            field,
            "[1]",
            &format!("context.{field}: expected tile rectangle"),
        );
    }
    for field in [
        "tiles",
        "blocks",
        "trees",
        "region_has_calm",
        "building_rects",
    ] {
        refused(field, "1", &format!("context.{field}: expected array"));
    }
}

#[test]
fn what_does_not_fit_the_lattice_is_refused() {
    refused(
        "size",
        "[1, 1]",
        "context.size: must fit the street lattice",
    );
    let outside = "context: home block or main road outside the lattice";
    for (field, value) in [
        ("home_block", "[11, 0]"),
        ("home_block", "[-1, 0]"),
        ("main_road", "-1"),
        ("main_road", "12"),
    ] {
        refused(field, value, outside);
    }
    for field in RECTS {
        refused(
            field,
            "[-1, 0, 2, 2]",
            &format!("context.{field}: rectangle outside map"),
        );
        refused(
            field,
            "[0, 0, -1, 0]",
            &format!("context.{field}: rectangle outside map"),
        );
    }
    for field in RECT_LISTS {
        refused(
            field,
            "[[1]]",
            &format!("context.{field}: expected integer quadruples"),
        );
        refused(
            field,
            "[[0, 0, 0, 1]]",
            &format!("context.{field}: rectangle outside its lattice"),
        );
    }
    refused(
        "zones",
        "[[10, 0, 2, 1]]",
        "context.zones: rectangle outside its lattice",
    );
    refused(
        "absent_segments",
        "[[99, 0, 0]]",
        "context.absent_segments: invalid segment",
    );
    refused("trees", "[[1]]", "context.trees: expected tile pairs");
    refused("trees", "[[-1, 0]]", "context.trees: tile outside a street");
}

#[test]
fn regions_and_walls_are_held() {
    let junctions = (CITY_BLOCKS.x + 1) * (CITY_BLOCKS.y + 1);
    let regions = |value: &str| format!("[{}]", vec![value; junctions as usize].join(","));
    for value in ["-2", "4"] {
        let errors = errors("region_of_junction", &regions(value));
        assert_eq!(
            errors[0],
            "context.region_of_junction: invalid region value"
        );
    }
    assert_eq!(
        errors("region_has_calm", "[2, 0, 0, 0]"),
        ["context.region_has_calm: invalid region value"]
    );
    assert_eq!(
        errors("region_has_calm", "[0.5, 0, 0, 0]"),
        ["context.region_has_calm: expected integers"]
    );
    refused(
        "region_has_calm",
        "[0]",
        "context.regions: wrong lattice dimensions",
    );
    refused(
        "region_of_junction",
        "[0]",
        "context.regions: wrong lattice dimensions",
    );
    refused(
        "built_over",
        "[1]",
        "context.built_over: expected segment objects",
    );
    refused(
        "built_over",
        r#"[{"segment": [1, 1, 0]}]"#,
        "context.built_over: expected tile rectangle",
    );
    refused(
        "built_over",
        r#"[{"segment": [99, 1, 0], "rect": [0, 0, 1, 1]}]"#,
        "context.built_over: invalid segment",
    );
    refused(
        "boundary_wall_at_a",
        r#"[{"segment": [1, 1, 0]}]"#,
        "context.boundary_wall_at_a: expected boolean",
    );
}

const LAYOUT: &str = r#""open_rect": [0,0,0,0], "playground": [0,0,0,0], "square": [0,0,0,0], "alley": [0,0,0,0], "passage": [0,0,0,0]"#;

fn block(steps: &str, layout: &str) -> String {
    format!(r#"{{"at": [1, 1], "steps": {steps}, "forced_open_on": 0, "layout": {{{layout}}}}}"#)
}

#[test]
fn a_saved_block_is_held() {
    let good = block(r#"[["park", 1, "scheduled"]]"#, LAYOUT);
    assert!(errors("blocks", &format!("[{good}]")).is_empty());
    refused(
        "blocks",
        "[{}]",
        "context.blocks: expected at, steps, layout and forced_open_on",
    );
    refused(
        "blocks",
        &format!("[{good}, {good}]"),
        "context.blocks: duplicate or out-of-bounds block",
    );
    refused(
        "blocks",
        &format!("[{}]", block("[]", LAYOUT)),
        "context.blocks.steps: empty arc",
    );
    refused(
        "blocks",
        &format!("[{}]", block("[[1]]", LAYOUT)),
        "context.blocks.steps: expected [purpose, day, cause]",
    );
    for steps in [
        r#"[["x", 1, "fire"]]"#,
        r#"[["park", 1.5, "fire"]]"#,
        r#"[["park", 1, "x"]]"#,
    ] {
        refused(
            "blocks",
            &format!("[{}]", block(steps, LAYOUT)),
            "context.blocks.steps: unknown purpose, day or cause",
        );
    }
    let step = r#"[["park", 1, "scheduled"]]"#;
    for field in LAYOUT_RECTS {
        let without = LAYOUT.replace(&format!(r#""{field}""#), r#""x""#);
        refused(
            "blocks",
            &format!("[{}]", block(step, &without)),
            &format!("context.blocks.layout.{field}: expected rectangle"),
        );
    }
    let more = |value: &str| {
        format!(
            "[{}]",
            block(step, &format!(r#"{LAYOUT}, "more_passages": {value}"#))
        )
    };
    refused(
        "blocks",
        &more("1"),
        "context.blocks.layout.more_passages: expected a list of rectangles",
    );
    refused(
        "blocks",
        &more("[[1]]"),
        "context.blocks.layout.more_passages: expected rectangle",
    );
    let monument = format!(
        "[{}]",
        block(
            step,
            &format!(r#"{LAYOUT}, "monument": [0,0,1,1], "monument_kind": "x""#)
        )
    );
    refused(
        "blocks",
        &monument,
        "context.blocks.layout.monument: expected rectangle and a monument_kind",
    );
}

#[test]
fn no_block_ground_is_larger_than_the_map() {
    let size = catalogue().lattice().map_tiles();
    let (wide, high) = (size.x, size.y);
    let step = r#"[["park", 1, "scheduled"]]"#;
    // The errors of blocks that each have `rect` as their `field`, the other rects empty.
    let given = |field: &str, rects: &[String]| {
        let blocks: Vec<String> = rects
            .iter()
            .enumerate()
            .map(|(at, rect)| {
                let mut layout = LAYOUT.to_owned();
                let empty = format!(r#""{field}": [0,0,0,0]"#);
                let asked = format!(r#""{field}": {rect}"#);
                if field == "more_passages" {
                    layout = format!(r#"{layout}, "more_passages": [{rect}]"#);
                } else if field == "monument" {
                    layout = format!(r#"{layout}, {asked}, "monument_kind": "statue""#);
                } else {
                    layout = layout.replace(&empty, &asked);
                }
                block(step, &layout).replace("[1, 1]", &format!("[{at}, 1]"))
            })
            .collect();
        errors("blocks", &format!("[{}]", blocks.join(",")))
    };
    let whole = format!("[0, 0, {wide}, {high}]");
    let one_tile = "[0, 0, 1, 1]".to_owned();
    for field in LAYOUT_RECTS
        .into_iter()
        .chain(["more_passages", "monument"])
    {
        let larger = format!("context.blocks.layout.{field}: larger than the map");
        assert!(
            given(field, std::slice::from_ref(&whole)).is_empty(),
            "{field}"
        );
        for rect in [
            format!("[0, 0, {}, 1]", wide + 1),
            format!("[0, 0, 1, {}]", high + 1),
        ] {
            assert_eq!(given(field, &[rect]), std::slice::from_ref(&larger));
        }
        // Told once, however many blocks come after.
        let together = format!("context.blocks.layout.{field}: together larger than the map");
        assert_eq!(
            given(field, &[whole.clone(), one_tile.clone(), one_tile.clone()]),
            [together]
        );
        // A rect with a side under nothing covers no tile, whatever its two sides make of each other.
        let under = format!("[0, 0, -{wide}, -{high}]");
        assert!(given(field, &[whole.clone(), under]).is_empty(), "{field}");
    }
    // Each kind of ground is added up by itself, the two lists of passages as one kind.
    let both = LAYOUT
        .replace(
            r#""open_rect": [0,0,0,0]"#,
            &format!(r#""open_rect": {whole}"#),
        )
        .replace(r#""square": [0,0,0,0]"#, &format!(r#""square": {whole}"#));
    assert!(errors("blocks", &format!("[{}]", block(step, &both))).is_empty());
    let passages = LAYOUT.replace(r#""passage": [0,0,0,0]"#, &format!(r#""passage": {whole}"#));
    let passages = format!(r#"{passages}, "more_passages": [{one_tile}]"#);
    assert_eq!(
        errors("blocks", &format!("[{}]", block(step, &passages))),
        ["context.blocks.layout.more_passages: together larger than the map"]
    );
}

#[test]
fn every_row_of_tiles_covers_the_map() {
    let size = catalogue().lattice().map_tiles();
    let rows = |row: &str| {
        let good = format!(r#"[["road", {}]]"#, size.x);
        let mut rows = vec![good; size.y as usize];
        rows[0] = row.to_owned();
        format!("[{}]", rows.join(","))
    };
    refused("tiles", "[]", "context.tiles: missing rows");
    let cover = "context.tiles: row does not cover the map";
    assert_eq!(
        errors("tiles", &rows("1")),
        ["context.tiles: expected rows of [type, length] runs"]
    );
    assert_eq!(
        errors("tiles", &rows("[[1]]")),
        ["context.tiles: malformed run", cover]
    );
    for run in [r#"[["x", 1]]"#, r#"[["road", 0]]"#, r#"[["road", 1.5]]"#] {
        assert_eq!(
            errors("tiles", &rows(run)),
            ["context.tiles: unknown type or nonpositive length", cover]
        );
    }
    assert_eq!(errors("tiles", &rows(r#"[["road", 1]]"#)), [cover]);
}
