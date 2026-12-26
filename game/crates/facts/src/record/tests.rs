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
            _ => {}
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

/// A record of one field of each shape a file's reader has to tell apart.
const SMALL: Form = Form {
    name: "small",
    old: "none",
    fields: &[
        FormField {
            name: "count",
            written: Written::Whole,
            old: "",
        },
        FormField {
            name: "streets",
            written: Written::List(&Written::Street),
            old: "",
        },
        FormField {
            name: "at",
            written: Written::Maybe(&Written::Place),
            old: "",
        },
    ],
};

struct Small;

impl Recorded for Small {
    const FORM: &'static Form = &SMALL;

    fn to_json(&self) -> Json {
        Json::parse(r#"{"count":0,"streets":[],"at":null}"#)
            .map(|value| {
                let Json::Record(mut entries) = value else {
                    return Json::Null;
                };
                entries.insert("count".to_owned(), Json::Whole(3));
                Json::Record(entries)
            })
            .unwrap_or(Json::Null)
    }

    fn from_json(_: &Json, _: &Reading<'_>) -> Result<Self, NotRead> {
        Ok(Small)
    }
}

/// The text of a file of `SMALL` with `value`.
fn file(value: &str) -> String {
    format!(r#"{{"form":1,"result":"small","seed":7,"day":2,"value":{value}}}"#)
}

/// Where and why `value` is not read.
fn refused(value: &str) -> (String, String) {
    let not = read_file(&file(value), "small", &SMALL).expect_err("it is not read");
    (not.at, not.why)
}

#[test]
fn a_file_is_written_as_the_recorder_writes_it_and_read_back() {
    let head = FileHead {
        result: "small".to_owned(),
        seed: 7,
        day: 2,
    };
    let text = write_file(&Small, &head);
    assert_eq!(text, file(r#"{"count":3,"streets":[],"at":null}"#));
    let (read, value) = read_file(&text, "small", &SMALL).expect("it is read");
    assert_eq!(read, head);
    assert_eq!(value.get("count").and_then(Json::as_i64), Some(3));
}

#[test]
fn a_field_missing_unknown_or_out_of_order_is_a_fault() {
    let at = "value".to_owned();
    assert_eq!(
        refused(r#"{"count":1,"streets":[]}"#),
        (at.clone(), "it has no at".to_owned())
    );
    assert_eq!(
        refused(r#"{"count":1,"streets":[],"at":null,"more":0}"#),
        (at.clone(), "it has more, which is no field".to_owned())
    );
    assert_eq!(
        refused(r#"{"streets":[],"count":1,"at":null}"#),
        (at, "count stands out of its order".to_owned())
    );
}

#[test]
fn a_value_of_another_shape_is_a_fault_and_says_where() {
    for (value, at) in [
        (r#"{"count":1.5,"streets":[],"at":null}"#, "value.count"),
        (
            r#"{"count":1,"streets":[[0,0,2]],"at":null}"#,
            "value.streets[0]",
        ),
        (
            r#"{"count":1,"streets":[[0,0]],"at":null}"#,
            "value.streets[0]",
        ),
        (
            r#"{"count":1,"streets":[],"at":["3FF0000000000000","3ff0000000000000"]}"#,
            "value.at[0]",
        ),
        (r#"{"count":1,"streets":[],"at":[1,2]}"#, "value.at[0]"),
    ] {
        assert_eq!(refused(value).0, at, "{value}");
    }
}

#[test]
fn another_form_number_or_result_is_not_read() {
    let good = file(r#"{"count":1,"streets":[],"at":null}"#);
    let other = good.replace(r#""form":1"#, r#""form":2"#);
    assert_eq!(
        read_file(&other, "small", &SMALL).map_err(|not| not.at),
        Err("form".to_owned())
    );
    assert_eq!(
        read_file(&good, "large", &SMALL).map_err(|not| not.at),
        Err("result".to_owned())
    );
}

/// Every way of writing a field, one value it takes and the values it refuses, each breaking one rule of it.
#[test]
fn each_way_of_writing_takes_its_own_shape_and_no_other() {
    const ONE: &str = r#""3ff0000000000000""#;
    let two = format!("[{ONE},{ONE}]");
    let three = format!("[{ONE},{ONE},{ONE}]");
    let four = format!("[{ONE},{ONE},{ONE},{ONE}]");
    let cases: [(Written, &str, &[&str]); 16] = [
        (Written::YesNo, "false", &["0", r#""true""#, "null"]),
        (Written::Whole, "-3", &["0.5", r#""3""#, "null"]),
        (
            Written::Bits,
            ONE,
            &[
                r#""3ff""#,
                r#""+ff0000000000000""#,
                "1",
                r#""3ff000000000000g""#,
            ],
        ),
        (Written::Text, r#""""#, &["1", "null"]),
        (Written::Named("Kind"), r#""A""#, &[r#""""#, "1"]),
        (Written::Place, &two, &[&three, ONE, "[1,2]"]),
        (Written::Tile, "[1,2]", &["[1]", "[1,2,3]", "[1,0.5]"]),
        (Written::Area, &four, &[&two, "[1,2,3,4]"]),
        (Written::Tiles, "[1,2,3,4]", &["[1,2]", "[1,2,3,4,5]"]),
        (
            Written::Street,
            "[4,5,1]",
            &["[4,5,2]", "[4,5,-1]", "[4,5]"],
        ),
        (Written::Disc, &three, &[&two, "[1,2,3]"]),
        (Written::Bytes, r#""0a1f""#, &[r#""0a1""#, r#""0A""#, "1"]),
        (Written::Maybe(&Written::Whole), "null", &["false"]),
        (Written::List(&Written::Whole), "[]", &["null", "[null]"]),
        (
            Written::Pairs(&Written::Whole, &Written::Text),
            r#"[[1,"a"]]"#,
            &["[[1]]", r#"[[1,"a",2]]"#, r#"[["a","a"]]"#, "[[1,1]]", "1"],
        ),
        (
            Written::Of(&SMALL),
            r#"{"count":1,"streets":[],"at":null}"#,
            &["[]", "{}"],
        ),
    ];
    for (written, good, bad) in cases {
        let read = |text: &str| Json::parse(text).expect("the case is JSON");
        assert_eq!(check_written(&read(good), written, "v"), Ok(()), "{good}");
        for text in bad {
            assert!(
                check_written(&read(text), written, "v").is_err(),
                "{written:?} took {text}"
            );
        }
    }
    let another = check_written(&Json::Whole(3), Written::Whole, "v");
    assert_eq!(another, Ok(()), "a whole number made to be written");
}

#[test]
fn a_file_that_is_no_file_of_the_form_is_not_read() {
    let good = r#"{"count":1,"streets":[],"at":null}"#;
    for (text, at) in [
        ("{", ""),
        ("[]", ""),
        (r#"{"form":1,"result":"small","seed":7,"day":2}"#, ""),
        (
            &format!(r#"{{"form":1,"result":"small","seed":7.5,"day":2,"value":{good}}}"#),
            "seed",
        ),
        (
            &format!(r#"{{"form":1,"result":"small","seed":7,"day":"2","value":{good}}}"#),
            "day",
        ),
        (
            &format!(r#"{{"result":"small","form":1,"seed":7,"day":2,"value":{good}}}"#),
            "",
        ),
    ] {
        let not = read_file(text, "small", &SMALL).expect_err("it is not read");
        assert_eq!(not.at, at, "{text}");
    }
    assert_eq!(FORM_NUMBER, 1);
    assert_eq!(
        TODAY_MOMENTS,
        ["today-painted", "today-closed", "today-sealed"]
    );
}
