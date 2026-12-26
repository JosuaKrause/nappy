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
