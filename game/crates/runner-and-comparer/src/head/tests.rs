use super::{Head, MovedBy};
use crate::toy::head;

fn refused(text: &str) -> String {
    Head::read(text).expect_err("it is refused").to_string()
}

#[test]
fn a_head_comes_back_as_it_was() {
    let full = Head {
        moved_by: MovedBy::Places,
        seed: i64::MIN,
        settings: "--force pelican 6 --invincible".to_string(),
        run: r#"{"day": 6, "scars": []}"#.to_string(),
        ..head()
    };
    for head in [head(), full] {
        let text = head.text().expect("it can be written");
        assert_eq!(Head::read(&text), Ok(head));
    }
}

#[test]
fn a_line_that_is_not_in_its_place_is_named() {
    let text = head().text().expect("it can be written");
    let lines: Vec<&str> = text.lines().collect();
    for left_out in 0..lines.len() {
        let name = lines[left_out].split('\t').next().expect("a name");
        let mut short = lines.clone();
        short.remove(left_out);
        let why = refused(&short.join("\n"));
        assert!(why.contains(name), "without {name}: {why}");
    }
    assert!(refused(&format!("{text}more\t1\n")).contains("a line too many"));
    assert!(refused(&text.replace("velocity.x", "pace.x")).contains("groups are not those"));
}

#[test]
fn a_value_that_is_none_is_refused() {
    let text = head().text().expect("it can be written");
    assert!(refused(&text.replace("moved by\tkeys", "moved by\tfeet")).contains("feet"));
    assert!(refused(&text.replace("seed\t4242", "seed\t42.5")).contains("42.5"));
    assert!(refused(&text.replace("day\t6", "day\t-1")).contains("`day`"));
    assert!(refused(&text.replace("walk\tday-06", "walk\t")).contains("`walk`"));
}

#[test]
fn what_would_break_the_lines_is_never_written() {
    for bad in ["", "two\nlines", "a\ttab"] {
        let head = Head {
            settings: bad.to_string(),
            ..head()
        };
        let why = head.text().expect_err("it is refused").to_string();
        assert!(why.contains("`settings`"), "{why}");
    }
}

#[test]
fn two_walks_are_one_where_all_but_the_game_and_how_she_moved_is_the_same() {
    let new = Head {
        game: "new".to_string(),
        moved_by: MovedBy::Places,
        ..head()
    };
    assert_eq!(head().is_the_same_walk(&new), Ok(()));
    let others = [
        (
            "walk",
            Head {
                walk: "day-07".to_string(),
                ..head()
            },
        ),
        (
            "seed",
            Head {
                seed: 4243,
                ..head()
            },
        ),
        ("day", Head { day: 7, ..head() }),
        (
            "steps a second",
            Head {
                steps_a_second: 60,
                ..head()
            },
        ),
        (
            "settings",
            Head {
                settings: "--invincible".to_string(),
                ..head()
            },
        ),
        (
            "run",
            Head {
                run: "{}".to_string(),
                ..head()
            },
        ),
    ];
    for (name, other) in others {
        let why = head()
            .is_the_same_walk(&other)
            .expect_err("two walks")
            .to_string();
        assert!(why.contains(&format!("`{name}`")), "{why}");
    }
}
