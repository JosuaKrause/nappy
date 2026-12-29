//! The words of `--walk` as the old game pressed them, tick by tick, and those it refused.

use crate::lent::place;
use base::UnshortenedGround;
use rigs::{Walk, Walker};

/// What is held for her next step.
fn held(walker: &Walker, ground: &UnshortenedGround) -> (base::Vec2, bool) {
    let keys = walker.press().keys(ground);
    (keys.way, keys.runs)
}

#[test]
fn old_game_presses_and_refuses_the_same_words() {
    let path = crate::folder().join("words.answers");
    let text = std::fs::read_to_string(path).expect("the words");
    let mut under_way = None;
    let mut differing = Vec::new();
    let (mut pressed, mut refused) = (0, 0);
    for line in text.lines() {
        let fields: Vec<&str> = line.split('\t').collect();
        if fields[0] == "walk" {
            let walk = Walk::of(fields[1]);
            let is_none = fields.len() > 5;
            if walk.is_none() != is_none {
                differing.push(format!("{:?} is a walk or is none", fields[1]));
            }
            refused += usize::from(is_none);
            under_way = walk.filter(|_| !is_none).map(|walk| {
                let ground = UnshortenedGround::new(fields[3].parse().expect("a share"));
                let ticks = fields[4].parse().expect("the ticks a second");
                let walker = Walker::new(walk, ground, fields[2] == "1", ticks);
                (walker, ground, ticks, fields[1..4].join(" "), 0)
            });
            continue;
        }
        let Some((walker, ground, ticks, name, tick)) = &mut under_way else {
            continue;
        };
        let old = (place(fields[2]), fields[3] == "1");
        for _ in 0..fields[1].parse().expect("for how many ticks") {
            let new = held(walker, ground);
            if new != old {
                differing.push(format!("{name}, tick {tick}: old {old:?}, new {new:?}"));
                under_way = None;
                break;
            }
            pressed += 1;
            *tick += 1;
            walker.advance(1.0 / *ticks as f64);
        }
    }
    println!("{pressed} ticks, {refused} refused");
    assert!(pressed > 10_000 && refused > 100, "too few words");
    assert!(differing.is_empty(), "{}", differing.join("\n"));
}
