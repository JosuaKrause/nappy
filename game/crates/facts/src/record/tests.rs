//! The form of a file: the numbers by their bits, the fields of a form, and what a reader turns away.

use super::*;

#[test]
fn a_number_comes_back_to_the_bit() {
    for number in [
        0.0,
        -0.0,
        0.1,
        1.0 / 3.0,
        f64::INFINITY,
        f64::MIN_POSITIVE,
        1e300,
    ] {
        assert_eq!(
            from_bits(&bits(number)).map(f64::to_bits),
            Some(number.to_bits())
        );
    }
    assert_eq!(bits(1.0), Json::Text("3ff0000000000000".into()));
    assert_eq!(from_bits(&Json::Text("3ff".into())), None);
}

/// Every form that is a result has a name of its own, and no form names a field twice.
#[test]
fn a_form_names_each_field_once() {
    fn look(form: &Form) {
        for (at, field) in form.fields.iter().enumerate() {
            assert!(
                form.fields[..at]
                    .iter()
                    .all(|other| other.name != field.name),
                "{}.{}",
                form.name,
                field.name
            );
            inside(field.written);
        }
    }
    fn inside(written: Written) {
        match written {
            Written::Of(form) => look(form),
            Written::Maybe(one) | Written::List(one) => inside(*one),
            Written::Pairs(one, other) => {
                inside(*one);
                inside(*other);
            }
            Written::YesNo
            | Written::Whole
            | Written::Bits
            | Written::Text
            | Written::Named(_)
            | Written::Place
            | Written::Tile
            | Written::Area
            | Written::Tiles
            | Written::Street
            | Written::Disc
            | Written::Bytes => {}
        }
    }
    for (at, form) in RESULTS.iter().enumerate() {
        assert!(
            RESULTS[..at].iter().all(|other| other.name != form.name),
            "{}",
            form.name
        );
        look(form);
    }
}

const fn one(name: &'static str, written: Written) -> FormField {
    FormField {
        name,
        written,
        old: "",
    }
}

const PAIR: Form = Form {
    name: "pair",
    old: "",
    fields: &[one("tile", Written::Tile)],
};

const KINDS: Form = Form {
    name: "kinds",
    old: "",
    fields: &[
        one("yes", Written::YesNo),
        one("whole", Written::Whole),
        one("bits", Written::Bits),
        one("name", Written::Named("Side")),
        one("street", Written::Street),
        one("bytes", Written::Bytes),
        one("none", Written::Maybe(&Written::Tile)),
        one("places", Written::List(&Written::Place)),
        one("lookup", Written::Pairs(&Written::Whole, &Written::Text)),
        one("record", Written::Of(&PAIR)),
    ],
};

const GOOD: &str = r#"{"yes":true,"whole":3,"bits":"3ff0000000000000","name":"SIDE_AMBER","street":[1,2,0],
    "bytes":"0aff","none":null,"places":[["3ff0000000000000","0000000000000000"]],"lookup":[[1,"a"],[2,"b"]],
    "record":{"tile":[3,4]}}"#;

fn value(text: &str) -> Json {
    Json::parse(text).expect("the text is JSON")
}

/// Where the reader stops on `GOOD` with `from` turned into `to`.
fn stops_at(from: &str, to: &str) -> String {
    let text = GOOD.replacen(from, to, 1);
    assert_ne!(text, GOOD, "{from} is in the good text");
    check(&value(&text), &KINDS).expect_err("a fault").at
}

#[test]
fn a_value_that_fits_its_form_is_read() {
    assert_eq!(check(&value(GOOD), &KINDS), Ok(()));
}

#[test]
fn a_field_that_is_missing_or_unknown_is_named() {
    assert_eq!(stops_at(r#""yes":true,"#, ""), "value.yes");
    assert_eq!(
        stops_at(r#""yes":true"#, r#""yes":true,"more":1"#),
        "value.more"
    );
}

#[test]
fn each_way_of_writing_turns_away_what_it_is_not() {
    for (from, to, at) in [
        (r#""yes":true"#, r#""yes":1"#, "value.yes"),
        (r#""whole":3"#, r#""whole":3.5"#, "value.whole"),
        (
            "3ff0000000000000\",\"name",
            "3FF0000000000000\",\"name",
            "value.bits",
        ),
        (r#""SIDE_AMBER""#, "1", "value.name"),
        ("[1,2,0]", "[1,2,2]", "value.street"),
        (r#""0aff""#, r#""0af""#, "value.bytes"),
        (r#""none":null"#, r#""none":[1]"#, "value.none"),
        (r#""0000000000000000"]]"#, r#"0]]"#, "value.places[0][1]"),
        (r#"[2,"b"]"#, r#"[2]"#, "value.lookup[1]"),
        (r#""tile":[3,4]"#, r#""tile":[3,4,5]"#, "value.record.tile"),
    ] {
        assert_eq!(stops_at(from, to), at, "{to}");
    }
}

#[test]
fn a_file_comes_back_with_its_head_and_its_value() {
    let head = FileHead {
        result: "run".into(),
        seed: 4_294_967_295,
        day: 3,
    };
    let text = write_file(&RunState::new(), &head);
    assert!(
        text.starts_with(r#"{"form":1,"result":"run","seed":4294967295,"day":3,"value":{"data":""#),
        "{text}"
    );
    let (read, data) = read_file(&text, "run", &RUN_FORM).expect("the file is read");
    assert_eq!(read, head);
    assert!(data.get("data").is_some());
}

#[test]
fn a_file_of_another_form_or_result_is_turned_away() {
    let good = r#"{"form":1,"result":"pair","seed":1,"day":0,"value":{"tile":[1,2]}}"#;
    assert!(read_file(good, "pair", &PAIR).is_ok());
    for (from, to, at) in [
        (r#""form":1"#, r#""form":2"#, "form"),
        (r#""result":"pair""#, r#""result":"other""#, "result"),
        (r#""seed":1"#, r#""seed":"1""#, "seed"),
        (r#""day":0,"#, "", "day"),
        (r#""day":0"#, r#""day":0,"build":"x""#, "build"),
    ] {
        let text = good.replacen(from, to, 1);
        assert_eq!(read_file(&text, "pair", &PAIR).expect_err("a fault").at, at);
    }
    assert!(read_file("not JSON", "pair", &PAIR).is_err());
}

/// Where the reader stops on a lone value written as `written`, for the ways of writing `KINDS` has no field for.
fn stops(written: Written, text: &str) -> Option<String> {
    check_written(&value(text), written, "v")
        .err()
        .map(|fault| fault.at)
}

#[test]
fn bits_are_sixteen_small_digits_and_bytes_are_hex_pairs() {
    let bits = |text: &str| stops(Written::Bits, &format!(r#""{text}""#));
    assert_eq!(bits("3ff0000000000000"), None);
    for wrong in ["3ff", "3FF0000000000000", "3ff00000000000000"] {
        assert!(bits(wrong).is_some(), "{wrong}");
    }
    assert!(stops(Written::Bytes, r#""0a9f""#).is_none());
    for wrong in ["zz", "0A9F", "0a9"] {
        assert!(
            stops(Written::Bytes, &format!(r#""{wrong}""#)).is_some(),
            "{wrong}"
        );
    }
    assert!(from_bits(&Json::Text("3ff".into())).is_none());
    assert!(from_bits(&Json::Text("3ff00000000000000".into())).is_none());
}

#[test]
fn a_list_or_a_dictionary_that_is_none_is_turned_away() {
    assert!(stops(Written::List(&Written::Whole), "1").is_some());
    assert!(stops(Written::Pairs(&Written::Whole, &Written::Whole), "1").is_some());
    assert!(stops(Written::Whole, "-3.0").is_none());
    assert_eq!(check_written(&Json::Whole(-3), Written::Whole, "v"), Ok(()));
}

/// A fault names where it is: a record inside a value by its own place, a file that is no record by none.
#[test]
fn a_fault_names_the_place_it_was_found() {
    assert_eq!(
        stops_at(r#""record":{"tile":[3,4]}"#, r#""record":1"#),
        "value.record"
    );
    assert_eq!(read_file("[1]", "pair", &PAIR).expect_err("a fault").at, "");
}

const PLANS: Form = Form {
    name: "plans",
    old: "",
    fields: &[one(
        "plans",
        Written::List(&Written::Pairs(&Written::Whole, &Written::Of(&PAIR))),
    )],
};

/// A fault deep in a value names every step to it, so that it is found in a file of thousands of lines.
#[test]
fn a_fault_deep_in_a_value_names_every_step_to_it() {
    let good = r#"{"plans":[[],[[1,{"tile":[1,2]}],[2,{"tile":[3,4]}]]]}"#;
    assert_eq!(check(&value(good), &PLANS), Ok(()));
    for (from, to, at) in [
        ("[2,{", r#"["2",{"#, "value.plans[1][1][0]"),
        ("[3,4]", r#"["3",4]"#, "value.plans[1][1][1].tile[0]"),
    ] {
        let text = good.replacen(from, to, 1);
        assert_eq!(check(&value(&text), &PLANS).expect_err("a fault").at, at);
    }
}

/// A number or a yes-or-no of a save is read as the old `int()`, `float()` and `bool()` read it.
#[test]
fn a_saved_value_is_read_as_the_old_game_casts_it() {
    assert_eq!(whole(Some(&Json::Bool(true))), Some(1));
    assert_eq!(whole(Some(&Json::Number(-2.7))), Some(-2));
    assert_eq!(number(Some(&Json::Bool(true))), Some(1.0));
    assert_eq!(truth(Some(&Json::Number(-0.5))), Some(true));
    assert_eq!(truth(Some(&Json::Whole(0))), Some(false));
    assert_eq!(truth(Some(&Json::Null)), None);
    assert_eq!((whole(None), number(None), truth(None)), (None, None, None));
    assert!(list(None).is_empty());
    assert!(list(Some(&Json::Null)).is_empty());
}

#[test]
fn what_is_merged_over_a_key_already_there_is_not_taken() {
    let mut into = OrderedMap::new();
    merge(&mut into, record([("a", Json::Whole(1))]));
    merge(
        &mut into,
        record([("a", Json::Whole(2)), ("b", Json::Whole(3))]),
    );
    assert_eq!(
        Json::Record(into),
        record([("a", Json::Whole(1)), ("b", Json::Whole(3))])
    );
}

#[test]
fn a_tile_of_a_save_keeps_its_two_numbers_apart() {
    let tile = Cell { x: 3, y: -4 };
    assert_eq!(
        cell_record(tile),
        record([("x", Json::Whole(3)), ("y", Json::Whole(-4))])
    );
    assert_eq!(cell_of(&cell_record(tile)), Some(tile));
    assert_eq!(cell_of(&record([("x", Json::Whole(3))])), None);
}

/// Every way of writing that is a list of a fixed length takes that length and no other.
#[test]
fn a_fixed_list_is_of_its_own_length() {
    let bits = r#""3ff0000000000000""#;
    for (written, item, length) in [
        (Written::Place, bits, 2),
        (Written::Tile, "1", 2),
        (Written::Area, bits, 4),
        (Written::Tiles, "1", 4),
        (Written::Disc, bits, 3),
        (Written::Street, "1", 3),
    ] {
        let list = |count: usize| format!("[{}]", vec![item; count].join(","));
        assert_eq!(stops(written, &list(length)), None, "{written:?}");
        for wrong in [length - 1, length + 1] {
            assert!(
                stops(written, &list(wrong)).is_some(),
                "{written:?} of {wrong}"
            );
        }
    }
    assert!(stops(Written::Text, "1").is_some());
}

#[test]
fn a_file_without_a_value_is_turned_away() {
    let without = r#"{"form":1,"result":"pair","seed":1,"day":0}"#;
    assert_eq!(
        read_file(without, "pair", &PAIR).expect_err("a fault").at,
        "value"
    );
}

#[test]
fn the_texts_and_numbers_of_a_saved_list_come_back_as_they_are() {
    let saved = Json::parse(r#"[" a b ",1,null,"c"]"#).expect("the text is JSON");
    assert_eq!(texts_of(Some(&saved)), [" a b ", "c"]);
    assert_eq!(wholes_of(Some(&saved)), [1]);
}
