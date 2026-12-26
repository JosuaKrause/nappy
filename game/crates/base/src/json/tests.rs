use super::*;

/// A save is written and read back every day: nothing in it may change on the way.
#[test]
fn what_is_written_is_read_back() {
    let text = "{\"b\":[1.5,-2.0,null,true,\"a\\\"\\\\\\n☂\"],\"a\":{},\"c\":[]}";
    let value = Json::parse(text).expect("it is JSON");
    assert_eq!(value.write("", false), text);
    assert_eq!(Json::parse(&value.write("\t", false)), Ok(value));
}

#[test]
fn keys_are_sorted_only_when_asked_and_lines_indented() {
    let value = Json::parse("{\"b\":1,\"a\":[2]}").expect("it is JSON");
    assert_eq!(value.write("", true), "{\"a\":[2.0],\"b\":1.0}");
    assert_eq!(
        value.write(" ", false),
        "{\n \"b\": 1.0,\n \"a\": [\n  2.0\n ]\n}"
    );
}

#[test]
fn a_whole_number_is_written_without_a_point() {
    assert_eq!(Json::Whole(-3).write("", false), "-3");
    assert_eq!(
        (Json::Whole(-3).as_f64(), Json::Number(-3.9).as_i64()),
        (Some(-3.0), Some(-3))
    );
}

/// A save comes from outside: whatever stands in it is answered, and nothing stops.
#[test]
fn no_text_stops_the_reader() {
    for text in [
        "", " ", "{", "[1,", "{\"a\"", "{\"a\":", "\"\\", "\"\\u12", "-", "[-]", "é", "nul", "1 2",
        "}", "\0",
    ] {
        assert!(Json::parse(text).is_err(), "{text:?}");
    }
    let deep = "[".repeat(100_000);
    assert!(Json::parse(&deep).is_err());
}

#[test]
fn a_fault_names_its_line() {
    let fault = Json::parse("{\n\"a\": 1,\n\"b\" 2}").expect_err("a colon is missing");
    assert_eq!((fault.line, fault.what.as_str()), (2, "Expected ':'"));
}

#[test]
fn a_character_zero_written_out_stands_as_the_replacement_character() {
    let read = Json::parse("\"\\u0000x\"").expect("a text");
    assert_eq!(read, Json::Text("\u{fffd}x".to_string()));
}
